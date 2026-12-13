import 'package:fitman_backend/config/database.dart';
import 'package:fitman_common/modules/rooms/room_zone_inventory.model.dart';
import 'package:fitman_common/modules/rooms/room_zone_inventory_check.model.dart';
import 'package:postgres/postgres.dart';

/// Количественный инвентарь зон: коврики, степы, гантели и т. п.
abstract class RoomZoneInventoryRepository {
  Future<List<RoomZoneInventory>> getByZone(String zoneId, {Session? session});
  Future<List<RoomZoneInventory>> getByRoom(String roomId, {Session? session});
  Future<RoomZoneInventory?> getById(String id, {Session? session});
  Future<RoomZoneInventory?> findByType(
    String zoneId,
    String equipmentTypeId, {
    Session? session,
  });
  Future<RoomZoneInventory?> findByRoomType(
    String roomId,
    String equipmentTypeId, {
    Session? session,
  });
  Future<RoomZoneInventory> upsert({
    String? zoneId,
    String? roomId,
    required String equipmentTypeId,
    required int quantity,
    String? notes,
    String? userId,
    Session? session,
  });
  Future<RoomZoneInventory> update({
    required String id,
    required int quantity,
    String? notes,
    String? userId,
    Session? session,
  });
  Future<void> delete(String id, {Session? session});

  Future<List<RoomZoneInventoryCheck>> getChecks(
    String zoneId, {
    Session? session,
  });
  Future<List<RoomZoneInventoryCheck>> getRoomChecks(
    String roomId, {
    Session? session,
  });

  Future<String> insertCheck({
    String? zoneId,
    String? roomId,
    required String? userId,
    String? notes,
    required List<RoomZoneInventoryCheckItem> items,
    Session? session,
  });
}

class RoomZoneInventoryRepositoryImpl implements RoomZoneInventoryRepository {
  RoomZoneInventoryRepositoryImpl(this._db);

  final Database _db;

  RoomZoneInventory _fromRow(Map<String, dynamic> row) {
    final map = Map<String, dynamic>.from(row);
    for (final field in ['created_at', 'updated_at']) {
      final value = map[field];
      if (value is DateTime) map[field] = value.toIso8601String();
    }
    if (map['quantity'] is String) {
      map['quantity'] = int.tryParse(map['quantity'] as String) ?? 0;
    }
    return RoomZoneInventory.fromJson(map);
  }

