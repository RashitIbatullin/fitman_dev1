import 'dart:convert';
import 'dart:io';

import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/integrations/repositories/integration_1c_repository.dart';
import 'package:fitman_backend/modules/integrations/security/integration_1c_secret_store.dart';
import 'package:fitman_backend/modules/integrations/services/integration_1c_service.dart';
import 'package:fitman_backend/modules/integrations/services/integration_1c_worker.dart';
import 'package:fitman_backend/modules/integrations/transport/integration_1c_transport.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:postgres/postgres.dart';
import 'package:test/test.dart';
import 'package:uuid/uuid.dart';

import 'fake_1c_server.dart';

/// Интеграционные тесты с реальной PostgreSQL и фейковым HTTP-сервисом 1С.
///
/// Запуск:
/// `RUN_DB_TESTS=true dart test test/integrations/integration_1c_integration_test.dart`
void main() {
  final enabled = Platform.environment['RUN_DB_TESTS'] == 'true';
  final skipReason = enabled
      ? null
      : 'Нужна тестовая БД: RUN_DB_TESTS=true dart test '
          'test/integrations/integration_1c_integration_test.dart';

  late Connection connection;
  late _TestDatabase database;
  late Fake1CServer server;
  late Integration1CRepository repository;
  late Integration1CWorker worker;
  late Integration1CService service;
  late String profileId;
  late String adminId;
  late String serviceTypeId;
  late String serviceId;
  final clientIds = <String>{};
  final equipmentIds = <String>{};
  final equipmentTypeIds = <String>{};
  final roomIds = <String>{};
  final suffix = DateTime.now().microsecondsSinceEpoch.toString();
  var clientCounter = 0;
  final uuid = const Uuid();

  AuditContext audit() => AuditContext(
        actorId: adminId,
        actorRole: 'admin',
        requestId: uuid.v4(),
      );

  Future<void> clearExchange() async {
    await connection.execute('DELETE FROM integration_1c_logs');
    await connection.execute('DELETE FROM integration_1c_queue');
    await connection.execute('DELETE FROM integration_1c_mappings');
  }

  Future<String> createClient({
    String? email,
    String? firstName = 'Клиент',
    List<String> roles = const ['client'],
  }) async {
    final id = uuid.v4();
    final phone = '+7$suffix${clientCounter++}';
    await connection.execute(
      Sql.named('''
        INSERT INTO users (id, password_hash, phone, email, first_name, last_name)
        VALUES (
          CAST(@id AS uuid), 'integration-test-hash', @phone, @email,
          @firstName, 'Интеграционный'
        )
      '''),
      parameters: {
        'id': id,
        'phone': phone,
        'email': email,
        'firstName': firstName,
      },
    );
    for (final role in roles) {
      await connection.execute(
        Sql.named('''
          INSERT INTO user_roles (user_id, role_id)
          SELECT CAST(@id AS uuid), r.id FROM roles r WHERE r.name = @role
        '''),
        parameters: {'id': id, 'role': role},
      );
    }
    clientIds.add(id);
    return id;
  }

  Future<String> createPurchase(String clientId) async {
    final id = uuid.v4();
    await connection.execute(
      Sql.named('''
        INSERT INTO service_purchases (
          id, client_id, service_id, purchase_price, discount_percent,
          discount_amount, final_price, payment_status, purchase_date,
          activation_date, expiry_date, actual_expiry_date, total_uses,
          used_uses, status
        ) VALUES (
          CAST(@id AS uuid), CAST(@clientId AS uuid),
          CAST(@serviceId AS uuid), 1000, 0, 0, 1000, 2, now(),
          now(), now() + interval '30 days', now() + interval '30 days',
          1, 0, 1
        )
      '''),
      parameters: {'id': id, 'clientId': clientId, 'serviceId': serviceId},
    );
    return id;
  }

  Future<Integration1CQueueItem?> queueFor(
    Integration1CEntityType type,
    String? entityId,
  ) async {
    final page = await repository.listQueue(
      Integration1CQueueFilter(
        profileId: profileId,
        entityType: type,
        limit: 200,
      ),
    );
    for (final item in page.items) {
      if (item.entityId == entityId) return item;
    }
    return null;
  }

  Future<int> outgoingCount(Integration1CEntityType type) async {
    final page = await repository.listQueue(
      Integration1CQueueFilter(
        profileId: profileId,
        entityType: type,
        direction: Integration1CDirection.outgoing,
        limit: 200,
      ),
    );
    return page.items.length;
  }

  Future<Integration1CStatus> status() => repository.getStatus(profileId);

  Future<void> updateProfile(
    String key,
    Object? value,
  ) async {
    await service.saveSettings(
      {'id': profileId, key: value},
      audit: audit(),
    );
  }

  setUpAll(() async {
    if (!enabled) return;
    connection = await Connection.open(
      Endpoint(
        host: Platform.environment['TEST_DB_HOST'] ?? '127.0.0.1',
        port: int.tryParse(Platform.environment['TEST_DB_PORT'] ?? '') ?? 5432,
        database:
            Platform.environment['TEST_DB_NAME'] ?? 'fitman_schedule_test',
        username: Platform.environment['TEST_DB_USER'] ?? 'postgres',
        password: Platform.environment['TEST_DB_PASSWORD'] ??
            Platform.environment['TEST_DB_PASS'] ??
            'postgres',
      ),
      settings: ConnectionSettings(sslMode: SslMode.disable),
    );
    database = _TestDatabase(connection);

    await connection.execute('DELETE FROM integration_1c_logs');
    await connection.execute('DELETE FROM integration_1c_settings');

    final admins = await connection.execute('''
      SELECT u.id FROM users u
        JOIN user_roles ur ON ur.user_id = u.id
        JOIN roles r ON r.id = ur.role_id
       WHERE r.name = 'admin'
       LIMIT 1
    ''');
    if (admins.isNotEmpty) {
      adminId = admins.first[0].toString();
    } else {
      adminId = uuid.v4();
      await connection.execute(
        Sql.named('''
          INSERT INTO users (id, password_hash, phone, first_name, last_name)
          VALUES (CAST(@id AS uuid), 'integration-admin', @phone, 'Админ', 'Интеграции')
        '''),
        parameters: {'id': adminId, 'phone': '+7999000$suffix'},
      );
      await connection.execute(
        Sql.named('''
          INSERT INTO user_roles (user_id, role_id)
          SELECT CAST(@id AS uuid), r.id FROM roles r WHERE r.name = 'admin'
        '''),
        parameters: {'id': adminId},
      );
    }

    serviceTypeId = uuid.v4();
    serviceId = uuid.v4();
    await connection.execute(
      Sql.named('''
        INSERT INTO service_types (id, code, title)
        VALUES (CAST(@id AS uuid), @code, 'Тип интеграционного теста')
      '''),
      parameters: {'id': serviceTypeId, 'code': 'INT1C-TYPE-$suffix'},
    );
    await connection.execute(
      Sql.named('''
        INSERT INTO services (
          id, code, name, service_type_id, base_price, duration_minutes,
          usage_limit_mode, max_uses, duration_days, is_active
        ) VALUES (
          CAST(@id AS uuid), @code, 'Интеграционная услуга',
          CAST(@typeId AS uuid), 1000, 60, 1, 1, 30, true
        )
      '''),
      parameters: {
        'id': serviceId,
        'code': 'INT1C-SERVICE-$suffix',
        'typeId': serviceTypeId,
      },
    );

    server = Fake1CServer(expectedAuthorization: 'Bearer test-key');
    await server.start();
    final secretStore = Integration1CSecretStore(
      masterKeyBase64: base64Encode(List<int>.filled(32, 9)),
      envReader: (_) => null,
    );
    final transport = HttpIntegration1CTransport();
    repository = Integration1CRepository(database);
    worker = Integration1CWorker(
      repository: repository,
      transport: transport,
      secretStore: secretStore,
      database: database,
    );
    service = Integration1CService(
      repository: repository,
      secretStore: secretStore,
      transport: transport,
      worker: worker,
      database: database,
    );

    final saved = await service.saveSettings(
      {
        'name': 'Интеграционный профиль',
        'baseUrl': server.baseUrl,
        'authType': 'api_key',
        'apiKey': 'test-key',
        'isActive': true,
        'autoSyncEnabled': false,
        'batchSize': 5,
        'maxAttempts': 3,
        'retryBaseDelaySeconds': 1,
        'retryMaxDelaySeconds': 2,
        'timeoutSeconds': 2,
        'pollIntervalSeconds': 5,
        'maxPollAttempts': 3,
        'asyncPollEnabled': true,
        'dryRun': false,
        'syncClients': true,
        'syncPayments': true,
        'syncSubscriptions': true,
        'syncServices': true,
        'syncCorporateClients': true,
      },
      audit: audit(),
    );
    profileId = saved.id;
  });

  tearDownAll(() async {
    if (!enabled) return;
    await connection.execute('DELETE FROM integration_1c_logs');
    await connection.execute('DELETE FROM integration_1c_settings');
    for (final id in equipmentIds) {
      await connection.execute(
        Sql.named(
          'DELETE FROM equipment_items WHERE id = CAST(@id AS uuid)',
        ),
        parameters: {'id': id},
      );
    }
    for (final id in equipmentTypeIds) {
      await connection.execute(
        Sql.named(
          'DELETE FROM equipment_types WHERE id = CAST(@id AS uuid)',
        ),
        parameters: {'id': id},
      );
    }
    for (final id in roomIds) {
      await connection.execute(
        Sql.named('DELETE FROM rooms WHERE id = CAST(@id AS uuid)'),
        parameters: {'id': id},
      );
    }
    await connection.execute(
      "DELETE FROM notifications WHERE type = 'integration_1c_error'",
    );
    for (final clientId in clientIds) {
      await connection.execute(
        Sql.named('DELETE FROM service_usages WHERE client_id = CAST(@id AS uuid)'),
        parameters: {'id': clientId},
      );
      await connection.execute(
        Sql.named('DELETE FROM lessons WHERE client_id = CAST(@id AS uuid)'),
        parameters: {'id': clientId},
      );
      await connection.execute(
        Sql.named('DELETE FROM service_refunds WHERE client_id = CAST(@id AS uuid)'),
        parameters: {'id': clientId},
      );
      await connection.execute(
        Sql.named('DELETE FROM payments WHERE client_id = CAST(@id AS uuid)'),
        parameters: {'id': clientId},
      );
      await connection.execute(
        Sql.named('DELETE FROM service_purchases WHERE client_id = CAST(@id AS uuid)'),
        parameters: {'id': clientId},
      );
      await connection.execute(
        Sql.named('DELETE FROM users WHERE id = CAST(@id AS uuid)'),
        parameters: {'id': clientId},
      );
    }
    await connection.execute(
      Sql.named('DELETE FROM services WHERE id = CAST(@id AS uuid)'),
      parameters: {'id': serviceId},
    );
    await connection.execute(
      Sql.named('DELETE FROM service_types WHERE id = CAST(@id AS uuid)'),
      parameters: {'id': serviceTypeId},
    );
    await server.stop();
    await connection.close();
  });

  setUp(() async {
    if (!enabled) return;
    server.mode = Fake1CMode.success;
    server.delay = Duration.zero;
    server.pollsBeforeComplete = 0;
    await clearExchange();
    await connection.execute(
      Sql.named('''
        UPDATE integration_1c_settings
           SET dry_run = false, sync_clients = true, sync_payments = true,
               sync_subscriptions = true, sync_services = true,
               sync_corporate_clients = true,
               allow_client_updates_from_1c = false,
               allow_subscription_updates_from_1c = false,
               max_attempts = 3, retry_base_delay_seconds = 1,
               retry_max_delay_seconds = 2, batch_size = 5
         WHERE id = CAST(@id AS uuid)
      '''),
      parameters: {'id': profileId},
    );
  });

  group('Интеграция с 1С', skip: skipReason, () {
    test('настройки: секрет шифруется, не возвращается и не хранится открыто',
        () async {
      final rows = await connection.execute(
        Sql.named(
          'SELECT credentials_encrypted FROM integration_1c_settings WHERE id = CAST(@id AS uuid)',
        ),
        parameters: {'id': profileId},
      );
      final cipher = rows.first[0] as String?;
      expect(cipher, isNotNull);
      expect(cipher, startsWith('v1:'));
      expect(cipher, isNot(contains('test-key')));
      final listed = await service.listSettings();
      final json = listed.single.toJson();
      expect(json['has_credentials'], isTrue);
      expect(jsonEncode(json), isNot(contains('test-key')));

      final wrongKey = await service.authenticateInbound(
        profileId: profileId,
        apiKey: 'wrong-key',
      ).then((_) => true, onError: (_) => false);
      expect(wrongKey, isFalse);
      final right = await service.authenticateInbound(
        profileId: profileId,
        apiKey: 'test-key',
      );
      expect(right.id, profileId);
    });

    test('клиент: изменение ставит задачу, воркер отправляет и не дублирует',
        () async {
      final clientId = await createClient(email: 'client-$suffix@example.com');
      final created = await queueFor(Integration1CEntityType.client, clientId);
      expect(created, isNotNull);
      expect(created!.operation, Integration1COperation.create);
      expect(created.payload['email'], 'client-$suffix@example.com');
      expect(created.payload.containsKey('password_hash'), isFalse);

      final before = server.syncCalls;
      final result = await worker.runOnce(
        profileId,
        processIncoming: false,
      );
      expect(result.confirmed, greaterThanOrEqualTo(1));
      expect(server.syncCalls, before + 1);
      final sent = await queueFor(Integration1CEntityType.client, clientId);
      expect(sent!.status, Integration1CQueueStatus.confirmed);
      expect(sent.attemptCount, 1);
      final mapping = await repository.findMapping(
        profileId: profileId,
        entityType: Integration1CMappingEntityType.client,
        localId: clientId,
      );
      expect(mapping, isNotNull);
      expect(mapping!.externalId, startsWith('ext-'));
      final request = server.requests.last;
      expect(request['batchId'], isNotEmpty);
      final items = request['items'] as List;
      final item = items.firstWhere(
        (entry) => (entry as Map)['entityId'] == clientId,
      ) as Map;
      expect(item['entityType'], 'client');
      expect(item['operation'], 'create');
      expect(jsonEncode(item), isNot(contains('test-key')));

      final callCount = server.syncCalls;
      final second = await worker.runOnce(
        profileId,
        processIncoming: false,
      );
      expect(second.processed, 0);
      expect(server.syncCalls, callCount);

      await connection.execute(
        Sql.named('UPDATE users SET email = @email WHERE id = CAST(@id AS uuid)'),
        parameters: {'id': clientId, 'email': 'updated-$suffix@example.com'},
      );
      final updated = await queueFor(Integration1CEntityType.client, clientId);
      expect(updated!.operation, Integration1COperation.update);
      expect(updated.status, Integration1CQueueStatus.pending);
      await worker.runOnce(profileId, processIncoming: false);
      expect(
        (await queueFor(Integration1CEntityType.client, clientId))!.status,
        Integration1CQueueStatus.confirmed,
      );
    });

    test('временная ошибка 500 повторяется, затем задача подтверждается',
        () async {
      final clientId = await createClient();
      server.mode = Fake1CMode.serverError;
      final first = await worker.runOnce(profileId, processIncoming: false);
      expect(first.failed, greaterThanOrEqualTo(1));
      var item = await queueFor(Integration1CEntityType.client, clientId);
      expect(item!.status, Integration1CQueueStatus.failed);
      expect(item.attemptCount, 1);
      expect(item.nextRetryAt, isNotNull);
      expect(item.lastHttpStatus, 500);

      await connection.execute(
        Sql.named('''
          UPDATE integration_1c_queue
             SET next_retry_at = now() - interval '1 second'
           WHERE id = CAST(@id AS uuid)
        '''),
        parameters: {'id': item.id},
      );
      server.mode = Fake1CMode.success;
      final second = await worker.runOnce(profileId, processIncoming: false);
      expect(second.confirmed, greaterThanOrEqualTo(1));
      item = await queueFor(Integration1CEntityType.client, clientId);
      expect(item!.status, Integration1CQueueStatus.confirmed);
      expect(item.attemptCount, 2);
    });

    test('429 планирует повтор, а 400 сразу уходит в dead-letter', () async {
      final firstClient = await createClient();
      server.mode = Fake1CMode.tooManyRequests;
      await worker.runOnce(profileId, processIncoming: false);
      final retry = await queueFor(Integration1CEntityType.client, firstClient);
      expect(retry!.status, Integration1CQueueStatus.failed);
      expect(retry.nextRetryAt, isNotNull);

      await clearExchange();
      final secondClient = await createClient();
      server.mode = Fake1CMode.validationError;
      await worker.runOnce(profileId, processIncoming: false);
      final dead = await queueFor(Integration1CEntityType.client, secondClient);
      expect(dead!.status, Integration1CQueueStatus.deadLetter);
      expect(dead.attemptCount, 1);
      expect(dead.nextRetryAt, isNull);
      expect(dead.lastHttpStatus, 400);
      final notifications = await connection.execute(
        "SELECT count(*) FROM notifications WHERE type = 'integration_1c_error'",
      );
      expect((notifications.first[0] as num).toInt(), greaterThan(0));
    });

    test('частичный успех пакета обрабатывается поштучно', () async {
      final firstClient = await createClient();
      final secondClient = await createClient();
      server.mode = Fake1CMode.partial;
      await worker.runOnce(profileId, processIncoming: false);
      final first = await queueFor(Integration1CEntityType.client, firstClient);
      final second = await queueFor(Integration1CEntityType.client, secondClient);
      expect(first!.status, Integration1CQueueStatus.confirmed);
      expect(second!.status, Integration1CQueueStatus.deadLetter);
      expect(second.lastError, contains('Контрагент не найден'));
    });

    test('асинхронный ответ 202 опрашивается до подтверждения', () async {
      final clientId = await createClient();
      server.mode = Fake1CMode.asyncAccepted;
      server.pollsBeforeComplete = 1;
      await worker.runOnce(profileId, processIncoming: false);
      var item = await queueFor(Integration1CEntityType.client, clientId);
      expect(item!.status, Integration1CQueueStatus.sent);
      expect(item.externalOperationId, isNotEmpty);
      expect(item.pollAttemptCount, 0);

      await connection.execute(
        Sql.named('''
          UPDATE integration_1c_queue
             SET next_retry_at = now() - interval '1 second'
           WHERE id = CAST(@id AS uuid)
        '''),
        parameters: {'id': item.id},
      );
      await worker.runOnce(profileId, processIncoming: false);
      item = await queueFor(Integration1CEntityType.client, clientId);
      expect(item!.status, Integration1CQueueStatus.sent);
      expect(item.pollAttemptCount, 1);

      await connection.execute(
        Sql.named('''
          UPDATE integration_1c_queue
             SET next_retry_at = now() - interval '1 second'
           WHERE id = CAST(@id AS uuid)
        '''),
        parameters: {'id': item.id},
      );
      await worker.runOnce(profileId, processIncoming: false);
      item = await queueFor(Integration1CEntityType.client, clientId);
      expect(item!.status, Integration1CQueueStatus.confirmed);
      expect(item.pollAttemptCount, 2);
    });

    test('платёж из 1С создаётся один раз, без обратной проводки', () async {
      final clientId = await createClient();
      final purchaseId = await createPurchase(clientId);
      await clearExchange();
      final eventId = 'pay-$suffix';
      final event = {
        'eventId': eventId,
        'entityType': 'payment',
        'operation': 'create',
        'externalId': '1c-payment-$suffix',
        'data': {
          'clientId': clientId,
          'purchaseId': purchaseId,
          'amount': 1000,
          'paymentSource': 'cash',
          'methodCode': 1,
          'documentNumber': 'ПКО-1С-$suffix',
          'purpose': 'Оплата из 1С',
        },
      };
      final first = await service.receiveInbound(
        profileId: profileId,
        events: [event],
      );
      expect(first.single.duplicate, isFalse);
      await worker.runOnce(profileId, processIncoming: true);
      var queue = (await repository.getQueueByEventId(
        profileId: profileId,
        eventId: eventId,
      ))!;
      expect(queue.status, Integration1CQueueStatus.confirmed);

      var payments = await connection.execute(
        Sql.named('''
          SELECT id, source_system, status, external_id
            FROM payments WHERE purchase_id = CAST(@id AS uuid)
        '''),
        parameters: {'id': purchaseId},
      );
      expect(payments, hasLength(1));
      expect((payments.first[1] as num).toInt(), 4);
      expect((payments.first[2] as num).toInt(), 1);
      expect(payments.first[3], '1c-payment-$suffix');
      final purchase = await connection.execute(
        Sql.named('''
          SELECT payment_status, payment_source FROM service_purchases
           WHERE id = CAST(@id AS uuid)
        '''),
        parameters: {'id': purchaseId},
      );
      expect((purchase.first[0] as num).toInt(), 1);
      expect((purchase.first[1] as num).toInt(), 4);
      expect(await outgoingCount(Integration1CEntityType.payment), 0);
      expect(await outgoingCount(Integration1CEntityType.subscription), 0);

      final duplicate = await service.receiveInbound(
        profileId: profileId,
        events: [event],
      );
      expect(duplicate.single.duplicate, isTrue);
      await worker.runOnce(profileId, processIncoming: true);
      final sameExternal = Map<String, dynamic>.from(event)
        ..['eventId'] = 'pay-other-$suffix';
      await service.receiveInbound(profileId: profileId, events: [sameExternal]);
      await worker.runOnce(profileId, processIncoming: true);
      payments = await connection.execute(
        Sql.named('''
          SELECT id FROM payments WHERE purchase_id = CAST(@id AS uuid)
        '''),
        parameters: {'id': purchaseId},
      );
      expect(payments, hasLength(1));

      final secondExternal = Map<String, dynamic>.from(event)
        ..['eventId'] = 'pay-second-$suffix'
        ..['externalId'] = '1c-payment-second-$suffix';
      await service.receiveInbound(
        profileId: profileId,
        events: [secondExternal],
      );
      await worker.runOnce(profileId, processIncoming: true);
      queue = (await repository.getQueueByEventId(
        profileId: profileId,
        eventId: 'pay-second-$suffix',
      ))!;
      expect(queue.status, Integration1CQueueStatus.conflict);
      payments = await connection.execute(
        Sql.named('''
          SELECT id FROM payments WHERE purchase_id = CAST(@id AS uuid)
        '''),
        parameters: {'id': purchaseId},
      );
      expect(payments, hasLength(1));
    });

    test('обновление клиента из 1С без разрешения — конфликт, с разрешением — '
        'сопоставление без эха', () async {
      final clientId = await createClient(firstName: 'До');
      await clearExchange();
      final eventId = 'client-update-$suffix';
      final event = {
        'eventId': eventId,
        'entityType': 'client',
        'operation': 'update',
        'externalId': '1c-client-$suffix',
        'data': {'localId': clientId, 'firstName': 'После'},
      };
      await service.receiveInbound(profileId: profileId, events: [event]);
      await worker.runOnce(profileId, processIncoming: true);
      var queue = (await repository.getQueueByEventId(
        profileId: profileId,
        eventId: eventId,
      ))!;
      expect(queue.status, Integration1CQueueStatus.conflict);
      var rows = await connection.execute(
        Sql.named('SELECT first_name FROM users WHERE id = CAST(@id AS uuid)'),
        parameters: {'id': clientId},
      );
      expect(rows.first[0], 'До');

      await updateProfile('allowClientUpdatesFrom1c', true);
      final retried = await service.retryQueueItem(queue.id, audit: audit());
      expect(retried.status, Integration1CQueueStatus.confirmed);
      rows = await connection.execute(
        Sql.named('SELECT first_name FROM users WHERE id = CAST(@id AS uuid)'),
        parameters: {'id': clientId},
      );
      expect(rows.first[0], 'После');
      expect(await outgoingCount(Integration1CEntityType.client), 0);
      final mapping = await repository.findMapping(
        profileId: profileId,
        entityType: Integration1CMappingEntityType.client,
        localId: clientId,
      );
      expect(mapping!.externalId, '1c-client-$suffix');
      await updateProfile('allowClientUpdatesFrom1c', false);
    });

    test('сотрудник: outbox передаёт роли, входящее обновление по флагу',
        () async {
      await updateProfile('syncEmployees', true);
      final employeeId = await createClient(
        firstName: 'До',
        roles: const ['trainer'],
      );
      final createdQueue = await queueFor(
        Integration1CEntityType.employee,
        employeeId,
      );
      expect(createdQueue, isNotNull);
      expect(createdQueue!.operation, Integration1COperation.create);
      expect(createdQueue.payload['roles'], contains('trainer'));
      expect(await outgoingCount(Integration1CEntityType.employee), 1);
      await clearExchange();

      final eventId = 'employee-update-$suffix';
      await service.receiveInbound(
        profileId: profileId,
        events: [
          {
            'eventId': eventId,
            'entityType': 'employee',
            'operation': 'update',
            'externalId': '1c-employee-$suffix',
            'data': {'localId': employeeId, 'firstName': 'После'},
          },
        ],
      );
      await worker.runOnce(profileId, processIncoming: true);
      var queue = (await repository.getQueueByEventId(
        profileId: profileId,
        eventId: eventId,
      ))!;
      expect(queue.status, Integration1CQueueStatus.conflict);
      var rows = await connection.execute(
        Sql.named('SELECT first_name FROM users WHERE id = CAST(@id AS uuid)'),
        parameters: {'id': employeeId},
      );
      expect(rows.first[0], 'До');

      await updateProfile('allowEmployeeUpdatesFrom1c', true);
      final retried = await service.retryQueueItem(queue.id, audit: audit());
      expect(retried.status, Integration1CQueueStatus.confirmed);
      rows = await connection.execute(
        Sql.named('SELECT first_name FROM users WHERE id = CAST(@id AS uuid)'),
        parameters: {'id': employeeId},
      );
      expect(rows.first[0], 'После');
      expect(await outgoingCount(Integration1CEntityType.employee), 0);
      final mapping = await repository.findMapping(
        profileId: profileId,
        entityType: Integration1CMappingEntityType.employee,
        localId: employeeId,
      );
      expect(mapping!.externalId, '1c-employee-$suffix');
      await updateProfile('allowEmployeeUpdatesFrom1c', false);
      await updateProfile('syncEmployees', false);
    });

    test('оборудование: outbox содержит тип и помещение, входящее обновление '
        'по флагу', () async {
      final typeId = uuid.v4();
      final roomId = uuid.v4();
      final equipmentId = uuid.v4();
      final typeName = '1C-тип $suffix';
      final roomName = '1C-зал $suffix';
      final inventory = '1C-EQ-$suffix';
      await connection.execute(
        Sql.named('''
          INSERT INTO equipment_types (id, name, category)
          VALUES (CAST(@id AS uuid), @name, 1)
        '''),
        parameters: {'id': typeId, 'name': typeName},
      );
      await connection.execute(
        Sql.named('''
          INSERT INTO rooms (id, name, type)
          VALUES (CAST(@id AS uuid), @name, 1)
        '''),
        parameters: {'id': roomId, 'name': roomName},
      );
      equipmentTypeIds.add(typeId);
      roomIds.add(roomId);
      await updateProfile('syncEquipment', true);
      await connection.execute(
        Sql.named('''
          INSERT INTO equipment_items (
            id, type_id, inventory_number, room_id, status, bookable
          ) VALUES (
            CAST(@id AS uuid), CAST(@typeId AS uuid), @inventory,
            CAST(@roomId AS uuid), 0, true
          )
        '''),
        parameters: {
          'id': equipmentId,
          'typeId': typeId,
          'inventory': inventory,
          'roomId': roomId,
        },
      );
      equipmentIds.add(equipmentId);

      final createdQueue = await queueFor(
        Integration1CEntityType.equipment,
        equipmentId,
      );
      expect(createdQueue, isNotNull);
      expect(createdQueue!.operation, Integration1COperation.create);
      expect(createdQueue.payload['typeName'], typeName);
      expect(createdQueue.payload['roomName'], roomName);
      expect(createdQueue.payload['inventoryNumber'], inventory);
      await clearExchange();

      final eventId = 'equipment-update-$suffix';
      await service.receiveInbound(
        profileId: profileId,
        events: [
          {
            'eventId': eventId,
            'entityType': 'equipment',
            'operation': 'update',
            'externalId': '1c-equipment-$suffix',
            'data': {
              'localId': equipmentId,
              'status': 'maintenance',
              'conditionRating': 2,
              'bookable': false,
            },
          },
        ],
      );
      await worker.runOnce(profileId, processIncoming: true);
      var queue = (await repository.getQueueByEventId(
        profileId: profileId,
        eventId: eventId,
      ))!;
      expect(queue.status, Integration1CQueueStatus.conflict);
      var rows = await connection.execute(
        Sql.named('''
          SELECT status, condition_rating, bookable
            FROM equipment_items WHERE id = CAST(@id AS uuid)
        '''),
        parameters: {'id': equipmentId},
      );
      expect(rows.first[0], 0);

      await updateProfile('allowEquipmentUpdatesFrom1c', true);
      final retried = await service.retryQueueItem(queue.id, audit: audit());
      expect(retried.status, Integration1CQueueStatus.confirmed);
      rows = await connection.execute(
        Sql.named('''
          SELECT status, condition_rating, bookable
            FROM equipment_items WHERE id = CAST(@id AS uuid)
        '''),
        parameters: {'id': equipmentId},
      );
      expect(rows.first[0], 3);
      expect(rows.first[1], 2);
      expect(rows.first[2], false);
      expect(await outgoingCount(Integration1CEntityType.equipment), 0);
      final mapping = await repository.findMapping(
        profileId: profileId,
        entityType: Integration1CMappingEntityType.equipment,
        localId: equipmentId,
      );
      expect(mapping!.externalId, '1c-equipment-$suffix');
      await updateProfile('allowEquipmentUpdatesFrom1c', false);
      await updateProfile('syncEquipment', false);
    });

    test('ручной сухой прогон и backfill не дублируют уже сопоставленных',
        () async {
      await updateProfile('syncClients', false);
      final fromRows = await connection.execute('SELECT now()');
      final from = (fromRows.first[0] as DateTime).toUtc();
      final clientId = await createClient();
      expect(await queueFor(Integration1CEntityType.client, clientId), isNull);
      await updateProfile('syncClients', true);
      final to = DateTime.now().toUtc().add(const Duration(hours: 1));

      final dry = await service.manualSync(
        entityTypes: {Integration1CEntityType.client},
        from: from,
        to: to,
        dryRun: true,
        audit: audit(),
      );
      expect(dry.dryRun, isTrue);
      expect(dry.enqueued, 1);
      expect(dry.processed, 0);
      expect(
        (await queueFor(Integration1CEntityType.client, clientId))!.status,
        Integration1CQueueStatus.pending,
      );

      final real = await service.manualSync(
        entityTypes: {Integration1CEntityType.client},
        from: from,
        to: to,
        dryRun: false,
        audit: audit(),
      );
      // Задача уже стоит в очереди после сухого прогона — повторный
      // backfill её не дублирует, но ручной запуск отправляет её.
      expect(real.enqueued, 0);
      expect(real.confirmed, greaterThanOrEqualTo(1));
      expect(
        (await queueFor(Integration1CEntityType.client, clientId))!.status,
        Integration1CQueueStatus.confirmed,
      );
      final again = await service.manualSync(
        entityTypes: {Integration1CEntityType.client},
        from: from,
        to: to,
        dryRun: true,
        audit: audit(),
      );
      expect(again.enqueued, 0);
    });

    test('оказанная услуга передаёт тренера и сложность занятия', () async {
      final clientId = await createClient();
      final purchaseId = await createPurchase(clientId);
      final lessonId = uuid.v4();
      await connection.execute(
        Sql.named('''
          INSERT INTO lessons (
            id, client_id, trainer_id, start_plan_at, finish_plan_at,
            start_fact_at, finish_fact_at, complete, complexity_coefficient
          ) VALUES (
            CAST(@id AS uuid), CAST(@clientId AS uuid), CAST(@adminId AS uuid),
            now(), now() + interval '60 minutes', now(),
            now() + interval '60 minutes', 1, 1.35
          )
        '''),
        parameters: {'id': lessonId, 'clientId': clientId, 'adminId': adminId},
      );
      final usageId = uuid.v4();
      await connection.execute(
        Sql.named('''
          INSERT INTO service_usages (
            id, purchase_id, client_id, lesson_id, status
          ) VALUES (
            CAST(@id AS uuid), CAST(@purchaseId AS uuid),
            CAST(@clientId AS uuid), CAST(@lessonId AS uuid), 0
          )
        '''),
        parameters: {
          'id': usageId,
          'purchaseId': purchaseId,
          'clientId': clientId,
          'lessonId': lessonId,
        },
      );
      await clearExchange();
      await connection.execute(
        Sql.named('''
          UPDATE service_usages
             SET status = 1, consumed_at = now(), consumed_by = CAST(@adminId AS uuid)
           WHERE id = CAST(@id AS uuid)
        '''),
        parameters: {'id': usageId, 'adminId': adminId},
      );
      final queued = await queueFor(
        Integration1CEntityType.serviceRendered,
        usageId,
      );
      expect(queued, isNotNull);
      expect(queued!.operation, Integration1COperation.create);
      expect(queued.payload['trainerId'], adminId);
      expect(queued.payload['complexityCoefficient'], 1.35);
      await worker.runOnce(profileId, processIncoming: false);
      expect(
        (await queueFor(Integration1CEntityType.serviceRendered, usageId))!
            .status,
        Integration1CQueueStatus.confirmed,
      );
      final sentItems = server.requests.last['items'] as List<dynamic>;
      final sentService = sentItems.firstWhere(
        (entry) => (entry as Map)['entityId'] == usageId,
      ) as Map;
      expect(sentService['documentType'], 'РеализацияТоваровУслуг');

      await connection.execute(
        Sql.named('''
          UPDATE service_usages
             SET status = 2
           WHERE id = CAST(@id AS uuid)
        '''),
        parameters: {'id': usageId},
      );
      final cancel = await repository.listQueue(
        Integration1CQueueFilter(
          profileId: profileId,
          entityType: Integration1CEntityType.serviceRendered,
          limit: 20,
        ),
      );
      final cancelEvent = cancel.items.firstWhere(
        (item) => item.operation == Integration1COperation.cancel,
      );
      expect(cancelEvent.entityId, usageId);
    });

    test('возврат создаёт отдельную операцию refund', () async {
      final clientId = await createClient();
      final purchaseId = await createPurchase(clientId);
      await clearExchange();
      final refundId = uuid.v4();
      await connection.execute(
        Sql.named('''
          INSERT INTO service_refunds (
            id, purchase_id, client_id, used_uses, unit_price, used_amount,
            retention_amount, refund_amount, basis, method, status,
            approved_by, approved_at
          ) VALUES (
            CAST(@id AS uuid), CAST(@purchaseId AS uuid),
            CAST(@clientId AS uuid), 0, 1000, 0, 0, 1000, 'Интеграционный тест',
            1, 1, CAST(@adminId AS uuid), now()
          )
        '''),
        parameters: {
          'id': refundId,
          'purchaseId': purchaseId,
          'clientId': clientId,
          'adminId': adminId,
        },
      );
      expect(
        await queueFor(Integration1CEntityType.refund, refundId),
        isNull,
      );
      await connection.execute(
        Sql.named('''
          UPDATE service_refunds SET status = 2, updated_at = now()
           WHERE id = CAST(@id AS uuid)
        '''),
        parameters: {'id': refundId},
      );
      final queued = await queueFor(Integration1CEntityType.refund, refundId);
      expect(queued, isNotNull);
      expect(queued!.operation, Integration1COperation.refund);
      await worker.runOnce(profileId, processIncoming: false);
      expect(
        (await queueFor(Integration1CEntityType.refund, refundId))!.status,
        Integration1CQueueStatus.confirmed,
      );
    });

    test('очередь фильтруется и пагинируется, статус считает ошибки', () async {
      final firstClient = await createClient();
      final secondClient = await createClient();
      final page = await repository.listQueue(
        Integration1CQueueFilter(
          profileId: profileId,
          entityType: Integration1CEntityType.client,
          limit: 1,
          offset: 0,
        ),
      );
      expect(page.items, hasLength(1));
      expect(page.total, 2);
      expect(
        page.items.single.entityId,
        anyOf(firstClient, secondClient),
      );
      final summary = await status();
      expect(summary.pendingCount, 2);
      expect(summary.outgoingCount, 2);
      expect(summary.activeProfileId, profileId);
      await worker.runOnce(profileId, processIncoming: false);
      final logs = await service.listLogs(
        const Integration1CLogFilter(limit: 10),
      );
      expect(logs.items, isNotEmpty);
      final csv = await service.exportLogsCsv(
        const Integration1CLogFilter(),
      );
      expect(csv, startsWith('\uFEFF'));
      expect(csv, contains('Дата;Уровень;Событие'));
    });

    test('входящее событие с другим payload и тем же eventId — конфликт',
        () async {
      final event = {
        'eventId': 'same-event-$suffix',
        'entityType': 'client',
        'operation': 'update',
        'externalId': 'ext-same',
        'data': {'localId': uuid.v4(), 'firstName': 'A'},
      };
      await service.receiveInbound(profileId: profileId, events: [event]);
      final changed = Map<String, dynamic>.from(event)
        ..['data'] = {'localId': uuid.v4(), 'firstName': 'B'};
      expect(
        () => service.receiveInbound(profileId: profileId, events: [changed]),
        throwsA(isA<ConflictException>()),
      );
    });
  });
}

class _TestDatabase implements Database {
  _TestDatabase(this._connection);

  final Connection _connection;

  @override
  Future<Connection> get connection async => _connection;

  @override
  Future<T> runTx<T>(Future<T> Function(TxSession session) action) {
    return _connection.runTx(action);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    throw UnimplementedError('Database.${invocation.memberName}');
  }
}
