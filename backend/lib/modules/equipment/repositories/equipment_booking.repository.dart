import 'package:fitman_backend/config/database.dart';
import 'package:fitman_common/modules/equipment/booking/booking_status.enum.dart';
import 'package:fitman_common/modules/equipment/booking/equipment_booking.model.dart';
import 'package:postgres/postgres.dart';

/// Доступ к броням оборудования и связанным проверкам доступности.
abstract class EquipmentBookingRepository {
  Future<List<EquipmentBooking>> getAll({
    String? equipmentItemId,
    Session? session,
  });

  Future<EquipmentBooking?> getById(String id, {Session? session});

  Future<EquipmentBooking> create(
    EquipmentBooking booking, {
    String? actorId,
    Session? session,
  });

  Future<EquipmentBooking> update(
    EquipmentBooking booking, {
    String? actorId,
    Session? session,
  });

  Future<void> setStatus(
    String id,
    BookingStatus status, {
    String? actorId,
    Session? session,
  });

  Future<List<EquipmentBooking>> findActiveConflicts({
    required String equipmentItemId,
    required DateTime start,
    required DateTime end,
    String? excludeBookingId,
    Session? session,
  });

  Future<List<EquipmentBooking>> getQueued({
    required String equipmentItemId,
    Session? session,
  });

  Future<List<Map<String, dynamic>>> findMaintenanceConflicts({
    required String equipmentItemId,
    required DateTime start,
    required DateTime end,
    Session? session,
  });

  Future<Map<String, dynamic>?> getItem(String id, {Session? session});
}

class EquipmentBookingRepositoryImpl implements EquipmentBookingRepository {
  EquipmentBookingRepositoryImpl(this._db);

  final Database _db;

  static const String _select = '''
    SELECT id, equipment_item_id, booked_by, start_time, end_time,
           lesson_id, training_group_id, purpose, status, notes,
           created_at, updated_at
    FROM equipment_bookings
  ''';

  EquipmentBooking _fromRow(ResultRow row) {
    final map = row.toColumnMap();
    final statusIndex = (map['status'] as num?)?.toInt() ?? 0;
    return EquipmentBooking(
      id: map['id'].toString(),
      equipmentItemId: map['equipment_item_id'].toString(),
      bookedById: map['booked_by'].toString(),
      startTime: map['start_time'] as DateTime,
      endTime: map['end_time'] as DateTime,
      lessonId: map['lesson_id']?.toString(),
      trainingGroupId: map['training_group_id']?.toString(),
      purpose: map['purpose'].toString(),
      status: statusIndex >= 0 && statusIndex < BookingStatus.values.length
          ? BookingStatus.values[statusIndex]
          : BookingStatus.confirmed,
      notes: map['notes']?.toString(),
      createdAt: map['created_at'] as DateTime?,
      updatedAt: map['updated_at'] as DateTime?,
    );
  }

