import 'package:fitman_backend/config/database.dart';
import 'package:fitman_common/modules/rooms/room_zone_inventory.model.dart';
import 'package:postgres/postgres.dart';

/// Количественный инвентарь зон: коврики, степы, гантели и т. п.
abstract class RoomZoneInventoryRepository {
  Future<List<RoomZoneInventory>> getByZone(String zoneId, {Session? session});
  Future<RoomZoneInventory?> getById(String id, {Session? session});
  Future<RoomZoneInventory?> findByType(
    String zoneId,
    String equipmentTypeId, {
    Session? session,
  });
  Future<RoomZoneInventory> upsert({
    required String zoneId,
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
  Future<RoomZoneInventory> upsert({
    required String zoneId,
    required String equipmentTypeId,
    required int quantity,
    String? notes,
    String? userId,
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        INSERT INTO room_zone_inventory (
          zone_id, equipment_type_id, quantity, notes, created_by, updated_by
        ) VALUES (
          CAST(@zoneId AS uuid), CAST(@typeId AS uuid), @quantity, @notes,
          CAST(@userId AS uuid), CAST(@userId AS uuid)
        )
        ON CONFLICT (zone_id, equipment_type_id) DO UPDATE SET
          quantity = EXCLUDED.quantity,
          notes = EXCLUDED.notes,
          updated_at = NOW(),
          updated_by = EXCLUDED.updated_by
        RETURNING id
      '''),
      parameters: {
        'zoneId': zoneId,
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
}
