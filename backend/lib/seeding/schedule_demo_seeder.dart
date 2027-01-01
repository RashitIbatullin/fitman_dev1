import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/logging/app_logger.dart';
import 'package:fitman_backend/modules/groups/repositories/group_repository.dart';
import 'package:fitman_backend/modules/groups/services/group_schedule_rule_service.dart';
import 'package:fitman_backend/modules/schedule/models/center_closure_input.dart';
import 'package:fitman_backend/modules/schedule/models/room_closure_input.dart';
import 'package:fitman_backend/modules/schedule/models/schedule_inputs.dart';
import 'package:fitman_backend/modules/schedule/repositories/center_closure_repository.dart';
import 'package:fitman_backend/modules/schedule/repositories/room_closure_repository.dart';
import 'package:fitman_backend/modules/schedule/repositories/training_slot_repository.dart';
import 'package:fitman_backend/modules/schedule/services/center_closure_service.dart';
import 'package:fitman_backend/modules/schedule/services/room_closure_service.dart';
import 'package:fitman_backend/modules/schedule/services/training_slot_service.dart';
import 'package:postgres/postgres.dart';
import 'package:uuid/uuid.dart';

import 'exercise_seeder.dart';

/// Дополнительное демо-наполнение расписания для проверки восстановления
/// занятий после снятия закрытий центра и помещения.
///
/// Сеет данные поверх обычного `seed --medium`:
/// - три опубликованных слота (индивидуальный, мини-группа, кардио);
/// - занятия на 8 дней вперёд с резервами услуг;
/// - активное закрытие центра, активное закрытие помещения и два уже
///   снятых закрытия с отменёнными занятиями, готовыми к восстановлению;
/// - конфликт восстановления: после снятия закрытия на одно из времён
///   поставлено новое занятие, поэтому одно занятие восстанавливать нельзя.
///
/// Повторный запуск удаляет только свои данные (по маркеру в
/// `training_slots.location_note` и причине закрытий), базу не пересоздаёт.
class ScheduleDemoSeeder {
  ScheduleDemoSeeder({Database? database}) : _db = database ?? Database();

  final Database _db;

  /// Маркер демо-данных: по нему повторный запуск удаляет прошлый набор.
  static const String marker = 'Демо-расписание: проверка восстановления';

  /// Маркер занятий групп: по нему удаляются только занятия, созданные
  /// дополнением, а технические слоты групп не трогаются.
  static const String groupLessonMarker = 'Демо-расписание: занятие группы';

  late final TrainingSlotRepository _slotRepository;
  late final TrainingSlotService _slotService;
  late final CenterClosureService _centerClosureService;
  late final RoomClosureService _roomClosureService;
  late final GroupScheduleRuleService _groupRuleService;

