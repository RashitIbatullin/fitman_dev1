import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:googleapis_auth/auth_io.dart';
import 'package:http/http.dart' as http;
import 'package:mailer/mailer.dart' as mailer;
import 'package:mailer/smtp_server.dart' as mailer;

/// Результат одной попытки отправки провайдеру.
class ChannelSendResult {
  const ChannelSendResult({
    required this.success,
    this.retryable = false,
    this.invalidRecipient = false,
    this.error,
    this.errorCode,
    this.externalId,
    this.httpStatus,
    this.delivered = false,
    this.retryAfter,
  });

  factory ChannelSendResult.success({
    String? externalId,
    int? httpStatus,
    bool delivered = false,
  }) {
    return ChannelSendResult(
      success: true,
      externalId: externalId,
      httpStatus: httpStatus,
      delivered: delivered,
    );
  }

  factory ChannelSendResult.failure({
    required String error,
    String? errorCode,
    int? httpStatus,
    bool retryable = false,
    bool invalidRecipient = false,
    Duration? retryAfter,
  }) {
    return ChannelSendResult(
      success: false,
      retryable: retryable,
      invalidRecipient: invalidRecipient,
      error: error,
      errorCode: errorCode,
      httpStatus: httpStatus,
      retryAfter: retryAfter,
    );
  }

  final bool success;
  final bool retryable;
  final bool invalidRecipient;
  final String? error;
  final String? errorCode;
  final String? externalId;
  final int? httpStatus;
  final bool delivered;
  final Duration? retryAfter;
}

/// Сообщение, которое передаётся адаптеру после подстановки шаблона.
class RenderedChannelMessage {
  const RenderedChannelMessage({
    required this.channel,
    required this.recipient,
    required this.subject,
    required this.body,
    required this.htmlBody,
    required this.payload,
    this.deviceId,
  });

  final String channel;
  final String recipient;
  final String subject;
  final String body;
  final String? htmlBody;
  final Map<String, dynamic> payload;
  final String? deviceId;
}

/// Общий интерфейс SMS/SMTP/Push-провайдеров.
abstract class NotificationChannelAdapter {
  Future<ChannelSendResult> send({
    required RenderedChannelMessage message,
    required Map<String, dynamic> config,
    required Map<String, dynamic> secrets,
    required int timeoutSeconds,
  });

  /// Проверка настроек без отправки реальному получателю.
  Future<ChannelSendResult> test({
    required Map<String, dynamic> config,
    required Map<String, dynamic> secrets,
    required int timeoutSeconds,
    required String recipient,
    String? title,
    String? body,
  });
}

/// Классификация ошибок HTTP/SMTP для ретраев.
abstract final class NotificationErrorClassifier {
  static bool isRetryableStatus(int? status) {
    if (status == null || status == 0) return true;
    return status == 408 || status == 425 || status == 429 || status >= 500;
  }

  static Duration? retryAfterFromHeaders(Map<String, String> headers) {
    final raw = headers['retry-after']?.trim();
    if (raw == null || raw.isEmpty) return null;
    final seconds = int.tryParse(raw);
    if (seconds != null && seconds >= 0) {
      return Duration(seconds: seconds > 86400 ? 86400 : seconds);
    }
    try {
      final date = HttpDate.parse(raw);
      final diff = date.difference(DateTime.now().toUtc());
      if (diff.isNegative) return Duration.zero;
      return diff > const Duration(days: 1) ? const Duration(days: 1) : diff;
    } catch (_) {
      return null;
    }
  }

  static bool isInvalidFcmToken(int? status, String? errorCode) {
    if (status == 404) return true;
    final code = errorCode?.toUpperCase() ?? '';
    return code == 'UNREGISTERED' || code == 'INVALID_ARGUMENT';
  }

  static bool isInvalidAddress(int? status, String? errorCode) {
    final code = errorCode?.toUpperCase() ?? '';
    return status == 400 ||
        code.contains('INVALID_EMAIL') ||
        code.contains('INVALID_PHONE');
  }
}

