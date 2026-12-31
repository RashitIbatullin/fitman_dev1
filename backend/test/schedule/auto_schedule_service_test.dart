import 'dart:io';

import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/audit/audit_service.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/modules/schedule/repositories/training_slot_repository.dart';
import 'package:fitman_backend/modules/schedule/services/auto_schedule_service.dart';
import 'package:fitman_backend/modules/schedule/services/training_slot_service.dart';
import 'package:postgres/postgres.dart';
import 'package:test/test.dart';

/// Авторасписание по предпочтениям на реальной БД.
void main() {
  final enabled = Platform.environment['RUN_DB_TESTS'] == 'true';
  final skipReason = enabled
      ? null
      : 'Нужна тестовая БД: RUN_DB_TESTS=true dart test '
          'test/schedule/auto_schedule_service_test.dart';
  final suffix = DateTime.now().microsecondsSinceEpoch.toString();

  late Database database;
  late AutoScheduleService service;
  late String actorId;
  late List<String> clientIds;

  setUpAll(() async {
    if (!enabled) return;
    database = Database();
    final repository = TrainingSlotRepository(database);
    final slotService = TrainingSlotService(
      repository,
      database,
      auditService: const _NoopAuditService(),
    );
    service = AutoScheduleService(database, slotService, repository);
    final connection = await database.connection;
    final actorRows = await connection.execute(
      Sql.named('''
        INSERT INTO users (
          password_hash, phone, first_name, last_name, created_at
        ) VALUES ('auto-test', @phone, 'Тест', 'Расписания', NOW())
        RETURNING id
      '''),
      parameters: {'phone': '+7999000$suffix'},
    );
    actorId = actorRows.first[0].toString();
    final roleRows = await connection.execute(
      Sql.named("SELECT id FROM roles WHERE name = 'client' LIMIT 1"),
    );
    final roleId = roleRows.first[0].toString();
    clientIds = [];
    for (var i = 0; i < 2; i++) {
      final rows = await connection.execute(
        Sql.named('''
          INSERT INTO users (
            password_hash, phone, first_name, last_name, created_at
          ) VALUES (
            'auto-test', @phone, @first, 'Авторасписания', @created
          )
          RETURNING id
        '''),
        parameters: {
          'phone': '+7999001$i$suffix',
          'first': 'Клиент $i',
          'created': DateTime.utc(2026, 1, 1 + i),
        },
      );
      final id = rows.first[0].toString();
      clientIds.add(id);
      await connection.execute(
        Sql.named('''
          INSERT INTO user_roles (user_id, role_id)
          VALUES (CAST(@userId AS uuid), CAST(@roleId AS uuid))
        '''),
        parameters: {'userId': id, 'roleId': roleId},
      );
      await connection.execute(
        Sql.named('''
          INSERT INTO client_profiles (user_id)
          VALUES (CAST(@userId AS uuid))
        '''),
        parameters: {'userId': id},
      );
      await connection.execute(
        Sql.named('''
          INSERT INTO client_schedule_preferences (
            client_id, day_of_week, preferred_start_time, preferred_end_time
          )
          SELECT CAST(@userId AS uuid), day, TIME '09:00', TIME '18:00'
          FROM generate_series(1, 7) AS day
        '''),
        parameters: {'userId': id},
      );
    }
  });

  tearDownAll(() async {
    if (!enabled) return;
    final connection = await database.connection;
    await connection.execute(
      Sql.named('''
        DELETE FROM lessons
        WHERE training_slot_id IN (
          SELECT id FROM training_slots WHERE created_by = CAST(@actor AS uuid)
        )
      '''),
      parameters: {'actor': actorId},
    );
    await connection.execute(
      Sql.named('''
        DELETE FROM training_slots WHERE created_by = CAST(@actor AS uuid)
      '''),
      parameters: {'actor': actorId},
    );
    for (final id in clientIds) {
      await connection.execute(
        Sql.named('''
          DELETE FROM client_schedule_preferences
          WHERE client_id = CAST(@id AS uuid)
        '''),
        parameters: {'id': id},
      );
      await connection.execute(
        Sql.named(
          'DELETE FROM client_profiles WHERE user_id = CAST(@id AS uuid)',
        ),
        parameters: {'id': id},
      );
      await connection.execute(
        Sql.named('DELETE FROM user_roles WHERE user_id = CAST(@id AS uuid)'),
        parameters: {'id': id},
      );
      await connection.execute(
        Sql.named('DELETE FROM users WHERE id = CAST(@id AS uuid)'),
        parameters: {'id': id},
      );
    }
    await connection.execute(
      Sql.named('DELETE FROM users WHERE id = CAST(@id AS uuid)'),
      parameters: {'id': actorId},
    );
    await database.disconnect();
  });

  test('подбирает слоты и занятия по предпочтениям', skip: skipReason, () async {
    final result = await service.build(
      startDate: '2032-03-01',
      endDate: '2032-03-07',
      sessionsPerWeek: 2,
      durationMinutes: 60,
      onlyUnscheduled: true,
      publish: false,
      clientIds: clientIds,
      audit: AuditContext(actorId: actorId, actorRole: 'admin'),
    );
    expect(result.clientsConsidered, 2);
    expect(result.clientsScheduled, 2);
    expect(result.slotsCreated, 4);
    expect(result.lessonsCreated, 4);

    final connection = await database.connection;
    final lessons = await connection.execute(
      Sql.named('''
        SELECT l.start_plan_at, l.trainer_id, l.room_id
        FROM lessons l
        JOIN lesson_participants lp ON lp.lesson_id = l.id
        WHERE lp.client_id = ANY(CAST(@clients AS uuid[]))
          AND l.start_plan_at >= '2032-03-01'::timestamptz
          AND l.start_plan_at < '2032-03-08'::timestamptz
      '''),
      parameters: {'clients': '{${clientIds.join(',')}}'},
    );
    expect(lessons.length, 4);
    expect(lessons.every((row) => row[1] != null && row[2] != null), isTrue);
  });

  test(
    'повторный запуск с фильтром занятых клиентов ничего не создаёт',
    skip: skipReason,
    () async {
      final result = await service.build(
        startDate: '2032-03-01',
        endDate: '2032-03-07',
        sessionsPerWeek: 2,
        durationMinutes: 60,
        onlyUnscheduled: true,
        publish: false,
        clientIds: clientIds,
        audit: AuditContext(actorId: actorId, actorRole: 'admin'),
      );
      expect(result.clientsConsidered, 0);
      expect(result.slotsCreated, 0);
    },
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
