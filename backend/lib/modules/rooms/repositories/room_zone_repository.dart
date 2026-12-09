import 'package:fitman_backend/config/database.dart';
import 'package:fitman_common/modules/rooms/room_zone.model.dart';
import 'package:postgres/postgres.dart';

/// Зоны внутри зала: кардио, функциональная, растяжка и т. п.
abstract class RoomZoneRepository {
  Future<List<RoomZone>> getByRoom(
    String roomId, {
    bool includeArchived = false,
    Session? session,
  });
  Future<RoomZone?> getById(String id, {Session? session});
  Future<RoomZone> create(
    RoomZone zone, {
    String? createdBy,
    Session? session,
  });
  Future<RoomZone> update(
    String id,
    RoomZone zone, {
    String? updatedBy,
    Session? session,
  });
  Future<void> archive(String id, String? userId, {Session? session});
  Future<bool> hasFutureLessons(String id, {Session? session});
}

class RoomZoneRepositoryImpl implements RoomZoneRepository {
  RoomZoneRepositoryImpl(this._db);

  final Database _db;

  RoomZone _zoneFromRow(Map<String, dynamic> row) {
    final sanitized = Map<String, dynamic>.from(row);
    for (final field in ['created_at', 'updated_at', 'archived_at']) {
      if (sanitized[field] is DateTime) {
        sanitized[field] = (sanitized[field] as DateTime).toIso8601String();
      }
    }
    for (final field in ['capacity', 'noise_level']) {
      if (sanitized[field] is String) {
        sanitized[field] = int.tryParse(sanitized[field] as String);
      }
    }
    if (sanitized['area'] is String) {
      sanitized['area'] = double.tryParse(sanitized['area'] as String);
    }
    return RoomZone.fromJson(sanitized);
  }

  @override
  Future<List<RoomZone>> getByRoom(
    String roomId, {
    bool includeArchived = false,
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        SELECT id, room_id, name, zone_type, capacity, area, noise_level,
               is_active, created_at, updated_at, archived_at
        FROM room_zones
        WHERE room_id = CAST(@roomId AS uuid)
          ${includeArchived ? '' : 'AND archived_at IS NULL'}
        ORDER BY name
      '''),
      parameters: {'roomId': roomId},
    );
    return result
        .map((row) => _zoneFromRow(row.toColumnMap()))
        .toList(growable: false);
  }

  @override
  Future<RoomZone?> getById(String id, {Session? session}) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        SELECT id, room_id, name, zone_type, capacity, area, noise_level,
               is_active, created_at, updated_at, archived_at
        FROM room_zones
        WHERE id = CAST(@id AS uuid)
      '''),
      parameters: {'id': id},
    );
    if (result.isEmpty) return null;
    return _zoneFromRow(result.first.toColumnMap());
  }

  @override
  Future<RoomZone> create(
    RoomZone zone, {
    String? createdBy,
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        INSERT INTO room_zones (
          room_id, name, zone_type, capacity, area, noise_level, is_active,
          created_by, updated_by
        ) VALUES (
          CAST(@roomId AS uuid), @name, @zoneType, @capacity, @area,
          @noiseLevel, @isActive, CAST(@user AS uuid), CAST(@user AS uuid)
        )
        RETURNING id, room_id, name, zone_type, capacity, area, noise_level,
                  is_active, created_at, updated_at, archived_at
      '''),
      parameters: {
        'roomId': zone.roomId,
        'name': zone.name,
        'zoneType': zone.zoneType.value,
        'capacity': zone.capacity,
        'area': zone.area,
        'noiseLevel': zone.noiseLevel,
        'isActive': zone.isActive,
        'user': createdBy,
      },
    );
    return _zoneFromRow(result.first.toColumnMap());
  }

  @override
  Future<RoomZone> update(
    String id,
    RoomZone zone, {
    String? updatedBy,
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    await conn.execute(
      Sql.named('''
        UPDATE room_zones
           SET name = @name,
               zone_type = @zoneType,
               capacity = @capacity,
               area = @area,
               noise_level = @noiseLevel,
               is_active = @isActive,
               updated_at = NOW(),
               updated_by = CAST(@userId AS uuid)
         WHERE id = CAST(@id AS uuid)
      '''),
      parameters: {
        'id': id,
        'name': zone.name,
        'zoneType': zone.zoneType.value,
        'capacity': zone.capacity,
        'area': zone.area,
        'noiseLevel': zone.noiseLevel,
        'isActive': zone.isActive,
        'userId': updatedBy,
      },
    );
    final updated = await getById(id, session: session);
    if (updated == null) {
      throw StateError('Зона не найдена после изменения');
    }
    return updated;
  }

  @override
  Future<void> archive(
    String id,
    String? userId, {
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    await conn.execute(
      Sql.named('''
        UPDATE room_zones
           SET archived_at = NOW(),
               archived_by = CAST(@userId AS uuid),
               is_active = FALSE,
               updated_at = NOW()
         WHERE id = CAST(@id AS uuid)
      '''),
      parameters: {'id': id, 'userId': userId},
    );
  }

  @override
  Future<bool> hasFutureLessons(String id, {Session? session}) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        SELECT 1
        FROM lessons
        WHERE room_zone_id = CAST(@id AS uuid)
          AND archived_at IS NULL
          AND COALESCE(complete, 0) <> 2
          AND finish_plan_at > NOW()
        LIMIT 1
      '''),
      parameters: {'id': id},
    );
    return result.isNotEmpty;
  }
}