  Future<Map<String, Object?>> run({bool reset = true}) async {
    await _db.connect();
    final conn = await _db.connection;
    _slotRepository = TrainingSlotRepository(_db);
    _slotService = TrainingSlotService(_slotRepository, _db);
    _centerClosureService = CenterClosureService(
      CenterClosureRepository(_db),
      _slotRepository,
      _slotService,
      _db,
    );
    _roomClosureService = RoomClosureService(
      RoomClosureRepository(_db),
      _slotRepository,
      _slotService,
      _db,
    );
    _groupRuleService = GroupScheduleRuleService(
      GroupRepository(_db),
      _slotService,
    );

    await _ensureSchema(conn);

    if (reset) {
      await _resetDemoData(conn);
    }

    final adminId = await _singleId(conn, 'users', "email = 'admin@fitman.ru'");
    final staticTrainerId = await _singleId(
      conn,
      'users',
      "email = 'trainer@fitman.ru'",
    );
    final trainerIds = await _ids(
      conn,
      '''
      SELECT u.id FROM users u
        JOIN user_roles ur ON ur.user_id = u.id
        JOIN roles r ON r.id = ur.role_id
       WHERE r.name = 'trainer' AND u.archived_at IS NULL
         AND u.id <> CAST(@exclude AS uuid)
       ORDER BY u.email
       LIMIT 2
      ''',
      {'exclude': staticTrainerId},
    );
    final clientIds = await _ids(conn, '''
      SELECT u.id FROM users u
        JOIN user_roles ur ON ur.user_id = u.id
        JOIN roles r ON r.id = ur.role_id
       WHERE r.name = 'client' AND u.archived_at IS NULL
       ORDER BY u.email
       LIMIT 4
      ''');
    if (trainerIds.isEmpty || clientIds.length < 4) {
      throw StateError(
        'Дополнение рассчитано на базу после seed --medium: '
        'нужны тренеры и минимум четыре клиента.',
      );
    }

    final roomStrengthId = await _singleId(
      conn,
      'rooms',
      "name = 'Силовой зал'",
    );
    final roomGroupId = await _singleId(
      conn,
      'rooms',
      "name = 'Зал групповых программ'",
    );
    final roomCardioId = await _singleId(conn, 'rooms', "name = 'Кардио-зал'");
    final serviceId = await _singleId(conn, 'services', "code = 'PT-010'");

    final purchases = <String, String>{};
    for (final clientId in clientIds) {
      purchases[clientId] = await _ensurePurchase(
        conn,
        clientId: clientId,
        serviceId: serviceId,
        adminId: adminId,
      );
    }

    final audit = AuditContext(
      actorId: adminId,
      actorRole: 'admin',
      requestId: const Uuid().v4(),
    );

    // Первое занятие — в ближайший доступный полный час: центр и залы
    // должны быть открыты три часа подряд.
    final firstStart = await _nextDemoStart(conn);
    final planStrengthId = await _planIdByName(
      conn,
      ExerciseSeeder.planStrengthStartName,
    );
    final planCardioId = await _planIdByName(
      conn,
      ExerciseSeeder.planCardioName,
    );
    final planMiniGroupId = await _planIdByName(
      conn,
      ExerciseSeeder.planMiniGroupName,
    );

    // Слоты: индивидуальный, мини-группа и кардио — в разное время и в
    // разных помещениях, чтобы занятия не конфликтовали между собой.
    final individualSlotId = await _createPublishedSlot(
      audit,
      TrainingSlotInput(
        format: 1,
        trainerId: staticTrainerId,
        instructorId: null,
        venueType: 1,
        roomId: roomStrengthId,
        roomZoneId: null,
        meetingPoint: null,
        locationNote: marker,
        capacityMin: 1,
        capacityMax: 1,
        durationMinutes: 60,
        groupId: null,
        planId: planStrengthId,
        equipmentTypeIds: const [],
        schedule: const [
          SlotScheduleInput(dayOfWeek: 1, startTime: '10:00', endTime: '11:00'),
          SlotScheduleInput(dayOfWeek: 3, startTime: '10:00', endTime: '11:00'),
          SlotScheduleInput(dayOfWeek: 5, startTime: '10:00', endTime: '11:00'),
        ],
      ),
    );
    final miniGroupSlotId = await _createPublishedSlot(
      audit,
      TrainingSlotInput(
        format: 2,
        trainerId: trainerIds[0],
        instructorId: null,
        venueType: 1,
        roomId: roomGroupId,
        roomZoneId: null,
        meetingPoint: null,
        locationNote: marker,
        capacityMin: 2,
        capacityMax: 4,
        durationMinutes: 60,
        groupId: null,
        planId: planMiniGroupId,
        equipmentTypeIds: const [],
        schedule: const [
          SlotScheduleInput(dayOfWeek: 2, startTime: '15:00', endTime: '16:00'),
          SlotScheduleInput(dayOfWeek: 4, startTime: '15:00', endTime: '16:00'),
        ],
      ),
    );
    final cardioSlotId = await _createPublishedSlot(
      audit,
      TrainingSlotInput(
        format: 1,
        trainerId: trainerIds[1],
        instructorId: null,
        venueType: 1,
        roomId: roomCardioId,
        roomZoneId: null,
        meetingPoint: null,
        locationNote: marker,
        capacityMin: 1,
        capacityMax: 1,
        durationMinutes: 60,
        groupId: null,
        planId: planCardioId,
        equipmentTypeIds: const [],
        schedule: const [
          SlotScheduleInput(dayOfWeek: 1, startTime: '12:00', endTime: '13:00'),
          SlotScheduleInput(dayOfWeek: 2, startTime: '12:00', endTime: '13:00'),
          SlotScheduleInput(dayOfWeek: 3, startTime: '12:00', endTime: '13:00'),
          SlotScheduleInput(dayOfWeek: 4, startTime: '12:00', endTime: '13:00'),
          SlotScheduleInput(dayOfWeek: 5, startTime: '12:00', endTime: '13:00'),
        ],
      ),
    );

    // Занятия на 8 дней вперёд. В первый день слоты идут подряд с шагом
    // в час, чтобы можно было сразу проверить ближайшие занятия; далее —
    // ежедневно в то же время первого слота.
    final individualDates = <DateTime>[
      for (var day = 0; day < 8; day++) firstStart.add(Duration(days: day)),
    ];
    final miniGroupDates = <DateTime>[
      for (var day = 0; day < 8; day++)
        firstStart.add(Duration(days: day, hours: 1)),
    ];
    final cardioDates = <DateTime>[
      for (var day = 0; day < 8; day++)
        firstStart.add(Duration(days: day, hours: 2)),
    ];

    final individualLessons = await _slotService.createLessons(
      individualSlotId,
      dates: individualDates,
      participants: [
        SlotParticipantInput(
          clientId: clientIds[0],
          serviceId: purchases[clientIds[0]],
        ),
      ],
      audit: audit,
    );
    _ensureCreated(individualLessons, 'индивидуальный слот');

    final miniGroupLessons = await _slotService.createLessons(
      miniGroupSlotId,
      dates: miniGroupDates,
      participants: [
        SlotParticipantInput(
          clientId: clientIds[1],
          serviceId: purchases[clientIds[1]],
        ),
        SlotParticipantInput(
          clientId: clientIds[2],
          serviceId: purchases[clientIds[2]],
        ),
      ],
      audit: audit,
    );
    _ensureCreated(miniGroupLessons, 'мини-группа');

    final cardioLessons = await _slotService.createLessons(
      cardioSlotId,
      dates: cardioDates,
      participants: [
        SlotParticipantInput(
          clientId: clientIds[3],
          serviceId: purchases[clientIds[3]],
        ),
      ],
      audit: audit,
    );
    _ensureCreated(cardioLessons, 'кардио-слот');

    // Расписание и занятия всех групп: K-pop фитнес и «Группа Тренерова»
    // идут вместе с остальными группами центра.
    final groupLessons = await _seedGroupLessons(conn, audit, firstStart);

    // Сценарий 1: активное закрытие центра на +3 день. В UI его можно
    // снять и сразу восстановить отменённые занятия.
    final activeClosure = await _centerClosureService.create(
      CenterClosureInput(
        kind: CenterClosureKind.technical,
        title: 'Техзакрытие: проверка восстановления',
        reason: '$marker: активное закрытие на третий день',
        startsAt: await _centerTimeFrom(conn, firstStart, 3, 0, 0),
        endsAt: await _centerTimeFrom(conn, firstStart, 4, 0, 0),
      ),
      audit,
    );

    // Сценарий 2: закрытие на +4 день уже снято, занятия ждут
    // восстановления. Это самый быстрый путь проверить функцию.
    final cancelledClosure = await _centerClosureService.create(
      CenterClosureInput(
        kind: CenterClosureKind.holiday,
        title: 'Праздник: закрытие уже снято',
        reason: '$marker: закрытие снято, занятия готовы к восстановлению',
        startsAt: await _centerTimeFrom(conn, firstStart, 4, 0, 0),
        endsAt: await _centerTimeFrom(conn, firstStart, 5, 0, 0),
      ),
      audit,
    );
    await _centerClosureService.cancel(
      cancelledClosure.closure['id'].toString(),
      'Демо: праздник отменён, центр работает',
      audit,
    );

    // Сценарий 3: активное закрытие кардио-зала на +2 день.
    final activeRoomClosure = await _roomClosureService.create(
      RoomClosureInput(
        roomId: roomCardioId,
        kind: RoomClosureKind.technical,
        title: 'Ремонт кардио-зала',
        reason: '$marker: активное закрытие кардио-зала на второй день',
        startsAt: await _centerTimeFrom(conn, firstStart, 2, 0, 0),
        endsAt: await _centerTimeFrom(conn, firstStart, 3, 0, 0),
      ),
      audit,
    );

    // Сценарий 4: закрытие на +5 день снято, но одно время уже занято
    // новым занятием — при восстановлении оно будет пропущено.
    final conflictClosure = await _centerClosureService.create(
      CenterClosureInput(
        kind: CenterClosureKind.holiday,
        title: 'Праздник: конфликт восстановления',
        reason: '$marker: проверка пропуска конфликтующего занятия',
        startsAt: await _centerTimeFrom(conn, firstStart, 5, 0, 0),
        endsAt: await _centerTimeFrom(conn, firstStart, 6, 0, 0),
      ),
      audit,
    );
    await _centerClosureService.cancel(
      conflictClosure.closure['id'].toString(),
      'Демо: праздник отменён, но время уже перезанято',
      audit,
    );
    final replacement = await _slotService.createLessons(
      individualSlotId,
      dates: [individualDates[5]],
      participants: [
        SlotParticipantInput(
          clientId: clientIds[0],
          serviceId: purchases[clientIds[0]],
        ),
      ],
      audit: audit,
    );
    _ensureCreated(replacement, 'занятие-замена для конфликта');

    final demoLessons =
        individualLessons.lessons.length +
        miniGroupLessons.lessons.length +
        cardioLessons.lessons.length;

    appLog.info(
      'Демо-расписание для проверки восстановления готово',
      fields: {
        'slots': 3,
        'lessons': demoLessons,
        'group_lessons': groupLessons,
        'active_center_closure': activeClosure.cancelledLessons.length,
        'cancelled_center_closure': cancelledClosure.cancelledLessons.length,
        'active_room_closure': activeRoomClosure.cancelledLessons.length,
        'conflict_closure': conflictClosure.cancelledLessons.length,
        'first_lesson_at': firstStart.toUtc().toIso8601String(),
      },
    );

    return {
      'slots': 3,
      'lessons': demoLessons,
      'group_lessons': groupLessons,
      'active_center_closure_lessons': activeClosure.cancelledLessons.length,
      'cancelled_center_closure_lessons':
          cancelledClosure.cancelledLessons.length,
      'active_room_closure_lessons': activeRoomClosure.cancelledLessons.length,
      'conflict_closure_lessons': conflictClosure.cancelledLessons.length,
      'first_lesson_at': firstStart.toUtc().toIso8601String(),
    };
  }