/// Экранирование контактов для журнала и интерфейса.
abstract final class NotificationContactMasker {
  static String email(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return '';
    final at = text.indexOf('@');
    if (at <= 0) return '***';
    final name = text.substring(0, at);
    final visible = name.length <= 2
        ? name.substring(0, 1)
        : name.substring(0, 2);
    return '$visible***${text.substring(at)}';
  }

  static String phone(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return '';
    final digits = text.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return '***';
    if (digits.length <= 4) return '***${digits.substring(digits.length - 1)}';
    return '***${digits.substring(digits.length - 4)}';
  }

  static String token(String? value) {
    final text = value?.trim() ?? '';
    if (text.length <= 8) return '***';
    return '***${text.substring(text.length - 6)}';
  }

  static String? maskText(String? value) {
    if (value == null) return null;
    var result = value;
    result = result.replaceAllMapped(
      RegExp(r'[\w.+-]+@[\w-]+\.[\w.-]+'),
      (match) => email(match.group(0)),
    );
    result = result.replaceAllMapped(
      RegExp(r'(?<!\d)(?:\+?\d[\d\s\-()]{8,}\d)'),
      (match) => phone(match.group(0)?.replaceAll(RegExp(r'\D'), '')),
    );
    result = result.replaceAllMapped(
      RegExp(
        r'(password|token|secret|authorization|api[_-]?key)\s*[:=]\s*\S+',
        caseSensitive: false,
      ),
      (match) => '${match.group(1)}=***',
    );
    return result;
  }
}

/// SMTP-адаптер. Пароль и логин приходят только из расшифрованного
/// secret store и не логируются.
class SmtpNotificationAdapter implements NotificationChannelAdapter {
  SmtpNotificationAdapter({
    Future<Object?> Function(mailer.Message, mailer.SmtpServer)? sender,
  }) : _sender = sender ?? mailer.send;

  final Future<Object?> Function(mailer.Message, mailer.SmtpServer) _sender;

  mailer.SmtpServer _server(
    Map<String, dynamic> config,
    Map<String, dynamic> secrets,
  ) {
    final host = (config['host'] ?? '').toString().trim();
    if (host.isEmpty) throw const FormatException('Не указан SMTP-хост');
    final port = (config['port'] as num?)?.toInt() ?? 587;
    final useSsl =
        config['ssl'] == true || config['tls'] == true && port == 465;
    final secure = config['starttls'] != false;
    return mailer.SmtpServer(
      host,
      port: port,
      ssl: useSsl,
      allowInsecure: !secure,
      username: (secrets['username'] ?? config['username'])?.toString(),
      password: secrets['password']?.toString(),
    );
  }

  @override
  Future<ChannelSendResult> send({
    required RenderedChannelMessage message,
    required Map<String, dynamic> config,
    required Map<String, dynamic> secrets,
    required int timeoutSeconds,
  }) async {
    try {
      final from = (config['from'] ?? secrets['from'] ?? '').toString().trim();
      if (from.isEmpty) {
        return ChannelSendResult.failure(
          error: 'Не указан адрес отправителя',
          errorCode: 'CONFIG_ERROR',
        );
      }
      final mail = mailer.Message()
        ..from = mailer.Address(from, (config['from_name'] ?? '').toString())
        ..recipients.add(message.recipient)
        ..subject = message.subject
        ..text = message.body;
      if (message.htmlBody != null && message.htmlBody!.isNotEmpty) {
        mail.html = message.htmlBody;
      }
      final replyTo = (config['reply_to'] ?? '').toString().trim();
      if (replyTo.isNotEmpty) {
        mail.headers['Reply-To'] = replyTo;
      }
      await _sender(
        mail,
        _server(config, secrets),
      ).timeout(Duration(seconds: timeoutSeconds));
      return ChannelSendResult.success(
        externalId: 'smtp:${DateTime.now().toUtc().millisecondsSinceEpoch}',
      );
    } on TimeoutException {
      return ChannelSendResult.failure(
        error: 'Таймаут подключения к SMTP',
        errorCode: 'TIMEOUT',
        retryable: true,
      );
    } on mailer.MailerException catch (error) {
      final text =
          '${error.message} ${error.problems.map((e) => '${e.code}:${e.msg}').join(' ')}';
      final invalid =
          text.toLowerCase().contains('recipient') ||
          text.toLowerCase().contains('mailbox') ||
          text.toLowerCase().contains('address');
      return ChannelSendResult.failure(
        error: NotificationContactMasker.maskText(text) ?? text,
        errorCode: invalid ? 'INVALID_RECIPIENT' : 'SMTP_ERROR',
        retryable: !invalid,
        invalidRecipient: invalid,
      );
    } catch (error) {
      return ChannelSendResult.failure(
        error:
            NotificationContactMasker.maskText(error.toString()) ??
            'Ошибка SMTP',
        errorCode: 'SMTP_ERROR',
        retryable: true,
      );
    }
  }