  @override
  Future<List<EquipmentBooking>> getAll({
    String? equipmentItemId,
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final rows = await conn.execute(
      Sql.named('''
        $_select
        WHERE archived_at IS NULL
          ${equipmentItemId == null ? '' : 'AND equipment_item_id = CAST(@itemId AS uuid)'}
        ORDER BY CASE
                   WHEN status IN (0, 1, 4) THEN 0
                   ELSE 1
                 END,
                 start_time, created_at DESC
      '''),
      parameters: {if (equipmentItemId != null) 'itemId': equipmentItemId},
    );
    return [for (final row in rows) _fromRow(row)];
  }

  @override
  Future<EquipmentBooking?> getById(String id, {Session? session}) async {
    final conn = session ?? await _db.connection;
    final rows = await conn.execute(
      Sql.named('''
        $_select
        WHERE id = CAST(@id AS uuid) AND archived_at IS NULL
      '''),
      parameters: {'id': id},
    );
    return rows.isEmpty ? null : _fromRow(rows.first);
  }

  @override
  Future<EquipmentBooking> create(
    EquipmentBooking booking, {
    String? actorId,
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final rows = await conn.execute(
      Sql.named('''
        INSERT INTO equipment_bookings (
          equipment_item_id, booked_by, start_time, end_time, lesson_id,
          training_group_id, purpose, status, notes, created_by, updated_by
        ) VALUES (
          CAST(@itemId AS uuid), CAST(@bookedBy AS uuid),
          CAST(@startTime AS timestamptz), CAST(@endTime AS timestamptz),
          CAST(@lessonId AS uuid), CAST(@trainingGroupId AS uuid),
          @purpose, @status, @notes, CAST(@actorId AS uuid),
          CAST(@actorId AS uuid)
        )
        RETURNING *
      '''),
      parameters: {
        'itemId': booking.equipmentItemId,
        'bookedBy': booking.bookedById,
        'startTime': booking.startTime,
        'endTime': booking.endTime,
        'lessonId': booking.lessonId,
        'trainingGroupId': booking.trainingGroupId,
        'purpose': booking.purpose.trim(),
        'status': booking.status.index,
        'notes': booking.notes,
        'actorId': actorId ?? booking.bookedById,
      },
    );
    return _fromRow(rows.first);
  }

  @override
  Future<EquipmentBooking> update(
    EquipmentBooking booking, {
    String? actorId,
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final rows = await conn.execute(
      Sql.named('''
        UPDATE equipment_bookings
        SET start_time = CAST(@startTime AS timestamptz),
            end_time = CAST(@endTime AS timestamptz),
            lesson_id = CAST(@lessonId AS uuid),
            training_group_id = CAST(@trainingGroupId AS uuid),
            purpose = @purpose,
            status = @status,
            notes = @notes,
            updated_at = NOW(),
            updated_by = CAST(@actorId AS uuid)
        WHERE id = CAST(@id AS uuid)
          AND archived_at IS NULL
        RETURNING *
      '''),
      parameters: {
        'id': booking.id,
        'startTime': booking.startTime,
        'endTime': booking.endTime,
        'lessonId': booking.lessonId,
        'trainingGroupId': booking.trainingGroupId,
        'purpose': booking.purpose.trim(),
        'status': booking.status.index,
        'notes': booking.notes,
        'actorId': actorId ?? booking.bookedById,
      },
    );
    if (rows.isEmpty) {
      throw Exception('EquipmentBooking with id ${booking.id} not found');
    }
    return _fromRow(rows.first);
  }

  @override
  Future<void> setStatus(
    String id,
    BookingStatus status, {
    String? actorId,
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final rows = await conn.execute(
      Sql.named('''
        UPDATE equipment_bookings
        SET status = @status,
            updated_at = NOW(),
            updated_by = CAST(@actorId AS uuid)
        WHERE id = CAST(@id AS uuid)
          AND archived_at IS NULL
        RETURNING id
      '''),
      parameters: {'id': id, 'status': status.index, 'actorId': actorId},
    );
    if (rows.isEmpty) {
      throw Exception('EquipmentBooking with id $id not found');
    }
  }

  @override
  Future<List<EquipmentBooking>> findActiveConflicts({
    required String equipmentItemId,
    required DateTime start,
    required DateTime end,
    String? excludeBookingId,
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final rows = await conn.execute(
      Sql.named('''
        $_select
        WHERE equipment_item_id = CAST(@itemId AS uuid)
          AND archived_at IS NULL
          AND status IN (0, 1)
          AND start_time < CAST(@endTime AS timestamptz)
          AND end_time > CAST(@startTime AS timestamptz)
          ${excludeBookingId == null ? '' : 'AND id <> CAST(@excludeId AS uuid)'}
        ORDER BY start_time
      '''),
      parameters: {
        'itemId': equipmentItemId,
        'startTime': start,
        'endTime': end,
        if (excludeBookingId != null) 'excludeId': excludeBookingId,
      },
    );
    return [for (final row in rows) _fromRow(row)];
  }

  @override
  Future<List<EquipmentBooking>> getQueued({
    required String equipmentItemId,
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final rows = await conn.execute(
      Sql.named('''
        $_select
        WHERE equipment_item_id = CAST(@itemId AS uuid)
          AND archived_at IS NULL
          AND status = 4
        ORDER BY created_at, id
      '''),
      parameters: {'itemId': equipmentItemId},
    );
    return [for (final row in rows) _fromRow(row)];
  }

  @override
  Future<List<Map<String, dynamic>>> findMaintenanceConflicts({
    required String equipmentItemId,
    required DateTime start,
    required DateTime end,
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final rows = await conn.execute(
      Sql.named('''
        SELECT id, status, reported_problem, started_at, created_at,
               equipment_available_from
        FROM equipment_maintenance_history
        WHERE equipment_item_id = CAST(@itemId AS uuid)
          AND archived_at IS NULL
          AND status IN (0, 1, 2)
          AND COALESCE(started_at, created_at) < CAST(@endTime AS timestamptz)
          AND (
            equipment_available_from IS NULL
            OR equipment_available_from > CAST(@startTime AS timestamptz)
          )
        ORDER BY created_at
      '''),
      parameters: {
        'itemId': equipmentItemId,
        'startTime': start,
        'endTime': end,
      },
    );
    return [for (final row in rows) row.toColumnMap()];
  }

  @override
  Future<Map<String, dynamic>?> getItem(String id, {Session? session}) async {
    final conn = session ?? await _db.connection;
    final rows = await conn.execute(
      Sql.named('''
        SELECT id, inventory_number, status, bookable, archived_at
        FROM equipment_items
        WHERE id = CAST(@id AS uuid)
      '''),
      parameters: {'id': id},
    );
    if (rows.isEmpty) return null;
    return rows.first.toColumnMap();
  }
}