  /// Создаёт занятия по правилам всех активных групп на две недели.
  ///
  /// Технический слот группы помечается [groupLessonMarker], чтобы
  /// повторный запуск удалил только занятия дополнения, но не сами слоты
  /// и не занятия, созданные вручную.
  Future<int> _seedGroupLessons(
    Connection conn,
    AuditContext audit,
    DateTime firstStart,
  ) async {
    final groups = await conn.execute(
      Sql.named('''
        SELECT id, name FROM training_groups
         WHERE archived_at IS NULL
         ORDER BY CASE WHEN name = 'K-pop фитнес' THEN 0 ELSE 1 END, name
      '''),
    );
    final from = DateTime.now();
    final to = from.add(const Duration(days: 14));
    var total = 0;
    for (final row in groups) {
      final groupId = row[0].toString();
      final groupName = row[1]?.toString() ?? groupId;
      try {
        final view = await _groupRuleService.get(groupId);
        final rule = view['rule'];
        if (rule is! Map || rule['is_active'] == false) continue;
        final members = await conn.execute(
          Sql.named('''
            SELECT COUNT(*)::int FROM training_group_members
             WHERE training_group_id = CAST(@groupId AS uuid)
               AND left_at IS NULL
          '''),
          parameters: {'groupId': groupId},
        );
        if ((members.first[0] as num).toInt() == 0) {
          appLog.warning(
            'Занятия группы не созданы: нет участников',
            fields: {'group': groupName},
          );
          continue;
        }
        final slotId = view['slot_id']?.toString();
        if (slotId != null && slotId.isNotEmpty) {
          await conn.execute(
            Sql.named('''
              UPDATE training_slots SET location_note = @marker
               WHERE id = CAST(@id AS uuid)
            '''),
            parameters: {'marker': groupLessonMarker, 'id': slotId},
          );
        }
        final result = await _groupRuleService.generate(
          groupId,
          from: from,
          to: to,
          audit: audit,
        );
        total += result.lessons.length;
        if (result.lessons.isEmpty) {
          appLog.warning(
            'Занятия группы не созданы: период занят',
            fields: {
              'group': groupName,
              'conflicts': [
                for (final conflict in result.conflicts)
                  conflict['kind']?.toString() ?? 'unknown',
              ].toSet().join(','),
            },
          );
        }
        // Дополнительно создаём первое занятие группы в ближайшие часы,
        // чтобы демо-данные были видны сразу после запуска сидера, а не
        // только в штатные дни расписания группы.
        for (var offset = 0; offset <= 24; offset++) {
          final candidate = firstStart.add(Duration(hours: offset));
          try {
            final early = await _groupRuleService.generate(
              groupId,
              dates: [candidate],
              audit: audit,
            );
            if (early.lessons.isNotEmpty) {
              total += early.lessons.length;
              break;
            }
          } on AppException catch (error) {
            // Время уже занято или пересекается с другим занятием —
            // пробуем следующий час.
            appLog.info(
              'Первое занятие группы перенесено на следующий час',
              fields: {
                'group': groupName,
                'candidate': candidate.toUtc().toIso8601String(),
                'reason': error.message,
              },
            );
          }
        }
      } on AppException catch (error) {
        appLog.warning(
          'Занятия группы не созданы',
          fields: {'group': groupName, 'reason': error.message},
        );
      }
    }
    appLog.info('Занятия групп созданы', fields: {'lessons': total});
    return total;
  }