  @override
  Future<ChannelSendResult> test({
    required Map<String, dynamic> config,
    required Map<String, dynamic> secrets,
    required int timeoutSeconds,
    required String recipient,
    String? title,
    String? body,
  }) {
    return send(
      message: RenderedChannelMessage(
        channel: 'email',
        recipient: recipient,
        subject: title ?? 'Проверка канала Email',
        body: body ?? 'Тестовое письмо ФитСинтез.',
        htmlBody:
            '<p>${NotificationTemplateRendererBridge.escape(body ?? 'Тестовое письмо ФитСинтез.')}</p>',
        payload: const {},
      ),
      config: config,
      secrets: secrets,
      timeoutSeconds: timeoutSeconds,
    );
  }
}

/// Небольшая прослойка, чтобы адаптеры не зависели от рендерера шаблонов.
abstract final class NotificationTemplateRendererBridge {
  static String escape(String value) =>
      const HtmlEscape().convert(value).replaceAll('\n', '<br>');
}

/// Универсальный HTTP SMS-адаптер. Формат запроса/ответа задаётся
/// настройками, поэтому ядро не привязано к конкретному оператору.
class HttpSmsNotificationAdapter implements NotificationChannelAdapter {
  HttpSmsNotificationAdapter({http.Client? client})
    : _client = client ?? http.Client();

  final http.Client _client;

