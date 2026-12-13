import 'dart:io';

import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/audit/audit_service.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/modules/equipment/repositories/equipment_item.repository.dart';
import 'package:fitman_backend/modules/rooms/repositories/room_repository.dart';
import 'package:fitman_backend/modules/rooms/repositories/room_schedule_repository.dart';
import 'package:fitman_backend/modules/rooms/repositories/room_zone_repository.dart';
import 'package:fitman_backend/modules/rooms/services/room_service.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:postgres/postgres.dart';
import 'package:test/test.dart';
import 'package:uuid/uuid.dart';

/// Интеграционные тесты зон зала на реальной PostgreSQL.
///
/// Запуск:
///   RUN_DB_TESTS=true dart test test/rooms/room_zones_integration_test.dart
void main() {
  final enabled = Platform.environment['RUN_DB_TESTS'] == 'true';
  final skipReason = enabled
      ? null
      : 'Нужна тестовая БД: RUN_DB_TESTS=true dart test '
            'test/rooms/room_zones_integration_test.dart';

  late Connection connection;
  late _TestDatabase database;
  late RoomService service;
  late String actorId;
  late String roomId;
  final suffix = DateTime.now().microsecondsSinceEpoch.toString();

  AuditContext audit() => AuditContext(
    actorId: actorId,
    actorRole: 'admin',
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

    actorId = const Uuid().v4();
    roomId = const Uuid().v4();
    final buildingId = const Uuid().v4();

    await connection.execute(
      Sql.named('''
        INSERT INTO users (id, password_hash, phone, first_name, last_name)
        VALUES (@id, 'zones-test-hash', @phone, 'Админ', 'Зон')
      '''),
      parameters: {'id': actorId, 'phone': '+7998$suffix'},
    );
    await connection.execute(
      Sql.named('''
        INSERT INTO buildings (id, name) VALUES (CAST(@id AS uuid), @name)
      '''),
      parameters: {'id': buildingId, 'name': 'Корпус зон $suffix'},
    );
    await connection.execute(
      Sql.named('''
        INSERT INTO rooms (id, name, type, building_id, max_capacity)
        VALUES (CAST(@id AS uuid), @name, 1, CAST(@buildingId AS uuid), 30)
      '''),
      parameters: {
        'id': roomId,
        'name': 'Зал зон $suffix',
        'buildingId': buildingId,
      },
    );

    service = RoomService(
      RoomRepositoryImpl(database, RoomScheduleRepositoryImpl(database)),
      RoomZoneRepositoryImpl(database),
      EquipmentItemRepositoryImpl(database),
      const AuditService(),
      database,
    );
  });

  tearDownAll(() async {
    if (!enabled) return;
    await connection.close();
  });

  group('Зоны зала', skip: skipReason, () {
    test('создание, изменение и архивация пишут аудит', () async {
      final createContext = audit();
      final created = await service.createZone(
        roomId,
        const RoomZone(
          id: '',
          roomId: '',
          name: 'Функциональная',
          zoneType: RoomZoneType.functional,
          capacity: 10,
        ),
        audit: createContext,
      );
      expect(created.id, isNotEmpty);
      expect(created.roomId, roomId);

      final insertRows = await _auditRows(connection, createContext.requestId!);
      expect(insertRows, hasLength(1));
      expect(insertRows.first['table_name'], 'room_zones');
      expect(insertRows.first['action'], 'INSERT');

      final updateContext = audit();
      final updated = await service.updateZone(
        roomId,
        created.id,
        created.copyWith(name: 'Функциональная А', capacity: 12),
        audit: updateContext,
      );
      expect(updated.name, 'Функциональная А');
      expect(updated.capacity, 12);
      final updateRows = await _auditRows(connection, updateContext.requestId!);
      expect(updateRows.first['action'], 'UPDATE');

      final archiveContext = audit();
      await service.archiveZone(roomId, created.id, audit: archiveContext);
      final active = await service.getZones(roomId);
      expect(active, isEmpty);
      final archived = await service.getZones(roomId, includeArchived: true);
      expect(archived, hasLength(1));
      final archiveRows = await _auditRows(
        connection,
        archiveContext.requestId!,
      );
      expect(archiveRows.first['action'], 'ARCHIVE');
    });

    test('зона другого помещения не принимается', () async {
      final foreignRoom = const Uuid().v4();
      await connection.execute(
        Sql.named('''
          INSERT INTO rooms (id, name, type, max_capacity)
          VALUES (CAST(@id AS uuid), @name, 1, 10)
        '''),
        parameters: {'id': foreignRoom, 'name': 'Другой зал $suffix'},
      );
      final zone = await service.createZone(
        roomId,
        RoomZone(
          id: '',
          roomId: '',
          name: 'Чужая зона $suffix',
          zoneType: RoomZoneType.functional,
        ),
        audit: audit(),
      );

      await expectLater(
        service.updateZone(
          foreignRoom,
          zone.id,
          zone.copyWith(name: 'Новое имя'),
          audit: audit(),
        ),
        throwsA(isA<Exception>()),
      );
    });
    test('инвентарь зала без зон сохраняется и проверяется', () async {
      final equipmentTypeId = const Uuid().v4();
      await connection.execute(
        Sql.named('''
          INSERT INTO equipment_types (id, name, category)
          VALUES (CAST(@id AS uuid), @name, 0)
        '''),
        parameters: {'id': equipmentTypeId, 'name': 'Дорожка тестовая $suffix'},
      );

      await service.saveRoomInventory(
        roomId,
        equipmentTypeId,
        5,
        null,
        audit: audit(),
      );
      final items = await service.getRoomInventory(roomId);
      expect(items, hasLength(1));
      expect(items.first.quantity, 5);
      expect(items.first.roomId, roomId);

      final check = await service.checkRoomInventory(
        roomId,
        items: [
          RoomZoneInventoryCheckItem(
            equipmentTypeId: equipmentTypeId,
            expectedQuantity: 0,
            actualQuantity: 4,
          ),
        ],
        audit: audit(),
      );
      expect(check.items.first.expectedQuantity, 5);
      expect(check.items.first.actualQuantity, 4);
      expect((await service.getRoomInventory(roomId)).first.quantity, 4);
    });

    test('проверка фиксирует расхождение и обновляет остаток', () async {
      final equipmentTypeId = const Uuid().v4();
      await connection.execute(
        Sql.named('''
          INSERT INTO equipment_types (id, name, category)
          VALUES (CAST(@id AS uuid), @name, 4)
        '''),
        parameters: {'id': equipmentTypeId, 'name': 'Мяч тестовый $suffix'},
      );
      final zone = await service.createZone(
        roomId,
        RoomZone(
          id: '',
          roomId: '',
          name: 'Зона проверки $suffix',
          zoneType: RoomZoneType.functional,
          capacity: 8,
        ),
        audit: audit(),
      );
      await service.saveZoneInventory(
        roomId,
        zone.id,
        equipmentTypeId,
        15,
        null,
        audit: audit(),
      );

      final check = await service.checkZoneInventory(
        roomId,
        zone.id,
        items: [
          RoomZoneInventoryCheckItem(
            equipmentTypeId: equipmentTypeId,
            expectedQuantity: 0,
            actualQuantity: 12,
            notes: 'Два мяча в ремонте',
          ),
        ],
        notes: 'Плановая проверка',
        audit: audit(),
      );
      expect(check.items, hasLength(1));
      expect(check.items.first.expectedQuantity, 15);
      expect(check.items.first.actualQuantity, 12);

      final inventory = await service.getZoneInventory(roomId, zone.id);
      expect(inventory.first.quantity, 12);
      final checks = await service.getZoneInventoryChecks(roomId, zone.id);
      expect(checks, hasLength(1));
      expect(checks.first.notes, 'Плановая проверка');
    });

    test('количественный инвентарь зоны сохраняется и удаляется', () async {
      final equipmentTypeId = const Uuid().v4();
      await connection.execute(
        Sql.named('''
          INSERT INTO equipment_types (id, name, category)
          VALUES (CAST(@id AS uuid), @name, 4)
        '''),
        parameters: {'id': equipmentTypeId, 'name': 'Коврик тестовый $suffix'},
      );
      final zone = await service.createZone(
        roomId,
        RoomZone(
          id: '',
          roomId: '',
          name: 'Зона инвентаря $suffix',
          zoneType: RoomZoneType.stretching,
          capacity: 10,
        ),
        audit: audit(),
      );

      final saved = await service.saveZoneInventory(
        roomId,
        zone.id,
        equipmentTypeId,
        15,
        'Основной запас',
        audit: audit(),
      );
      expect(saved.quantity, 15);
      expect(saved.equipmentTypeName, 'Коврик тестовый $suffix');

      final updated = await service.saveZoneInventory(
        roomId,
        zone.id,
        equipmentTypeId,
        20,
        null,
        audit: audit(),
      );
      expect(updated.id, saved.id);
      expect(updated.quantity, 20);

      final items = await service.getZoneInventory(roomId, zone.id);
      expect(items, hasLength(1));
      expect(items.first.quantity, 20);

      await service.deleteZoneInventory(
        roomId,
        zone.id,
        saved.id,
        audit: audit(),
      );
      expect(await service.getZoneInventory(roomId, zone.id), isEmpty);
    });
  });
}

Future<List<Map<String, dynamic>>> _auditRows(
  Connection connection,
  String requestId,
) async {
  final result = await connection.execute(
    Sql.named(
      'SELECT table_name, action, changed_by, actor_role, reason, '
      'old_values, new_values FROM audit_log '
      'WHERE request_id = CAST(@id AS uuid)',
    ),
    parameters: {'id': requestId},
  );
  return result.map((row) => row.toColumnMap()).toList();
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