  @override
  Future<List<RoomZoneInventory>> getByZone(
    String zoneId, {
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        SELECT i.*, et.name AS equipment_type_name
          FROM room_zone_inventory i
          JOIN equipment_types et ON et.id = i.equipment_type_id
         WHERE i.zone_id = CAST(@zoneId AS uuid)
         ORDER BY et.name
      '''),
      parameters: {'zoneId': zoneId},
    );
    return result.map((row) => _fromRow(row.toColumnMap())).toList();
  }

  @override
  Future<List<RoomZoneInventory>> getByRoom(
    String roomId, {
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        SELECT i.*, et.name AS equipment_type_name
          FROM room_zone_inventory i
          JOIN equipment_types et ON et.id = i.equipment_type_id
         WHERE i.room_id = CAST(@roomId AS uuid)
         ORDER BY et.name
      '''),
      parameters: {'roomId': roomId},
    );
    return result.map((row) => _fromRow(row.toColumnMap())).toList();
  }

  @override
  Future<RoomZoneInventory?> getById(String id, {Session? session}) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        SELECT i.*, et.name AS equipment_type_name
          FROM room_zone_inventory i
          JOIN equipment_types et ON et.id = i.equipment_type_id
         WHERE i.id = CAST(@id AS uuid)
      '''),
      parameters: {'id': id},
    );
    if (result.isEmpty) return null;
    return _fromRow(result.first.toColumnMap());
  }

  @override
  Future<RoomZoneInventory?> findByType(
    String zoneId,
    String equipmentTypeId, {
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        SELECT i.*, et.name AS equipment_type_name
          FROM room_zone_inventory i
          JOIN equipment_types et ON et.id = i.equipment_type_id
         WHERE i.zone_id = CAST(@zoneId AS uuid)
           AND i.equipment_type_id = CAST(@typeId AS uuid)
      '''),
      parameters: {'zoneId': zoneId, 'typeId': equipmentTypeId},
    );
    if (result.isEmpty) return null;
    return _fromRow(result.first.toColumnMap());
  }

  @override
  Future<RoomZoneInventory?> findByRoomType(
    String roomId,
    String equipmentTypeId, {
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        SELECT i.*, et.name AS equipment_type_name
          FROM room_zone_inventory i
          JOIN equipment_types et ON et.id = i.equipment_type_id
         WHERE i.room_id = CAST(@roomId AS uuid)
           AND i.equipment_type_id = CAST(@typeId AS uuid)
      '''),
      parameters: {'roomId': roomId, 'typeId': equipmentTypeId},
    );
    if (result.isEmpty) return null;
    return _fromRow(result.first.toColumnMap());
  }

  @override
  Future<RoomZoneInventory> upsert({
    String? zoneId,
    String? roomId,
    required String equipmentTypeId,
    required int quantity,
    String? notes,
    String? userId,
    Session? session,
  }) async {
    final existing = zoneId != null
        ? await findByType(zoneId, equipmentTypeId, session: session)
        : await findByRoomType(roomId!, equipmentTypeId, session: session);
    if (existing != null) {
      return update(
        id: existing.id,
        quantity: quantity,
        notes: notes,
        userId: userId,
        session: session,
      );
    }

    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        INSERT INTO room_zone_inventory (
          zone_id, room_id, equipment_type_id, quantity, notes,
          created_by, updated_by
        ) VALUES (
          CAST(@zoneId AS uuid), CAST(@roomId AS uuid),
          CAST(@typeId AS uuid), @quantity, @notes,
          CAST(@userId AS uuid), CAST(@userId AS uuid)
        ) RETURNING id
      '''),
      parameters: {
        'zoneId': zoneId,
        'roomId': roomId,
        'typeId': equipmentTypeId,
        'quantity': quantity,
        'notes': notes,
        'userId': userId,
      },
    );
    return (await getById(result.first.first.toString(), session: session))!;
  }

  @override
  Future<RoomZoneInventory> update({
    required String id,
    required int quantity,
    String? notes,
    String? userId,
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    await conn.execute(
      Sql.named('''
        UPDATE room_zone_inventory SET
          quantity = @quantity,
          notes = @notes,
          updated_at = NOW(),
          updated_by = CAST(@userId AS uuid)
        WHERE id = CAST(@id AS uuid)
      '''),
      parameters: {
        'id': id,
        'quantity': quantity,
        'notes': notes,
        'userId': userId,
      },
    );
    return (await getById(id, session: session))!;
  }

  @override
  Future<void> delete(String id, {Session? session}) async {
    final conn = session ?? await _db.connection;
    await conn.execute(
      Sql.named('DELETE FROM room_zone_inventory WHERE id = CAST(@id AS uuid)'),
      parameters: {'id': id},
    );
  }

  @override
  Future<List<RoomZoneInventoryCheck>> getChecks(
    String zoneId, {
    Session? session,
  }) => _loadChecks(zoneId: zoneId, session: session);

  @override
  Future<List<RoomZoneInventoryCheck>> getRoomChecks(
    String roomId, {
    Session? session,
  }) => _loadChecks(roomId: roomId, session: session);

  Future<List<RoomZoneInventoryCheck>> _loadChecks({
    String? zoneId,
    String? roomId,
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final ownerColumn = zoneId != null ? 'zone_id' : 'room_id';
    final ownerId = zoneId ?? roomId;
    final result = await conn.execute(
      Sql.named('''
        SELECT c.id, c.zone_id, c.room_id, c.checked_by, c.checked_at, c.notes,
               u.first_name, u.last_name,
               i.equipment_type_id, et.name AS equipment_type_name,
               i.expected_quantity, i.actual_quantity,
               i.notes AS item_notes
          FROM room_zone_inventory_checks c
          LEFT JOIN users u ON u.id = c.checked_by
          LEFT JOIN room_zone_inventory_check_items i ON i.check_id = c.id
          LEFT JOIN equipment_types et ON et.id = i.equipment_type_id
         WHERE c.$ownerColumn = CAST(@ownerId AS uuid)
         ORDER BY c.checked_at DESC, et.name
      '''),
      parameters: {'ownerId': ownerId},
    );

    final checks = <String, RoomZoneInventoryCheck>{};
    final itemsByCheck = <String, List<RoomZoneInventoryCheckItem>>{};
    for (final row in result) {
      final map = row.toColumnMap();
      final id = map['id'].toString();
      final firstName = map['first_name']?.toString();
      final lastName = map['last_name']?.toString();
      final checkedByName = [
        firstName,
        lastName,
      ].whereType<String>().where((part) => part.isNotEmpty).join(' ');
      checks.putIfAbsent(
        id,
        () => RoomZoneInventoryCheck(
          id: id,
          zoneId: map['zone_id']?.toString(),
          roomId: map['room_id']?.toString(),
          checkedBy: map['checked_by']?.toString(),
          checkedByName: checkedByName.isEmpty ? null : checkedByName,
          checkedAt: map['checked_at'] as DateTime?,
          notes: map['notes']?.toString(),
          items: const [],
        ),
      );
      if (map['equipment_type_id'] != null) {
        itemsByCheck
            .putIfAbsent(id, () => [])
            .add(
              RoomZoneInventoryCheckItem(
                equipmentTypeId: map['equipment_type_id'].toString(),
                equipmentTypeName: map['equipment_type_name']?.toString(),
                expectedQuantity:
                    (map['expected_quantity'] as num?)?.toInt() ?? 0,
                actualQuantity: (map['actual_quantity'] as num?)?.toInt() ?? 0,
                notes: map['item_notes']?.toString(),
              ),
            );
      }
    }
    return [
      for (final check in checks.values)
        check.copyWith(items: itemsByCheck[check.id] ?? const []),
    ];
  }

  @override
  Future<String> insertCheck({
    String? zoneId,
    String? roomId,
    required String? userId,
    String? notes,
    required List<RoomZoneInventoryCheckItem> items,
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        INSERT INTO room_zone_inventory_checks (
          zone_id, room_id, checked_by, notes
        ) VALUES (
          CAST(@zoneId AS uuid), CAST(@roomId AS uuid),
          CAST(@userId AS uuid), @notes
        ) RETURNING id
      '''),
      parameters: {
        'zoneId': zoneId,
        'roomId': roomId,
        'userId': userId,
        'notes': notes,
      },
    );
    final checkId = result.first.first.toString();
    for (final item in items) {
      await conn.execute(
        Sql.named('''
          INSERT INTO room_zone_inventory_check_items (
            check_id, equipment_type_id, expected_quantity,
            actual_quantity, notes
          ) VALUES (
            CAST(@checkId AS uuid), CAST(@typeId AS uuid),
            @expected, @actual, @notes
          )
        '''),
        parameters: {
          'checkId': checkId,
          'typeId': item.equipmentTypeId,
          'expected': item.expectedQuantity,
          'actual': item.actualQuantity,
          'notes': item.notes,
        },
      );
    }
    return checkId;
  }
}