  Map<String, String> _headers(
    Map<String, dynamic> config,
    Map<String, dynamic> secrets,
  ) {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      for (final entry in (config['headers'] as Map? ?? const {}).entries)
        entry.key.toString(): entry.value.toString(),
    };
    final auth = config['auth'] as Map? ?? const {};
    final type = (auth['type'] ?? 'bearer').toString().toLowerCase();
    final token = (secrets['token'] ?? auth['token'] ?? '').toString();
    final username = (secrets['username'] ?? auth['username'] ?? '').toString();
    final password = (secrets['password'] ?? auth['password'] ?? '').toString();
    if (type == 'bearer' && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    } else if (type == 'basic' &&
        (username.isNotEmpty || password.isNotEmpty)) {
      headers['Authorization'] =
          'Basic ${base64Encode(utf8.encode('$username:$password'))}';
    } else if (type == 'header' && token.isNotEmpty) {
      headers[(auth['header_name'] ?? 'X-Api-Key').toString()] = token;
    }
    return headers;
  }

  Object? _readPath(Object? source, String path) {
    if (path.trim().isEmpty) return source;
    Object? current = source;
    for (final part in path.split('.')) {
      if (current is Map && current.containsKey(part)) {
        current = current[part];
      } else if (current is List && int.tryParse(part) != null) {
        final index = int.parse(part);
        if (index < 0 || index >= current.length) return null;
        current = current[index];
      } else {
        return null;
      }
    }
    return current;
  }

  Map<String, Object?> _variables(RenderedChannelMessage message) {
    return {
      'phone': message.recipient,
      'message': message.body,
      'text': message.body,
      'sender': message.payload['sender'] ?? '',
      'event_type': message.payload['event_type'] ?? '',
    };
  }

  Object? _interpolate(Object? value, Map<String, Object?> vars) {
    if (value is String) {
      if (value.startsWith('{{') && value.endsWith('}}')) {
        return vars[value.substring(2, value.length - 2).trim()] ?? '';
      }
      return value.replaceAllMapped(RegExp(r'\{\{(\w+)\}\}'), (match) {
        return (vars[match.group(1)] ?? '').toString();
      });
    }
    if (value is List) {
      return [for (final item in value) _interpolate(item, vars)];
    }
    if (value is Map) {
      return {
        for (final entry in value.entries)
          entry.key.toString(): _interpolate(entry.value, vars),
      };
    }
    return value;
  }

  Future<ChannelSendResult> _send({
    required RenderedChannelMessage message,
    required Map<String, dynamic> config,
    required Map<String, dynamic> secrets,
    required int timeoutSeconds,
  }) async {
    try {
      final rawUrl = (config['url'] ?? '').toString().trim();
      if (rawUrl.isEmpty) {
        return ChannelSendResult.failure(
          error: 'Не указан URL SMS-провайдера',
          errorCode: 'CONFIG_ERROR',
        );
      }
      final method = (config['method'] ?? 'POST').toString().toUpperCase();
      final variables = _variables(message);
      final auth = config['auth'] as Map? ?? const {};
      var url = Uri.parse(rawUrl);
      if ((auth['type'] ?? '').toString().toLowerCase() == 'query' &&
          secrets['token'] != null) {
        url = url.replace(
          queryParameters: {
            ...url.queryParameters,
            (auth['query_param'] ?? 'api_key').toString(): secrets['token']
                .toString(),
          },
        );
      }
      final headers = _headers(config, secrets);
      if (method == 'GET') {
        url = url.replace(
          queryParameters: {
            ...url.queryParameters,
            for (final entry in (config['query'] as Map? ?? const {}).entries)
              entry.key.toString(): (_interpolate(entry.value, variables) ?? '')
                  .toString(),
          },
        );
        final response = await _client
            .get(url, headers: headers)
            .timeout(Duration(seconds: timeoutSeconds));
        return _parseResponse(response, config);
      }
      final bodyConfig =
          config['body'] ?? {'phone': '{{phone}}', 'message': '{{message}}'};
      final body = _interpolate(bodyConfig, variables);
      final contentType = headers['Content-Type'] ?? '';
      if (contentType.contains('form-urlencoded')) {
        final form = <String, String>{
          for (final entry in (body as Map? ?? const {}).entries)
            entry.key.toString(): entry.value.toString(),
        };
        final response = method == 'PUT'
            ? await _client
                  .put(url, headers: headers, body: form)
                  .timeout(Duration(seconds: timeoutSeconds))
            : await _client
                  .post(url, headers: headers, body: form)
                  .timeout(Duration(seconds: timeoutSeconds));
        return _parseResponse(response, config);
      }
      final encoded = jsonEncode(body);
      final response = await switch (method) {
        'PUT' => _client.put(url, headers: headers, body: encoded),
        'PATCH' => _client.patch(url, headers: headers, body: encoded),
        _ => _client.post(url, headers: headers, body: encoded),
      }.timeout(Duration(seconds: timeoutSeconds));
      return _parseResponse(response, config);
    } on TimeoutException {
      return ChannelSendResult.failure(
        error: 'Таймаут SMS-провайдера',
        errorCode: 'TIMEOUT',
        retryable: true,
      );
    } catch (error) {
      return ChannelSendResult.failure(
        error: 'Ошибка HTTP SMS-провайдера: ${error.runtimeType}',
        errorCode: 'NETWORK_ERROR',
        retryable: true,
      );
    }
  }

  ChannelSendResult _parseResponse(
    http.Response response,
    Map<String, dynamic> config,
  ) {
    Object? decoded;
    try {
      decoded = response.body.isEmpty ? null : jsonDecode(response.body);
    } catch (_) {
      decoded = response.body;
    }
    final retryable = NotificationErrorClassifier.isRetryableStatus(
      response.statusCode,
    );
    if (response.statusCode >= 200 && response.statusCode < 300) {
      final successPath = (config['success_path'] ?? '').toString();
      final successValues = (config['success_values'] as List? ?? const [])
          .map((value) => value.toString().toLowerCase())
          .toSet();
      final marker = _readPath(decoded, successPath)?.toString().toLowerCase();
      if (successPath.isNotEmpty &&
          successValues.isNotEmpty &&
          marker != null &&
          !successValues.contains(marker)) {
        return ChannelSendResult.failure(
          error:
              'SMS-провайдер отклонил сообщение (${marker.isEmpty ? 'пустой статус' : marker})',
          errorCode: 'PROVIDER_REJECTED',
          httpStatus: response.statusCode,
          retryable: false,
        );
      }
      final externalId = _readPath(
        decoded,
        (config['external_id_path'] ?? '').toString(),
      )?.toString();
      return ChannelSendResult.success(
        externalId: externalId,
        httpStatus: response.statusCode,
      );
    }
    final errorMessage =
        _readPath(
          decoded,
          (config['error_path'] ?? 'message').toString(),
        )?.toString() ??
        response.body;
    return ChannelSendResult.failure(
      error:
          NotificationContactMasker.maskText(
            errorMessage.isEmpty ? 'HTTP ${response.statusCode}' : errorMessage,
          ) ??
          'HTTP ${response.statusCode}',
      errorCode: 'HTTP_${response.statusCode}',
      httpStatus: response.statusCode,
      retryable: retryable,
      invalidRecipient: response.statusCode == 400,
      retryAfter: NotificationErrorClassifier.retryAfterFromHeaders(
        response.headers,
      ),
    );
  }

  @override
  Future<ChannelSendResult> send({
    required RenderedChannelMessage message,
    required Map<String, dynamic> config,
    required Map<String, dynamic> secrets,
    required int timeoutSeconds,
  }) {
    return _send(
      message: message,
      config: config,
      secrets: secrets,
      timeoutSeconds: timeoutSeconds,
    );
  }

  @override
  Future<ChannelSendResult> test({
    required Map<String, dynamic> config,
    required Map<String, dynamic> secrets,
    required int timeoutSeconds,
    required String recipient,
    String? title,
    String? body,
  }) {
    return send(
      message: RenderedChannelMessage(
        channel: 'sms',
        recipient: recipient,
        subject: '',
        body: body ?? 'Тестовое SMS ФитСинтез.',
        htmlBody: null,
        payload: const {'sender': ''},
      ),
      config: config,
      secrets: secrets,
      timeoutSeconds: timeoutSeconds,
    );
  }
}

