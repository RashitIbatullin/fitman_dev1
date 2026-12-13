import 'dart:io';

import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/notifications/repositories/notification_repository.dart';
import 'package:fitman_backend/modules/notifications/services/notification_service.dart';
import 'package:fitman_backend/modules/schedule/models/schedule_inputs.dart';
import 'package:fitman_backend/modules/schedule/repositories/training_slot_repository.dart';
import 'package:fitman_backend/modules/schedule/repositories/schedule_repository.dart';
import 'package:fitman_backend/modules/schedule/services/training_slot_service.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:postgres/postgres.dart';
import 'package:test/test.dart';
import 'package:uuid/uuid.dart';

/// Интеграционные тесты расписания на реальной PostgreSQL.
///
/// Проверяют жизненный цикл слота и занятия: аудит в транзакции,
/// конфликты услуги, меддопуска и оборудования, отмену с освобождением
/// резерва, перенос и архивацию.
///
/// Запуск:
///   RUN_DB_TESTS=true dart test test/schedule/training_slot_integration_test.dart
///
/// Подготовка тестовой БД:
///   .\utils\init_db_test.ps1 -DbName fitman_schedule_test -Recreate
/// Параметры: TEST_DB_HOST, TEST_DB_PORT, TEST_DB_NAME, TEST_DB_USER,
/// TEST_DB_PASS.
void main() {
  final enabled = Platform.environment['RUN_DB_TESTS'] == 'true';
  final skipReason = enabled
      ? null
      : 'Нужна тестовая БД: RUN_DB_TESTS=true dart test '
            'test/schedule/training_slot_integration_test.dart';

  late Connection connection;
  late Connection connection2;
  late _TestDatabase database;
  late _TestDatabase database2;
  late TrainingSlotService service;
  late TrainingSlotService service2;
  late String actorId;
  late String trainerId;
  late String clientOneId;
  late String clientTwoId;
  late String roomId;
  late String equipmentTypeId;
  late String equipmentItemId;
  late String serviceNormalId;
  late String serviceMedicalId;
  late String purchaseNormalId;
  late String purchaseClientTwoNormalId;
  late String purchaseMedicalId;
  late String purchaseExhaustedId;
  final suffix = DateTime.now().microsecondsSinceEpoch.toString();

  final baseDate = DateTime.utc(2030, 1, 9, 5); // 10:00 в Екатеринбурге.

  AuditContext audit() => AuditContext(
    actorId: actorId,
    actorRole: 'admin',
    requestId: const Uuid().v4(),
  );

  Future<Map<String, dynamic>> createSlot({
    String? trainer,
    List<String> equipment = const [],
    List<EquipmentUsageInterval> intervals = const [],
    int format = 1,
    String? zoneId,
    int? capacityMax,
    int programMode = 1,
    int subgroupCount = 1,
  }) {
    return service.create(
      TrainingSlotInput(
        format: format,
        trainerId: trainer ?? trainerId,
        instructorId: null,
        venueType: 1,
        roomId: roomId,
        roomZoneId: zoneId,
        meetingPoint: null,
        locationNote: null,
        capacityMin: format == 1 ? 1 : 2,
        capacityMax: capacityMax ?? (format == 1 ? 1 : 4),
        durationMinutes: 60,
        groupId: null,
        planId: null,
        programMode: programMode,
        subgroupCount: subgroupCount,
        equipmentTypeIds: equipment,
        equipmentIntervals: intervals,
        schedule: const [],
      ),
      audit(),
    );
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
    service = TrainingSlotService(
      TrainingSlotRepository(database),
      database,
      notifications: NotificationService(NotificationRepositoryImpl(database)),
    );

    // Второе соединение нужно для проверки параллельного создания занятий:
    // advisory-блокировки работают только между разными транзакциями.
    connection2 = await Connection.open(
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
    database2 = _TestDatabase(connection2);
    service2 = TrainingSlotService(
      TrainingSlotRepository(database2),
      database2,
    );

    actorId = const Uuid().v4();
    trainerId = const Uuid().v4();
    clientOneId = const Uuid().v4();
    clientTwoId = const Uuid().v4();
    roomId = const Uuid().v4();
    equipmentTypeId = const Uuid().v4();
    equipmentItemId = const Uuid().v4();
    serviceNormalId = const Uuid().v4();
    serviceMedicalId = const Uuid().v4();
    purchaseNormalId = const Uuid().v4();
    purchaseClientTwoNormalId = const Uuid().v4();
    purchaseMedicalId = const Uuid().v4();
    purchaseExhaustedId = const Uuid().v4();

    for (final (id, first, last, phoneIndex) in [
      (actorId, 'Админ', 'Расписания', '1'),
      (trainerId, 'Тренер', 'Тестов', '2'),
      (clientOneId, 'Клиент', 'Первый', '3'),
      (clientTwoId, 'Клиент', 'Второй', '4'),
    ]) {
      await connection.execute(
        Sql.named('''
          INSERT INTO users (id, password_hash, phone, first_name, last_name)
          VALUES (@id, 'schedule-test-hash', @phone, @first, @last)
        '''),
        parameters: {
          'id': id,
          'phone': '+7999$phoneIndex$suffix',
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
      parameters: {'id': roomId, 'name': 'Зал расписания $suffix'},
    );

    await connection.execute(
      Sql.named('''
        INSERT INTO equipment_types (id, name, category, bookable)
        VALUES (@id, @name, 0, TRUE)
      '''),
      parameters: {'id': equipmentTypeId, 'name': 'Тип расписания $suffix'},
    );
    await connection.execute(
      Sql.named('''
        INSERT INTO equipment_items (
          id, type_id, inventory_number, status, room_id, bookable
        ) VALUES (@id, @typeId, @inventory, 0, @roomId, TRUE)
      '''),
      parameters: {
        'id': equipmentItemId,
        'typeId': equipmentTypeId,
        'inventory': 'INV-$suffix',
        'roomId': roomId,
      },
    );

    // Центр и помещение работают круглосуточно — проверки часов не мешают.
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

    await connection.execute(
      Sql.named('''
        INSERT INTO service_types (id, code, title)
        VALUES (@id, @code, 'Тип услуг расписания')
      '''),
      parameters: {'id': const Uuid().v4(), 'code': 'SCHED-$suffix'},
    );
    final serviceTypeId = (await connection.execute(
      Sql.named('SELECT id FROM service_types WHERE code = @code'),
      parameters: {'code': 'SCHED-$suffix'},
    )).first.first.toString();

    for (final (id, code, requiresMedical) in [
      (serviceNormalId, 'SCHED-NORMAL-$suffix', false),
      (serviceMedicalId, 'SCHED-MED-$suffix', true),
    ]) {
      await connection.execute(
        Sql.named('''
          INSERT INTO services (
            id, code, name, service_type_id, usage_limit_mode, max_uses,
            duration_days, requires_medical_check
          ) VALUES (
            @id, @code, @name, CAST(@typeId AS uuid), 1, 10, 365, @medical
          )
        '''),
        parameters: {
          'id': id,
          'code': code,
          'name': 'Услуга $code',
          'typeId': serviceTypeId,
          'medical': requiresMedical,
        },
      );
    }

    Future<void> insertPurchase({
      required String id,
      required String clientId,
      required String serviceId,
      required int totalUses,
      required int usedUses,
    }) {
      return connection.execute(
        Sql.named('''
          INSERT INTO service_purchases (
            id, client_id, service_id, status, total_uses, used_uses,
            purchase_date, activation_date, expiry_date, actual_expiry_date,
            payment_status, final_price
          ) VALUES (
            @id, CAST(@clientId AS uuid), CAST(@serviceId AS uuid), 1,
            @total, @used, NOW(), NOW(), NOW() + INTERVAL '3650 days',
            NOW() + INTERVAL '3650 days', 1, 0
          )
        '''),
        parameters: {
          'id': id,
          'clientId': clientId,
          'serviceId': serviceId,
          'total': totalUses,
          'used': usedUses,
        },
      );
    }

    await insertPurchase(
      id: purchaseNormalId,
      clientId: clientOneId,
      serviceId: serviceNormalId,
      totalUses: 10,
      usedUses: 0,
    );
    await insertPurchase(
      id: purchaseClientTwoNormalId,
      clientId: clientTwoId,
      serviceId: serviceNormalId,
      totalUses: 10,
      usedUses: 0,
    );
    await insertPurchase(
      id: purchaseMedicalId,
      clientId: clientTwoId,
      serviceId: serviceMedicalId,
      totalUses: 10,
      usedUses: 0,
    );
    await insertPurchase(
      id: purchaseExhaustedId,
      clientId: clientTwoId,
      serviceId: serviceNormalId,
      totalUses: 1,
      usedUses: 1,
    );
  });

  tearDownAll(() async {
    if (!enabled) return;
    await connection2.close();
    await connection.close();
  });

  group('Слоты: аудит и архивация', skip: skipReason, () {
    test('создание слота пишет аудит INSERT', () async {
      final context = audit();
      final slot = await service.create(
        TrainingSlotInput(
          format: 1,
          trainerId: trainerId,
          instructorId: null,
          venueType: 1,
          roomId: roomId,
          roomZoneId: null,
          meetingPoint: null,
          locationNote: null,
          capacityMin: 1,
          capacityMax: 1,
          durationMinutes: 45,
          groupId: null,
          planId: null,
          equipmentTypeIds: const [],
          schedule: const [
            SlotScheduleInput(
              dayOfWeek: 3,
              startTime: '10:00',
              endTime: '10:45',
            ),
          ],
        ),
        context,
      );

      expect(slot['id'], isNotEmpty);
      expect(slot['duration_minutes'], 45);
      final rows = await _auditRows(connection, context.requestId!);
      expect(rows, hasLength(1));
      expect(rows.first['table_name'], 'training_slots');
      expect(rows.first['action'], 'INSERT');
    });

    test('обновление слота пишет снимки до и после', () async {
      final slot = await createSlot();
      final context = audit();
      await service.update(
        slot['id'].toString(),
        TrainingSlotInput(
          format: 1,
          trainerId: trainerId,
          instructorId: null,
          venueType: 1,
          roomId: roomId,
          roomZoneId: null,
          meetingPoint: null,
          locationNote: null,
          capacityMin: 1,
          capacityMax: 1,
          durationMinutes: 90,
          groupId: null,
          planId: null,
          equipmentTypeIds: const [],
          schedule: const [],
        ),
        context,
      );

      final rows = await _auditRows(connection, context.requestId!);
      expect(rows, hasLength(1));
      expect(rows.first['action'], 'UPDATE');
      expect((rows.first['old_values'] as Map)['duration_minutes'], 60);
      expect((rows.first['new_values'] as Map)['duration_minutes'], 90);
    });

    test('слот с будущим занятием не архивируется', () async {
      final slot = await createSlot();
      await service.createLessons(
        slot['id'].toString(),
        dates: [baseDate],
        participants: [SlotParticipantInput(clientId: clientOneId)],
        durationMinutes: 60,
        audit: audit(),
      );

      expect(
        () => service.archive(slot['id'].toString(), 'Тест', audit()),
        throwsA(isA<ConflictException>()),
      );
    });
  });

  group('Занятия: проверки и жизненный цикл', skip: skipReason, () {
    test('исчерпанная услуга — конфликт service/exhausted', () async {
      final slot = await createSlot();
      final result = await service.createLessons(
        slot['id'].toString(),
        dates: [baseDate.add(const Duration(days: 1))],
        participants: [
          SlotParticipantInput(
            clientId: clientTwoId,
            serviceId: purchaseExhaustedId,
          ),
        ],
        audit: audit(),
      );

      expect(result.hasConflicts, isTrue);
      expect(
        result.conflicts.any(
          (conflict) =>
              conflict['kind'] == 'service' &&
              conflict['reason'] == 'exhausted',
        ),
        isTrue,
      );
    });

    test('без меддопуска — конфликт medical/no_clearance', () async {
      final slot = await createSlot();
      final result = await service.createLessons(
        slot['id'].toString(),
        dates: [baseDate.add(const Duration(days: 2))],
        participants: [
          SlotParticipantInput(
            clientId: clientTwoId,
            serviceId: purchaseMedicalId,
          ),
        ],
        audit: audit(),
      );

      expect(
        result.conflicts.any(
          (conflict) =>
              conflict['kind'] == 'medical' &&
              conflict['reason'] == 'no_clearance',
        ),
        isTrue,
      );
    });

    test('занятое оборудование — конфликт equipment/busy', () async {
      final slot = await createSlot(equipment: [equipmentTypeId]);
      await connection.execute(
        Sql.named('''
          INSERT INTO equipment_bookings (
            equipment_item_id, booked_by, start_time, end_time, purpose, status
          ) VALUES (
            CAST(@itemId AS uuid), CAST(@actorId AS uuid),
            CAST(@startAt AS timestamptz), CAST(@finishAt AS timestamptz),
            'Тест', 0
          )
        '''),
        parameters: {
          'itemId': equipmentItemId,
          'actorId': actorId,
          'startAt': baseDate.add(const Duration(days: 3)),
          'finishAt': baseDate.add(const Duration(days: 3, hours: 1)),
        },
      );

      final result = await service.createLessons(
        slot['id'].toString(),
        dates: [baseDate.add(const Duration(days: 3))],
        participants: [
          SlotParticipantInput(
            clientId: clientOneId,
            serviceId: purchaseNormalId,
          ),
        ],
        audit: audit(),
      );

      expect(
        result.conflicts.any(
          (conflict) =>
              conflict['kind'] == 'equipment' && conflict['reason'] == 'busy',
        ),
        isTrue,
      );
    });

    test('оборудование бронируется на интервал упражнения', () async {
      final slot = await createSlot(
        equipment: [equipmentTypeId],
        intervals: [
          EquipmentUsageInterval(
            equipmentTypeId: equipmentTypeId,
            offsetMinutes: 10,
            durationMinutes: 14,
          ),
        ],
      );
      final lessonStart = baseDate.add(const Duration(days: 4));
      final result = await service.createLessons(
        slot['id'].toString(),
        dates: [lessonStart],
        participants: [
          SlotParticipantInput(
            clientId: clientOneId,
            serviceId: purchaseNormalId,
          ),
        ],
        audit: audit(),
      );
      expect(result.conflicts, isEmpty);
      expect(result.lessons, hasLength(1));

      final lessonId = result.lessons.first['id'].toString();
      final bookings = await connection.execute(
        Sql.named('''
          SELECT start_time, end_time FROM equipment_bookings
           WHERE lesson_id = CAST(@lessonId AS uuid)
             AND status IN (0, 1)
        '''),
        parameters: {'lessonId': lessonId},
      );
      expect(bookings, hasLength(1));
      final booking = bookings.first.toColumnMap();
      expect(
        booking['start_time'],
        lessonStart.add(const Duration(minutes: 10)),
      );
      expect(booking['end_time'], lessonStart.add(const Duration(minutes: 24)));
    });

    test(
      'интервал оборудования не блокирует занятие вне своего времени',
      () async {
        final slot = await createSlot(
          equipment: [equipmentTypeId],
          intervals: [
            EquipmentUsageInterval(
              equipmentTypeId: equipmentTypeId,
              offsetMinutes: 10,
              durationMinutes: 14,
            ),
          ],
        );
        final day = baseDate.add(const Duration(days: 50));
        // Бронь другого занятия позже интервала 10–24 мин.
        await connection.execute(
          Sql.named('''
          INSERT INTO equipment_bookings (
            equipment_item_id, booked_by, start_time, end_time, purpose, status
          ) VALUES (
            CAST(@itemId AS uuid), CAST(@actorId AS uuid),
            CAST(@startAt AS timestamptz), CAST(@finishAt AS timestamptz),
            'Тест', 0
          )
        '''),
          parameters: {
            'itemId': equipmentItemId,
            'actorId': actorId,
            'startAt': day.add(const Duration(minutes: 30)),
            'finishAt': day.add(const Duration(minutes: 40)),
          },
        );
        final free = await service.createLessons(
          slot['id'].toString(),
          dates: [day],
          participants: [
            SlotParticipantInput(
              clientId: clientOneId,
              serviceId: purchaseNormalId,
            ),
          ],
          audit: audit(),
        );
        expect(free.conflicts, isEmpty);
        expect(free.lessons, hasLength(1));

        // Бронь внутри интервала 10–24 мин должна дать конфликт.
        final busyDay = baseDate.add(const Duration(days: 51));
        await connection.execute(
          Sql.named('''
          INSERT INTO equipment_bookings (
            equipment_item_id, booked_by, start_time, end_time, purpose, status
          ) VALUES (
            CAST(@itemId AS uuid), CAST(@actorId AS uuid),
            CAST(@startAt AS timestamptz), CAST(@finishAt AS timestamptz),
            'Тест', 0
          )
        '''),
          parameters: {
            'itemId': equipmentItemId,
            'actorId': actorId,
            'startAt': busyDay.add(const Duration(minutes: 15)),
            'finishAt': busyDay.add(const Duration(minutes: 20)),
          },
        );
        final busy = await service.createLessons(
          slot['id'].toString(),
          dates: [busyDay],
          participants: [
            SlotParticipantInput(
              clientId: clientOneId,
              serviceId: purchaseNormalId,
            ),
          ],
          audit: audit(),
        );
        expect(
          busy.conflicts.any((conflict) => conflict['kind'] == 'equipment'),
          isTrue,
        );
      },
    );

    test(
      'серия резервирует услугу и оборудование, отмена освобождает',
      () async {
        final slot = await createSlot(equipment: [equipmentTypeId]);
        final createContext = audit();
        final dates = [
          baseDate.add(const Duration(days: 10)),
          baseDate.add(const Duration(days: 11)),
        ];
        final result = await service.createLessons(
          slot['id'].toString(),
          dates: dates,
          participants: [
            SlotParticipantInput(
              clientId: clientOneId,
              serviceId: purchaseNormalId,
            ),
          ],
          durationMinutes: 60,
          audit: createContext,
        );
        expect(result.conflicts, isEmpty);
        expect(result.lessons, hasLength(2));

        // Лента занятий без фильтра дат: регрессия на nullable-параметры SQL.
        final listed = await service.lessons(slot['id'].toString());
        expect(listed, hasLength(2));

        final lessonId = result.lessons.first['id'].toString();
        final usages = await connection.execute(
          Sql.named('''
          SELECT status FROM service_usages
          WHERE lesson_id = CAST(@lessonId AS uuid)
        '''),
          parameters: {'lessonId': lessonId},
        );
        expect(usages, hasLength(1));
        expect((usages.first[0] as num).toInt(), 0);

        final bookings = await connection.execute(
          Sql.named('''
          SELECT status FROM equipment_bookings
          WHERE lesson_id = CAST(@lessonId AS uuid)
        '''),
          parameters: {'lessonId': lessonId},
        );
        expect(bookings, hasLength(1));

        final events = await connection.execute(
          Sql.named('''
          SELECT event_type FROM lesson_events
          WHERE lesson_id = CAST(@lessonId AS uuid)
        '''),
          parameters: {'lessonId': lessonId},
        );
        expect(events.map((row) => row[0]), contains('created'));

        final createAudit = await _auditRows(
          connection,
          createContext.requestId!,
        );
        expect(
          createAudit.where((row) => row['table_name'] == 'lessons'),
          hasLength(2),
        );

        expect(
          () => service.cancelLesson(
            lessonId,
            reasonCode: LessonCancelReasons.other,
            audit: audit(),
          ),
          throwsA(isA<ValidationException>()),
        );

        final cancelContext = audit();
        await service.publish(slot['id'].toString(), audit());
        final canceled = await service.cancelLesson(
          lessonId,
          reasonCode: LessonCancelReasons.clientIllness,
          comment: 'Клиент заболел',
          audit: cancelContext,
        );
        expect(canceled['status'], 'canceled');
        expect(canceled['cancel_reason'], 'Клиент заболел');
        expect(
          canceled['cancel_reason_code'],
          LessonCancelReasons.clientIllness,
        );
        expect(canceled['cancel_reason_title'], 'Болезнь клиента');

        final released = await connection.execute(
          Sql.named('''
          SELECT status FROM service_usages
          WHERE lesson_id = CAST(@lessonId AS uuid)
        '''),
          parameters: {'lessonId': lessonId},
        );
        expect((released.first[0] as num).toInt(), 2);

        final canceledBookings = await connection.execute(
          Sql.named('''
          SELECT status FROM equipment_bookings
          WHERE lesson_id = CAST(@lessonId AS uuid)
        '''),
          parameters: {'lessonId': lessonId},
        );
        expect((canceledBookings.first[0] as num).toInt(), 3);

        final cancelEvents = await connection.execute(
          Sql.named('''
          SELECT reason FROM lesson_events
          WHERE lesson_id = CAST(@lessonId AS uuid) AND event_type = 'cancel'
        '''),
          parameters: {'lessonId': lessonId},
        );
        expect(cancelEvents, hasLength(1));
        expect(cancelEvents.first[0], 'Клиент заболел');

        final cancelAudit = await _auditRows(
          connection,
          cancelContext.requestId!,
        );
        expect(cancelAudit, hasLength(1));
        expect(cancelAudit.first['action'], 'UPDATE');
        expect(cancelAudit.first['reason'], 'Болезнь клиента: Клиент заболел');
      },
    );

    test('завершение списывает услугу пришедшему', () async {
      final slot = await createSlot();
      final result = await service.createLessons(
        slot['id'].toString(),
        dates: [baseDate.add(const Duration(days: 15))],
        participants: [
          SlotParticipantInput(
            clientId: clientOneId,
            serviceId: purchaseNormalId,
          ),
        ],
        audit: audit(),
      );
      final lesson = result.lessons.single;
      final participantId = (lesson['participants'] as List).single['id']
          .toString();

      final completed = await service.completeLesson(
        lesson['id'].toString(),
        attendance: {participantId: 1},
        audit: audit(),
      );
      expect(completed['status'], 'completed');

      final usage = await connection.execute(
        Sql.named('''
          SELECT status FROM service_usages
          WHERE lesson_id = CAST(@lessonId AS uuid)
        '''),
        parameters: {'lessonId': lesson['id']},
      );
      expect((usage.single[0] as num).toInt(), 1);

      final purchase = await connection.execute(
        Sql.named('SELECT used_uses FROM service_purchases WHERE id = @id'),
        parameters: {'id': purchaseNormalId},
      );
      expect((purchase.single[0] as num).toInt(), 1);

      final event = await connection.execute(
        Sql.named('''
          SELECT event_type FROM lesson_events
          WHERE lesson_id = CAST(@lessonId AS uuid) AND event_type = 'complete'
        '''),
        parameters: {'lessonId': lesson['id']},
      );
      expect(event, hasLength(1));
    });

    test('завершение освобождает резерв отсутствовавшему', () async {
      final slot = await createSlot();
      final result = await service.createLessons(
        slot['id'].toString(),
        dates: [baseDate.add(const Duration(days: 16))],
        participants: [
          SlotParticipantInput(
            clientId: clientOneId,
            serviceId: purchaseNormalId,
          ),
        ],
        audit: audit(),
      );
      final lesson = result.lessons.single;
      final participantId = (lesson['participants'] as List).single['id']
          .toString();

      await service.completeLesson(
        lesson['id'].toString(),
        attendance: {participantId: 2},
        audit: audit(),
      );

      final usage = await connection.execute(
        Sql.named('''
          SELECT status FROM service_usages
          WHERE lesson_id = CAST(@lessonId AS uuid)
        '''),
        parameters: {'lessonId': lesson['id']},
      );
      expect((usage.single[0] as num).toInt(), 2);
    });

    test('удаление всех занятий черновика', () async {
      final slot = await createSlot();
      final result = await service.createLessons(
        slot['id'].toString(),
        dates: [
          baseDate.add(const Duration(days: 30)),
          baseDate.add(const Duration(days: 31)),
        ],
        participants: [SlotParticipantInput(clientId: clientOneId)],
        audit: audit(),
      );
      expect(result.lessons, hasLength(2));

      final count = await service.cancelAllLessons(
        slot['id'].toString(),
        comment: 'Перекраиваем черновик',
        audit: audit(),
      );
      expect(count, 2);

      final rows = await connection.execute(
        Sql.named('''
          SELECT complete FROM lessons
          WHERE training_slot_id = CAST(@slotId AS uuid)
        '''),
        parameters: {'slotId': slot['id']},
      );
      expect(rows, isEmpty);
    });

    test(
      'перенос на занятое время возвращает конфликт и не меняет занятие',
      () async {
        final slot = await createSlot();
        final result = await service.createLessons(
          slot['id'].toString(),
          dates: [
            baseDate.add(const Duration(days: 20)),
            baseDate.add(const Duration(days: 21)),
          ],
          participants: [
            SlotParticipantInput(
              clientId: clientOneId,
              serviceId: purchaseNormalId,
            ),
          ],
          audit: audit(),
        );
        final first = result.lessons[0];
        final second = result.lessons[1];

        final move = await service.rescheduleLesson(
          second['id'].toString(),
          startAt: DateTime.parse(first['start_plan_at'].toString()),
          audit: audit(),
        );

        expect(move.conflicts, isNotEmpty);
        expect(
          move.conflicts.any((conflict) => conflict['kind'] == 'trainer'),
          isTrue,
        );

        final stored = await service.lesson(second['id'].toString());
        expect(stored['start_plan_at'], second['start_plan_at']);
        final reschedules = await service.reschedules();
        expect(reschedules, isNotNull);
      },
    );
  });

  group('Зал: зоны, параллельность и вместимость', skip: skipReason, () {
    Future<String> createZone(String name) async {
      final id = const Uuid().v4();
      await connection.execute(
        Sql.named('''
          INSERT INTO room_zones (id, room_id, name, zone_type, capacity)
          VALUES (CAST(@id AS uuid), CAST(@roomId AS uuid), @name, 4, 10)
        '''),
        parameters: {'id': id, 'roomId': roomId, 'name': name},
      );
      return id;
    }

    Future<void> setRoomPolicy({
      required int parallel,
      required int capacity,
    }) async {
      await connection.execute(
        Sql.named('''
          UPDATE rooms
             SET max_parallel_lessons = @parallel,
                 max_capacity = @capacity,
                 max_occupancy_percent = 100,
                 area_per_person = NULL
           WHERE id = CAST(@roomId AS uuid)
        '''),
        parameters: {
          'parallel': parallel,
          'capacity': capacity,
          'roomId': roomId,
        },
      );
    }

    test('занятия в разных зонах не конфликтуют', () async {
      final zoneA = await createZone('Зона А $suffix');
      final zoneB = await createZone('Зона Б $suffix');
      await setRoomPolicy(parallel: 2, capacity: 20);

      final slotA = await createSlot(zoneId: zoneA);
      final slotB = await createSlot(trainer: actorId, zoneId: zoneB);
      final date = baseDate.add(const Duration(days: 30));

      final first = await service.createLessons(
        slotA['id'].toString(),
        dates: [date],
        participants: [SlotParticipantInput(clientId: clientOneId)],
        audit: audit(),
      );
      expect(first.hasConflicts, isFalse);

      final second = await service.createLessons(
        slotB['id'].toString(),
        dates: [date],
        participants: [SlotParticipantInput(clientId: clientTwoId)],
        audit: audit(),
      );
      expect(second.hasConflicts, isFalse);
    });

    test('занятие в той же зоне — конфликт zone', () async {
      final zoneA = await createZone('Зона В $suffix');
      await setRoomPolicy(parallel: 2, capacity: 20);

      final slotA = await createSlot(zoneId: zoneA);
      final slotB = await createSlot(trainer: actorId, zoneId: zoneA);
      final date = baseDate.add(const Duration(days: 31));

      await service.createLessons(
        slotA['id'].toString(),
        dates: [date],
        participants: [SlotParticipantInput(clientId: clientOneId)],
        audit: audit(),
      );
      final result = await service.createLessons(
        slotB['id'].toString(),
        dates: [date],
        participants: [SlotParticipantInput(clientId: clientTwoId)],
        audit: audit(),
      );
      expect(result.conflicts.any((c) => c['kind'] == 'zone'), isTrue);
    });

    test('превышение лимита занятий — конфликт room_limit', () async {
      final zoneA = await createZone('Зона Г $suffix');
      final zoneB = await createZone('Зона Д $suffix');
      await setRoomPolicy(parallel: 1, capacity: 20);

      final slotA = await createSlot(zoneId: zoneA);
      final slotB = await createSlot(trainer: actorId, zoneId: zoneB);
      final date = baseDate.add(const Duration(days: 32));

      await service.createLessons(
        slotA['id'].toString(),
        dates: [date],
        participants: [SlotParticipantInput(clientId: clientOneId)],
        audit: audit(),
      );
      final result = await service.createLessons(
        slotB['id'].toString(),
        dates: [date],
        participants: [SlotParticipantInput(clientId: clientTwoId)],
        audit: audit(),
      );
      expect(result.conflicts.any((c) => c['kind'] == 'room_limit'), isTrue);
    });

    test('превышение вместимости — конфликт room_capacity', () async {
      final zoneA = await createZone('Зона Е $suffix');
      final zoneB = await createZone('Зона Ж $suffix');
      final zoneC = await createZone('Зона З $suffix');
      await setRoomPolicy(parallel: 3, capacity: 2);

      final slotA = await createSlot(zoneId: zoneA);
      final slotB = await createSlot(trainer: actorId, zoneId: zoneB);
      final slotC = await createSlot(trainer: clientOneId, zoneId: zoneC);
      final date = baseDate.add(const Duration(days: 33));

      await service.createLessons(
        slotA['id'].toString(),
        dates: [date],
        participants: [SlotParticipantInput(clientId: clientOneId)],
        audit: audit(),
      );
      await service.createLessons(
        slotB['id'].toString(),
        dates: [date],
        participants: [SlotParticipantInput(clientId: clientTwoId)],
        audit: audit(),
      );
      final result = await service.createLessons(
        slotC['id'].toString(),
        dates: [date],
        participants: [SlotParticipantInput(clientId: actorId)],
        audit: audit(),
      );
      expect(result.conflicts.any((c) => c['kind'] == 'room_capacity'), isTrue);
    });

    test('занятие без зоны блокирует весь зал', () async {
      final zoneA = await createZone('Зона И $suffix');
      await setRoomPolicy(parallel: 3, capacity: 20);

      final zoneless = await createSlot();
      final zoned = await createSlot(trainer: actorId, zoneId: zoneA);
      final date = baseDate.add(const Duration(days: 34));

      await service.createLessons(
        zoneless['id'].toString(),
        dates: [date],
        participants: [SlotParticipantInput(clientId: clientOneId)],
        audit: audit(),
      );
      final result = await service.createLessons(
        zoned['id'].toString(),
        dates: [date],
        participants: [SlotParticipantInput(clientId: clientTwoId)],
        audit: audit(),
      );
      expect(result.conflicts.any((c) => c['kind'] == 'room'), isTrue);
    });
  });

  group('Мини-группа', skip: skipReason, () {
    test('до 6 человек и подгруппы распределяются по кругу', () async {
      final slot = await createSlot(
        format: 2,
        capacityMax: 6,
        subgroupCount: 2,
      );
      expect(slot['program_mode'], 1);
      expect(slot['subgroup_count'], 2);

      final result = await service.createLessons(
        slot['id'].toString(),
        dates: [baseDate.add(const Duration(days: 40))],
        participants: [
          SlotParticipantInput(clientId: clientOneId),
          SlotParticipantInput(clientId: clientTwoId),
          SlotParticipantInput(clientId: actorId),
        ],
        audit: audit(),
      );
      expect(result.hasConflicts, isFalse);
      final participants = (result.lessons.first['participants'] as List)
          .cast<Map>();
      expect(participants, hasLength(3));
      final subgroups = [
        for (final participant in participants) participant['subgroup'],
      ]..sort();
      expect(subgroups, [1, 1, 2]);
      expect(result.lessons.first['subgroup_count'], 2);
    });

    test('больше 6 человек — ошибка', () async {
      await expectLater(
        createSlot(format: 2, capacityMax: 7),
        throwsA(isA<ValidationException>()),
      );
    });

    test('каждый участник резервирует свою услугу', () async {
      final slot = await createSlot(format: 2, capacityMax: 4);
      await service.publish(slot['id'].toString(), audit());
      final result = await service.createLessons(
        slot['id'].toString(),
        dates: [baseDate.add(const Duration(days: 120))],
        participants: [
          SlotParticipantInput(
            clientId: clientOneId,
            serviceId: purchaseNormalId,
          ),
          SlotParticipantInput(
            clientId: clientTwoId,
            serviceId: purchaseClientTwoNormalId,
          ),
        ],
        audit: audit(),
      );
      expect(result.hasConflicts, isFalse);
      final lessonId = result.lessons.first['id'].toString();
      final usages = await connection.execute(
        Sql.named('''
          SELECT client_id, status FROM service_usages
           WHERE lesson_id = CAST(@lessonId AS uuid)
        '''),
        parameters: {'lessonId': lessonId},
      );
      expect(usages, hasLength(2));
      expect(usages.every((row) => (row[1] as num).toInt() == 0), isTrue);
    });

    test('общая программа сохраняется без шаблона плана', () async {
      final slot = await createSlot(format: 2, capacityMax: 4, programMode: 2);
      expect(slot['program_mode'], 2);
    });
  });

  group('Идемпотентность и блокировки', skip: skipReason, () {
    test('повторное создание серии не пишет дубль', () async {
      final slot = await createSlot();
      final date = baseDate.add(const Duration(days: 130));
      final first = await service.createLessons(
        slot['id'].toString(),
        dates: [date],
        participants: [SlotParticipantInput(clientId: clientOneId)],
        audit: audit(),
      );
      expect(first.hasConflicts, isFalse);
      final lessonId = first.lessons.single['id'];

      final second = await service.createLessons(
        slot['id'].toString(),
        dates: [date],
        participants: [SlotParticipantInput(clientId: clientOneId)],
        audit: audit(),
      );
      expect(second.hasConflicts, isFalse);
      expect(second.lessons, hasLength(1));
      expect(second.lessons.single['id'], lessonId);

      final count = await connection.execute(
        Sql.named('''
          SELECT COUNT(*)::int FROM lessons
           WHERE training_slot_id = CAST(@slotId AS uuid)
             AND start_plan_at = CAST(@startAt AS timestamptz)
             AND COALESCE(complete, 0) <> 2
        '''),
        parameters: {'slotId': slot['id'], 'startAt': date},
      );
      expect((count.first[0] as num).toInt(), 1);
    });

    test('то же время с другим клиентом — конфликт duplicate', () async {
      final slot = await createSlot();
      final date = baseDate.add(const Duration(days: 131));
      final first = await service.createLessons(
        slot['id'].toString(),
        dates: [date],
        participants: [SlotParticipantInput(clientId: clientOneId)],
        audit: audit(),
      );
      expect(first.hasConflicts, isFalse);

      final second = await service.createLessons(
        slot['id'].toString(),
        dates: [date],
        participants: [SlotParticipantInput(clientId: clientTwoId)],
        audit: audit(),
      );
      expect(second.hasConflicts, isTrue);
      expect(
        second.conflicts.any(
          (conflict) =>
              conflict['kind'] == 'duplicate' &&
              conflict['reason'] == 'already_exists',
        ),
        isTrue,
      );
      final count = await connection.execute(
        Sql.named('''
          SELECT COUNT(*)::int FROM lessons
           WHERE training_slot_id = CAST(@slotId AS uuid)
             AND start_plan_at = CAST(@startAt AS timestamptz)
             AND COALESCE(complete, 0) <> 2
        '''),
        parameters: {'slotId': slot['id'], 'startAt': date},
      );
      expect((count.first[0] as num).toInt(), 1);
    });

    test('параллельное создание на одно время не дублирует', () async {
      final slotA = await createSlot();
      final slotB = await createSlot();
      final date = baseDate.add(const Duration(days: 140));

      final results = await Future.wait([
        service.createLessons(
          slotA['id'].toString(),
          dates: [date],
          participants: [SlotParticipantInput(clientId: clientOneId)],
          audit: audit(),
        ),
        service2.createLessons(
          slotB['id'].toString(),
          dates: [date],
          participants: [SlotParticipantInput(clientId: clientTwoId)],
          audit: audit(),
        ),
      ]);

      final succeeded = results.where((result) => !result.hasConflicts).length;
      expect(succeeded, 1);
      final count = await connection.execute(
        Sql.named('''
          SELECT COUNT(*)::int FROM lessons
           WHERE trainer_id = CAST(@trainerId AS uuid)
             AND start_plan_at = CAST(@startAt AS timestamptz)
             AND COALESCE(complete, 0) <> 2
        '''),
        parameters: {'trainerId': trainerId, 'startAt': date},
      );
      expect((count.first[0] as num).toInt(), 1);
    });
  });

  group('Смена тренера слота', skip: skipReason, () {
    test('будущие занятия получают нового тренера', () async {
      final slot = await createSlot();
      final result = await service.createLessons(
        slot['id'].toString(),
        dates: [baseDate.add(const Duration(days: 70))],
        participants: [SlotParticipantInput(clientId: clientOneId)],
        audit: audit(),
      );
      final lessonId = result.lessons.first['id'].toString();

      await service.update(
        slot['id'].toString(),
        TrainingSlotInput(
          format: 1,
          trainerId: actorId,
          instructorId: null,
          venueType: 1,
          roomId: roomId,
          roomZoneId: null,
          meetingPoint: null,
          locationNote: null,
          capacityMin: 1,
          capacityMax: 1,
          durationMinutes: 60,
          groupId: null,
          planId: null,
          equipmentTypeIds: const [],
          schedule: const [],
        ),
        audit(),
      );

      final lesson = await service.lesson(lessonId);
      expect(lesson['trainer_id'], actorId);
    });
  });

  group('Статус слота', skip: skipReason, () {
    test('публикация проставляет published_at будущим занятиям', () async {
      final slot = await createSlot();
      final date = baseDate.add(const Duration(days: 62));
      final result = await service.createLessons(
        slot['id'].toString(),
        dates: [date],
        participants: [SlotParticipantInput(clientId: clientOneId)],
        audit: audit(),
      );
      expect(result.lessons.first['published_at'], isNull);
      final lessonId = result.lessons.first['id'].toString();

      final published = await service.publish(slot['id'].toString(), audit());
      expect(published['status'], 2);
      final lessons = await service.lessons(slot['id'].toString());
      expect(lessons.first['published_at'], isNotNull);

      final notifications = await _notificationRows(
        connection,
        clientOneId,
        lessonId: lessonId,
      );
      expect(notifications, isNotEmpty);
      expect(notifications.first['type'], 'lesson_scheduled');
    });

    test('снять с публикации с будущими занятиями нельзя', () async {
      final slot = await createSlot();
      await service.publish(slot['id'].toString(), audit());
      await service.createLessons(
        slot['id'].toString(),
        dates: [baseDate.add(const Duration(days: 63))],
        participants: [SlotParticipantInput(clientId: clientOneId)],
        audit: audit(),
      );

      await expectLater(
        service.unpublish(slot['id'].toString(), audit()),
        throwsA(isA<ConflictException>()),
      );
    });

    test('отменить все занятия можно только в черновике', () async {
      final slot = await createSlot();
      await service.publish(slot['id'].toString(), audit());
      await service.createLessons(
        slot['id'].toString(),
        dates: [baseDate.add(const Duration(days: 64))],
        participants: [SlotParticipantInput(clientId: clientOneId)],
        audit: audit(),
      );

      await expectLater(
        service.cancelAllLessons(
          slot['id'].toString(),
          comment: 'Тест',
          audit: audit(),
        ),
        throwsA(isA<ConflictException>()),
      );
    });
  });

  group('Моё расписание', skip: skipReason, () {
    test('второй участник мини-группы видит занятие', () async {
      final slot = await createSlot(format: 2, capacityMax: 4);
      await service.publish(slot['id'].toString(), audit());
      final date = baseDate.add(const Duration(days: 71));
      await service.createLessons(
        slot['id'].toString(),
        dates: [date],
        participants: [
          SlotParticipantInput(clientId: clientOneId),
          SlotParticipantInput(clientId: clientTwoId),
        ],
        audit: audit(),
      );

      final schedule = await ScheduleRepositoryImpl(database)
          .getScheduleForUser(
            clientTwoId,
            onlyPublished: true,
            from: date,
            to: date.add(const Duration(hours: 1)),
          );
      expect(schedule, hasLength(1));
      expect(schedule.first['format'], 2);
      expect((schedule.first['participant_names'] as List).length, 2);
      expect(schedule.first['participants_count'], 2);
      expect(schedule.first['client_name'], isNotNull);
    });

    test('перенос возвращает причину и старое время в расписании', () async {
      final slot = await createSlot();
      await service.publish(slot['id'].toString(), audit());
      final date = baseDate.add(const Duration(days: 102));
      final created = await service.createLessons(
        slot['id'].toString(),
        dates: [date],
        participants: [SlotParticipantInput(clientId: clientOneId)],
        audit: audit(),
      );
      final lessonId = created.lessons.first['id'].toString();
      final movedTo = date.add(const Duration(hours: 2));
      final result = await service.rescheduleLesson(
        lessonId,
        startAt: movedTo,
        durationMinutes: 60,
        reasonCode: LessonRescheduleReasons.admin,
        comment: 'Согласовано с клиентом',
        audit: audit(),
      );
      expect(result.conflicts, isEmpty);

      final schedule = await ScheduleRepositoryImpl(database)
          .getScheduleForUser(
            clientOneId,
            onlyPublished: true,
            from: movedTo,
            to: movedTo.add(const Duration(hours: 1)),
          );
      expect(schedule, hasLength(1));
      expect(schedule.first['reschedule_reason'], 'Согласовано с клиентом');
      expect(schedule.first['rescheduled_from'], isNotNull);
      expect(schedule.first['is_draft'], isFalse);
    });

    test('черновик не виден клиенту, но виден тренеру', () async {
      final slot = await createSlot();
      final date = baseDate.add(const Duration(days: 72));
      await service.createLessons(
        slot['id'].toString(),
        dates: [date],
        participants: [SlotParticipantInput(clientId: clientOneId)],
        audit: audit(),
      );

      final repository = ScheduleRepositoryImpl(database);
      final forClient = await repository.getScheduleForUser(
        clientOneId,
        onlyPublished: true,
        from: date,
        to: date.add(const Duration(hours: 1)),
      );
      expect(forClient, isEmpty);

      final forTrainer = await repository.getScheduleForUser(
        trainerId,
        onlyPublished: false,
        from: date,
        to: date.add(const Duration(hours: 1)),
      );
      expect(forTrainer, hasLength(1));
      expect(forTrainer.first['is_draft'], isTrue);
    });
  });

  group('Применение расписания', skip: skipReason, () {
    test('меняет время, но сохраняет даты занятий', () async {
      final slot = await service.create(
        TrainingSlotInput(
          format: 1,
          trainerId: trainerId,
          instructorId: null,
          venueType: 1,
          roomId: roomId,
          roomZoneId: null,
          meetingPoint: null,
          locationNote: null,
          capacityMin: 1,
          capacityMax: 1,
          durationMinutes: 60,
          groupId: null,
          planId: null,
          equipmentTypeIds: const [],
          schedule: const [
            SlotScheduleInput(
              dayOfWeek: 1,
              startTime: '10:00',
              endTime: '11:00',
            ),
          ],
        ),
        audit(),
      );
      final dates = [
        DateTime.utc(2030, 1, 7, 5), // понедельник, 10:00 центра
        DateTime.utc(2030, 1, 14, 5),
      ];
      await service.createLessons(
        slot['id'].toString(),
        dates: dates,
        participants: [SlotParticipantInput(clientId: clientOneId)],
        audit: audit(),
      );

      await service.update(
        slot['id'].toString(),
        TrainingSlotInput(
          format: 1,
          trainerId: trainerId,
          instructorId: null,
          venueType: 1,
          roomId: roomId,
          roomZoneId: null,
          meetingPoint: null,
          locationNote: null,
          capacityMin: 1,
          capacityMax: 1,
          durationMinutes: 60,
          groupId: null,
          planId: null,
          equipmentTypeIds: const [],
          schedule: const [
            SlotScheduleInput(
              dayOfWeek: 1,
              startTime: '12:00',
              endTime: '13:00',
            ),
          ],
        ),
        audit(),
      );

      final result = await service.applySchedule(
        slot['id'].toString(),
        audit: audit(),
      );
      expect(result.moved, 2);
      expect(result.conflicts, isEmpty);

      final lessons = await service.lessons(slot['id'].toString());
      final localStarts = [
        for (final lesson in lessons)
          DateTime.parse(
            lesson['start_plan_at'].toString(),
          ).toUtc().add(const Duration(hours: 5)),
      ];
      expect(localStarts.map((date) => date.hour), [12, 12]);
      expect(localStarts.map((date) => date.day), [7, 14]);
    });
  });

  group('Буфер между занятиями', skip: skipReason, () {
    test('занятие через 5 минут при буфере 10 — конфликт', () async {
      await connection.execute(
        'UPDATE center_settings SET buffer_minutes = 10',
      );
      try {
        final slot = await createSlot();
        final first = baseDate.add(const Duration(days: 103));
        await service.createLessons(
          slot['id'].toString(),
          dates: [first],
          participants: [SlotParticipantInput(clientId: clientOneId)],
          audit: audit(),
        );
        final result = await service.createLessons(
          slot['id'].toString(),
          dates: [first.add(const Duration(minutes: 65))],
          participants: [SlotParticipantInput(clientId: clientTwoId)],
          audit: audit(),
        );
        expect(result.conflicts, isNotEmpty);
      } finally {
        await connection.execute(
          'UPDATE center_settings SET buffer_minutes = 0',
        );
      }
    });
  });

  group('Уведомления', skip: skipReason, () {
    test('автор создания занятия тоже получает уведомление', () async {
      final slot = await createSlot();
      await service.publish(slot['id'].toString(), audit());
      final result = await service.createLessons(
        slot['id'].toString(),
        dates: [baseDate.add(const Duration(days: 100))],
        participants: [SlotParticipantInput(clientId: clientOneId)],
        audit: AuditContext(
          actorId: actorId,
          actorRole: 'manager',
          requestId: const Uuid().v4(),
        ),
      );
      final rows = await _notificationRows(
        connection,
        actorId,
        lessonId: result.lessons.first['id'].toString(),
      );
      expect(
        rows.where((row) => row['type'] == 'lesson_scheduled'),
        hasLength(1),
      );
    });

    test('автор отмены не получает уведомление о своём действии', () async {
      final slot = await createSlot();
      await service.publish(slot['id'].toString(), audit());
      final result = await service.createLessons(
        slot['id'].toString(),
        dates: [baseDate.add(const Duration(days: 101))],
        participants: [SlotParticipantInput(clientId: clientOneId)],
        audit: audit(),
      );
      final lessonId = result.lessons.first['id'].toString();
      await service.cancelLesson(
        lessonId,
        reasonCode: LessonCancelReasons.admin,
        audit: AuditContext(
          actorId: trainerId,
          actorRole: 'trainer',
          requestId: const Uuid().v4(),
        ),
      );

      final ownRows = (await _notificationRows(
        connection,
        trainerId,
        lessonId: lessonId,
      )).where((row) => row['type'] == 'lesson_cancelled');
      expect(ownRows, isEmpty);

      final clientRows = (await _notificationRows(
        connection,
        clientOneId,
        lessonId: lessonId,
      )).where((row) => row['type'] == 'lesson_cancelled');
      expect(clientRows, hasLength(1));
    });

    test('черновик не уведомляет об отмене', () async {
      final slot = await createSlot();
      final date = baseDate.add(const Duration(days: 59));
      final result = await service.createLessons(
        slot['id'].toString(),
        dates: [date],
        participants: [SlotParticipantInput(clientId: clientOneId)],
        audit: audit(),
      );
      final lessonId = result.lessons.first['id'].toString();
      expect(result.lessons.first['published_at'], isNull);

      await service.cancelLesson(
        lessonId,
        reasonCode: LessonCancelReasons.clientRequest,
        audit: audit(),
      );

      final rows = await _notificationRows(
        connection,
        clientOneId,
        lessonId: lessonId,
      );
      expect(rows, isEmpty);

      final stillExists = await connection.execute(
        Sql.named('SELECT 1 FROM lessons WHERE id = CAST(@id AS uuid)'),
        parameters: {'id': lessonId},
      );
      expect(stillExists, isEmpty);
    });

    test('черновик мини-группы удаляется без уведомлений', () async {
      final slot = await createSlot(format: 2, capacityMax: 4);
      final date = baseDate.add(const Duration(days: 65));
      final result = await service.createLessons(
        slot['id'].toString(),
        dates: [date],
        participants: [
          SlotParticipantInput(clientId: clientOneId),
          SlotParticipantInput(clientId: clientTwoId),
        ],
        audit: audit(),
      );
      final lessonId = result.lessons.first['id'].toString();

      await service.cancelLesson(
        lessonId,
        reasonCode: LessonCancelReasons.admin,
        audit: audit(),
      );

      final rows = await connection.execute(
        Sql.named('SELECT 1 FROM lessons WHERE id = CAST(@id AS uuid)'),
        parameters: {'id': lessonId},
      );
      expect(rows, isEmpty);
      final notifications = await _notificationRows(
        connection,
        clientOneId,
        lessonId: lessonId,
      );
      expect(notifications, isEmpty);
    });

    test('отмена занятия уведомляет клиента и тренера', () async {
      final slot = await createSlot();
      await service.publish(slot['id'].toString(), audit());
      final date = baseDate.add(const Duration(days: 60));
      final result = await service.createLessons(
        slot['id'].toString(),
        dates: [date],
        participants: [SlotParticipantInput(clientId: clientOneId)],
        audit: audit(),
      );
      final lessonId = result.lessons.first['id'].toString();

      await service.cancelLesson(
        lessonId,
        reasonCode: LessonCancelReasons.clientRequest,
        audit: audit(),
      );

      final clientRows = (await _notificationRows(
        connection,
        clientOneId,
        lessonId: lessonId,
      )).where((row) => row['type'] == 'lesson_cancelled').toList();
      expect(clientRows, hasLength(1));

      final trainerRows = (await _notificationRows(
        connection,
        trainerId,
        lessonId: lessonId,
      )).where((row) => row['type'] == 'lesson_cancelled').toList();
      expect(trainerRows, hasLength(1));
    });

    test('перенос занятия уведомляет с новым временем', () async {
      final slot = await createSlot();
      await service.publish(slot['id'].toString(), audit());
      final date = baseDate.add(const Duration(days: 61));
      final result = await service.createLessons(
        slot['id'].toString(),
        dates: [date],
        participants: [SlotParticipantInput(clientId: clientOneId)],
        audit: audit(),
      );
      final lessonId = result.lessons.first['id'].toString();
      final newStart = date.add(const Duration(hours: 1));

      await service.rescheduleLesson(
        lessonId,
        startAt: newStart,
        audit: audit(),
      );

      final rows = (await _notificationRows(
        connection,
        clientOneId,
        lessonId: lessonId,
      )).where((row) => row['type'] == 'lesson_rescheduled').toList();
      expect(rows, hasLength(1));
      expect(
        (rows.first['lesson_start_at'] as DateTime).toUtc(),
        newStart.toUtc(),
      );
      expect((rows.first['old_start_at'] as DateTime).toUtc(), date.toUtc());
    });
  });
}

Future<List<Map<String, dynamic>>> _notificationRows(
  Connection connection,
  String userId, {
  String? lessonId,
}) async {
  final result = await connection.execute(
    Sql.named('''
      SELECT type, title, body, lesson_id, lesson_start_at, old_start_at,
             read_at
      FROM notifications
      WHERE user_id = CAST(@userId AS uuid)
        AND (CAST(@lessonId AS uuid) IS NULL
             OR lesson_id = CAST(@lessonId AS uuid))
      ORDER BY created_at
    '''),
    parameters: {'userId': userId, 'lessonId': lessonId},
  );
  return result.map((row) => row.toColumnMap()).toList();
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

/// Тестовая обёртка `Database` поверх реального соединения.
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