  Future<void> close() async {
    await _db.disconnect();
  }

  /// Проверяет, что на dev-базе применены миграции с восстановлением.
  ///
  /// Без этого сидер падал бы на `lessons.restored_at` невнятной ошибкой
  /// PostgreSQL уже после удаления прошлого демо-набора.
  Future<void> _ensureSchema(Connection conn) async {
    final result = await conn.execute(
      Sql.named('''
        SELECT 1 FROM information_schema.columns
         WHERE table_name = 'lessons' AND column_name = 'restored_at'
         LIMIT 1
      '''),
    );
    if (result.isEmpty) {
      throw StateError(
        'На базе не применена миграция 0028_lesson_restore.sql. '
        'Выполните `dart run bin/migrate.dart` из каталога backend '
        'или запустите `init_db_dev.ps1`.',
      );
    }
  }

  Future<String> _createPublishedSlot(
    AuditContext audit,
    TrainingSlotInput input,
  ) async {
    final slot = await _slotService.create(input, audit);
    final id = slot['id'].toString();
    await _slotService.publish(id, audit);
    return id;
  }

  void _ensureCreated(LessonSeriesResult result, String what) {
    if (result.conflicts.isNotEmpty) {
      throw StateError(
        'Не удалось создать занятия ($what): ${result.conflicts.join(', ')}',
      );
    }
  }