/// Push через FCM HTTP v1 с OAuth2-токеном сервисного аккаунта.
class FcmHttpV1Adapter implements NotificationChannelAdapter {
  FcmHttpV1Adapter();

  Future<AuthClient> _authClient(Map<String, dynamic> secrets) async {
    final raw = secrets['service_account_json'];
    Map<String, dynamic> json;
    if (raw is String && raw.trim().isNotEmpty) {
      json = Map<String, dynamic>.from(jsonDecode(raw) as Map);
    } else if (raw is Map) {
      json = Map<String, dynamic>.from(raw);
    } else if (secrets['client_email'] != null &&
        secrets['private_key'] != null) {
      json = {
        'type': 'service_account',
        'client_email': secrets['client_email'],
        'private_key': secrets['private_key'],
        if (secrets['token_uri'] != null) 'token_uri': secrets['token_uri'],
      };
    } else {
      throw const FormatException(
        'Не заданы credentials сервисного аккаунта FCM',
      );
    }
    final credentials = ServiceAccountCredentials.fromJson(json);
    return clientViaServiceAccount(credentials, [
      'https://www.googleapis.com/auth/firebase.messaging',
    ]);
  }

  Map<String, dynamic> _message(
    RenderedChannelMessage message,
    Map<String, dynamic> config,
    Map<String, dynamic> secrets,
  ) {
    final projectId = (config['project_id'] ?? '').toString().trim();
    if (projectId.isEmpty || message.deviceId == null) {
      throw const FormatException(
        'Не заданы project_id FCM или токен устройства',
      );
    }
    final deepLink = message.payload['deep_link']?.toString();
    return {
      'message': {
        'token': message.recipient,
        'notification': {
          'title': message.subject.isEmpty ? 'ФитСинтез' : message.subject,
          'body': message.body,
        },
        'data': {
          'event_type': (message.payload['event_type'] ?? '').toString(),
          'deep_link': deepLink ?? '',
          'delivery_id': (message.payload['delivery_id'] ?? '').toString(),
          'lesson_id': (message.payload['lesson_id'] ?? '').toString(),
          'chat_id': (message.payload['chat_id'] ?? '').toString(),
        },
        for (final entry in (config['android'] as Map? ?? const {}).entries)
          if (entry.key.toString() == 'notification')
            'android': {
              'notification': {
                ...(entry.value as Map?)?.cast<String, dynamic>() ?? const {},
              },
            },
      },
    };
  }

