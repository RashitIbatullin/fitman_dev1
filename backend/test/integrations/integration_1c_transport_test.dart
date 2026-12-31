import 'dart:convert';

import 'package:fitman_backend/modules/integrations/transport/integration_1c_transport.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:test/test.dart';

import 'fake_1c_server.dart';

Integration1CTransportConfig _config(
  Fake1CServer server, {
  String? apiKey = 'test-key',
  int timeoutSeconds = 5,
}) {
  return Integration1CTransportConfig(
    baseUrl: server.baseUrl,
    authType: Integration1CAuthType.apiKey,
    verifyTls: true,
    timeoutSeconds: timeoutSeconds,
    config: const {},
    apiKey: apiKey,
  );
}

Map<String, dynamic> _batch(String key) {
  return {
    'protocolVersion': '1.0',
    'batchId': 'batch-1',
    'items': [
      {
        'idempotencyKey': key,
        'entityType': 'client',
        'operation': 'create',
        'data': {'firstName': 'Иван'},
      },
    ],
  };
}

void main() {
  late Fake1CServer server;
  late HttpIntegration1CTransport transport;

  setUp(() async {
    server = Fake1CServer(expectedAuthorization: 'Bearer test-key');
    await server.start();
    transport = HttpIntegration1CTransport();
  });

  tearDown(() async {
    await server.stop();
  });

  group('HTTP-адаптер 1С', () {
    test('проверка подключения: успех и правильный Authorization', () async {
      final result = await transport.testConnection(_config(server));
      expect(result.ok, isTrue);
      expect(result.httpStatus, 200);
      expect(server.healthCalls, 1);
      expect(server.requestHeaders, contains('Bearer test-key'));
    });

    test('неверный API-ключ даёт понятную ошибку 401', () async {
      final result = await transport.testConnection(
        _config(server, apiKey: 'wrong-key'),
      );
      expect(result.ok, isFalse);
      expect(result.httpStatus, 401);
      expect(result.message, contains('авторизацию'));
    });

    test('отсутствующий ключ не отправляет запрос', () async {
      final result = await transport.testConnection(
        _config(server, apiKey: null),
      );
      expect(result.ok, isFalse);
      expect(result.message, contains('Не задан API-ключ'));
      expect(server.healthCalls, 0);
    });

    test('успешная отправка пакета возвращает результаты 1С', () async {
      final response = await transport.sendBatch(
        _config(server),
        _batch('key-1'),
      );
      expect(response.isSuccess, isTrue);
      expect(response.httpStatus, 200);
      final results = response.body!['results'] as List;
      expect(results, hasLength(1));
      expect((results.first as Map)['externalId'], startsWith('ext-'));
      expect(server.syncCalls, 1);
      expect(server.requests.single['items'], hasLength(1));
      // JSON-клиент получил только необходимое, без секрета.
      expect(jsonEncode(server.requests.single), isNot(contains('test-key')));
    });

    test('частичный успех сохраняет результаты по каждому элементу', () async {
      server.mode = Fake1CMode.partial;
      final batch = _batch('key-a');
      (batch['items'] as List).add({
        'idempotencyKey': 'key-b',
        'entityType': 'client',
        'operation': 'update',
        'data': {},
      });
      final response = await transport.sendBatch(_config(server), batch);
      final results = response.body!['results'] as List;
      expect((results[0] as Map)['status'], 'accepted');
      expect((results[1] as Map)['status'], 'rejected');
      expect((results[1] as Map)['error']['retryable'], isFalse);
    });

    test('HTTP 500, 400 и 429 передаются без подмены статуса', () async {
      server.mode = Fake1CMode.serverError;
      var response = await transport.sendBatch(_config(server), _batch('k1'));
      expect(response.httpStatus, 500);
      expect(response.isSuccess, isFalse);

      server.mode = Fake1CMode.validationError;
      response = await transport.sendBatch(_config(server), _batch('k2'));
      expect(response.httpStatus, 400);
      expect(response.body!['error']['code'], 'validation_error');

      server.mode = Fake1CMode.tooManyRequests;
      response = await transport.sendBatch(_config(server), _batch('k3'));
      expect(response.httpStatus, 429);
    });

    test('таймаут транспорта не выдаётся за успех', () async {
      server.delay = const Duration(seconds: 2);
      final response = await transport.sendBatch(
        _config(server, timeoutSeconds: 1),
        _batch('timeout-key'),
      );
      expect(response.isNetworkError, isTrue);
      expect(response.error, contains('таймаут'));
    });

    test('асинхронная операция 202 и опрос статуса', () async {
      server.mode = Fake1CMode.asyncAccepted;
      server.pollsBeforeComplete = 1;
      final response = await transport.sendBatch(_config(server), _batch('async'));
      expect(response.httpStatus, 202);
      expect(response.body!['operationId'], isNotEmpty);

      final first = await transport.getOperation(
        _config(server),
        response.body!['operationId'].toString(),
      );
      expect(first.body!['status'], 'processing');

      final second = await transport.getOperation(
        _config(server),
        response.body!['operationId'].toString(),
      );
      expect(second.body!['status'], 'completed');
      expect(second.body!['results'], hasLength(1));
      expect(server.operationCalls, 2);
    });

    test('асинхронная операция может завершиться ошибкой', () async {
      server.mode = Fake1CMode.asyncFailed;
      final response = await transport.sendBatch(_config(server), _batch('async'));
      final operation = await transport.getOperation(
        _config(server),
        response.body!['operationId'].toString(),
      );
      expect(operation.body!['status'], 'failed');
      expect(operation.body!['error']['message'], contains('провести'));
    });
  });
}