  /// Удаляет прошлый демо-набор: только свои слоты, занятия и закрытия.
  Future<void> _resetDemoData(Connection conn) async {
    const lessonFilter = '''
      SELECT id FROM lessons
       WHERE location_note IN (@marker, @groupMarker)
          OR training_slot_id IN (
            SELECT id FROM training_slots WHERE location_note = @marker
          )
    ''';
    final resetParameters = {
      'marker': marker,
      'groupMarker': groupLessonMarker,
    };
    await conn.execute(
      Sql.named('DELETE FROM notifications WHERE lesson_id IN ($lessonFilter)'),
      parameters: resetParameters,
    );
    await conn.execute(
      Sql.named(
        'DELETE FROM service_usages WHERE lesson_id IN ($lessonFilter)',
      ),
      parameters: resetParameters,
    );
    await conn.execute(
      Sql.named(
        'DELETE FROM equipment_bookings WHERE lesson_id IN ($lessonFilter)',
      ),
      parameters: resetParameters,
    );
    // Факты месячных снимков отчёта «Статистика занятий» ссылаются на
    // занятия без каскада: без их удаления сброс демо-набора падает по FK.
    await conn.execute(
      Sql.named(
        'DELETE FROM report_lesson_stats_rows '
        'WHERE lesson_id IN ($lessonFilter)',
      ),
      parameters: resetParameters,
    );
    await conn.execute(
      Sql.named('DELETE FROM lessons WHERE id IN ($lessonFilter)'),
      parameters: resetParameters,
    );
    await conn.execute(
      Sql.named('DELETE FROM training_slots WHERE location_note = @marker'),
      parameters: {'marker': marker},
    );
    await conn.execute(
      Sql.named('DELETE FROM center_closures WHERE reason LIKE @pattern'),
      parameters: {'pattern': '$marker%'},
    );
    await conn.execute(
      Sql.named('DELETE FROM room_closures WHERE reason LIKE @pattern'),
      parameters: {'pattern': '$marker%'},
    );
    appLog.info('Прошлый демо-набор расписания удалён');
  }

