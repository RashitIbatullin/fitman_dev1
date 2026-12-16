import 'dart:io';

import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/club_cards/club_card_inputs.dart';
import 'package:fitman_backend/modules/club_cards/repositories/club_card_repository.dart';
import 'package:fitman_backend/modules/club_cards/services/client_club_card_service.dart';
import 'package:fitman_backend/modules/club_cards/services/club_card_access_service.dart';
import 'package:fitman_backend/modules/club_cards/services/club_card_qr_service.dart';
import 'package:fitman_backend/modules/club_cards/services/club_card_tariff_service.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:postgres/postgres.dart';
import 'package:test/test.dart';
import 'package:uuid/uuid.dart';

/// Интеграционные сценарии клубных карт на реальной PostgreSQL.
void main() {
  final enabled = Platform.environment['RUN_DB_TESTS'] == 'true';
  final skipReason = enabled
      ? null
      : 'Нужна тестовая БД: RUN_DB_TESTS=true dart test '
            'test/club_cards/client_club_card_integration_test.dart';

  late Connection connection;
  late _TestDatabase database;
  late ClubCardRepository repository;
  late ClubCardTariffService tariffService;
  late ClientClubCardService cardService;
  late ClubCardQrService qrService;
  late String actorId;
  late String clientId;
  late String serviceA;
  late String serviceB;
  late String tariffId;
  final suffix = DateTime.now().microsecondsSinceEpoch.toString();
  final uuid = const Uuid();

  AuditContext audit() => AuditContext(
    actorId: actorId,
    actorRole: 'manager',
    requestId: uuid.v4(),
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
    repository = ClubCardRepositoryImpl(database);
    tariffService = ClubCardTariffService(repository, database);
    final accessService = ClubCardAccessService(database);
    cardService = ClientClubCardService(repository, accessService, database);
    qrService = ClubCardQrService(
      repository,
      accessService,
      database,
      codec: ClubCardQrCodec('club-card-test-secret'),
    );

    actorId = uuid.v4();
    clientId = uuid.v4();
    await connection.execute(
      Sql.named('''
        INSERT INTO users (id, password_hash, phone, first_name, last_name)
        VALUES (@id, 'card-test-hash', @phone, 'Клиент', 'Карточный')
      '''),
      parameters: {'id': clientId, 'phone': '+7994$suffix'},
    );
    await connection.execute(
      Sql.named('''
        INSERT INTO users (id, password_hash, phone, first_name, last_name)
        VALUES (@id, 'card-test-hash', @phone, 'Менеджер', 'Карточный')
      '''),
      parameters: {'id': actorId, 'phone': '+7993$suffix'},
    );
    await connection.execute('''
      INSERT INTO roles (name, title) VALUES ('client', 'Клиент')
      ON CONFLICT (name) DO NOTHING
    ''');
    final roleRows = await connection.execute(
      "SELECT id FROM roles WHERE name = 'client' LIMIT 1",
    );
    await connection.execute(
      Sql.named('''
        INSERT INTO user_roles (user_id, role_id)
        VALUES (CAST(@userId AS uuid), CAST(@roleId AS uuid))
        ON CONFLICT DO NOTHING
      '''),
      parameters: {'userId': clientId, 'roleId': roleRows.first[0].toString()},
    );

    final typeId = uuid.v4();
    await connection.execute(
      Sql.named('''
        INSERT INTO service_types (id, code, title)
        VALUES (@id, @code, 'Тип услуг клубных карт')
      '''),
      parameters: {'id': typeId, 'code': 'CARD-$suffix'},
    );
    serviceA = uuid.v4();
    serviceB = uuid.v4();
    for (final entry in {serviceA: 'Зал', serviceB: 'Бассейн'}.entries) {
      await connection.execute(
        Sql.named('''
          INSERT INTO services (
            id, code, name, service_type_id, base_price,
            usage_limit_mode, max_uses, duration_days
          ) VALUES (
            @id, @code, @name, CAST(@typeId AS uuid), 0, 1, 100, 365
          )
        '''),
        parameters: {
          'id': entry.key,
          'code': 'CARD-${entry.value}-$suffix',
          'name': entry.value,
          'typeId': typeId,
        },
      );
    }
  });

  tearDownAll(() async {
    if (!enabled) return;
    await connection.close();
  });

  test(
    'полный цикл: продажа, заморозка, списание, возврат, архив',
    skip: skipReason,
    () async {
      final tariff = await tariffService.create(
        ClubCardTariffInput(
          name: 'Карта тест $suffix',
          price: 5000,
          validityDays: 30,
          visitLimitMode: ClubCardLimitMode.perService,
          freezeAllowed: true,
          freezeMinDays: 1,
          freezeMaxDays: 30,
          isActive: true,
          services: [
            ClubCardTariffServiceInput(
              serviceId: serviceA,
              usageLimitMode: ClubCardServiceLimitMode.limited,
              visitLimit: 2,
            ),
            ClubCardTariffServiceInput(
              serviceId: serviceB,
              usageLimitMode: ClubCardServiceLimitMode.limited,
              visitLimit: 1,
            ),
          ],
          schedules: [
            for (var day = 1; day <= 7; day++)
              ClubCardAccessWindow(
                weekday: day,
                timeFrom: '00:00',
                timeTo: '23:59',
              ),
          ],
        ),
        audit: audit(),
      );
      tariffId = tariff.id;
      expect(tariff.services, hasLength(2));

      final issued = await cardService.issue(
        ClubCardIssueInput(
          clientId: clientId,
          tariffId: tariffId,
          activate: true,
          paymentSource: ServicePaymentSource.cash,
        ),
        audit: audit(),
      );
      expect(issued.status, ClubCardStatus.active);
      expect(issued.paymentStatus, ServicePaymentStatus.paid);
      expect(issued.remainingVisits, 3);
      expect(
        issued.operations.map((operation) => operation.kind),
        containsAll([
          ClubCardOperationKind.sale,
          ClubCardOperationKind.payment,
          ClubCardOperationKind.activation,
        ]),
      );

      // QR выпускается и проверяется.
      final qr = await qrService.issueForCard(issued.id);
      expect(qr.accessAllowed, isTrue);
      final valid = await qrService.validate(qr.token);
      expect(valid.valid, isTrue);
      expect(valid.cardId, issued.id);

      // Заморозка запрещает списание и инвалидирует прежний QR.
      final frozen = await cardService.freeze(
        issued.id,
        days: 5,
        reason: 'Отпуск',
        audit: audit(),
      );
      expect(frozen.status, ClubCardStatus.frozen);
      final frozenQr = await qrService.validate(qr.token);
      expect(frozenQr.valid, isFalse);
      expect(
        () => cardService.consume(
          issued.id,
          serviceId: serviceA,
          quantity: 1,
          audit: audit(),
        ),
        throwsA(isA<ConflictException>()),
      );
      expect(
        () => cardService.freeze(
          issued.id,
          days: 5,
          reason: 'Повтор',
          audit: audit(),
        ),
        throwsA(isA<ConflictException>()),
      );

      // Досрочная разморозка продлевает срок и возвращает активность.
      final before = DateTime.parse(frozen.expiresAt!.toIso8601String());
      final unfrozen = await cardService.unfreeze(
        issued.id,
        reason: 'Вернулся раньше',
        audit: audit(),
      );
      expect(unfrozen.status, ClubCardStatus.active);
      expect(
        DateTime.parse(unfrozen.expiresAt!.toIso8601String()).isAfter(before),
        isTrue,
      );

      // Списание: два посещения зала и одно бассейна исчерпывают карту.
      final afterFirst = await cardService.consume(
        issued.id,
        serviceId: serviceA,
        quantity: 2,
        audit: audit(),
      );
      expect(afterFirst.status, ClubCardStatus.active);
      expect(
        afterFirst.services
            .firstWhere((item) => item.serviceId == serviceA)
            .remainingVisits,
        0,
      );
      final exhausted = await cardService.consume(
        issued.id,
        serviceId: serviceB,
        quantity: 1,
        audit: audit(),
      );
      expect(exhausted.status, ClubCardStatus.exhausted);
      final exhaustedQr = await qrService.issueForCard(issued.id);
      expect(exhaustedQr.accessAllowed, isFalse);
      expect((await qrService.validate(exhaustedQr.token)).valid, isFalse);

      // Возврат одного посещения возвращает карту в активный статус.
      final restored = await cardService.restore(
        issued.id,
        serviceId: serviceA,
        quantity: 1,
        audit: audit(),
      );
      expect(restored.status, ClubCardStatus.active);
      expect(
        restored.services
            .firstWhere((item) => item.serviceId == serviceA)
            .remainingVisits,
        1,
      );
      expect(
        () => cardService.restore(
          issued.id,
          serviceId: serviceB,
          quantity: 2,
          audit: audit(),
        ),
        throwsA(isA<ValidationException>()),
      );

      // Активную карту архивировать нельзя; после закрытия — можно.
      expect(
        () => cardService.archive(
          issued.id,
          reason: 'Завершение',
          audit: audit(),
        ),
        throwsA(isA<ConflictException>()),
      );
      final closed = await cardService.close(
        issued.id,
        reason: 'Клиент завершил занятия',
        audit: audit(),
      );
      expect(closed.status, ClubCardStatus.closed);
      final archived = await cardService.archive(
        issued.id,
        reason: 'Завершение работы с картой',
        audit: audit(),
      );
      expect(archived.archivedAt, isNotNull);
      final archivedQr = await qrService.issueForCard(issued.id);
      expect(archivedQr.accessAllowed, isFalse);
      final unarchived = await cardService.unarchive(issued.id, audit: audit());
      expect(unarchived.archivedAt, isNull);

      // Аудит пишется в той же транзакции, что и изменения.
      final auditRows = await connection.execute(
        Sql.named('''
        SELECT DISTINCT action FROM audit_log
         WHERE table_name = 'client_club_cards'
           AND row_pk = CAST(@id AS uuid)
      '''),
        parameters: {'id': issued.id},
      );
      final actions = auditRows.map((row) => row[0].toString()).toSet();
      expect(actions, containsAll(['INSERT', 'UPDATE', 'ARCHIVE', 'RESTORE']));

      final tariffAudit = await connection.execute(
        Sql.named('''
        SELECT 1 FROM audit_log
         WHERE table_name = 'club_card_tariffs'
           AND row_pk = CAST(@id AS uuid) AND action = 'INSERT'
      '''),
        parameters: {'id': tariffId},
      );
      expect(tariffAudit, isNotEmpty);
    },
  );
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
