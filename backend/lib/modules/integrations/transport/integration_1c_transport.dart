import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:fitman_common/fitman_common.dart';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

/// Данные подключения для одного запроса. Секреты живут только в памяти.
class Integration1CTransportConfig {
  const Integration1CTransportConfig({
    required this.baseUrl,
    required this.authType,
    required this.verifyTls,
    required this.timeoutSeconds,
    required this.config,
    this.apiKey,
    this.username,
    this.password,
  });

  final String baseUrl;
  final Integration1CAuthType authType;
  final bool verifyTls;
  final int timeoutSeconds;
  final Map<String, dynamic> config;
  final String? apiKey;
  final String? username;
  final String? password;

  String path(String key, String fallback) {
    final paths = config['paths'];
    if (paths is Map) {
      final value = paths[key];
      if (value != null && value.toString().trim().isNotEmpty) {
        return value.toString().trim();
      }
    }
    return fallback;
  }
}

/// Ответ транспорта: HTTP-статус, разобранный JSON и исходное тело.
class Integration1CTransportResponse {
  const Integration1CTransportResponse({
    required this.httpStatus,
    required this.rawBody,
    this.body,
    this.error,
    this.latencyMs = 0,
  });

  final int httpStatus;
  final String rawBody;
  final Map<String, dynamic>? body;
  final String? error;
  final int latencyMs;

  bool get isNetworkError => httpStatus == 0;
  bool get isSuccess => httpStatus >= 200 && httpStatus < 300;
}

/// Абстракция транспорта: позволяет заменить REST 1С на OData/очередь
/// без изменения ядра очереди и правил синхронизации.
abstract class Integration1CTransport {
  Future<Integration1CTestResult> testConnection(
    Integration1CTransportConfig config,
  );

  Future<Integration1CTransportResponse> sendBatch(
    Integration1CTransportConfig config,
    Map<String, dynamic> body, {
    String? correlationId,
  });

  Future<Integration1CTransportResponse> getOperation(
    Integration1CTransportConfig config,
    String operationId,
  );
}

/// HTTP-адаптер REST-контракта 1С. Поддерживает API-ключ и Basic-авторизацию.
class HttpIntegration1CTransport implements Integration1CTransport {
  HttpIntegration1CTransport({http.Client? client}) : _client = client;

  final http.Client? _client;

  @override
  Future<Integration1CTestResult> testConnection(
    Integration1CTransportConfig config,
  ) async {
    final started = DateTime.now();
    final response = await _request(
      config,
      method: 'GET',
      path: config.path('health', '/api/health'),
    );
    final latency = DateTime.now().difference(started).inMilliseconds;
    final ok = response.isSuccess;
    final message = ok
        ? 'Соединение установлено'
        : _friendlyError(response, 'Проверка подключения не удалась');
    return Integration1CTestResult(
      ok: ok,
      httpStatus: response.httpStatus == 0 ? null : response.httpStatus,
      message: message,
      latencyMs: latency,
      testedAt: DateTime.now().toUtc(),
    );
  }

  @override
  Future<Integration1CTransportResponse> sendBatch(
    Integration1CTransportConfig config,
    Map<String, dynamic> body, {
    String? correlationId,
  }) {
    return _request(
      config,
      method: 'POST',
      path: config.path('sync', '/api/sync'),
      body: body,
      correlationId: correlationId,
    );
  }

  @override
  Future<Integration1CTransportResponse> getOperation(
    Integration1CTransportConfig config,
    String operationId,
  ) {
    final template = config.path(
      'operation',
      '/api/sync/operations/{operationId}',
    );
    final path = template.replaceAll(
      '{operationId}',
      Uri.encodeComponent(operationId),
    );
    return _request(config, method: 'GET', path: path);
  }

