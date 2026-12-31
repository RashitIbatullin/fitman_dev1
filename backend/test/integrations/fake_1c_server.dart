import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as io;

/// Сценарий поведения фейкового HTTP-сервиса 1С.
enum Fake1CMode {
  success,
  partial,
  serverError,
  validationError,
  tooManyRequests,
  timeout,
  asyncAccepted,
  asyncFailed,
}

/// Фейковый REST-сервис 1С для тестов без реальной 1С.
///
/// Поддерживает health, пакетный приём с частичным успехом, ошибки
/// 400/401/429/500, таймаут и асинхронную операцию с опросом.
class Fake1CServer {
  Fake1CServer({
    this.mode = Fake1CMode.success,
    this.expectedAuthorization,
    this.delay = Duration.zero,
    this.pollsBeforeComplete = 0,
  });

  Fake1CMode mode;
  String? expectedAuthorization;
  Duration delay;
  int pollsBeforeComplete;

  late HttpServer _server;
  final List<Map<String, dynamic>> requests = [];
  final List<String> requestHeaders = [];
  int healthCalls = 0;
  int syncCalls = 0;
  int operationCalls = 0;
  int _completedPolls = 0;
  Map<String, dynamic>? _lastBatch;
  String _operationId = 'op-1';

  String get baseUrl => 'http://127.0.0.1:${_server.port}';

  Future<void> start() async {
    _server = await io.serve(_handle, InternetAddress.loopbackIPv4, 0);
  }

  Future<void> stop() async {
    await _server.close(force: true);
  }

  Future<Response> _handle(Request request) async {
    if (request.headers['authorization'] != null) {
      requestHeaders.add(request.headers['authorization']!);
    }
    final path = request.requestedUri.path;
    if (expectedAuthorization != null &&
        request.headers['authorization'] != expectedAuthorization) {
      return _json(401, {
        'error': {
          'code': 'unauthorized',
          'message': '1С отклонила авторизацию: неверный API-ключ',
        },
      });
    }
    if (path == '/api/health' && request.method == 'GET') {
      healthCalls++;
      if (delay > Duration.zero) await Future<void>.delayed(delay);
      return _json(200, {'status': 'ok', 'service': 'fake-1c'});
    }
    if (path == '/api/sync' && request.method == 'POST') {
      syncCalls++;
      final body = jsonDecode(await request.readAsString());
      final map = (body as Map).map(
        (key, value) => MapEntry(key.toString(), value),
      );
      requests.add(map);
      _lastBatch = map;
      if (delay > Duration.zero) await Future<void>.delayed(delay);
      return _syncResponse(map);
    }
    if (path.startsWith('/api/sync/operations/') &&
        request.method == 'GET') {
      operationCalls++;
      if (delay > Duration.zero) await Future<void>.delayed(delay);
      return _operationResponse();
    }
    return _json(404, {
      'error': {'code': 'not_found', 'message': 'Метод не найден'},
    });
  }

  Response _syncResponse(Map<String, dynamic> batch) {
    switch (mode) {
      case Fake1CMode.serverError:
        return _json(500, {
          'error': {'code': 'internal_error', 'message': 'Сбой 1С'},
        });
      case Fake1CMode.validationError:
        return _json(400, {
          'error': {'code': 'validation_error', 'message': 'Некорректные данные'},
        });
      case Fake1CMode.tooManyRequests:
        return _json(429, {
          'error': {'code': 'rate_limited', 'message': 'Слишком много запросов'},
        });
      case Fake1CMode.timeout:
        return _json(200, {
          'results': _acceptedResults(batch, rejectIndex: -1),
        });
      case Fake1CMode.asyncAccepted:
      case Fake1CMode.asyncFailed:
        _completedPolls = 0;
        _operationId = 'op-${DateTime.now().microsecondsSinceEpoch}';
        return _json(202, {
          'status': 'accepted_for_processing',
          'operationId': _operationId,
        });
      case Fake1CMode.success:
        return _json(200, {
          'results': _acceptedResults(batch, rejectIndex: -1),
        });
      case Fake1CMode.partial:
        return _json(200, {
          'results': _acceptedResults(batch, rejectIndex: 1),
        });
    }
  }

  List<Map<String, dynamic>> _acceptedResults(
    Map<String, dynamic> batch, {
    required int rejectIndex,
  }) {
    final items = (batch['items'] as List<dynamic>?) ?? const [];
    return [
      for (var i = 0; i < items.length; i++)
        if (i == rejectIndex)
          {
            'idempotencyKey':
                (items[i] as Map<String, dynamic>)['idempotencyKey'],
            'status': 'rejected',
            'error': {
              'code': 'validation_error',
              'message': 'Контрагент не найден в 1С',
              'retryable': false,
            },
          }
        else
          {
            'idempotencyKey':
                (items[i] as Map<String, dynamic>)['idempotencyKey'],
            'status': 'accepted',
            'externalId':
                'ext-${(items[i] as Map<String, dynamic>)['idempotencyKey']}',
            'documentNumber': 'ДОК-${i + 1}',
            'documentDate': DateTime.now().toUtc().toIso8601String(),
          },
    ];
  }

  Response _operationResponse() {
    if (mode == Fake1CMode.asyncFailed) {
      return _json(200, {
        'status': 'failed',
        'error': {'code': 'processing_error', 'message': 'Не удалось провести документ'},
        'operationId': _operationId,
      });
    }
    if (_completedPolls < pollsBeforeComplete) {
      _completedPolls++;
      return _json(200, {
        'status': 'processing',
        'operationId': _operationId,
      });
    }
    final batch = _lastBatch;
    if (batch == null) {
      return _json(404, {
        'error': {'code': 'not_found', 'message': 'Операция не найдена'},
      });
    }
    return _json(200, {
      'status': 'completed',
      'operationId': _operationId,
      'results': _acceptedResults(batch, rejectIndex: -1),
    });
  }

  static Response _json(int status, Object value) {
    return Response(
      status,
      body: jsonEncode(value),
      headers: const {'Content-Type': 'application/json; charset=utf-8'},
    );
  }
}