  /// Оформленная услуга клиента: своя или ранее созданная этим сидером.
  Future<String> _ensurePurchase(
    Connection conn, {
    required String clientId,
    required String serviceId,
    required String adminId,
  }) async {
    final existing = await conn.execute(
      Sql.named('''
        SELECT p.id FROM service_purchases p
         WHERE p.client_id = CAST(@clientId AS uuid)
           AND p.service_id = CAST(@serviceId AS uuid)
           AND p.status = 1
           AND p.archived_at IS NULL
           AND (p.actual_expiry_date IS NULL
                OR p.actual_expiry_date > NOW() + INTERVAL '60 days')
           AND (p.total_uses IS NULL OR p.total_uses - p.used_uses > 30)
         ORDER BY p.created_at DESC
         LIMIT 1
      '''),
      parameters: {'clientId': clientId, 'serviceId': serviceId},
    );
    if (existing.isNotEmpty) return existing.first[0].toString();

    final inserted = await conn.execute(
      Sql.named('''
        INSERT INTO service_purchases (
          client_id, service_id, sold_by, purchase_price, discount_percent,
          discount_amount, final_price, payment_status, payment_source,
          purchase_date, activation_date, expiry_date, actual_expiry_date,
          total_uses, used_uses, status, created_by, updated_by
        ) VALUES (
          CAST(@clientId AS uuid), CAST(@serviceId AS uuid),
          CAST(@adminId AS uuid), 0, 0, 0, 0, 1, 2,
          NOW(), NOW(), NOW() + INTERVAL '3650 days',
          NOW() + INTERVAL '3650 days', 50, 0, 1,
          CAST(@adminId AS uuid), CAST(@adminId AS uuid)
        ) RETURNING id
      '''),
      parameters: {
        'clientId': clientId,
        'serviceId': serviceId,
        'adminId': adminId,
      },
    );
    return inserted.first[0].toString();
  }

