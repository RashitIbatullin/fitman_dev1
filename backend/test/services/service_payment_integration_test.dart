import 'dart:io';

import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/services/repositories/service_purchase_repository.dart';
import 'package:fitman_backend/modules/services/repositories/service_repository.dart';
import 'package:fitman_backend/modules/services/services/service_purchase_service.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:postgres/postgres.dart';
import 'package:test/test.dart';
import 'package:uuid/uuid.dart';

/// Интеграционные тесты оплаты оформленной услуги.
///
/// Оформление больше не спрашивает способ оплаты: платная услуга создаётся
/// с долгом, оплата регистрируется отдельным действием с записью в
/// `payments` и аудитом.
void main() {
  final enabled = Platform.environment['RUN_DB_TESTS'] == 'true';
  final skipReason = enabled
      ? null
      : 'Нужна тестовая БД: RUN_DB_TESTS=true dart test '
          'test/services/service_payment_integration_test.dart';

  late Connection connection;
  late _TestDatabase database;
  late ServicePurchaseService service;
  late String actorId;
  late String clientId;
  late String paidServiceId;
  late String freeServiceId;
  final suffix = DateTime.now().microsecondsSinceEpoch.toString();

  AuditContext audit() => AuditContext(
        actorId: actorId,
        actorRole: 'manager',
        requestId: const Uuid().v4(),
      );

  setUpAll(() async {
    if (!enabled) return;
    connection = await Connection.open(
      Endpoint(
        host: Platform.environment['TEST_DB_HOST'] ?? '127.0.0.1',
        port: int.tryParse(Platform.environment['TEST_DB_PORT'] ?? '') ?? 5432,
        database:
            Platform.environment['TEST_DB_NAME'] ?? 'fitman_schedule_test',
        username: Platform.environment['TEST_DB_USER'] ?? 'postgres',
        password: Platform.environment['TEST_DB_PASS'] ?? 'postgres',
      ),
      settings: ConnectionSettings(sslMode: SslMode.disable),
    );
    database = _TestDatabase(connection);
    service = ServicePurchaseService(
      ServicePurchaseRepositoryImpl(database),
      ServiceRepositoryImpl(database),
      database,
    );

    actorId = const Uuid().v4();
    clientId = const Uuid().v4();
    await connection.execute(
      Sql.named('''
        INSERT INTO users (id, password_hash, phone, first_name, last_name)
        VALUES (@id, 'payment-test-hash', @phone, 'Клиент', 'Оплаты')
      '''),
      parameters: {'id': clientId, 'phone': '+7996$suffix'},
    );
    await connection.execute(
      Sql.named('''
        INSERT INTO users (id, password_hash, phone, first_name, last_name)
        VALUES (@id, 'payment-test-hash', @phone, 'Менеджер', 'Оплаты')
      '''),
      parameters: {'id': actorId, 'phone': '+7995$suffix'},
    );

    final serviceTypeId = const Uuid().v4();
    await connection.execute(
      Sql.named('''
        INSERT INTO service_types (id, code, title)
        VALUES (@id, @code, 'Тип услуг оплаты')
      '''),
      parameters: {'id': serviceTypeId, 'code': 'PAY-$suffix'},
    );

    paidServiceId = const Uuid().v4();
    freeServiceId = const Uuid().v4();
    await connection.execute(
      Sql.named('''
        INSERT INTO services (
          id, code, name, service_type_id, base_price, usage_limit_mode,
          max_uses, duration_days
        ) VALUES (
          @id, @code, 'Платная услуга', CAST(@typeId AS uuid), 1000, 1, 5, 30
        )
      '''),
      parameters: {
        'id': paidServiceId,
        'code': 'PAY-PAID-$suffix',
        'typeId': serviceTypeId,
      },
    );
    await connection.execute(
      Sql.named('''
        INSERT INTO services (
          id, code, name, service_type_id, base_price, usage_limit_mode,
          max_uses, duration_days
        ) VALUES (
          @id, @code, 'Бесплатная услуга', CAST(@typeId AS uuid), NULL, 1, 1, 30
        )
      '''),
      parameters: {
        'id': freeServiceId,
        'code': 'PAY-FREE-$suffix',
        'typeId': serviceTypeId,
      },
    );
  });

  tearDownAll(() async {
    if (!enabled) return;
    await connection.close();
  });

  group('Оплата услуги', skip: skipReason, () {
    test('оформление создаёт долг, оплата пишет payments и аудит', () async {
      final purchase = await service.create(
        clientId: clientId,
        serviceId: paidServiceId,
        audit: audit(),
      );
      expect(purchase.paymentStatus, ServicePaymentStatus.debt);
      expect(purchase.paymentSource, isNull);
      expect(purchase.finalPrice, 1000);

      final context = audit();
      final paid = await service.registerPayment(
        purchase.id,
        paymentSource: ServicePaymentSource.cash,
        documentNumber: 'ПКО-$suffix',
        audit: context,
      );
      expect(paid.paymentStatus, ServicePaymentStatus.paid);
      expect(paid.paymentSource, ServicePaymentSource.cash);

      final payments = await connection.execute(
        Sql.named('''
          SELECT amount, method, source_system, document_number, status
          FROM payments WHERE purchase_id = CAST(@id AS uuid)
        '''),
        parameters: {'id': purchase.id},
      );
      expect(payments, hasLength(1));
      expect(double.parse(payments.first[0].toString()), 1000);
      expect((payments.first[1] as num).toInt(), 1);
      expect((payments.first[2] as num).toInt(), 1);
      expect(payments.first[3], 'ПКО-$suffix');
      expect((payments.first[4] as num).toInt(), 1);

      final auditRows = await connection.execute(
        Sql.named('''
          SELECT table_name, action FROM audit_log
          WHERE request_id = CAST(@id AS uuid)
          ORDER BY changed_at
        '''),
        parameters: {'id': context.requestId},
      );
      final pairs =
          auditRows.map((row) => '${row[0]}/${row[1]}').toList();
      expect(
        pairs,
        containsAll(<String>['payments/INSERT', 'service_purchases/UPDATE']),
      );
    });

    test('повторная оплата отклоняется', () async {
      final purchase = await service.create(
        clientId: clientId,
        serviceId: paidServiceId,
        audit: audit(),
      );
      await service.registerPayment(
        purchase.id,
        paymentSource: ServicePaymentSource.terminal,
        audit: audit(),
      );
      expect(
        () => service.registerPayment(
          purchase.id,
          paymentSource: ServicePaymentSource.cash,
          audit: audit(),
        ),
        throwsA(isA<ConflictException>()),
      );
    });

    test('1С и «оплата не требуется» нельзя выбрать вручную', () async {
      final purchase = await service.create(
        clientId: clientId,
        serviceId: paidServiceId,
        audit: audit(),
      );
      expect(
        () => service.registerPayment(
          purchase.id,
          paymentSource: ServicePaymentSource.external1c,
          audit: audit(),
        ),
        throwsA(isA<ValidationException>()),
      );
      expect(
        () => service.registerPayment(
          purchase.id,
          paymentSource: ServicePaymentSource.none,
          audit: audit(),
        ),
        throwsA(isA<ValidationException>()),
      );
    });

    test('бесплатная услуга создаётся без требования оплаты', () async {
      final purchase = await service.create(
        clientId: clientId,
        serviceId: freeServiceId,
        audit: audit(),
      );
      expect(purchase.paymentStatus, ServicePaymentStatus.notRequired);
      expect(
        () => service.registerPayment(
          purchase.id,
          paymentSource: ServicePaymentSource.cash,
          audit: audit(),
        ),
        throwsA(isA<ValidationException>()),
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