  Future<Integration1CTransportResponse> _request(
    Integration1CTransportConfig config, {
    required String method,
    required String path,
    Map<String, dynamic>? body,
    String? correlationId,
  }) async {
    final authError = _validateCredentials(config);
    if (authError != null) {
      return Integration1CTransportResponse(
        httpStatus: 0,
        rawBody: '',
        error: authError,
      );
    }

    final uri = _resolveUri(config.baseUrl, path);
    if (uri == null) {
      return const Integration1CTransportResponse(
        httpStatus: 0,
        rawBody: '',
        error: 'Некорректный URL веб-сервиса 1С',
      );
    }

    final headers = <String, String>{
      'Accept': 'application/json',
      if (body != null) 'Content-Type': 'application/json; charset=utf-8',
      if (correlationId != null) 'X-Correlation-Id': correlationId,
      ..._authorizationHeaders(config),
    };

    final http.Client client = _client ?? _createClient(config);
    final started = DateTime.now();
    try {
      late final http.Response response;
      final timeout = Duration(seconds: config.timeoutSeconds);
      switch (method) {
        case 'GET':
          response = await client.get(uri, headers: headers).timeout(timeout);
        case 'POST':
          response = await client
              .post(uri, headers: headers, body: jsonEncode(body))
              .timeout(timeout);
        default:
          throw UnsupportedError('Метод $method не поддерживается');
      }
      final latency = DateTime.now().difference(started).inMilliseconds;
      Map<String, dynamic>? parsed;
      if (response.body.isNotEmpty) {
        try {
          final decoded = jsonDecode(response.body);
          if (decoded is Map) {
            parsed = decoded.map(
              (key, value) => MapEntry(key.toString(), value),
            );
          }
        } catch (_) {
          // Не-JSON ответ сохраняем в rawBody для диагностики.
        }
      }
      return Integration1CTransportResponse(
        httpStatus: response.statusCode,
        rawBody: response.body,
        body: parsed,
        latencyMs: latency,
      );
    } on TimeoutException {
      return Integration1CTransportResponse(
        httpStatus: 0,
        rawBody: '',
        error: 'Истёк таймаут запроса к 1С (${config.timeoutSeconds} с)',
        latencyMs: DateTime.now().difference(started).inMilliseconds,
      );
    } on HandshakeException {
      return Integration1CTransportResponse(
        httpStatus: 0,
        rawBody: '',
        error: 'Ошибка TLS-соединения с 1С',
        latencyMs: DateTime.now().difference(started).inMilliseconds,
      );
    } on SocketException {
      return Integration1CTransportResponse(
        httpStatus: 0,
        rawBody: '',
        error: 'Не удалось подключиться к веб-сервису 1С',
        latencyMs: DateTime.now().difference(started).inMilliseconds,
      );
    } on http.ClientException catch (error) {
      return Integration1CTransportResponse(
        httpStatus: 0,
        rawBody: '',
        error: 'Сетевая ошибка при обращении к 1С: ${error.message}',
        latencyMs: DateTime.now().difference(started).inMilliseconds,
      );
    } catch (_) {
      return Integration1CTransportResponse(
        httpStatus: 0,
        rawBody: '',
        error: 'Не удалось выполнить запрос к 1С',
        latencyMs: DateTime.now().difference(started).inMilliseconds,
      );
    } finally {
      if (_client == null) client.close();
    }
  }

  http.Client _createClient(Integration1CTransportConfig config) {
    if (config.verifyTls) return http.Client();
    final io = HttpClient()
      ..badCertificateCallback = (cert, host, port) => true;
    return IOClient(io);
  }

  Uri? _resolveUri(String baseUrl, String path) {
    final base = baseUrl.trim().replaceFirst(RegExp(r'/+$'), '');
    if (base.isEmpty) return null;
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    return Uri.tryParse('$base$normalizedPath');
  }

  String? _validateCredentials(Integration1CTransportConfig config) {
    switch (config.authType) {
      case Integration1CAuthType.none:
        return null;
      case Integration1CAuthType.apiKey:
        if (config.apiKey == null || config.apiKey!.isEmpty) {
          return 'Не задан API-ключ 1С';
        }
        return null;
      case Integration1CAuthType.basic:
        if (config.username == null ||
            config.username!.isEmpty ||
            config.password == null ||
            config.password!.isEmpty) {
          return 'Не заданы логин и пароль 1С';
        }
        return null;
    }
  }

  Map<String, String> _authorizationHeaders(
    Integration1CTransportConfig config,
  ) {
    switch (config.authType) {
      case Integration1CAuthType.none:
        return const {};
      case Integration1CAuthType.apiKey:
        return {'Authorization': 'Bearer ${config.apiKey}'};
      case Integration1CAuthType.basic:
        final token = base64Encode(
          utf8.encode('${config.username}:${config.password}'),
        );
        return {'Authorization': 'Basic $token'};
    }
  }

  String _friendlyError(
    Integration1CTransportResponse response,
    String fallback,
  ) {
    if (response.error != null && response.error!.isNotEmpty) {
      return response.error!;
    }
    final body = response.body;
    if (body != null) {
      final error = body['error'];
      if (error is Map && error['message'] != null) {
        return '${error['message']} (HTTP ${response.httpStatus})';
      }
      if (error is String && error.isNotEmpty) {
        return '$error (HTTP ${response.httpStatus})';
      }
    }
    if (response.httpStatus == 401 || response.httpStatus == 403) {
      return '1С отклонила авторизацию (HTTP ${response.httpStatus})';
    }
    if (response.httpStatus == 429) {
      return '1С ограничила частоту запросов (HTTP 429)';
    }
    if (response.httpStatus >= 500) {
      return 'Ошибка на стороне 1С (HTTP ${response.httpStatus})';
    }
    return '$fallback (HTTP ${response.httpStatus})';
  }
}
