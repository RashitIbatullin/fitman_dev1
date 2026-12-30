import 'dart:io';

import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/audit/audit_service.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/equipment/repositories/equipment_booking.repository.dart';
import 'package:fitman_backend/modules/equipment/services/booking.service.dart';
import 'package:fitman_common/modules/equipment/booking/booking_status.enum.dart';
import 'package:fitman_common/modules/equipment/booking/equipment_booking.model.dart';
import 'package:postgres/postgres.dart';
import 'package:test/test.dart';

/// Брони оборудования на реальной БД: доступность, очередь и ТО.
void main() {
  final enabled = Platform.environment['RUN_DB_TESTS'] == 'true';
  final suffix = DateTime.now().microsecondsSinceEpoch.toString();
  final purposePrefix = 'Тест брони $suffix';

  late Database database;
  late BookingService service;
  late String adminId;
  late String itemId;
  String? maintenanceId;

  setUpAll(() async {
    if (!enabled) return;
    database = Database();
    final repository = EquipmentBookingRepositoryImpl(database);
    service = BookingServiceImpl(
      repository,
      database,
      auditService: const _NoopAuditService(),
    );
    final connection = await database.connection;
    final admins = await connection.execute(
      Sql.named('''
        SELECT u.id
        FROM users u
        WHERE EXISTS (
          SELECT 1 FROM user_roles ur
          JOIN roles r ON r.id = ur.role_id
          WHERE ur.user_id = u.id AND r.name = 'admin'
        )
        ORDER BY u.created_at
        LIMIT 1
      '''),
    );
    adminId = admins.first[0].toString();
    final items = await connection.execute(
      Sql.named('''
        SELECT i.id
        FROM equipment_items i
        WHERE i.bookable = true
          AND i.archived_at IS NULL
          AND i.status = 0
          AND NOT EXISTS (
            SELECT 1 FROM equipment_maintenance_history m
            WHERE m.equipment_item_id = i.id
              AND m.archived_at IS NULL
              AND m.status IN (0, 1, 2)
          )
          AND NOT EXISTS (
            SELECT 1 FROM equipment_bookings b
            WHERE b.equipment_item_id = i.id
              AND b.archived_at IS NULL
              AND b.status IN (0, 1)
              AND b.end_time > NOW()
          )
        ORDER BY i.inventory_number
        LIMIT 1
      '''),
    );
    itemId = items.first[0].toString();
  });

  tearDownAll(() async {
    if (!enabled) return;
    final connection = await database.connection;
    await connection.execute(
      Sql.named('''
        DELETE FROM equipment_bookings
        WHERE equipment_item_id = CAST(@itemId AS uuid)
          AND purpose LIKE @purpose
      '''),
      parameters: {'itemId': itemId, 'purpose': '$purposePrefix%'},
    );
    if (maintenanceId != null) {
      await connection.execute(
        Sql.named(
          'DELETE FROM equipment_maintenance_history '
          'WHERE id = CAST(@id AS uuid)',
        ),
        parameters: {'id': maintenanceId},
      );
    }
    await database.disconnect();
  });

  AuditContext audit() => AuditContext(actorId: adminId, actorRole: 'admin');

  EquipmentBooking draft({
    required String suffix,
    required DateTime start,
    required DateTime end,
    BookingStatus status = BookingStatus.confirmed,
  }) {
    return EquipmentBooking(
      equipmentItemId: itemId,
      bookedById: adminId,
      startTime: start,
      endTime: end,
      purpose: '$purposePrefix $suffix',
      status: status,
    );
  }

  test('создаёт бронь, ставит пересечение в очередь и поднимает её', () async {
    final start = DateTime.utc(2031, 2, 3, 4);
    final end = DateTime.utc(2031, 2, 3, 5);
    final first = await service.create(
      draft(suffix: 'A', start: start, end: end),
      audit: audit(),
    );
    expect(first.status, BookingStatus.confirmed);

    final secondDraft = draft(
      suffix: 'B',
      start: start.add(const Duration(minutes: 30)),
      end: end.add(const Duration(minutes: 30)),
    );
    final availability = await service.checkAvailability(
      equipmentItemId: itemId,
      startTime: secondDraft.startTime,
      endTime: secondDraft.endTime,
    );
    expect(availability.available, isFalse);
    expect(availability.canQueue, isTrue);
    expect(availability.conflicts, isNotEmpty);

    final queued = await service.create(
      secondDraft,
      allowQueue: true,
      audit: audit(),
    );
    expect(queued.status, BookingStatus.queued);
    expect(
      () => service.create(secondDraft, audit: audit()),
      throwsA(isA<ConflictException>()),
    );

    await service.cancel(first.id, audit: audit());
    final promoted = await service.getById(queued.id);
    expect(promoted.status, BookingStatus.confirmed);
    await service.cancel(queued.id, audit: audit());
  }, skip: enabled ? null : 'Нужна БД: RUN_DB_TESTS=true');

  test('завершает бронь и запрещает менять её после завершения', () async {
    final start = DateTime.utc(2031, 2, 4, 4);
    final end = DateTime.utc(2031, 2, 4, 5);
    final booking = await service.create(
      draft(suffix: 'complete', start: start, end: end),
      audit: audit(),
    );
    final completed = await service.complete(booking.id, audit: audit());
    expect(completed.status, BookingStatus.completed);
    expect(
      () => service.update(
        completed.copyWith(endTime: end.add(const Duration(hours: 1))),
        audit: audit(),
      ),
      throwsA(isA<ValidationException>()),
    );
  }, skip: enabled ? null : 'Нужна БД: RUN_DB_TESTS=true');

  test('активное ТО блокирует бронь даже без статуса оборудования', () async {
    final connection = await database.connection;
    final inserted = await connection.execute(
      Sql.named('''
        INSERT INTO equipment_maintenance_history (
          equipment_item_id, type, status, reported_problem,
          reported_by, started_at
        ) VALUES (
          CAST(@itemId AS uuid), 0, 0, @problem,
          CAST(@userId AS uuid), NOW()
        )
        RETURNING id
      '''),
      parameters: {
        'itemId': itemId,
        'userId': adminId,
        'problem': 'Тест блокировки брони $suffix',
      },
    );
    maintenanceId = inserted.first[0].toString();
    final start = DateTime.utc(2031, 2, 5, 4);
    final end = DateTime.utc(2031, 2, 5, 5);
    final availability = await service.checkAvailability(
      equipmentItemId: itemId,
      startTime: start,
      endTime: end,
    );
    expect(availability.available, isFalse);
    expect(availability.canQueue, isFalse);
    expect(
      availability.reasons.any((reason) => reason.contains('обслуживан')),
      isTrue,
    );
    expect(
      () => service.create(
        draft(suffix: 'maintenance', start: start, end: end),
        allowQueue: true,
        audit: audit(),
      ),
      throwsA(isA<ConflictException>()),
    );
  }, skip: enabled ? null : 'Нужна БД: RUN_DB_TESTS=true');
}

class _NoopAuditService extends AuditService {
  const _NoopAuditService();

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
  }) async {}
}
