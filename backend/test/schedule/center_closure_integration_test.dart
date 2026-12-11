import 'dart:io';

import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/schedule/models/center_closure_input.dart';
import 'package:fitman_backend/modules/schedule/models/schedule_inputs.dart';
import 'package:fitman_backend/modules/schedule/repositories/center_closure_repository.dart';
import 'package:fitman_backend/modules/schedule/repositories/training_slot_repository.dart';
import 'package:fitman_backend/modules/schedule/services/center_closure_service.dart';
import 'package:fitman_backend/modules/schedule/services/training_slot_service.dart';
import 'package:postgres/postgres.dart';
import 'package:test/test.dart';
import 'package:uuid/uuid.dart';

/// Интеграционные тесты разовых закрытий центра.
///
/// Проверяют: закрытие отменяет занятия и освобождает резервы, без отмены
/// занятия закрытие не создаётся, новое занятие в интервале закрытия
/// невозможно, отмена закрытия пишется в аудит.
///
/// Запуск:
///   RUN_DB_TESTS=true dart test test/schedule/center_closure_integration_test.dart
void main() {
  final enabled = Platform.environment['RUN_DB_TESTS'] == 'true';
  final skipReason = enabled
      ? null
      : 'Нужна тестовая БД: RUN_DB_TESTS=true dart test '
            'test/schedule/center_closure_integration_test.dart';

  late Connection connection;
  late _TestDatabase database;
  late TrainingSlotService slotService;
  late CenterClosureService closureService;
  late String actorId;
  late String trainerId;
  late String clientId;
  late String roomId;
  late String serviceId;
  late String purchaseId;
  late String slotId;
  final suffix = DateTime.now().microsecondsSinceEpoch.toString();

  // Уникальный год на запуск: тесты идут на общей БД, и активные закрытия
  // прошлых прогонов не должны пересекаться с новыми.
  final baseYear = 2050 + int.parse(suffix.substring(suffix.length - 3)) % 50;
  final base = DateTime.utc(baseYear, 3, 4, 5); // 10:00 в Екатеринбурге.

  AuditContext audit() => AuditContext(
    actorId: actorId,
    actorRole: 'admin',
    requestId: const Uuid().v4(),
  );

  Future<String> createLesson(DateTime start) async {
    final result = await slotService.createLessons(
      slotId,
      dates: [start],
      participants: [
        SlotParticipantInput(clientId: clientId, serviceId: purchaseId),
      ],
      durationMinutes: 60,
      audit: audit(),
    );
    expect(result.conflicts, isEmpty);
    return result.lessons.first['id'].toString();
  }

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
    // Тестовая БД общая: убираем закрытия прошлых прогонов, чтобы активные
    // интервалы не пересекались с новыми датами.
    await connection.execute(Sql.named('DELETE FROM center_closures'));
    final slotRepository = TrainingSlotRepository(database);
    slotService = TrainingSlotService(slotRepository, database);
    closureService = CenterClosureService(
      CenterClosureRepository(database),
      slotRepository,
      slotService,
      database,
    );

    actorId = const Uuid().v4();
    trainerId = const Uuid().v4();
    clientId = const Uuid().v4();
    roomId = const Uuid().v4();
    serviceId = const Uuid().v4();
    purchaseId = const Uuid().v4();
    slotId = const Uuid().v4();

    for (final (id, first, last, phone) in [
      (actorId, 'Админ', 'Закрытий', '5'),
      (trainerId, 'Тренер', 'Закрытий', '6'),
      (clientId, 'Клиент', 'Закрытий', '7'),
    ]) {
      await connection.execute(
        Sql.named('''
          INSERT INTO users (id, password_hash, phone, first_name, last_name)
          VALUES (@id, 'closure-test-hash', @phone, @first, @last)
        '''),
        parameters: {
          'id': id,
          'phone': '+7998$phone$suffix',
          'first': first,
          'last': last,
        },
      );
    }

    await connection.execute(
      Sql.named('''
        INSERT INTO rooms (id, name, type, max_capacity)
        VALUES (@id, @name, 1, 20)
      '''),
      parameters: {'id': roomId, 'name': 'Зал закрытий $suffix'},
    );

    for (var day = 1; day <= 7; day++) {
      await connection.execute(
        Sql.named('''
          INSERT INTO work_schedules (day_of_week, start_time, end_time, is_day_off)
          VALUES (@day, TIME '00:00', TIME '23:59', FALSE)
          ON CONFLICT (day_of_week) DO UPDATE
            SET start_time = TIME '00:00', end_time = TIME '23:59',
                is_day_off = FALSE, archived_at = NULL
        '''),
        parameters: {'day': day},
      );
      await connection.execute(
        Sql.named('''
          INSERT INTO room_schedules (
            room_id, day_of_week, is_working_day, open_time, close_time
          ) VALUES (@roomId, @day, TRUE, TIME '00:00', TIME '23:59')
          ON CONFLICT (room_id, day_of_week) DO UPDATE
            SET is_working_day = TRUE, open_time = TIME '00:00',
                close_time = TIME '23:59'
        '''),
        parameters: {'roomId': roomId, 'day': day},
      );
    }

    final serviceTypeId = const Uuid().v4();
    await connection.execute(
      Sql.named('''
        INSERT INTO service_types (id, code, title)
        VALUES (@id, @code, 'Тип услуг закрытий')
      '''),
      parameters: {'id': serviceTypeId, 'code': 'CLOSURE-$suffix'},
    );
    await connection.execute(
      Sql.named('''
        INSERT INTO services (
          id, code, name, service_type_id, usage_limit_mode, max_uses,
          duration_days, requires_medical_check
        ) VALUES (
          @id, @code, @name, CAST(@typeId AS uuid), 1, 10, 3650, FALSE
        )
      '''),
      parameters: {
        'id': serviceId,
        'code': 'CLOSURE-SVC-$suffix',
        'name': 'Услуга закрытий',
        'typeId': serviceTypeId,
      },
    );
    await connection.execute(
      Sql.named('''
        INSERT INTO service_purchases (
          id, client_id, service_id, status, total_uses, used_uses,
          purchase_date, activation_date, expiry_date, actual_expiry_date,
          payment_status, final_price
        ) VALUES (
          @id, CAST(@clientId AS uuid), CAST(@serviceId AS uuid), 1, 10, 0,
          NOW(), NOW(), NOW() + INTERVAL '36500 days',
          NOW() + INTERVAL '36500 days', 1, 0
        )
      '''),
      parameters: {
        'id': purchaseId,
        'clientId': clientId,
        'serviceId': serviceId,
      },
    );

    await connection.execute(
      Sql.named('''
        INSERT INTO training_slots (
          id, format, trainer_id, venue_type, room_id,
          capacity_min, capacity_max, duration_minutes, created_by, updated_by
        ) VALUES (
          @id, 1, CAST(@trainerId AS uuid), 1, CAST(@roomId AS uuid),
          1, 1, 60, CAST(@actorId AS uuid), CAST(@actorId AS uuid)
        )
      '''),
      parameters: {
        'id': slotId,
        'trainerId': trainerId,
        'roomId': roomId,
        'actorId': actorId,
      },
    );
  });

  tearDownAll(() async {
    if (!enabled) return;
    await connection.close();
  });

  group('Закрытия центра', skip: skipReason, () {
    test('предпросмотр показывает занятия в интервале', () async {
      final lessonId = await createLesson(base.add(const Duration(days: 30)));
      final startsAt = base
          .add(const Duration(days: 30))
          .subtract(const Duration(hours: 1));
      final endsAt = startsAt.add(const Duration(hours: 4));
      final lessons = await closureService.preview(startsAt, endsAt);
      expect(lessons.any((lesson) => lesson['id'] == lessonId), isTrue);
    });

    test('закрытие без занятий создаётся без отмен', () async {
      final startsAt = base.add(const Duration(days: 45));
      final endsAt = startsAt.add(const Duration(hours: 6));
      final result = await closureService.create(
        CenterClosureInput(
          kind: CenterClosureKind.technical,
          title: null,
          reason: 'Техзакрытие без занятий $suffix',
          startsAt: startsAt,
          endsAt: endsAt,
        ),
        audit(),
      );

      expect(result.cancelledLessons, isEmpty);
      expect(result.closure['title'], 'Техническое закрытие');
      final rows = await connection.execute(
        Sql.named(
          'SELECT count(*)::int FROM center_closures WHERE reason = @reason',
        ),
        parameters: {'reason': 'Техзакрытие без занятий $suffix'},
      );
      expect((rows.first[0] as num).toInt(), 1);
    });

    test('закрытие отменяет занятия и освобождает резерв', () async {
      final startsAt = base.add(const Duration(days: 31));
      final endsAt = startsAt.add(const Duration(hours: 6));
      final lessonId = await createLesson(
        startsAt.add(const Duration(hours: 1)),
      );

      final context = audit();
      final result = await closureService.create(
        CenterClosureInput(
          kind: CenterClosureKind.holiday,
          title: 'Внезапный праздник',
          reason: 'Распоряжение администрации',
          startsAt: startsAt,
          endsAt: endsAt,
        ),
        context,
      );

      expect(result.closure, isNotNull);
      expect(result.cancelledLessons, hasLength(1));

      final lessonRows = await connection.execute(
        Sql.named('''
          SELECT complete, cancel_reason, closure_id
          FROM lessons WHERE id = CAST(@id AS uuid)
        '''),
        parameters: {'id': lessonId},
      );
      final lesson = lessonRows.first;
      expect((lesson[0] as num).toInt(), 2);
      expect(lesson[1].toString(), contains('Внезапный праздник'));
      expect(lesson[2].toString(), result.closure['id']);

      final usages = await connection.execute(
        Sql.named(
          'SELECT status FROM service_usages WHERE lesson_id = CAST(@id AS uuid)',
        ),
        parameters: {'id': lessonId},
      );
      expect((usages.first[0] as num).toInt(), 2);

      final events = await connection.execute(
        Sql.named('''
          SELECT reason FROM lesson_events
          WHERE lesson_id = CAST(@id AS uuid) AND event_type = 'cancel'
        '''),
        parameters: {'id': lessonId},
      );
      expect(events, hasLength(1));
      expect(
        events.first[0].toString(),
        contains('Распоряжение администрации'),
      );

      final auditRows = await connection.execute(
        Sql.named('''
          SELECT table_name, action FROM audit_log
          WHERE request_id = CAST(@id AS uuid)
          ORDER BY changed_at
        '''),
        parameters: {'id': context.requestId},
      );
      final pairs = auditRows.map((row) => '${row[0]}/${row[1]}').toList();
      expect(
        pairs,
        containsAll(<String>['lessons/UPDATE', 'center_closures/INSERT']),
      );
    });

    test('занятие в интервале закрытия отклоняется', () async {
      final startsAt = base.add(const Duration(days: 31));
      final result = await slotService.createLessons(
        slotId,
        dates: [startsAt.add(const Duration(hours: 1))],
        participants: [
          SlotParticipantInput(clientId: clientId, serviceId: purchaseId),
        ],
        durationMinutes: 60,
        audit: audit(),
      );
      expect(result.hasConflicts, isTrue);
      expect(
        result.conflicts.any(
          (conflict) =>
              conflict['kind'] == 'closure' && conflict['reason'] == 'holiday',
        ),
        isTrue,
      );
    });

    test('открытое закрытие действует до особого распоряжения', () async {
      final startsAt = base.add(const Duration(days: 60));
      final closure = await closureService.create(
        CenterClosureInput(
          kind: CenterClosureKind.suspension,
          title: null,
          reason: 'Деятельность приостановлена',
          startsAt: startsAt,
          endsAt: null,
        ),
        audit(),
      );
      expect(closure.closure['open_ended'], isTrue);

      final result = await slotService.createLessons(
        slotId,
        dates: [base.add(const Duration(days: 90))],
        participants: [
          SlotParticipantInput(clientId: clientId, serviceId: purchaseId),
        ],
        durationMinutes: 60,
        audit: audit(),
      );
      expect(
        result.conflicts.any(
          (conflict) =>
              conflict['kind'] == 'closure' &&
              conflict['reason'] == 'suspension',
        ),
        isTrue,
      );

      await closureService.cancel(
        closure.closure['id'].toString(),
        'Ограничения сняты',
        audit(),
      );
      final after = await slotService.createLessons(
        slotId,
        dates: [base.add(const Duration(days: 91))],
        participants: [
          SlotParticipantInput(clientId: clientId, serviceId: purchaseId),
        ],
        durationMinutes: 60,
        audit: audit(),
      );
      expect(after.conflicts, isEmpty);
    });

    test('восстановление занятий после снятия закрытия', () async {
      final startsAt = base.add(const Duration(days: 200));
      final endsAt = startsAt.add(const Duration(hours: 6));
      final lessonStart = startsAt.add(const Duration(hours: 1));
      final lessonId = await createLesson(lessonStart);
      final closure = await closureService.create(
        CenterClosureInput(
          kind: CenterClosureKind.holiday,
          title: 'Внеплановый выходной',
          reason: 'Распоряжение администрации',
          startsAt: startsAt,
          endsAt: endsAt,
        ),
        audit(),
      );
      final closureId = closure.closure['id'].toString();
      expect(closure.cancelledLessons, hasLength(1));

      // Пока закрытие действует, восстанавливать нечего.
      expect(
        () => closureService.previewRestore(closureId),
        throwsA(isA<ConflictException>()),
      );

      await closureService.cancel(closureId, 'Центр снова работает', audit());
      final preview = await closureService.previewRestore(closureId);
      final item = preview.firstWhere((row) => row['id'] == lessonId);
      expect(item['can_restore'], isTrue);
      expect(item['conflicts'], isEmpty);

      final context = audit();
      final result = await closureService.restore(
        closureId,
        lessonIds: [lessonId],
        comment: 'Занятия возвращены',
        audit: context,
      );
      expect(result['restored'], hasLength(1));
      expect(result['skipped'], isEmpty);

      final lessonRows = await connection.execute(
        Sql.named('''
          SELECT complete, restored_at, cancel_reason, cancel_reason_code
          FROM lessons WHERE id = CAST(@id AS uuid)
        '''),
        parameters: {'id': lessonId},
      );
      final lesson = lessonRows.first;
      expect((lesson[0] as num).toInt(), 0);
      expect(lesson[1], isNotNull);
      expect(lesson[2], isNull);
      expect(lesson[3], isNull);

      final usages = await connection.execute(
        Sql.named(
          'SELECT status FROM service_usages WHERE lesson_id = CAST(@id AS uuid)',
        ),
        parameters: {'id': lessonId},
      );
      expect((usages.first[0] as num).toInt(), 0);

      final events = await connection.execute(
        Sql.named('''
          SELECT reason FROM lesson_events
          WHERE lesson_id = CAST(@id AS uuid) AND event_type = 'restore'
        '''),
        parameters: {'id': lessonId},
      );
      expect(events, hasLength(1));
      expect(events.first[0].toString(), contains('Занятия возвращены'));

      final auditRows = await connection.execute(
        Sql.named('''
          SELECT table_name, action FROM audit_log
          WHERE request_id = CAST(@id AS uuid)
        '''),
        parameters: {'id': context.requestId},
      );
      expect(
        auditRows.map((row) => '${row[0]}/${row[1]}'),
        contains('lessons/UPDATE'),
      );

      final after = await closureService.previewRestore(closureId);
      expect(after, isEmpty);
    });

    test('восстановление пропускает занятие при конфликте', () async {
      final startsAt = base.add(const Duration(days: 210));
      final endsAt = startsAt.add(const Duration(hours: 6));
      final lessonStart = startsAt.add(const Duration(hours: 2));
      final lessonId = await createLesson(lessonStart);
      final closure = await closureService.create(
        CenterClosureInput(
          kind: CenterClosureKind.technical,
          title: null,
          reason: 'Техзакрытие на проверку',
          startsAt: startsAt,
          endsAt: endsAt,
        ),
        audit(),
      );
      final closureId = closure.closure['id'].toString();
      expect(closure.cancelledLessons, hasLength(1));
      await closureService.cancel(closureId, 'Проверка завершена', audit());

      // На то же время ставим новое занятие: старое уже некуда вернуть.
      final replacement = await slotService.createLessons(
        slotId,
        dates: [lessonStart],
        participants: [
          SlotParticipantInput(clientId: clientId, serviceId: purchaseId),
        ],
        durationMinutes: 60,
        audit: audit(),
      );
      expect(replacement.conflicts, isEmpty);

      final preview = await closureService.previewRestore(closureId);
      final item = preview.firstWhere((row) => row['id'] == lessonId);
      expect(item['can_restore'], isFalse);
      expect(item['conflicts'], isNotEmpty);

      final result = await closureService.restore(
        closureId,
        lessonIds: [lessonId],
        audit: audit(),
      );
      expect(result['restored'], isEmpty);
      expect(result['skipped'], hasLength(1));
    });

    test('повторная отмена закрытия отклоняется', () async {
      final startsAt = base.add(const Duration(days: 120));
      final closure = await closureService.create(
        CenterClosureInput(
          kind: CenterClosureKind.technical,
          title: null,
          reason: 'Авария',
          startsAt: startsAt,
          endsAt: startsAt.add(const Duration(hours: 3)),
        ),
        audit(),
      );
      final id = closure.closure['id'].toString();
      await closureService.cancel(id, 'Закрытие снято', audit());
      expect(
        () => closureService.cancel(id, 'Ещё раз', audit()),
        throwsA(isA<ConflictException>()),
      );
    });
  });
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
