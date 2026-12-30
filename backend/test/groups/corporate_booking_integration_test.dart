import 'dart:io';

import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/audit/audit_service.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/groups/services/corporate_booking_service.dart';
import 'package:fitman_backend/modules/schedule/repositories/training_slot_repository.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:postgres/postgres.dart';
import 'package:test/test.dart';

/// Корпоративная бронь на реальной БД: создание, конфликт и отмена.
void main() {
  final enabled = Platform.environment['RUN_DB_TESTS'] == 'true';
  final suffix = DateTime.now().microsecondsSinceEpoch.toString();

  late Database database;
  late CorporateBookingService service;
  late TrainingSlotRepository repository;
  late String companyId;
  late String roomId;
  late String adminId;
  late CorporateSlotBooking booking;

  setUpAll(() async {
    if (!enabled) return;
    database = Database();
    service = CorporateBookingService(
      database,
      auditService: const _NoopAuditService(),
    );
    repository = TrainingSlotRepository(database);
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
    final rooms = await connection.execute(
      Sql.named('''
        SELECT id FROM rooms
        WHERE archived_at IS NULL AND is_active = true
          AND max_capacity >= 2
        ORDER BY name
        LIMIT 1
      '''),
    );
    roomId = rooms.first[0].toString();
    final company = await connection.execute(
      Sql.named('''
        INSERT INTO partner_companies (name, description)
        VALUES (@name, 'Временная компания теста броней')
        RETURNING id
      '''),
      parameters: {'name': 'Тест корпоративной брони $suffix'},
    );
    companyId = company.first[0].toString();
    booking = CorporateSlotBooking(
      partnerCompanyId: companyId,
      roomId: roomId,
      title: 'Тестовая бронь $suffix',
      periodStart: DateTime(2030, 1, 2),
      periodEnd: DateTime(2030, 1, 30),
      weekdays: const [3],
      startHour: 9,
      startMinute: 0,
      durationMinutes: 60,
      capacity: 2,
      pricePerSession: 1000,
      paymentStatus: CorporateBookingPaymentStatus.paid,
    );
  });

  tearDownAll(() async {
    if (!enabled) return;
    final connection = await database.connection;
    await connection.execute(
      Sql.named('DELETE FROM partner_companies WHERE id = CAST(@id AS uuid)'),
      parameters: {'id': companyId},
    );
    await database.disconnect();
  });

  AuditContext audit() =>
      AuditContext(actorId: adminId, actorRole: 'admin', requestId: null);

  test(
    'создаёт бронь, проверяет конфликт, находит её занятию и отменяет',
    () async {
      final created = await service.create(booking, audit());
      expect(created.id, isNotNull);
      expect(created.roomName, isNotNull);
      expect(created.periodStart.year, 2030);
      final list = await service.list(partnerCompanyId: companyId);
      expect(list.length, 1);
      expect(list.first.id, created.id);
      expect(
        () => service.create(booking, audit()),
        throwsA(isA<ConflictException>()),
      );
      final connection = await database.connection;
      final conflicts = await repository.findConflicts(
        connection,
        slot: {'room_id': roomId},
        start: DateTime.utc(2030, 1, 2, 4),
        end: DateTime.utc(2030, 1, 2, 5),
        clientIds: const [],
      );
      expect(
        conflicts.any((item) => item['kind'] == 'corporate_booking'),
        isTrue,
      );
      final cancelled = await service.cancel(created.id!, audit());
      expect(cancelled.status, CorporateBookingStatus.cancelled);
    },
    skip: enabled ? null : 'Нужна БД: RUN_DB_TESTS=true',
  );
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
