import 'dart:io';

import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/audit/audit_service.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/competencies/repositories/competency_repository.dart';
import 'package:fitman_backend/modules/equipment/repositories/equipment_item.repository.dart';
import 'package:fitman_backend/modules/equipment/repositories/equipment_type.repository.dart';
import 'package:fitman_backend/modules/equipment/services/equipment.service.dart';
import 'package:fitman_backend/modules/groups/repositories/group_repository.dart';
import 'package:fitman_backend/modules/groups/services/group_service.dart';
import 'package:fitman_backend/modules/services/repositories/service_repository.dart';
import 'package:fitman_backend/modules/services/services/service_catalog_service.dart';
import 'package:fitman_backend/modules/support_staff/repositories/support_staff.repository.dart';
import 'package:fitman_backend/modules/support_staff/services/support_staff.service.dart';
import 'package:fitman_common/modules/equipment/equipment/equipment_item.model.dart';
import 'package:fitman_common/modules/equipment/equipment/equipment_status.enum.dart';
import 'package:fitman_common/modules/groups/training_group.model.dart';
import 'package:fitman_common/modules/support_staff/employment_type.enum.dart';
import 'package:fitman_common/modules/support_staff/staff_category.enum.dart';
import 'package:fitman_common/modules/support_staff/support_staff.model.dart';
import 'package:postgres/postgres.dart';
import 'package:test/test.dart';
import 'package:uuid/uuid.dart';

