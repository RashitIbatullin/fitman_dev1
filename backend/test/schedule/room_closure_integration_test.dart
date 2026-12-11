import 'dart:io';

import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/schedule/models/room_closure_input.dart';
import 'package:fitman_backend/modules/schedule/models/schedule_inputs.dart';
import 'package:fitman_backend/modules/schedule/repositories/room_closure_repository.dart';
import 'package:fitman_backend/modules/schedule/repositories/training_slot_repository.dart';
import 'package:fitman_backend/modules/schedule/services/room_closure_service.dart';
import 'package:fitman_backend/modules/schedule/services/training_slot_service.dart';
import 'package:postgres/postgres.dart';
import 'package:test/test.dart';
import 'package:uuid/uuid.dart';

/// Интеграционные тесты разовых закрытий помещений.
///
/// Проверяют: закрытие отменяет занятия только этого помещения, новое
/// занятие в закрытом помещении отклоняется, бессрочное закрытие действует
/// до отмены, повторная отмена отклоняется.
///
/// Запуск:
///   RUN_DB_TESTS=true dart test test/schedule/room_closure_integration_test.dart
void main() {
  final enabled = Platform.environment['RUN_DB_TESTS'] == 'true';
  final skipReason = enabled
      ? null
      : 'Нужна тестовая БД: RUN_DB_TESTS=true dart test '
            'test/schedule/room_closure_integration_test.dart';

  late Connection connection;
  late _TestDatabase database;
  late TrainingSlotService slotService;
  late RoomClosureService closureService;
  late String actorId;
  late String trainerId;
  late String clientId;
  late String roomAId;
  late String roomBId;
  late String slotAId;
  late String slotBId;
  late String purchaseId;
  final suffix = DateTime.now().microsecondsSinceEpoch.toString();

  // Уникальный год на запуск: тесты идут на общей БД, активные закрытия
  // прошлых прогонов не должны пересекаться с новыми.
  // Даты раньше центральных закрытий из соседнего тестового файла: тесты
  // идут параллельно, а бессрочное закрытие центра блокирует всё будущее.
  final baseYear = 2027 + int.parse(suffix.substring(suffix.length - 3)) % 10;
  final base = DateTime.utc(baseYear, 6, 1, 5); // 10:00 в Екатеринбурге.

  AuditContext audit() => AuditContext(
    actorId: actorId,
    actorRole: 'admin',
    requestId: const Uuid().v4(),
  );

  Future<String> createLesson(String slotId, DateTime start) async {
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
    await connection.execute(Sql.named('DELETE FROM room_closures'));
    final slotRepository = TrainingSlotRepository(database);
    slotService = TrainingSlotService(slotRepository, database);
    closureService = RoomClosureService(
      RoomClosureRepository(database),
      slotRepository,
      slotService,
      database,
    );

    actorId = const Uuid().v4();
    trainerId = const Uuid().v4();
    clientId = const Uuid().v4();
    roomAId = const Uuid().v4();
    roomBId = const Uuid().v4();
    slotAId = const Uuid().v4();
    slotBId = const Uuid().v4();

    for (final (id, first, last, phone) in [
      (actorId, 'Админ', 'Помещений', '8'),
      (trainerId, 'Тренер', 'Помещений', '9'),
      (clientId, 'Клиент', 'Помещений', '0'),
    ]) {
      await connection.execute(
        Sql.named('''
          INSERT INTO users (id, password_hash, phone, first_name, last_name)
          VALUES (@id, 'room-closure-test-hash', @phone, @first, @last)
        '''),
        parameters: {
          'id': id,
          'phone': '+7997$phone$suffix',
          'first': first,
          'last': last,
        },
      );
    }

    for (final (id, name) in [
      (roomAId, 'Зал А закрытий $suffix'),
      (roomBId, 'Зал Б закрытий $suffix'),
    ]) {
      await connection.execute(
        Sql.named('''
          INSERT INTO rooms (id, name, type, max_capacity)
          VALUES (@id, @name, 1, 20)
        '''),
        parameters: {'id': id, 'name': name},
      );
      for (var day = 1; day <= 7; day++) {
        await connection.execute(
          Sql.named('''
            INSERT INTO room_schedules (
              room_id, day_of_week, is_working_day, open_time, close_time
            ) VALUES (@roomId, @day, TRUE, TIME '00:00', TIME '23:59')
            ON CONFLICT (room_id, day_of_week) DO UPDATE
              SET is_working_day = TRUE, open_time = TIME '00:00',
                  close_time = TIME '23:59'
          '''),
          parameters: {'roomId': id, 'day': day},
        );
      }
    }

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
    }

    purchaseId = const Uuid().v4();
    final serviceId = const Uuid().v4();
    final serviceTypeId = const Uuid().v4();
    await connection.execute(
      Sql.named('''
        INSERT INTO service_types (id, code, title)
        VALUES (@id, @code, 'Тип услуг помещений')
      '''),
      parameters: {'id': serviceTypeId, 'code': 'ROOMCLOS-$suffix'},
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
        'code': 'ROOMCLOS-SVC-$suffix',
        'name': 'Услуга помещений',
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
          NOW(), NOW(), TIMESTAMPTZ '2200-01-01',
          TIMESTAMPTZ '2200-01-01', 1, 0
        )
      '''),
      parameters: {
        'id': purchaseId,
        'clientId': clientId,
        'serviceId': serviceId,
      },
    );

    for (final (slotId, roomId) in [(slotAId, roomAId), (slotBId, roomBId)]) {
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
    }
  });

  tearDownAll(() async {
    if (!enabled) return;
    await connection.close();
  });

  group('Закрытия помещений', skip: skipReason, () {
    test('предпросмотр показывает занятия только этого помещения', () async {
      final lessonA = await createLesson(
        slotAId,
        base.add(const Duration(days: 10)),
      );
      final lessonB = await createLesson(
        slotBId,
        base.add(const Duration(days: 10, hours: 3)),
      );

      final startsAt = base.add(const Duration(days: 10));
      final lessons = await closureService.preview(
        roomAId,
        startsAt,
        startsAt.add(const Duration(hours: 6)),
      );
      expect(lessons.any((lesson) => lesson['id'] == lessonA), isTrue);
      expect(lessons.any((lesson) => lesson['id'] == lessonB), isFalse);
    });

    test('закрытие помещения отменяет только его занятия', () async {
      final lessonA = await createLesson(
        slotAId,
        base.add(const Duration(days: 20, hours: 1)),
      );
      final lessonB = await createLesson(
        slotBId,
        base.add(const Duration(days: 22)),
      );

      final startsAt = base.add(const Duration(days: 20));
      final context = audit();
      final result = await closureService.create(
        RoomClosureInput(
          roomId: roomAId,
          kind: RoomClosureKind.technical,
          title: 'Ремонт зала А',
          reason: 'Замена покрытия',
          startsAt: startsAt,
          endsAt: startsAt.add(const Duration(days: 1)),
        ),
        context,
      );

      expect(result.cancelledLessons, hasLength(1));
      expect(result.cancelledLessons.first['id'], lessonA);

      final canceled = await connection.execute(
        Sql.named('''
          SELECT complete, room_closure_id, cancel_reason
          FROM lessons WHERE id = CAST(@id AS uuid)
        '''),
        parameters: {'id': lessonA},
      );
      expect((canceled.first[0] as num).toInt(), 2);
      expect(canceled.first[1].toString(), result.closure['id']);
      expect(canceled.first[2].toString(), contains('Ремонт зала А'));

      final untouched = await connection.execute(
        Sql.named('SELECT complete FROM lessons WHERE id = CAST(@id AS uuid)'),
        parameters: {'id': lessonB},
      );
      expect((untouched.first[0] as num).toInt(), 0);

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
        containsAll(<String>['lessons/UPDATE', 'room_closures/INSERT']),
      );
    });

    test('занятие в закрытом помещении отклоняется', () async {
      final result = await slotService.createLessons(
        slotAId,
        dates: [base.add(const Duration(days: 20, hours: 2))],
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
              conflict['kind'] == 'room_closure' &&
              conflict['reason'] == 'technical',
        ),
        isTrue,
      );
    });

    test('бессрочное закрытие действует до отмены', () async {
      final startsAt = base.add(const Duration(days: 40));
      final closure = await closureService.create(
        RoomClosureInput(
          roomId: roomAId,
          kind: RoomClosureKind.suspension,
          title: null,
          reason: 'Помещение выведено из эксплуатации',
          startsAt: startsAt,
          endsAt: null,
        ),
        audit(),
      );
      expect(closure.closure['open_ended'], isTrue);

      final blocked = await slotService.createLessons(
        slotAId,
        dates: [base.add(const Duration(days: 100))],
        participants: [
          SlotParticipantInput(clientId: clientId, serviceId: purchaseId),
        ],
        durationMinutes: 60,
        audit: audit(),
      );
      expect(
        blocked.conflicts.any(
          (conflict) =>
              conflict['kind'] == 'room_closure' &&
              conflict['reason'] == 'suspension',
        ),
        isTrue,
      );

      await closureService.cancel(
        closure.closure['id'].toString(),
        'Помещение снова в работе',
        audit(),
      );
      final after = await slotService.createLessons(
        slotAId,
        dates: [base.add(const Duration(days: 101))],
        participants: [
          SlotParticipantInput(clientId: clientId, serviceId: purchaseId),
        ],
        durationMinutes: 60,
        audit: audit(),
      );
      expect(after.conflicts, isEmpty);
    });

    test('восстановление занятий после снятия закрытия помещения', () async {
      final startsAt = base.add(const Duration(days: 150));
      final endsAt = startsAt.add(const Duration(hours: 5));
      final lessonStart = startsAt.add(const Duration(hours: 1));
      final lessonId = await createLesson(slotAId, lessonStart);
      final closure = await closureService.create(
        RoomClosureInput(
          roomId: roomAId,
          kind: RoomClosureKind.technical,
          title: null,
          reason: 'Ремонт завершён',
          startsAt: startsAt,
          endsAt: endsAt,
        ),
        audit(),
      );
      final closureId = closure.closure['id'].toString();
      expect(closure.cancelledLessons, hasLength(1));
      expect(
        () => closureService.previewRestore(closureId),
        throwsA(isA<ConflictException>()),
      );

      await closureService.cancel(closureId, 'Ремонт завершён', audit());
      final preview = await closureService.previewRestore(closureId);
      final item = preview.firstWhere((row) => row['id'] == lessonId);
      expect(item['can_restore'], isTrue);

      final context = audit();
      final result = await closureService.restore(
        closureId,
        lessonIds: [lessonId],
        comment: 'Помещение свободно',
        audit: context,
      );
      expect(result['restored'], hasLength(1));
      expect(result['skipped'], isEmpty);

      final lessonRows = await connection.execute(
        Sql.named('''
          SELECT complete, restored_at, cancel_reason
          FROM lessons WHERE id = CAST(@id AS uuid)
        '''),
        parameters: {'id': lessonId},
      );
      expect((lessonRows.first[0] as num).toInt(), 0);
      expect(lessonRows.first[1], isNotNull);
      expect(lessonRows.first[2], isNull);

      final events = await connection.execute(
        Sql.named('''
          SELECT reason FROM lesson_events
          WHERE lesson_id = CAST(@id AS uuid) AND event_type = 'restore'
        '''),
        parameters: {'id': lessonId},
      );
      expect(events, hasLength(1));

      final after = await closureService.previewRestore(closureId);
      expect(after, isEmpty);
    });

    test('повторная отмена закрытия помещения отклоняется', () async {
      final startsAt = base.add(const Duration(days: 60));
      final closure = await closureService.create(
        RoomClosureInput(
          roomId: roomAId,
          kind: RoomClosureKind.technical,
          title: null,
          reason: 'Авария',
          startsAt: startsAt,
          endsAt: startsAt.add(const Duration(hours: 3)),
        ),
        audit(),
      );
      final id = closure.closure['id'].toString();
      await closureService.cancel(id, 'Устранено', audit());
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