  Future<ChannelSendResult> _send({
    required RenderedChannelMessage message,
    required Map<String, dynamic> config,
    required Map<String, dynamic> secrets,
    required int timeoutSeconds,
  }) async {
    AuthClient? auth;
    try {
      final projectId = (config['project_id'] ?? '').toString().trim();
      if (projectId.isEmpty) {
        return ChannelSendResult.failure(
          error: 'Не указан project_id FCM',
          errorCode: 'CONFIG_ERROR',
        );
      }
      if (message.deviceId == null || message.recipient.isEmpty) {
        return ChannelSendResult.failure(
          error: 'Не указан токен устройства',
          errorCode: 'CONFIG_ERROR',
        );
      }
      auth = await _authClient(secrets);
      final url = Uri.parse(
        'https://fcm.googleapis.com/v1/projects/$projectId/messages:send',
      );
      final response = await auth
          .post(
            url,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(_message(message, config, secrets)),
          )
          .timeout(Duration(seconds: timeoutSeconds));
      Object? decoded;
      try {
        decoded = response.body.isEmpty ? null : jsonDecode(response.body);
      } catch (_) {
        decoded = null;
      }
      final error = decoded is Map ? decoded['error'] : null;
      final errorCode = error is Map ? error['status']?.toString() : null;
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final name = decoded is Map ? (decoded['name'] ?? '').toString() : '';
        return ChannelSendResult.success(
          externalId: name.isEmpty ? null : name,
          httpStatus: response.statusCode,
        );
      }
      final invalidToken = NotificationErrorClassifier.isInvalidFcmToken(
        response.statusCode,
        errorCode,
      );
      return ChannelSendResult.failure(
        error: invalidToken
            ? 'Токен устройства недействителен'
            : 'Ошибка FCM (${response.statusCode})',
        errorCode: errorCode ?? 'HTTP_${response.statusCode}',
        httpStatus: response.statusCode,
        retryable:
            !invalidToken &&
            NotificationErrorClassifier.isRetryableStatus(response.statusCode),
        invalidRecipient: invalidToken,
        retryAfter: NotificationErrorClassifier.retryAfterFromHeaders(
          response.headers,
        ),
      );
    } on TimeoutException {
      return ChannelSendResult.failure(
        error: 'Таймаут FCM',
        errorCode: 'TIMEOUT',
        retryable: true,
      );
    } on FormatException catch (error) {
      return ChannelSendResult.failure(
        error: error.message,
        errorCode: 'CONFIG_ERROR',
        retryable: false,
      );
    } catch (_) {
      return ChannelSendResult.failure(
        error: 'Не удалось получить доступ к FCM или отправить сообщение',
        errorCode: 'FCM_AUTH_OR_NETWORK',
        retryable: true,
      );
    } finally {
      auth?.close();
    }
  }

  @override
  Future<ChannelSendResult> send({
    required RenderedChannelMessage message,
    required Map<String, dynamic> config,
    required Map<String, dynamic> secrets,
    required int timeoutSeconds,
  }) {
    return _send(
      message: message,
      config: config,
      secrets: secrets,
      timeoutSeconds: timeoutSeconds,
    );
  }

  @override
  Future<ChannelSendResult> test({
    required Map<String, dynamic> config,
    required Map<String, dynamic> secrets,
    required int timeoutSeconds,
    required String recipient,
    String? title,
    String? body,
  }) {
    return send(
      message: RenderedChannelMessage(
        channel: 'push',
        recipient: recipient,
        subject: title ?? 'Проверка канала Push',
        body: body ?? 'Тестовое push-уведомление ФитСинтез.',
        htmlBody: null,
        payload: const {'event_type': 'test'},
        deviceId: 'test',
      ),
      config: config,
      secrets: secrets,
      timeoutSeconds: timeoutSeconds,
    );
  }
}