/// Интеграционные тесты write-path и аудита на реальной PostgreSQL.
///
/// Проверяют главное правило модуля: изменение и запись `audit_log`
/// коммитятся вместе или откатываются вместе. Покрыты услуги, оборудование,
/// группы тренинга и вспомогательный персонал.
///
/// Запуск:
///   RUN_DB_TESTS=true dart test test/services/service_audit_integration_test.dart
///
/// Нужна тестовая БД со схемой ФитСинтез. Подготовка:
///   .\utils\init_db_test.ps1 -DbName fitman_audit_test
/// Параметры подключения — TEST_DB_HOST, TEST_DB_PORT, TEST_DB_NAME,
/// TEST_DB_USER, TEST_DB_PASS (по умолчанию postgres/postgres, fitman_test).
void main() {
  final enabled = Platform.environment['RUN_DB_TESTS'] == 'true';
  final skipReason = enabled
      ? null
      : 'Нужна тестовая БД: RUN_DB_TESTS=true dart test test/services/service_audit_integration_test.dart';

  late Connection connection;
  late _TestDatabase database;
  late String actorId;
  late String serviceTypeId;
  late String equipmentTypeId;
  late String groupTypeId;
  final suffix = DateTime.now().microsecondsSinceEpoch.toString();

  setUpAll(() async {
    if (!enabled) {
      return;
    }
    connection = await Connection.open(
      Endpoint(
        host: Platform.environment['TEST_DB_HOST'] ?? '127.0.0.1',
        port: int.tryParse(Platform.environment['TEST_DB_PORT'] ?? '') ?? 5432,
        database: Platform.environment['TEST_DB_NAME'] ?? 'fitman_test',
        username: Platform.environment['TEST_DB_USER'] ?? 'postgres',
        password: Platform.environment['TEST_DB_PASS'] ?? 'postgres',
      ),
      settings: ConnectionSettings(sslMode: SslMode.disable),
    );

    actorId = const Uuid().v4();
    serviceTypeId = const Uuid().v4();
    equipmentTypeId = const Uuid().v4();
    groupTypeId = const Uuid().v4();

    await connection.execute(
      Sql.named('''
        INSERT INTO users (id, password_hash, phone, first_name, last_name)
        VALUES (@id, 'audit-test-hash', @phone, 'Аудит', 'Тестов')
      '''),
      parameters: {'id': actorId, 'phone': '+7999$suffix'},
    );
    await connection.execute(
      Sql.named('''
        INSERT INTO service_types (id, code, title)
        VALUES (@id, @code, 'Тестовый тип услуг')
      '''),
      parameters: {'id': serviceTypeId, 'code': 'AUDIT-TYPE-$suffix'},
    );
    await connection.execute(
      Sql.named('''
        INSERT INTO equipment_types (id, name, category)
        VALUES (@id, @name, 0)
      '''),
      parameters: {'id': equipmentTypeId, 'name': 'Тип аудита $suffix'},
    );
    await connection.execute(
      Sql.named('''
        INSERT INTO training_group_types (id, name, title)
        VALUES (@id, @name, 'Тип группы аудита')
      '''),
      parameters: {'id': groupTypeId, 'name': 'audit-group-type-$suffix'},
    );

    database = _TestDatabase(connection);
  });

  tearDownAll(() async {
    if (!enabled) {
      return;
    }
    await connection.close();
  });

  group('Услуги: аудит в транзакции', skip: skipReason, () {
    late ServiceCatalogService service;

    setUp(() {
      service = ServiceCatalogService(
        ServiceRepositoryImpl(database),
        database,
      );
    });

    test('commit: создание услуги пишет аудит services INSERT', () async {
      final requestId = const Uuid().v4();
      final code = 'AUDIT-CREATE-$suffix';
      final audit = AuditContext(
        actorId: actorId,
        actorRole: 'admin',
        requestId: requestId,
      );

      final created = await service.create(
        ServiceDraft(
          code: code,
          name: 'Пакет аудита',
          serviceTypeId: serviceTypeId,
          basePrice: 1000,
          maxUses: 5,
        ),
        audit: audit,
      );

      expect(created.id, isNotEmpty);

      final rows = await _auditRows(connection, requestId);
      expect(rows, hasLength(1));
      expect(rows.first['table_name'], 'services');
      expect(rows.first['action'], 'INSERT');
      expect(rows.first['changed_by'].toString(), actorId);
      expect(rows.first['actor_role'], 'admin');
      expect(rows.first['new_values'], isNotNull);

      final services = await connection.execute(
        Sql.named('SELECT id FROM services WHERE code = @code'),
        parameters: {'code': code},
      );
      expect(services, hasLength(1));
    });

    test('commit: изменение услуги пишет снимки до и после', () async {
      final createRequestId = const Uuid().v4();
      final created = await service.create(
        ServiceDraft(
          code: 'AUDIT-UPDATE-$suffix',
          name: 'Старое имя',
          serviceTypeId: serviceTypeId,
          maxUses: 3,
        ),
        audit: AuditContext(
          actorId: actorId,
          actorRole: 'admin',
          requestId: createRequestId,
        ),
      );

      final requestId = const Uuid().v4();
      await service.update(
        created.id,
        ServiceDraft(
          code: created.code,
          name: 'Новое имя',
          serviceTypeId: serviceTypeId,
          maxUses: 3,
        ),
        audit: AuditContext(
          actorId: actorId,
          actorRole: 'admin',
          requestId: requestId,
        ),
      );

      final rows = await _auditRows(connection, requestId);
      expect(rows, hasLength(1));
      expect(rows.first['action'], 'UPDATE');
      expect(
        (rows.first['old_values'] as Map<String, dynamic>)['name'],
        'Старое имя',
      );
      expect(
        (rows.first['new_values'] as Map<String, dynamic>)['name'],
        'Новое имя',
      );
    });

    test('rollback: сбой аудита откатывает создание услуги', () async {
      final requestId = const Uuid().v4();
      final code = 'AUDIT-ROLLBACK-$suffix';
      final failingService = ServiceCatalogService(
        ServiceRepositoryImpl(database),
        database,
        _ThrowingAuditService(),
      );

      await expectLater(
        failingService.create(
          ServiceDraft(
            code: code,
            name: 'Не должна сохраниться',
            serviceTypeId: serviceTypeId,
            maxUses: 1,
          ),
          audit: AuditContext(
            actorId: actorId,
            actorRole: 'admin',
            requestId: requestId,
          ),
        ),
        throwsStateError,
      );

      final services = await connection.execute(
        Sql.named('SELECT id FROM services WHERE code = @code'),
        parameters: {'code': code},
      );
      expect(services, isEmpty, reason: 'транзакция должна откатиться');

      final rows = await _auditRows(connection, requestId);
      expect(rows, isEmpty);
    });

    test('rollback: изменение несуществующей услуги не пишет аудит', () async {
      final requestId = const Uuid().v4();

      await expectLater(
        service.update(
          const Uuid().v4(),
          ServiceDraft(
            code: 'AUDIT-MISSING-$suffix',
            name: 'Нет такой услуги',
            serviceTypeId: serviceTypeId,
            maxUses: 1,
          ),
          audit: AuditContext(
            actorId: actorId,
            actorRole: 'admin',
            requestId: requestId,
          ),
        ),
        throwsA(isA<NotFoundException>()),
      );

      final rows = await _auditRows(connection, requestId);
      expect(rows, isEmpty);
    });
  });

  group('Группы: аудит в транзакции', skip: skipReason, () {
    late GroupService service;

    setUp(() {
      service = GroupService(GroupRepository(database), database);
    });

    test('commit: создание и архивация группы пишут аудит', () async {
      final createRequestId = const Uuid().v4();
      final created = await service.createGroup(
        TrainingGroup(
          name: 'Группа аудита $suffix',
          trainingGroupTypeId: groupTypeId,
          startDate: DateTime.now(),
          maxParticipants: 10,
        ),
        audit: AuditContext(
          actorId: actorId,
          actorRole: 'admin',
          requestId: createRequestId,
        ),
      );

      final createdRows = await _auditRows(connection, createRequestId);
      expect(createdRows, hasLength(1));
      expect(createdRows.first['table_name'], 'training_groups');
      expect(createdRows.first['action'], 'INSERT');

      final archiveRequestId = const Uuid().v4();
      await service.archiveGroup(
        created.id!,
        audit: AuditContext(
          actorId: actorId,
          actorRole: 'admin',
          requestId: archiveRequestId,
        ),
      );

      final archiveRows = await _auditRows(connection, archiveRequestId);
      expect(archiveRows, hasLength(1));
      expect(archiveRows.first['action'], 'ARCHIVE');
      expect(
        (archiveRows.first['new_values'] as Map<String, dynamic>)['archived_at'],
        isNotNull,
      );
    });

    test('rollback: повторная архивация отклоняется без записи аудита', () async {
      final created = await service.createGroup(
        TrainingGroup(
          name: 'Группа-дубль $suffix',
          trainingGroupTypeId: groupTypeId,
          startDate: DateTime.now(),
          maxParticipants: 5,
        ),
        audit: AuditContext(
          actorId: actorId,
          actorRole: 'admin',
          requestId: const Uuid().v4(),
        ),
      );
      await service.archiveGroup(
        created.id!,
        audit: AuditContext(
          actorId: actorId,
          actorRole: 'admin',
          requestId: const Uuid().v4(),
        ),
      );

      final requestId = const Uuid().v4();
      await expectLater(
        service.archiveGroup(
          created.id!,
          audit: AuditContext(
            actorId: actorId,
            actorRole: 'admin',
            requestId: requestId,
          ),
        ),
        throwsA(isA<ConflictException>()),
      );

      final rows = await _auditRows(connection, requestId);
      expect(rows, isEmpty);
    });
  });

  group('Оборудование: аудит в транзакции', skip: skipReason, () {
    late EquipmentService service;

    setUp(() {
      service = EquipmentServiceImpl(
        EquipmentTypeRepositoryImpl(database),
        EquipmentItemRepositoryImpl(database),
        database,
      );
    });

    test('commit: создание экземпляра пишет аудит equipment_items INSERT', () async {
      final requestId = const Uuid().v4();
      final inventoryNumber = 'INV-$suffix';

      final created = await service.createItem(
        EquipmentItem(
          id: const Uuid().v4(),
          typeId: equipmentTypeId,
          inventoryNumber: inventoryNumber,
          status: EquipmentStatus.available,
        ),
        audit: AuditContext(
          actorId: actorId,
          actorRole: 'admin',
          requestId: requestId,
        ),
      );

      expect(created.id, isNotEmpty);
      final rows = await _auditRows(connection, requestId);
      expect(rows, hasLength(1));
      expect(rows.first['table_name'], 'equipment_items');
      expect(rows.first['action'], 'INSERT');
    });

    test('rollback: сбой аудита откатывает создание экземпляра', () async {
      final failingService = EquipmentServiceImpl(
        EquipmentTypeRepositoryImpl(database),
        EquipmentItemRepositoryImpl(database),
        database,
        _ThrowingAuditService(),
      );
      final inventoryNumber = 'INV-FAIL-$suffix';

      await expectLater(
        failingService.createItem(
          EquipmentItem(
            id: const Uuid().v4(),
            typeId: equipmentTypeId,
            inventoryNumber: inventoryNumber,
            status: EquipmentStatus.available,
          ),
          audit: AuditContext(
            actorId: actorId,
            actorRole: 'admin',
            requestId: const Uuid().v4(),
          ),
        ),
        throwsStateError,
      );

      final rows = await connection.execute(
        Sql.named(
          'SELECT id FROM equipment_items WHERE inventory_number = @number',
        ),
        parameters: {'number': inventoryNumber},
      );
      expect(rows, isEmpty);
    });
  });

  group('Вспомогательный персонал: аудит в транзакции', skip: skipReason, () {
    late SupportStaffService service;

    setUp(() {
      final competencies = CompetencyRepositoryImpl(database);
      service = SupportStaffService(
        SupportStaffRepositoryImpl(database, competencies),
        competencies,
        database,
      );
    });

    test('commit: создание сотрудника пишет аудит support_staff INSERT', () async {
      final requestId = const Uuid().v4();
      final now = DateTime.now();

      final created = await service.create(
        SupportStaff(
          id: const Uuid().v4(),
          firstName: 'Тест',
          lastName: 'Поддержкин-$suffix',
          employmentType: EmploymentType.fullTime,
          category: StaffCategory.technician,
          canMaintainEquipment: false,
          createdAt: now,
          updatedAt: now,
        ),
        audit: AuditContext(
          actorId: actorId,
          actorRole: 'admin',
          requestId: requestId,
        ),
      );

      expect(created.id, isNotEmpty);
      final rows = await _auditRows(connection, requestId);
      expect(rows, hasLength(1));
      expect(rows.first['table_name'], 'support_staff');
      expect(rows.first['action'], 'INSERT');
    });
  });
}

Future<List<Map<String, dynamic>>> _auditRows(
  Connection connection,
  String requestId,
) async {
  final result = await connection.execute(
    Sql.named(
      'SELECT table_name, action, changed_by, actor_role, old_values, new_values '
      'FROM audit_log WHERE request_id = CAST(@id AS uuid)',
    ),
    parameters: {'id': requestId},
  );
  return result.map((row) => row.toColumnMap()).toList();
}

/// Тестовая обёртка `Database` поверх реального соединения.
///
/// Сервису нужны только `runTx` и `connection`; остальные члены синглтона
/// в тесте не используются.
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

/// Имитирует сбой записи аудита, чтобы проверить откат изменения.
class _ThrowingAuditService extends AuditService {
  @override
  Future<void> record({
    required Session session,
    required String tableName,
    required String rowPk,
    required String action,
    required AuditContext context,
    Map<String, Object?>? oldValues,
    Map<String, Object?>? newValues,
    String? reason,
  }) async {
    throw StateError('Сбой записи аудита');
  }
}