  /// Ближайший полный час, в который помещаются подряд три демо-занятия
  /// (индивидуальное, мини-группа, кардио) с учётом часов центра и залов.
  Future<DateTime> _nextDemoStart(Connection conn) async {
    final result = await conn.execute(
      Sql.named('''
        WITH cfg AS (
          SELECT COALESCE(
            (SELECT timezone FROM center_settings LIMIT 1),
            'Asia/Yekaterinburg'
          ) AS zone
        ), candidates AS (
          SELECT gs AS local_start
            FROM cfg
            CROSS JOIN LATERAL generate_series(
              date_trunc('hour', CURRENT_TIMESTAMP AT TIME ZONE cfg.zone)
                + INTERVAL '1 hour',
              CURRENT_TIMESTAMP AT TIME ZONE cfg.zone + INTERVAL '14 days',
              INTERVAL '1 hour'
            ) AS gs
        ), checked AS (
          SELECT
            c.local_start,
            EXISTS (
              SELECT 1
                FROM work_schedules w
               WHERE w.day_of_week =
                     EXTRACT(ISODOW FROM c.local_start)::int
                 AND w.archived_at IS NULL
                 AND COALESCE(w.is_day_off, false) = false
                 AND c.local_start::time >= w.start_time
                 AND (c.local_start + INTERVAL '3 hours')::time <= w.end_time
            ) AS center_ok,
            EXISTS (
              SELECT 1
                FROM room_schedules rs
                JOIN rooms r ON r.id = rs.room_id
               WHERE r.name = 'Силовой зал'
                 AND rs.day_of_week =
                     EXTRACT(ISODOW FROM c.local_start)::int
                 AND COALESCE(rs.is_working_day, true)
                 AND c.local_start::time >= rs.open_time
                 AND (c.local_start + INTERVAL '1 hour')::time <= rs.close_time
            ) AS strength_ok,
            EXISTS (
              SELECT 1
                FROM room_schedules rs
                JOIN rooms r ON r.id = rs.room_id
               WHERE r.name = 'Зал групповых программ'
                 AND rs.day_of_week =
                     EXTRACT(ISODOW FROM (c.local_start + INTERVAL '1 hour'))::int
                 AND COALESCE(rs.is_working_day, true)
                 AND (c.local_start + INTERVAL '1 hour')::time >= rs.open_time
                 AND (c.local_start + INTERVAL '2 hours')::time <= rs.close_time
            ) AS group_ok,
            EXISTS (
              SELECT 1
                FROM room_schedules rs
                JOIN rooms r ON r.id = rs.room_id
               WHERE r.name = 'Кардио-зал'
                 AND rs.day_of_week =
                     EXTRACT(ISODOW FROM (c.local_start + INTERVAL '2 hours'))::int
                 AND COALESCE(rs.is_working_day, true)
                 AND (c.local_start + INTERVAL '2 hours')::time >= rs.open_time
                 AND (c.local_start + INTERVAL '3 hours')::time <= rs.close_time
            ) AS cardio_ok,
            NOT EXISTS (
              SELECT 1
                FROM group_schedule_rules r
                JOIN training_groups g ON g.id = r.group_id
               WHERE r.is_active
                 AND COALESCE(g.is_active, true)
                 AND r.start_time < (c.local_start::time + INTERVAL '3 hours')
                 AND (r.start_time + r.duration_minutes * INTERVAL '1 minute')
                     > c.local_start::time
            ) AS group_rules_ok,
            NOT EXISTS (
              SELECT 1
                FROM training_slots ts
                JOIN schedule_slots ss ON ss.training_slot_id = ts.id
               WHERE ts.format = 3
                 AND ts.archived_at IS NULL
                 AND COALESCE(ts.is_active, true)
                 AND COALESCE(ss.is_active, true)
                 AND ss.start_time < (c.local_start::time + INTERVAL '3 hours')
                 AND ss.end_time > c.local_start::time
            ) AS group_slots_ok,
            NOT EXISTS (
              SELECT 1
                FROM lessons l
                JOIN rooms r ON r.id = l.room_id
               WHERE l.archived_at IS NULL
                 AND COALESCE(l.complete, 0) <> 2
                 AND l.cancelled_at IS NULL
                 AND r.name IN (
                   'Силовой зал',
                   'Зал групповых программ',
                   'Кардио-зал'
                 )
                 AND l.start_plan_at
                     < ((c.local_start + INTERVAL '3 hours') AT TIME ZONE cfg.zone)
                 AND l.finish_plan_at > (c.local_start AT TIME ZONE cfg.zone)
            ) AS lessons_ok
          FROM candidates c
          CROSS JOIN cfg
        )
        SELECT local_start AT TIME ZONE cfg.zone AS start_at
          FROM checked CROSS JOIN cfg
         WHERE center_ok
           AND strength_ok
           AND group_ok
           AND cardio_ok
           AND group_rules_ok
           AND group_slots_ok
           AND lessons_ok
         ORDER BY local_start
         LIMIT 1
      '''),
    );
    if (result.isEmpty) {
      throw StateError(
        'Не найден ближайший свободный час для демо-занятий '
        '(проверьте часы центра и залов).',
      );
    }
    return result.first[0] as DateTime;
  }

  /// Дата и время в часовом поясе центра относительно даты первого занятия.
  Future<DateTime> _centerTimeFrom(
    Connection conn,
    DateTime baseMoment,
    int daysFromBase,
    int hour,
    int minute,
  ) async {
    final result = await conn.execute(
      Sql.named('''
        WITH cfg AS (
          SELECT COALESCE(
            (SELECT timezone FROM center_settings LIMIT 1),
            'Asia/Yekaterinburg'
          ) AS zone
        ), base AS (
          SELECT (
            CAST(@base AS timestamptz) AT TIME ZONE cfg.zone
          )::date AS day
          FROM cfg
        )
        SELECT (
          ((base.day
            + CAST(@days AS integer)
            + make_time(
                CAST(@hour AS integer),
                CAST(@minute AS integer),
                0.0
              ))
          AT TIME ZONE cfg.zone)
        )
        FROM base CROSS JOIN cfg
      '''),
      parameters: {
        'base': baseMoment,
        'days': daysFromBase,
        'hour': hour,
        'minute': minute,
      },
    );
    return result.first[0] as DateTime;
  }

  Future<String> _singleId(
    Connection conn,
    String table,
    String condition,
  ) async {
    final result = await conn.execute(
      Sql.named(
        'SELECT id FROM $table WHERE $condition AND archived_at IS NULL LIMIT 1',
      ),
    );
    if (result.isEmpty) {
      throw StateError(
        'Не найдена запись $table ($condition). Запустите seed --medium.',
      );
    }
    return result.first[0].toString();
  }

  Future<String?> _planIdByName(Connection conn, String name) async {
    final result = await conn.execute(
      Sql.named('''
        SELECT id FROM training_plan_templates
         WHERE name = @name AND archived_at IS NULL
         LIMIT 1
      '''),
      parameters: {'name': name},
    );
    return result.isEmpty ? null : result.first[0].toString();
  }

  Future<List<String>> _ids(
    Connection conn,
    String sql, [
    Map<String, Object?> parameters = const {},
  ]) async {
    final result = await conn.execute(Sql.named(sql), parameters: parameters);
    return [for (final row in result) row[0].toString()];
  }
}
