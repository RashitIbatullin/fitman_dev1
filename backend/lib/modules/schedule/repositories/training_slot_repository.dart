import 'package:fitman_backend/config/database.dart';
import 'dart:convert';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/schedule/models/schedule_inputs.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:fitman_common/custom/time_of_day_custom.dart';
import 'package:postgres/postgres.dart';

/// SQL-слой расписания: слоты, повторяемость, занятия, участники,
/// брони оборудования, резервы услуг и история событий.
///
/// Транзакцией владеет сервис: методы принимают `Session?` и не открывают
/// вложенных `runTx`.
class TrainingSlotRepository {
  const TrainingSlotRepository(this._db);

  final Database _db;

  // ---------------------------------------------------------------------------
  // Слоты
  // ---------------------------------------------------------------------------

  Future<List<Map<String, dynamic>>> listSlots({
    bool includeArchived = false,
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final where = includeArchived
        ? "WHERE (ts.format <> 3 OR ts.group_schedule_rule_id IS NOT NULL)"
        : "WHERE ts.archived_at IS NULL "
              "AND (ts.format <> 3 OR ts.group_schedule_rule_id IS NOT NULL)";
    final result = await conn.execute(
      Sql.named(
        'SELECT ts.*, rz.name AS room_zone_name, tp.name AS plan_name, '
        'g.name AS group_name '
        'FROM training_slots ts '
        'LEFT JOIN room_zones rz ON rz.id = ts.room_zone_id '
        'LEFT JOIN training_plan_templates tp ON tp.id = ts.plan_id '
        'LEFT JOIN training_groups g ON g.id = ts.group_id '
        '$where ORDER BY ts.created_at DESC, ts.id DESC',
      ),
    );
    return result.map((row) => row.toColumnMap()).toList();
  }

  Future<Map<String, dynamic>?> getSlot(
    String id, {
    bool includeArchived = false,
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        SELECT ts.*, rz.name AS room_zone_name, tp.name AS plan_name,
               g.name AS group_name
        FROM training_slots ts
        LEFT JOIN room_zones rz ON rz.id = ts.room_zone_id
        LEFT JOIN training_plan_templates tp ON tp.id = ts.plan_id
        LEFT JOIN training_groups g ON g.id = ts.group_id
        WHERE ts.id = CAST(@id AS uuid)
          AND (@includeArchived OR ts.archived_at IS NULL)
      '''),
      parameters: {'id': id, 'includeArchived': includeArchived},
    );
    if (result.isEmpty) return null;
    return result.first.toColumnMap();
  }

  Future<List<Map<String, dynamic>>> loadSchedule(
    String slotId, {
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        SELECT day_of_week, start_time, end_time, is_active
        FROM schedule_slots
        WHERE training_slot_id = CAST(@slotId AS uuid) AND is_active = TRUE
        ORDER BY day_of_week, start_time
      '''),
      parameters: {'slotId': slotId},
    );
    return result.map((row) => row.toColumnMap()).toList();
  }

  Future<String> insertSlot(
    TrainingSlotInput input,
    String userId, {
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        INSERT INTO training_slots (
          format, trainer_id, instructor_id, venue_type, room_id,
          room_zone_id, meeting_point, location_note, capacity_min, capacity_max,
          duration_minutes, group_id, plan_id, program_mode, subgroup_count,
          is_trial, equipment_type_ids, equipment_intervals,
          created_by, updated_by
        ) VALUES (
          @format, CAST(@trainerId AS uuid), CAST(@instructorId AS uuid),
          @venueType, CAST(@roomId AS uuid), CAST(@roomZoneId AS uuid),
          @meetingPoint, @locationNote,
          @capacityMin, @capacityMax, @durationMinutes,
          CAST(@groupId AS uuid), CAST(@planId AS uuid),
          @programMode, @subgroupCount,
          @isTrial,
          CASE WHEN @equipmentTypeIds = '' THEN '{}'::uuid[]
               ELSE string_to_array(@equipmentTypeIds, ',')::uuid[] END,
          CAST(@equipmentIntervals AS jsonb),
          CAST(@createdBy AS uuid), CAST(@createdBy AS uuid)
        ) RETURNING id
      '''),
      parameters: _slotParameters(input, userId),
    );
    return result.first.first.toString();
  }

  Future<void> updateSlot(
    String id,
    TrainingSlotInput input,
    String userId, {
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final params = _slotParameters(input, userId)
      ..remove('createdBy')
      ..['id'] = id
      ..['updatedBy'] = _idOrNull(userId);
    await conn.execute(
      Sql.named('''
        UPDATE training_slots SET
          format = @format,
          trainer_id = CAST(@trainerId AS uuid),
          instructor_id = CAST(@instructorId AS uuid),
          venue_type = @venueType,
          room_id = CAST(@roomId AS uuid),
          room_zone_id = CAST(@roomZoneId AS uuid),
          meeting_point = @meetingPoint,
          location_note = @locationNote,
          capacity_min = @capacityMin,
          capacity_max = @capacityMax,
          duration_minutes = @durationMinutes,
          group_id = CAST(@groupId AS uuid),
          plan_id = CAST(@planId AS uuid),
          program_mode = @programMode,
          subgroup_count = @subgroupCount,
          is_trial = @isTrial,
          equipment_type_ids =
            CASE WHEN @equipmentTypeIds = '' THEN '{}'::uuid[]
                 ELSE string_to_array(@equipmentTypeIds, ',')::uuid[] END,
          equipment_intervals = CAST(@equipmentIntervals AS jsonb),
          updated_at = NOW(),
          updated_by = CAST(@updatedBy AS uuid)
        WHERE id = CAST(@id AS uuid) AND archived_at IS NULL
      '''),
      parameters: params,
    );
  }

  /// Клиенты, которые уже были записаны в занятия этого слота.
  Future<List<Map<String, String>>> slotClients(
    String slotId, {
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        SELECT DISTINCT u.id, u.last_name, u.first_name
        FROM lesson_participants lp
        JOIN lessons l ON l.id = lp.lesson_id
        JOIN users u ON u.id = lp.client_id
        WHERE l.training_slot_id = CAST(@slotId AS uuid)
          AND l.archived_at IS NULL
        ORDER BY u.last_name, u.first_name
      '''),
      parameters: {'slotId': slotId},
    );
    return [
      for (final row in result)
        {
          'id': row[0].toString(),
          'name': [
            row[1],
            row[2],
          ].whereType<String>().where((part) => part.isNotEmpty).join(' '),
        },
    ];
  }

  /// Дни/время, выведенные из уже созданных занятий. Нужны как fallback
  /// для старых слотов, у которых schedule_slots ещё не сохранён.
  Future<List<Map<String, dynamic>>> slotLessonSchedule(
    String slotId, {
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        WITH cfg AS (
          SELECT COALESCE(
            (SELECT timezone FROM center_settings LIMIT 1),
            'Asia/Yekaterinburg'
          ) AS zone
        )
        SELECT DISTINCT
          EXTRACT(ISODOW FROM l.start_plan_at AT TIME ZONE cfg.zone)::int
            AS day_of_week,
          to_char(l.start_plan_at AT TIME ZONE cfg.zone, 'HH24:MI:SS')
            AS start_time,
          to_char(l.finish_plan_at AT TIME ZONE cfg.zone, 'HH24:MI:SS')
            AS end_time
        FROM lessons l
        CROSS JOIN cfg
        WHERE l.training_slot_id = CAST(@slotId AS uuid)
          AND l.archived_at IS NULL
          AND COALESCE(l.complete, 0) <> 2
          AND l.start_plan_at IS NOT NULL
          AND l.finish_plan_at IS NOT NULL
        ORDER BY day_of_week, start_time
      '''),
      parameters: {'slotId': slotId},
    );
    return [
      for (final row in result)
        {
          'day_of_week': (row[0] as num).toInt(),
          'start_time': row[1].toString(),
          'end_time': row[2].toString(),
          'is_active': true,
        },
    ];
  }

  /// Незавершённые занятия слота — для массовой отмены.
  Future<List<String>> openLessonIds(String slotId, {Session? session}) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        SELECT id FROM lessons
        WHERE training_slot_id = CAST(@slotId AS uuid)
          AND archived_at IS NULL
          AND COALESCE(complete, 0) = 0
        ORDER BY start_plan_at
      '''),
      parameters: {'slotId': slotId},
    );
    return [for (final row in result) row.first.toString()];
  }

  /// Будущие незавершённые занятия слота.
  Future<List<Map<String, dynamic>>> futureLessons(
    String slotId, {
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        SELECT id, start_plan_at, finish_plan_at
        FROM lessons
        WHERE training_slot_id = CAST(@slotId AS uuid)
          AND archived_at IS NULL
          AND COALESCE(complete, 0) = 0
          AND start_plan_at >= NOW()
        ORDER BY start_plan_at
      '''),
      parameters: {'slotId': slotId},
    );
    return [
      for (final row in result)
        {
          'id': row[0].toString(),
          'start_plan_at': row[1],
          'finish_plan_at': row[2],
        },
    ];
  }

  Future<void> setSlotStatus(
    String slotId,
    int status, {
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    await conn.execute(
      Sql.named('''
        UPDATE training_slots
           SET status = @status,
               updated_at = NOW()
         WHERE id = CAST(@slotId AS uuid)
      '''),
      parameters: {'slotId': slotId, 'status': status},
    );
  }

  Future<void> publishFutureLessons(String slotId, {Session? session}) async {
    final conn = session ?? await _db.connection;
    await conn.execute(
      Sql.named('''
        UPDATE lessons
           SET published_at = COALESCE(published_at, NOW()),
               updated_at = NOW()
         WHERE training_slot_id = CAST(@slotId AS uuid)
           AND archived_at IS NULL
           AND COALESCE(complete, 0) = 0
           AND start_plan_at >= NOW()
      '''),
      parameters: {'slotId': slotId},
    );
  }

  Future<int> countFuturePublishedLessons(
    String slotId, {
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        SELECT COUNT(*)::int
        FROM lessons
        WHERE training_slot_id = CAST(@slotId AS uuid)
          AND archived_at IS NULL
          AND COALESCE(complete, 0) = 0
          AND published_at IS NOT NULL
          AND start_plan_at >= NOW()
      '''),
      parameters: {'slotId': slotId},
    );
    return (result.first.first as num).toInt();
  }

  /// Переносит тренера и инструктора слота на будущие занятия.
  Future<void> updateFutureLessonsStaff(
    String slotId, {
    required String trainerId,
    required String? instructorId,
    required String userId,
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    await conn.execute(
      Sql.named('''
        UPDATE lessons
           SET trainer_id = CAST(@trainerId AS uuid),
               instructor_id = CAST(@instructorId AS uuid),
               updated_at = NOW(),
               updated_by = CAST(@userId AS uuid)
         WHERE training_slot_id = CAST(@slotId AS uuid)
           AND archived_at IS NULL
           AND COALESCE(complete, 0) = 0
           AND start_plan_at >= NOW()
      '''),
      parameters: {
        'slotId': slotId,
        'trainerId': trainerId,
        'instructorId': instructorId,
        'userId': _idOrNull(userId),
      },
    );
  }

  /// Привязывает групповой слот к правилу серии группы.
  ///
  /// Если правило уже есть, создавать второй технический слот нельзя.
  Future<void> attachGroupRule(
    String slotId,
    String groupId,
    List<SlotScheduleInput> schedule,
    int durationMinutes,
    String userId, {
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final existing = await conn.execute(
      Sql.named(
        'SELECT 1 FROM group_schedule_rules WHERE group_id = CAST(@groupId AS uuid)',
      ),
      parameters: {'groupId': groupId},
    );
    if (existing.isNotEmpty) {
      throw const ConflictException('У группы уже есть расписание');
    }
    if (schedule.isEmpty) {
      throw const ValidationException('Задайте дни недели для группы');
    }
    final days = schedule.map((item) => item.dayOfWeek).toSet().toList()
      ..sort();
    final step = switch (days.length) {
      7 => 1,
      3 => 4,
      2 => 3,
      1 => 5,
      _ => 5,
    };
    final first = schedule.first;
    final rule = await conn.execute(
      Sql.named('''
        INSERT INTO group_schedule_rules (
          group_id, step, weekdays, start_time, duration_minutes, created_by
        ) VALUES (
          CAST(@groupId AS uuid), @step, CAST(@weekdays AS smallint[]),
          CAST(@startTime AS time), @durationMinutes, CAST(@userId AS uuid)
        )
        RETURNING id
      '''),
      parameters: {
        'groupId': groupId,
        'step': step,
        'weekdays': days,
        'startTime': first.startTime,
        'durationMinutes': durationMinutes,
        'userId': userId,
      },
    );
    final ruleId = rule.first.first.toString();
    await conn.execute(
      Sql.named('''
        UPDATE training_slots
        SET group_schedule_rule_id = CAST(@ruleId AS uuid)
        WHERE id = CAST(@slotId AS uuid)
      '''),
      parameters: {'ruleId': ruleId, 'slotId': slotId},
    );
  }

  Future<void> replaceSchedule(
    String slotId,
    List<SlotScheduleInput> schedule, {
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    await conn.execute(
      Sql.named(
        'DELETE FROM schedule_slots WHERE training_slot_id = CAST(@slotId AS uuid)',
      ),
      parameters: {'slotId': slotId},
    );
    for (final item in schedule) {
      await conn.execute(
        Sql.named('''
          INSERT INTO schedule_slots (
            training_slot_id, day_of_week, start_time, end_time
          ) VALUES (
            CAST(@slotId AS uuid), @dayOfWeek,
            CAST(@startTime AS time), CAST(@endTime AS time)
          )
        '''),
        parameters: {
          'slotId': slotId,
          'dayOfWeek': item.dayOfWeek,
          'startTime': item.startTime,
          'endTime': item.endTime,
        },
      );
    }
  }

  Future<void> archiveSlot(
    String id,
    String? reason,
    String userId, {
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    await conn.execute(
      Sql.named('''
        UPDATE training_slots
        SET is_active = FALSE, archived_at = NOW(),
            archived_by = CAST(@userId AS uuid), updated_at = NOW(),
            updated_by = CAST(@userId AS uuid)
        WHERE id = CAST(@id AS uuid) AND archived_at IS NULL
      '''),
      parameters: {'id': id, 'userId': _idOrNull(userId)},
    );
  }

  Future<void> restoreSlot(String id, String userId, {Session? session}) async {
    final conn = session ?? await _db.connection;
    await conn.execute(
      Sql.named('''
        UPDATE training_slots
        SET is_active = TRUE, archived_at = NULL, archived_by = NULL,
            updated_at = NOW(), updated_by = CAST(@userId AS uuid)
        WHERE id = CAST(@id AS uuid)
      '''),
      parameters: {'id': id, 'userId': _idOrNull(userId)},
    );
  }

  /// Сколько занятий у слота всего и сколько ещё впереди.
  Future<
    ({
      int total,
      int future,
      int active,
      int cancelled,
      int completed,
      int maxParticipants,
    })
  >
  slotUsage(String slotId, {Session? session}) async {
    final conn = session ?? await _db.connection;
    final totals = await conn.execute(
      Sql.named('''
        SELECT
          COUNT(*)::int AS total,
          COUNT(*) FILTER (
            WHERE COALESCE(complete, 0) = 0 AND start_plan_at >= NOW()
          )::int AS future,
          COUNT(*) FILTER (
            WHERE COALESCE(complete, 0) = 0
          )::int AS active,
          COUNT(*) FILTER (
            WHERE COALESCE(complete, 0) = 2
          )::int AS cancelled,
          COUNT(*) FILTER (
            WHERE COALESCE(complete, 0) = 1
          )::int AS completed
        FROM lessons
        WHERE training_slot_id = CAST(@slotId AS uuid) AND archived_at IS NULL
      '''),
      parameters: {'slotId': slotId},
    );
    final total = (totals.first[0] as num).toInt();
    final future = (totals.first[1] as num).toInt();
    final active = (totals.first[2] as num).toInt();
    final cancelled = (totals.first[3] as num).toInt();
    final completed = (totals.first[4] as num).toInt();

    final maxRows = await conn.execute(
      Sql.named('''
        SELECT COALESCE(MAX(cnt), 0)::int FROM (
          SELECT COUNT(*)::int AS cnt
          FROM lesson_participants lp
          JOIN lessons l ON l.id = lp.lesson_id
          WHERE l.training_slot_id = CAST(@slotId AS uuid)
            AND l.archived_at IS NULL
            AND COALESCE(l.complete, 0) = 0
            AND l.start_plan_at >= NOW()
          GROUP BY l.id
        ) x
      '''),
      parameters: {'slotId': slotId},
    );
    final maxParticipants = (maxRows.first[0] as num).toInt();
    return (
      total: total,
      future: future,
      active: active,
      cancelled: cancelled,
      completed: completed,
      maxParticipants: maxParticipants,
    );
  }

  Future<List<Map<String, dynamic>>> listRooms({Session? session}) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        SELECT id, name FROM rooms
        WHERE archived_at IS NULL AND is_active = TRUE ORDER BY name
      '''),
    );
    return result.map((row) => row.toColumnMap()).toList();
  }

  Future<List<Map<String, dynamic>>> listEquipmentTypes({
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        SELECT id, name FROM equipment_types
        WHERE archived_at IS NULL AND bookable = TRUE ORDER BY name
      '''),
    );
    return result.map((row) => row.toColumnMap()).toList();
  }

  Future<bool> userExists(String id, {Session? session}) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named(
        'SELECT 1 FROM users WHERE id = CAST(@id AS uuid) '
        'AND archived_at IS NULL',
      ),
      parameters: {'id': id},
    );
    return result.isNotEmpty;
  }

  Future<bool> roomExists(String id, {Session? session}) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named(
        'SELECT 1 FROM rooms WHERE id = CAST(@id AS uuid) '
        'AND archived_at IS NULL',
      ),
      parameters: {'id': id},
    );
    return result.isNotEmpty;
  }

  Future<bool> groupExists(String id, {Session? session}) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named(
        'SELECT 1 FROM training_groups WHERE id = CAST(@id AS uuid) '
        'AND archived_at IS NULL',
      ),
      parameters: {'id': id},
    );
    return result.isNotEmpty;
  }

  /// Зона активна и принадлежит указанному помещению.
  Future<bool> zoneBelongsToRoom(
    String zoneId,
    String roomId, {
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        SELECT 1 FROM room_zones
        WHERE id = CAST(@zoneId AS uuid)
          AND room_id = CAST(@roomId AS uuid)
          AND archived_at IS NULL
      '''),
      parameters: {'zoneId': zoneId, 'roomId': roomId},
    );
    return result.isNotEmpty;
  }

  /// Политика совместного использования зала.
  Future<Map<String, dynamic>?> roomPolicy(
    String roomId, {
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        SELECT max_capacity, area, max_parallel_lessons,
               max_occupancy_percent, area_per_person
        FROM rooms
        WHERE id = CAST(@roomId AS uuid)
      '''),
      parameters: {'roomId': roomId},
    );
    if (result.isEmpty) return null;
    return result.first.toColumnMap();
  }

  // ---------------------------------------------------------------------------
  // Занятия и участники
  // ---------------------------------------------------------------------------

  Future<List<Map<String, dynamic>>> slotLessons(
    String slotId, {
    DateTime? from,
    DateTime? to,
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        SELECT l.*, r.name AS room_name, g.name AS group_name,
               NULLIF(TRIM(COALESCE(tr.first_name, '') || ' ' ||
                           COALESCE(tr.last_name, '')), '') AS trainer_name,
               NULLIF(TRIM(COALESCE(ins.first_name, '') || ' ' ||
                           COALESCE(ins.last_name, '')), '') AS instructor_name,
               (SELECT COUNT(*)::int FROM lesson_participants lp
                 WHERE lp.lesson_id = l.id) AS participants_count,
               (SELECT e.old_start_at FROM lesson_events e
                 WHERE e.lesson_id = l.id
                   AND e.event_type IN ('reschedule', 'room_change')
                 ORDER BY e.changed_at DESC LIMIT 1) AS rescheduled_from,
               (SELECT e.reason FROM lesson_events e
                 WHERE e.lesson_id = l.id
                   AND e.event_type IN ('reschedule', 'room_change')
                 ORDER BY e.changed_at DESC LIMIT 1) AS reschedule_reason,
               (SELECT e.reason_code FROM lesson_events e
                 WHERE e.lesson_id = l.id
                   AND e.event_type IN ('reschedule', 'room_change')
                 ORDER BY e.changed_at DESC LIMIT 1) AS reschedule_reason_code
        FROM lessons l
        LEFT JOIN rooms r ON r.id = l.room_id
        LEFT JOIN training_groups g ON g.id = l.group_id
        LEFT JOIN users tr ON tr.id = l.trainer_id
        LEFT JOIN users ins ON ins.id = l.instructor_id
        WHERE l.training_slot_id = CAST(@slotId AS uuid)
          AND l.archived_at IS NULL
          AND (CAST(@from AS timestamptz) IS NULL
               OR l.start_plan_at >= CAST(@from AS timestamptz))
          AND (CAST(@to AS timestamptz) IS NULL
               OR l.start_plan_at < CAST(@to AS timestamptz))
        ORDER BY l.start_plan_at
      '''),
      parameters: {'slotId': slotId, 'from': from, 'to': to},
    );
    return result.map((row) => row.toColumnMap()).toList();
  }

  /// Последние переносы занятий: для списка уведомлений автору.
  Future<List<Map<String, dynamic>>> listReschedules({
    DateTime? from,
    DateTime? to,
    String? changedBy,
  }) async {
    final conn = await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        SELECT
          e.id, e.changed_at, e.old_start_at, e.new_start_at, e.reason,
          e.changed_by,
          NULLIF(TRIM(CONCAT_WS(' ', cu.last_name, cu.first_name,
                                cu.middle_name)), '') AS changed_by_name,
          l.id AS lesson_id, l.group_id, l.format,
          g.name AS group_name,
          NULLIF(TRIM(CONCAT_WS(' ', cl.last_name, cl.first_name,
                                cl.middle_name)), '') AS client_name,
          r.name AS room_name,
          (SELECT COUNT(*)::int FROM lesson_participants lp
            WHERE lp.lesson_id = l.id) AS participants_count,
          (SELECT STRING_AGG(
                    TRIM(CONCAT_WS(' ', pu.last_name, pu.first_name,
                                   pu.middle_name)), ', '
                    ORDER BY pu.last_name, pu.first_name)
             FROM lesson_participants lp
             JOIN users pu ON pu.id = lp.client_id
            WHERE lp.lesson_id = l.id) AS participants
        FROM lesson_events e
        JOIN lessons l ON l.id = e.lesson_id
        LEFT JOIN training_groups g ON g.id = l.group_id
        LEFT JOIN users cu ON cu.id = e.changed_by
        LEFT JOIN users cl ON cl.id = l.client_id
        LEFT JOIN rooms r ON r.id = l.room_id
        WHERE e.event_type = 'reschedule'
          AND (CAST(@from AS timestamptz) IS NULL
               OR e.changed_at >= CAST(@from AS timestamptz))
          AND (CAST(@to AS timestamptz) IS NULL
               OR e.changed_at < CAST(@to AS timestamptz))
          AND (CAST(@changedBy AS uuid) IS NULL
               OR e.changed_by = CAST(@changedBy AS uuid))
        ORDER BY e.changed_at DESC
        LIMIT 200
      '''),
      parameters: {'from': from, 'to': to, 'changedBy': changedBy},
    );
    return result.map((row) => row.toColumnMap()).toList();
  }

  Future<Map<String, dynamic>?> getLesson(String id, {Session? session}) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        SELECT l.*, r.name AS room_name, g.name AS group_name,
               NULLIF(TRIM(COALESCE(tr.first_name, '') || ' ' ||
                           COALESCE(tr.last_name, '')), '') AS trainer_name,
               NULLIF(TRIM(COALESCE(ins.first_name, '') || ' ' ||
                           COALESCE(ins.last_name, '')), '') AS instructor_name,
               (SELECT COUNT(*)::int FROM lesson_participants lp
                 WHERE lp.lesson_id = l.id) AS participants_count,
               (SELECT e.old_start_at FROM lesson_events e
                 WHERE e.lesson_id = l.id
                   AND e.event_type IN ('reschedule', 'room_change')
                 ORDER BY e.changed_at DESC LIMIT 1) AS rescheduled_from,
               (SELECT e.reason FROM lesson_events e
                 WHERE e.lesson_id = l.id
                   AND e.event_type IN ('reschedule', 'room_change')
                 ORDER BY e.changed_at DESC LIMIT 1) AS reschedule_reason,
               (SELECT e.reason_code FROM lesson_events e
                 WHERE e.lesson_id = l.id
                   AND e.event_type IN ('reschedule', 'room_change')
                 ORDER BY e.changed_at DESC LIMIT 1) AS reschedule_reason_code
        FROM lessons l
        LEFT JOIN rooms r ON r.id = l.room_id
        LEFT JOIN training_groups g ON g.id = l.group_id
        LEFT JOIN users tr ON tr.id = l.trainer_id
        LEFT JOIN users ins ON ins.id = l.instructor_id
        WHERE l.id = CAST(@id AS uuid) AND l.archived_at IS NULL
      '''),
      parameters: {'id': id},
    );
    if (result.isEmpty) return null;
    return result.first.toColumnMap();
  }

  Future<List<Map<String, dynamic>>> lessonParticipants(
    String lessonId, {
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        SELECT lp.id, lp.client_id, lp.client_training_plan_id,
               lp.service_purchase_id, lp.status, lp.note, lp.subgroup,
               u.first_name, u.last_name
        FROM lesson_participants lp
        JOIN users u ON u.id = lp.client_id
        WHERE lp.lesson_id = CAST(@lessonId AS uuid)
        ORDER BY u.last_name, u.first_name
      '''),
      parameters: {'lessonId': lessonId},
    );
    return result.map((row) => row.toColumnMap()).toList();
  }

  Future<String> insertLesson(
    Map<String, Object?> values, {
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final params = Map<String, Object?>.from(values);
    params['createdBy'] = _idOrNull(values['createdBy'] as String?);
    params['planId'] = _idOrNull(values['planId'] as String?);
    params['clientId'] = _idOrNull(values['clientId'] as String?);
    params['instructorId'] = _idOrNull(values['instructorId'] as String?);
    params['trainerId'] = _idOrNull(values['trainerId'] as String?);
    params['roomId'] = _idOrNull(values['roomId'] as String?);
    params['roomZoneId'] = _idOrNull(values['roomZoneId'] as String?);
    params['groupId'] = _idOrNull(values['groupId'] as String?);
    final result = await conn.execute(
      Sql.named('''
        INSERT INTO lessons (
          training_slot_id, client_training_plan_id, client_id,
          instructor_id, trainer_id, start_plan_at, finish_plan_at,
          complete, format, venue_type, room_id, room_zone_id, meeting_point,
          location_note, group_id, subgroup_count, published_at, created_by
        ) VALUES (
          CAST(@slotId AS uuid), CAST(@planId AS uuid),
          CAST(@clientId AS uuid), CAST(@instructorId AS uuid),
          CAST(@trainerId AS uuid), CAST(@startAt AS timestamptz),
          CAST(@finishAt AS timestamptz), 0, @format, @venueType,
          CAST(@roomId AS uuid), CAST(@roomZoneId AS uuid), @meetingPoint,
          @locationNote, CAST(@groupId AS uuid), @subgroupCount,
          CAST(@publishedAt AS timestamptz), CAST(@createdBy AS uuid)
        ) RETURNING id
      '''),
      parameters: values,
    );
    return result.first.first.toString();
  }

  Future<void> insertParticipant({
    required String lessonId,
    required SlotParticipantInput participant,
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    await conn.execute(
      Sql.named('''
        INSERT INTO lesson_participants (
          lesson_id, client_id, client_training_plan_id,
          service_purchase_id, status, subgroup
        ) VALUES (
          CAST(@lessonId AS uuid), CAST(@clientId AS uuid),
          CAST(@planId AS uuid), CAST(@serviceId AS uuid), 0, @subgroup
        )
      '''),
      parameters: {
        'lessonId': lessonId,
        'clientId': participant.clientId,
        'planId': participant.planId,
        'serviceId': participant.serviceId,
        'subgroup': participant.subgroup,
      },
    );
  }

  Future<void> updateLessonTimes({
    required String id,
    required DateTime startAt,
    required DateTime finishAt,
    required String? roomId,
    required String? roomZoneId,
    required String userId,
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    await conn.execute(
      Sql.named('''
        UPDATE lessons SET
          start_plan_at = CAST(@startAt AS timestamptz),
          finish_plan_at = CAST(@finishAt AS timestamptz),
          room_id = CAST(@roomId AS uuid),
          room_zone_id = CAST(@roomZoneId AS uuid),
          updated_at = NOW(),
          updated_by = CAST(@userId AS uuid)
        WHERE id = CAST(@id AS uuid)
      '''),
      parameters: {
        'id': id,
        'startAt': startAt,
        'finishAt': finishAt,
        'roomId': roomId,
        'roomZoneId': roomZoneId,
        'userId': _idOrNull(userId),
      },
    );
  }

  Future<void> cancelLessonRow({
    required String id,
    required String? reason,
    required String? cancelReasonCode,
    required String userId,
    String? closureId,
    String? roomClosureId,
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    await conn.execute(
      Sql.named('''
        UPDATE lessons SET
          complete = 2,
          cancel_reason = @reason,
          cancel_reason_code = @cancelReasonCode,
          cancelled_at = NOW(),
          cancelled_by = CAST(@userId AS uuid),
          closure_id = CAST(@closureId AS uuid),
          room_closure_id = CAST(@roomClosureId AS uuid),
          updated_at = NOW(),
          updated_by = CAST(@userId AS uuid)
        WHERE id = CAST(@id AS uuid)
      '''),
      parameters: {
        'id': id,
        'reason': reason,
        'cancelReasonCode': cancelReasonCode,
        'userId': _idOrNull(userId),
        'closureId': _idOrNull(closureId),
        'roomClosureId': _idOrNull(roomClosureId),
      },
    );
  }

  // ---------------------------------------------------------------------------
  // Блокировки и идемпотентность
  // ---------------------------------------------------------------------------

  /// Транзакционные advisory-блокировки расписания.
  ///
  /// Ключи сортируются, чтобы параллельные транзакции брали их в одном
  /// порядке и не попадали во взаимную блокировку. Блокировки живут до
  /// конца транзакции: проверка конфликтов и вставка занятия выполняются
  /// под одним замком.
  Future<void> lockScheduleResources(
    Session session, {
    required Iterable<String> keys,
  }) async {
    final sorted = keys.where((key) => key.isNotEmpty).toSet().toList()..sort();
    for (final key in sorted) {
      await session.execute(
        Sql.named('SELECT pg_advisory_xact_lock(hashtext(@key))'),
        parameters: {'key': key},
      );
    }
  }

  /// Активное занятие слота на точное время начала.
  ///
  /// Отменённые и архивные занятия не считаются: на их время можно создать
  /// новое занятие.
  Future<Map<String, dynamic>?> activeLessonAt(
    String slotId,
    DateTime start, {
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        SELECT l.* FROM lessons l
         WHERE l.training_slot_id = CAST(@slotId AS uuid)
           AND l.start_plan_at = CAST(@startAt AS timestamptz)
           AND l.archived_at IS NULL
           AND COALESCE(l.complete, 0) <> 2
         ORDER BY l.created_at
         LIMIT 1
      '''),
      parameters: {'slotId': slotId, 'startAt': start},
    );
    if (result.isEmpty) return null;
    return result.first.toColumnMap();
  }

  /// Восстанавливает отменённое занятие: снимает признак отмены и фиксирует
  /// восстановление. `closure_id`/`room_closure_id` остаются — по ним видно,
  /// какое закрытие отменило занятие.
  Future<void> restoreLessonRow({
    required String id,
    required String userId,
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    await conn.execute(
      Sql.named('''
        UPDATE lessons SET
          complete = 0,
          cancel_reason = NULL,
          cancel_reason_code = NULL,
          cancelled_at = NULL,
          cancelled_by = NULL,
          restored_at = NOW(),
          restored_by = CAST(@userId AS uuid),
          updated_at = NOW(),
          updated_by = CAST(@userId AS uuid)
        WHERE id = CAST(@id AS uuid)
          AND COALESCE(complete, 0) = 2
          AND restored_at IS NULL
      '''),
      parameters: {'id': id, 'userId': _idOrNull(userId)},
    );
  }

  /// Возвращает зарезервированные ранее использования услуги в резерв.
  ///
  /// При отмене резерв освобождается (`status = 2`); восстановление
  /// возвращает его в `status = 0`, не создавая дубль.
  Future<void> reactivateUsages(String lessonId, {Session? session}) async {
    final conn = session ?? await _db.connection;
    await conn.execute(
      Sql.named('''
        UPDATE service_usages SET status = 0
        WHERE lesson_id = CAST(@lessonId AS uuid) AND status = 2
      '''),
      parameters: {'lessonId': lessonId},
    );
  }

  Future<List<Map<String, dynamic>>> groupParticipants(
    String groupId, {
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        SELECT user_id FROM training_group_members
        WHERE training_group_id = CAST(@groupId AS uuid) AND left_at IS NULL
        ORDER BY joined_at
      '''),
      parameters: {'groupId': groupId},
    );
    return result.map((row) => row.toColumnMap()).toList();
  }

  // ---------------------------------------------------------------------------
  // Конфликты расписания
  // ---------------------------------------------------------------------------

  Future<List<Map<String, dynamic>>> findConflicts(
    Session session, {
    required Map<String, dynamic> slot,
    required DateTime start,
    required DateTime end,
    required List<String> clientIds,
    String? excludeLessonId,
    String? excludeCorporateBookingId,
  }) async {
    final conflicts = <Map<String, dynamic>>[];
    final trainerId = slot['trainer_id']?.toString();
    final instructorId = slot['instructor_id']?.toString();
    final roomId = slot['room_id']?.toString();
    final exclude = excludeLessonId == null
        ? ''
        : 'AND id <> CAST(@excludeLessonId AS uuid)';
    final excludeAlias = excludeLessonId == null
        ? ''
        : 'AND l.id <> CAST(@excludeLessonId AS uuid)';
    final base = <String, Object?>{
      'startAt': start,
      'finishAt': end,
      if (excludeLessonId != null) 'excludeLessonId': excludeLessonId,
    };

    if (trainerId != null) {
      final rows = await session.execute(
        Sql.named('''
          SELECT id, start_plan_at, finish_plan_at
          FROM lessons
          WHERE archived_at IS NULL AND COALESCE(complete, 0) <> 2
            $exclude
            AND trainer_id = CAST(@trainerId AS uuid)
            AND tstzrange(start_plan_at, finish_plan_at, '[)')
                && tstzrange(
                     CAST(@startAt AS timestamptz)
                       - (COALESCE((SELECT buffer_minutes FROM center_settings LIMIT 1), 0)
                          * interval '1 minute'),
                     CAST(@finishAt AS timestamptz)
                       + (COALESCE((SELECT buffer_minutes FROM center_settings LIMIT 1), 0)
                          * interval '1 minute'), '[)')
        '''),
        parameters: {...base, 'trainerId': trainerId},
      );
      _addLessonConflicts(conflicts, rows, kind: 'trainer');
    }

    if (instructorId != null) {
      final rows = await session.execute(
        Sql.named('''
          SELECT id, start_plan_at, finish_plan_at
          FROM lessons
          WHERE archived_at IS NULL AND COALESCE(complete, 0) <> 2
            $exclude
            AND instructor_id = CAST(@instructorId AS uuid)
            AND tstzrange(start_plan_at, finish_plan_at, '[)')
                && tstzrange(
                     CAST(@startAt AS timestamptz)
                       - (COALESCE((SELECT buffer_minutes FROM center_settings LIMIT 1), 0)
                          * interval '1 minute'),
                     CAST(@finishAt AS timestamptz)
                       + (COALESCE((SELECT buffer_minutes FROM center_settings LIMIT 1), 0)
                          * interval '1 minute'), '[)')
        '''),
        parameters: {...base, 'instructorId': instructorId},
      );
      _addLessonConflicts(conflicts, rows, kind: 'instructor');
    }

    if (roomId != null) {
      conflicts.addAll(
        await _roomOccupancyConflicts(
          session,
          roomId: roomId,
          zoneId: slot['room_zone_id']?.toString(),
          start: start,
          end: end,
          plannedParticipants: clientIds.length,
          excludeLessonId: excludeLessonId,
        ),
      );
    }

    for (final clientId in clientIds) {
      final rows = await session.execute(
        Sql.named('''
          SELECT l.id, l.start_plan_at, l.finish_plan_at
          FROM lessons l
          WHERE l.archived_at IS NULL AND COALESCE(l.complete, 0) <> 2
            $excludeAlias
            AND tstzrange(l.start_plan_at, l.finish_plan_at, '[)')
                && tstzrange(
                     CAST(@startAt AS timestamptz),
                     CAST(@finishAt AS timestamptz), '[)')
            AND (
              l.client_id = CAST(@clientId AS uuid)
              OR EXISTS (
                SELECT 1 FROM lesson_participants lp
                WHERE lp.lesson_id = l.id
                  AND lp.client_id = CAST(@clientId AS uuid)
              )
            )
        '''),
        parameters: {...base, 'clientId': clientId},
      );
      _addLessonConflicts(conflicts, rows, kind: 'client', clientId: clientId);
    }

    conflicts.addAll(
      await _availabilityConflicts(session, slot: slot, start: start, end: end),
    );
    conflicts.addAll(
      await _corporateBookingConflicts(
        session,
        slot: slot,
        start: start,
        end: end,
        excludeBookingId: excludeCorporateBookingId,
      ),
    );
    return conflicts;
  }

  /// Конфликты с корпоративными бронями зала/зоны и персонала.
  ///
  /// Бронь считается занятой на всё своё время и блокирует выбранный ресурс:
  /// зал целиком, конкретную зону или тренера/инструктора.
  Future<List<Map<String, dynamic>>> _corporateBookingConflicts(
    Session session, {
    required Map<String, dynamic> slot,
    required DateTime start,
    required DateTime end,
    String? excludeBookingId,
  }) async {
    final trainerId = slot['trainer_id']?.toString();
    final instructorId = slot['instructor_id']?.toString();
    final roomId = slot['room_id']?.toString();
    if (trainerId == null && instructorId == null && roomId == null) {
      return const [];
    }
    final exclude = excludeBookingId == null
        ? ''
        : 'AND b.id <> CAST(@excludeBookingId AS uuid)';
    final rows = await session.execute(
      Sql.named('''
        WITH cfg AS (
          SELECT COALESCE(
            (SELECT timezone FROM center_settings LIMIT 1),
            'Asia/Yekaterinburg'
          ) AS zone
        ),
        local AS (
          SELECT (CAST(@startAt AS timestamptz) AT TIME ZONE cfg.zone)::date
            AS lesson_date
          FROM cfg
        )
        SELECT b.id, b.title, pc.name AS company_name,
               ((local.lesson_date + b.start_time) AT TIME ZONE cfg.zone)
                 AS booking_start,
               ((local.lesson_date + b.start_time
                  + make_interval(mins => b.duration_minutes))
                 AT TIME ZONE cfg.zone) AS booking_end
        FROM corporate_slot_bookings b
        JOIN partner_companies pc ON pc.id = b.partner_company_id
        CROSS JOIN cfg
        CROSS JOIN local
        WHERE b.archived_at IS NULL
          AND b.status = 1
          $exclude
          AND local.lesson_date BETWEEN b.period_start AND b.period_end
          AND EXTRACT(ISODOW FROM local.lesson_date)::int
            = ANY(b.weekdays::int[])
          AND tstzrange(
                (local.lesson_date + b.start_time) AT TIME ZONE cfg.zone,
                (local.lesson_date + b.start_time
                  + make_interval(mins => b.duration_minutes))
                  AT TIME ZONE cfg.zone,
                '[)'
              ) && tstzrange(
                CAST(@startAt AS timestamptz),
                CAST(@finishAt AS timestamptz),
                '[)'
              )
          AND (
            (b.trainer_id IS NOT NULL
              AND b.trainer_id = CAST(@trainerId AS uuid))
            OR (b.instructor_id IS NOT NULL
              AND b.instructor_id = CAST(@instructorId AS uuid))
            OR (
              b.room_id IS NOT NULL
              AND b.room_id = CAST(@roomId AS uuid)
            )
          )
        ORDER BY booking_start
      '''),
      parameters: {
        'startAt': start,
        'finishAt': end,
        'trainerId': trainerId,
        'instructorId': instructorId,
        'roomId': roomId,
        if (excludeBookingId != null) 'excludeBookingId': excludeBookingId,
      },
    );
    return [
      for (final row in rows)
        {
          'kind': 'corporate_booking',
          'booking_id': row[0].toString(),
          'title': row[1]?.toString(),
          'company_name': row[2]?.toString(),
          'start_at': (row[3] as DateTime).toUtc().toIso8601String(),
          'finish_at': (row[4] as DateTime).toUtc().toIso8601String(),
        },
    ];
  }

  void _addLessonConflicts(
    List<Map<String, dynamic>> conflicts,
    Result rows, {
    required String kind,
    String? clientId,
  }) {
    for (final row in rows) {
      conflicts.add({
        'kind': kind,
        if (clientId != null) 'client_id': clientId,
        'lesson_id': row[0].toString(),
        'start_at': (row[1] as DateTime).toIso8601String(),
        'finish_at': (row[2] as DateTime).toIso8601String(),
      });
    }
  }

  /// Занятость зала и зоны: параллельность, вместимость и правило
  /// «занятие без зоны занимает весь зал».
  Future<List<Map<String, dynamic>>> _roomOccupancyConflicts(
    Session session, {
    required String roomId,
    required String? zoneId,
    required DateTime start,
    required DateTime end,
    required int plannedParticipants,
    String? excludeLessonId,
  }) async {
    final policy = await roomPolicy(roomId, session: session);
    final maxParallel = _intOr(policy?['max_parallel_lessons'], 1) ?? 1;
    final capacity = _roomCapacity(policy);
    final exclude = excludeLessonId == null
        ? ''
        : 'AND l.id <> CAST(@excludeLessonId AS uuid)';

    final rows = await session.execute(
      Sql.named('''
        SELECT l.id, l.start_plan_at, l.finish_plan_at, l.room_zone_id,
               GREATEST(
                 COALESCE(
                   (SELECT COUNT(*) FROM lesson_participants lp
                     WHERE lp.lesson_id = l.id AND lp.status <> 3), 0),
                 CASE WHEN l.client_id IS NOT NULL THEN 1 ELSE 0 END
               )::int AS participants
        FROM lessons l
        WHERE l.archived_at IS NULL AND COALESCE(l.complete, 0) <> 2
          $exclude
          AND l.room_id = CAST(@roomId AS uuid)
          AND tstzrange(l.start_plan_at, l.finish_plan_at, '[)')
              && tstzrange(
                   CAST(@startAt AS timestamptz)
                     - (COALESCE((SELECT buffer_minutes FROM center_settings LIMIT 1), 0)
                        * interval '1 minute'),
                   CAST(@finishAt AS timestamptz)
                     + (COALESCE((SELECT buffer_minutes FROM center_settings LIMIT 1), 0)
                        * interval '1 minute'), '[)')
      '''),
      parameters: {
        'roomId': roomId,
        'startAt': start,
        'finishAt': end,
        if (excludeLessonId != null) 'excludeLessonId': excludeLessonId,
      },
    );

    final conflicts = <Map<String, dynamic>>[];
    final wholeRoom = <Map<String, dynamic>>[];
    var total = plannedParticipants;
    var zoneTotal = plannedParticipants;
    var sameZoneCount = 0;

    for (final row in rows) {
      final map = row.toColumnMap();
      final existingZone = map['room_zone_id']?.toString();
      final participants = _intOr(map['participants'], 0) ?? 0;
      total += participants;
      final entry = {
        'lesson_id': map['id'].toString(),
        'start_at': (map['start_plan_at'] as DateTime).toIso8601String(),
        'finish_at': (map['finish_plan_at'] as DateTime).toIso8601String(),
        'participants': participants,
        if (existingZone != null) 'room_zone_id': existingZone,
      };

      if (zoneId == null || existingZone == null) {
        wholeRoom.add({'kind': 'room', 'reason': 'whole_room', ...entry});
      } else if (existingZone == zoneId) {
        sameZoneCount += 1;
        zoneTotal += participants;
        conflicts.add({'kind': 'zone', ...entry});
      }
    }

    if (wholeRoom.isNotEmpty) {
      return wholeRoom;
    }
    if (rows.length + 1 > maxParallel) {
      conflicts.add({
        'kind': 'room_limit',
        'limit': maxParallel,
        'occupied': rows.length,
        'start_at': start.toUtc().toIso8601String(),
        'finish_at': end.toUtc().toIso8601String(),
      });
    }
    if (capacity != null && total > capacity) {
      conflicts.add({
        'kind': 'room_capacity',
        'capacity': capacity,
        'planned': total,
        'start_at': start.toUtc().toIso8601String(),
        'finish_at': end.toUtc().toIso8601String(),
      });
    }
    if (zoneId != null && sameZoneCount > 0) {
      final zoneCapacity = await _zoneCapacity(session, zoneId);
      if (zoneCapacity != null && zoneTotal > zoneCapacity) {
        conflicts.add({
          'kind': 'zone_capacity',
          'capacity': zoneCapacity,
          'planned': zoneTotal,
          'start_at': start.toUtc().toIso8601String(),
          'finish_at': end.toUtc().toIso8601String(),
        });
      }
    }
    return conflicts;
  }

  Future<int?> _zoneCapacity(Session session, String zoneId) async {
    final result = await session.execute(
      Sql.named('SELECT capacity FROM room_zones WHERE id = CAST(@id AS uuid)'),
      parameters: {'id': zoneId},
    );
    if (result.isEmpty) return null;
    return _intOr(result.first.first, null);
  }

  int? _roomCapacity(Map<String, dynamic>? policy) {
    if (policy == null) return null;
    final maxCapacity = _intOr(policy['max_capacity'], 0) ?? 0;
    if (maxCapacity <= 0) return null;
    final percent = _intOr(policy['max_occupancy_percent'], 100) ?? 100;
    var capacity = (maxCapacity * percent / 100).floor();
    final area = _doubleOr(policy['area']);
    final norm = _doubleOr(policy['area_per_person']);
    if (area != null && norm != null && norm > 0) {
      final byArea = (area / norm).floor();
      if (byArea < capacity) capacity = byArea;
    }
    return capacity;
  }

  static int? _intOr(Object? value, int? fallback) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? fallback;
  }

  static double? _doubleOr(Object? value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '');
  }

  Future<List<Map<String, dynamic>>> _availabilityConflicts(
    Session session, {
    required Map<String, dynamic> slot,
    required DateTime start,
    required DateTime end,
  }) async {
    final conflicts = <Map<String, dynamic>>[];
    final roomId = slot['room_id']?.toString();
    final trainerId = slot['trainer_id']?.toString();
    final instructorId = slot['instructor_id']?.toString();

    // Разовое закрытие центра важнее недельного графика: если интервал
    // попадает в закрытие, остальные проверки доступности не нужны.
    final closures = await session.execute(
      Sql.named('''
        SELECT id, kind, title, starts_at, ends_at
        FROM center_closures
        WHERE status = 1
          AND starts_at < CAST(@finishAt AS timestamptz)
          AND (ends_at IS NULL
               OR ends_at > CAST(@startAt AS timestamptz))
        ORDER BY starts_at
      '''),
      parameters: {'startAt': start, 'finishAt': end},
    );
    if (closures.isNotEmpty) {
      for (final row in closures) {
        conflicts.add({
          'kind': 'closure',
          'name': row[2]?.toString() ?? 'Центр закрыт',
          'reason': _closureReason((row[1] as num).toInt()),
          'closure_id': row[0].toString(),
          'closure_starts_at': (row[3] as DateTime).toUtc().toIso8601String(),
          'closure_ends_at': row[4] == null
              ? null
              : (row[4] as DateTime).toUtc().toIso8601String(),
          'start_at': start.toUtc().toIso8601String(),
          'finish_at': end.toUtc().toIso8601String(),
        });
      }
      return conflicts;
    }

    if (roomId != null) {
      final roomClosures = await session.execute(
        Sql.named('''
          SELECT rc.id, rc.kind, rc.title, rc.starts_at, rc.ends_at, r.name
          FROM room_closures rc
          JOIN rooms r ON r.id = rc.room_id
          WHERE rc.room_id = CAST(@roomId AS uuid) AND rc.status = 1
            AND rc.starts_at < CAST(@finishAt AS timestamptz)
            AND (rc.ends_at IS NULL
                 OR rc.ends_at > CAST(@startAt AS timestamptz))
          ORDER BY rc.starts_at
        '''),
        parameters: {'roomId': roomId, 'startAt': start, 'finishAt': end},
      );
      if (roomClosures.isNotEmpty) {
        for (final row in roomClosures) {
          conflicts.add({
            'kind': 'room_closure',
            'name': row[5]?.toString() ?? 'Помещение закрыто',
            'room_id': roomId,
            'reason': _roomClosureReason((row[1] as num).toInt()),
            'closure_id': row[0].toString(),
            'closure_starts_at': (row[3] as DateTime).toUtc().toIso8601String(),
            'closure_ends_at': row[4] == null
                ? null
                : (row[4] as DateTime).toUtc().toIso8601String(),
            'start_at': start.toUtc().toIso8601String(),
            'finish_at': end.toUtc().toIso8601String(),
          });
        }
        return conflicts;
      }
    }

    final centerRows = await session.execute(
      Sql.named('''
        WITH cfg AS (
          SELECT COALESCE(
            (SELECT timezone FROM center_settings LIMIT 1),
            'Asia/Yekaterinburg'
          ) AS zone
        ), local AS (
          SELECT
            EXTRACT(ISODOW FROM CAST(@startAt AS timestamptz) AT TIME ZONE cfg.zone)::int AS dow,
            (CAST(@startAt AS timestamptz) AT TIME ZONE cfg.zone)::time AS start_local,
            (CAST(@finishAt AS timestamptz) AT TIME ZONE cfg.zone)::time AS finish_local
          FROM cfg
        )
        SELECT w.start_time, w.end_time, w.is_day_off,
               l.start_local, l.finish_local
        FROM work_schedules w
        CROSS JOIN local l
        WHERE w.day_of_week = l.dow
          AND w.archived_at IS NULL
          AND COALESCE(w.is_day_off, false) = false
      '''),
      parameters: {'startAt': start, 'finishAt': end},
    );
    if (centerRows.isEmpty) {
      final dayOffRows = await session.execute(
        Sql.named('''
          WITH cfg AS (
            SELECT COALESCE(
              (SELECT timezone FROM center_settings LIMIT 1),
              'Asia/Yekaterinburg'
            ) AS zone
          ), local AS (
            SELECT EXTRACT(ISODOW FROM CAST(@startAt AS timestamptz) AT TIME ZONE cfg.zone)::int AS dow
            FROM cfg
          )
          SELECT 1
          FROM work_schedules w CROSS JOIN local l
          WHERE w.day_of_week = l.dow
            AND w.archived_at IS NULL
            AND COALESCE(w.is_day_off, false) = true
        '''),
        parameters: {'startAt': start},
      );
      if (dayOffRows.isNotEmpty) {
        conflicts.add({
          'kind': 'center',
          'name': 'Центр',
          'reason': 'day_off',
          'start_at': start.toUtc().toIso8601String(),
          'finish_at': end.toUtc().toIso8601String(),
        });
      }
    } else {
      final row = centerRows.first;
      final startLocal = row[3];
      final finishLocal = row[4];
      final outside =
          _timeBefore(startLocal, row[0]) || _timeAfter(finishLocal, row[1]);
      if (outside) {
        conflicts.add({
          'kind': 'center',
          'name': 'Центр',
          'reason': 'outside_hours',
          'start_at': start.toUtc().toIso8601String(),
          'finish_at': end.toUtc().toIso8601String(),
          'open_time': _formatTime(row[0]),
          'close_time': _formatTime(row[1]),
        });
      }
    }

    if (roomId != null) {
      final roomRows = await session.execute(
        Sql.named('''
          WITH cfg AS (
            SELECT COALESCE(
              (SELECT timezone FROM center_settings LIMIT 1),
              'Asia/Yekaterinburg'
            ) AS zone
          ), local AS (
            SELECT
              EXTRACT(ISODOW FROM CAST(@startAt AS timestamptz) AT TIME ZONE cfg.zone)::int AS dow,
              (CAST(@startAt AS timestamptz) AT TIME ZONE cfg.zone)::time AS start_local,
              (CAST(@finishAt AS timestamptz) AT TIME ZONE cfg.zone)::time AS finish_local
            FROM cfg
          )
          SELECT r.name, rs.is_working_day, rs.open_time, rs.close_time,
                 l.start_local, l.finish_local
          FROM room_schedules rs
          JOIN rooms r ON r.id = rs.room_id
          CROSS JOIN local l
          WHERE rs.room_id = CAST(@roomId AS uuid)
            AND rs.day_of_week = l.dow
        '''),
        parameters: {'roomId': roomId, 'startAt': start, 'finishAt': end},
      );
      if (roomRows.isNotEmpty) {
        final row = roomRows.first;
        final working = row[1] != false;
        final outside =
            _timeBefore(row[4], row[2]) || _timeAfter(row[5], row[3]);
        if (!working || outside) {
          conflicts.add({
            'kind': 'room',
            'name': row[0]?.toString() ?? 'Помещение',
            'reason': working ? 'outside_hours' : 'day_off',
            'start_at': start.toUtc().toIso8601String(),
            'finish_at': end.toUtc().toIso8601String(),
            'open_time': _formatTime(row[2]),
            'close_time': _formatTime(row[3]),
          });
        }
      }
    }

    if (trainerId != null || instructorId != null) {
      final slotId = slot['id']?.toString();
      final trainerCondition = [
        if (trainerId != null)
          '(ts.trainer_id = CAST(@trainerId AS uuid) '
              'OR g.primary_trainer_id = CAST(@trainerId AS uuid))',
        if (instructorId != null)
          '(ts.instructor_id = CAST(@instructorId AS uuid) '
              'OR g.primary_instructor_id = CAST(@instructorId AS uuid))',
      ].join(' OR ');
      final groupRows = await session.execute(
        Sql.named('''
          WITH cfg AS (
            SELECT COALESCE(
              (SELECT timezone FROM center_settings LIMIT 1),
              'Asia/Yekaterinburg'
            ) AS zone
          ), local AS (
            SELECT
              EXTRACT(ISODOW FROM CAST(@startAt AS timestamptz) AT TIME ZONE cfg.zone)::int AS dow,
              (CAST(@startAt AS timestamptz) AT TIME ZONE cfg.zone)::time AS start_local,
              (CAST(@finishAt AS timestamptz) AT TIME ZONE cfg.zone)::time AS finish_local
            FROM cfg
          )
          SELECT g.id, g.name, ss.start_time, ss.end_time
          FROM training_slots ts
          JOIN training_groups g ON g.id = ts.group_id
          JOIN schedule_slots ss ON ss.training_slot_id = ts.id
          CROSS JOIN local l
          WHERE ts.format = 3
            AND ts.archived_at IS NULL
            AND COALESCE(ts.is_active, true) = true
            AND COALESCE(ss.is_active, true) = true
            AND ss.day_of_week = l.dow
            AND COALESCE(g.is_active, true) = true
            AND (g.end_date IS NULL
                 OR g.end_date >= CAST(@startAt AS timestamptz))
            AND (CAST(@slotId AS uuid) IS NULL
                 OR ts.id <> CAST(@slotId AS uuid))
            AND ($trainerCondition)
            AND ss.start_time < l.finish_local
            AND ss.end_time > l.start_local
        '''),
        parameters: {
          'startAt': start,
          'finishAt': end,
          'slotId': slotId,
          if (trainerId != null) 'trainerId': trainerId,
          if (instructorId != null) 'instructorId': instructorId,
        },
      );
      for (final row in groupRows) {
        conflicts.add({
          'kind': 'group',
          'name': row[1]?.toString() ?? 'Групповое занятие',
          'group_id': row[0].toString(),
          'reason': 'group_slot',
          'start_at': start.toUtc().toIso8601String(),
          'finish_at': end.toUtc().toIso8601String(),
        });
      }
    }

    if (trainerId != null || instructorId != null || roomId != null) {
      // Серии групп, у которых ещё нет материализованных занятий:
      // проверяем правило по календарной дате, а не по дням недели.
      final ruleCondition = [
        if (trainerId != null)
          'g.primary_trainer_id = CAST(@trainerId AS uuid)',
        if (instructorId != null)
          'g.primary_instructor_id = CAST(@instructorId AS uuid)',
        if (roomId != null) 'g.primary_room_id = CAST(@roomId AS uuid)',
      ].join(' OR ');
      final ruleRows = await session.execute(
        Sql.named('''
          WITH cfg AS (
            SELECT COALESCE(
              (SELECT timezone FROM center_settings LIMIT 1),
              'Asia/Yekaterinburg'
            ) AS zone
          ), local AS (
            SELECT
              (CAST(@startAt AS timestamptz) AT TIME ZONE cfg.zone)::date AS local_date,
              (CAST(@startAt AS timestamptz) AT TIME ZONE cfg.zone)::time AS local_start,
              (CAST(@finishAt AS timestamptz) AT TIME ZONE cfg.zone)::time AS local_finish
            FROM cfg
          )
          SELECT r.id, r.group_id, r.step, r.weekdays, r.start_time,
                 r.duration_minutes, g.name, g.start_date,
                 l.local_date, l.local_start, l.local_finish
          FROM group_schedule_rules r
          JOIN training_groups g ON g.id = r.group_id
          CROSS JOIN local l
          WHERE r.is_active
            AND COALESCE(g.is_active, true) = true
            AND (g.end_date IS NULL
                 OR g.end_date >= CAST(@startAt AS timestamptz))
            AND (g.start_date <= CAST(@startAt AS timestamptz))
            AND (CAST(@ruleId AS uuid) IS NULL
                 OR r.id <> CAST(@ruleId AS uuid))
            AND ($ruleCondition)
        '''),
        parameters: {
          'startAt': start,
          'finishAt': end,
          'ruleId': slot['group_schedule_rule_id'],
          if (trainerId != null) 'trainerId': trainerId,
          if (instructorId != null) 'instructorId': instructorId,
          if (roomId != null) 'roomId': roomId,
        },
      );
      for (final row in ruleRows) {
        final map = row.toColumnMap();
        final rule = GroupScheduleRule(
          id: map['id'].toString(),
          groupId: map['group_id'].toString(),
          step: (map['step'] as num).toInt(),
          weekdays: [
            for (final day in (map['weekdays'] as List? ?? const []))
              (day as num).toInt(),
          ],
          startTime: TimeOfDayCustom.fromJson(_formatTime(map['start_time'])),
          durationMinutes: (map['duration_minutes'] as num).toInt(),
        );
        final localDate = map['local_date'] as DateTime;
        final localStart = _timeToMinutes(map['local_start']);
        final localFinish = _timeToMinutes(map['local_finish']);
        final ruleStart = rule.startTime.hour * 60 + rule.startTime.minute;
        final anchor = map['start_date'] as DateTime;
        if (!rule.occursOn(localDate, anchor: anchor)) continue;
        if (ruleStart >= localFinish ||
            ruleStart + rule.durationMinutes <= localStart) {
          continue;
        }
        conflicts.add({
          'kind': 'group',
          'name': map['name']?.toString() ?? 'Групповое занятие',
          'group_id': map['group_id'].toString(),
          'reason': 'group_rule',
          'start_at': start.toUtc().toIso8601String(),
          'finish_at': end.toUtc().toIso8601String(),
        });
      }
    }

    return conflicts;
  }

  // ---------------------------------------------------------------------------
  // Услуги и медицинский допуск
  // ---------------------------------------------------------------------------

  Future<Map<String, dynamic>?> purchase(
    String purchaseId, {
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        SELECT p.id, p.client_id, p.status, p.total_uses, p.used_uses,
               p.actual_expiry_date, p.expiry_date,
               s.name AS service_name, s.requires_medical_check
        FROM service_purchases p
        JOIN services s ON s.id = p.service_id
        WHERE p.id = CAST(@id AS uuid) AND p.archived_at IS NULL
      '''),
      parameters: {'id': purchaseId},
    );
    if (result.isEmpty) return null;
    return result.first.toColumnMap();
  }

  /// Занятые (зарезервированные, но не списанные) использования покупки.
  Future<int> pendingUsages(String purchaseId, {Session? session}) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        SELECT COUNT(*)::int FROM service_usages
        WHERE purchase_id = CAST(@id AS uuid) AND status = 0
      '''),
      parameters: {'id': purchaseId},
    );
    return (result.first[0] as num).toInt();
  }

  Future<bool> hasActivePurchase(
    String clientId,
    DateTime at, {
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        SELECT 1 FROM service_purchases p
        JOIN services s ON s.id = p.service_id
        WHERE p.client_id = CAST(@clientId AS uuid)
          AND p.archived_at IS NULL
          AND p.status = 1
          AND s.grants_access = TRUE
          AND (p.actual_expiry_date IS NULL
               OR p.actual_expiry_date >= CAST(@at AS timestamptz))
          AND (p.total_uses IS NULL OR p.total_uses - p.used_uses > 0)
        LIMIT 1
      '''),
      parameters: {'clientId': clientId, 'at': at},
    );
    return result.isNotEmpty;
  }

  Future<bool> hasActiveClearance(
    String clientId,
    DateTime at, {
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        SELECT 1 FROM medical_clearances
        WHERE client_id = CAST(@clientId AS uuid)
          AND status = 0
          AND valid_from <= CAST(@at AS timestamptz)
          AND (valid_to IS NULL OR valid_to >= CAST(@at AS timestamptz))
        LIMIT 1
      '''),
      parameters: {'clientId': clientId, 'at': at},
    );
    return result.isNotEmpty;
  }

  Future<void> insertUsage({
    required String purchaseId,
    required String clientId,
    required String lessonId,
    required String createdBy,
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    await conn.execute(
      Sql.named('''
        INSERT INTO service_usages (
          purchase_id, client_id, lesson_id, status, created_by
        ) VALUES (
          CAST(@purchaseId AS uuid), CAST(@clientId AS uuid),
          CAST(@lessonId AS uuid), 0, CAST(@createdBy AS uuid)
        )
      '''),
      parameters: {
        'purchaseId': purchaseId,
        'clientId': clientId,
        'lessonId': lessonId,
        'createdBy': _idOrNull(createdBy),
      },
    );
  }

  Future<void> releaseUsages(String lessonId, {Session? session}) async {
    final conn = session ?? await _db.connection;
    await conn.execute(
      Sql.named('''
        UPDATE service_usages SET status = 2
        WHERE lesson_id = CAST(@lessonId AS uuid) AND status = 0
      '''),
      parameters: {'lessonId': lessonId},
    );
  }

  /// Удаляет резервы услуги черновика (занятие ещё не было обязательством).
  Future<void> deleteReservedUsages(String lessonId, {Session? session}) async {
    final conn = session ?? await _db.connection;
    await conn.execute(
      Sql.named('''
        DELETE FROM service_usages
        WHERE lesson_id = CAST(@lessonId AS uuid) AND status = 0
      '''),
      parameters: {'lessonId': lessonId},
    );
  }

  Future<void> deleteLesson(String lessonId, {Session? session}) async {
    final conn = session ?? await _db.connection;
    await conn.execute(
      Sql.named('DELETE FROM lessons WHERE id = CAST(@lessonId AS uuid)'),
      parameters: {'lessonId': lessonId},
    );
  }

  Future<void> updateParticipantStatus({
    required String lessonId,
    required String participantId,
    required int status,
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    await conn.execute(
      Sql.named('''
        UPDATE lesson_participants
           SET status = @status
         WHERE id = CAST(@participantId AS uuid)
           AND lesson_id = CAST(@lessonId AS uuid)
      '''),
      parameters: {
        'lessonId': lessonId,
        'participantId': participantId,
        'status': status,
      },
    );
  }

  /// Списывает резерв услуги присутствовавшего участника.
  Future<void> writeOffUsage({
    required String lessonId,
    required String clientId,
    required String userId,
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    await conn.execute(
      Sql.named('''
        UPDATE service_usages
           SET status = 1, consumed_at = NOW(), consumed_by = CAST(@userId AS uuid)
         WHERE lesson_id = CAST(@lessonId AS uuid)
           AND client_id = CAST(@clientId AS uuid)
           AND status = 0
      '''),
      parameters: {
        'lessonId': lessonId,
        'clientId': clientId,
        'userId': _idOrNull(userId),
      },
    );
  }

  /// Освобождает резерв услуги отсутствовавшего участника.
  Future<void> releaseUsageForClient({
    required String lessonId,
    required String clientId,
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    await conn.execute(
      Sql.named('''
        UPDATE service_usages
           SET status = 2
         WHERE lesson_id = CAST(@lessonId AS uuid)
           AND client_id = CAST(@clientId AS uuid)
           AND status = 0
      '''),
      parameters: {'lessonId': lessonId, 'clientId': clientId},
    );
  }

  Future<Map<String, dynamic>?> completeLessonRow({
    required String lessonId,
    required String userId,
    String? note,
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        UPDATE lessons
           SET complete = 1,
               start_fact_at = COALESCE(start_fact_at, start_plan_at, NOW()),
               finish_fact_at = NOW(),
               note = COALESCE(@note, note),
               updated_at = NOW(),
               updated_by = CAST(@userId AS uuid)
         WHERE id = CAST(@lessonId AS uuid)
           AND COALESCE(complete, 0) = 0
         RETURNING *
      '''),
      parameters: {
        'lessonId': lessonId,
        'userId': _idOrNull(userId),
        'note': note,
      },
    );
    return result.isEmpty ? null : result.first.toColumnMap();
  }

  Future<void> completeBookings(String lessonId, {Session? session}) async {
    final conn = session ?? await _db.connection;
    await conn.execute(
      Sql.named('''
        UPDATE equipment_bookings SET status = 2
        WHERE lesson_id = CAST(@lessonId AS uuid) AND status IN (0, 1)
      '''),
      parameters: {'lessonId': lessonId},
    );
  }

  // ---------------------------------------------------------------------------
  // Оборудование
  // ---------------------------------------------------------------------------

  Future<Map<String, dynamic>?> equipmentType(
    String id, {
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named(
        'SELECT id, name, bookable FROM equipment_types '
        'WHERE id = CAST(@id AS uuid) AND archived_at IS NULL',
      ),
      parameters: {'id': id},
    );
    if (result.isEmpty) return null;
    return result.first.toColumnMap();
  }

  /// Свободный экземпляр типа: не на ТО, не неисправен и без пересекающейся
  /// активной брони.
  Future<Map<String, dynamic>?> findFreeEquipmentItem(
    String typeId,
    DateTime start,
    DateTime end, {
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        SELECT ei.id, ei.inventory_number
        FROM equipment_items ei
        WHERE ei.type_id = CAST(@typeId AS uuid)
          AND ei.bookable = TRUE
          AND ei.archived_at IS NULL
          AND COALESCE(ei.status, 0) NOT IN (3, 4)
          AND NOT EXISTS (
            SELECT 1 FROM equipment_bookings b
            WHERE b.equipment_item_id = ei.id
              AND b.status IN (0, 1)
              AND tstzrange(b.start_time, b.end_time, '[)')
                  && tstzrange(
                       CAST(@startAt AS timestamptz)
                         - (COALESCE((SELECT buffer_minutes FROM center_settings LIMIT 1), 0)
                            * interval '1 minute'),
                       CAST(@finishAt AS timestamptz)
                         + (COALESCE((SELECT buffer_minutes FROM center_settings LIMIT 1), 0)
                            * interval '1 minute'), '[)')
          )
        ORDER BY ei.id
        LIMIT 1
      '''),
      parameters: {'typeId': typeId, 'startAt': start, 'finishAt': end},
    );
    if (result.isEmpty) return null;
    return result.first.toColumnMap();
  }

  Future<void> insertBooking({
    required String equipmentItemId,
    required String lessonId,
    required DateTime start,
    required DateTime end,
    required String userId,
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    await conn.execute(
      Sql.named('''
        INSERT INTO equipment_bookings (
          equipment_item_id, booked_by, start_time, end_time,
          lesson_id, purpose, status
        ) VALUES (
          CAST(@itemId AS uuid), CAST(@userId AS uuid),
          CAST(@startAt AS timestamptz), CAST(@finishAt AS timestamptz),
          CAST(@lessonId AS uuid), 'Занятие', 0
        )
      '''),
      parameters: {
        'itemId': equipmentItemId,
        'userId': _idOrNull(userId),
        'startAt': start,
        'finishAt': end,
        'lessonId': lessonId,
      },
    );
  }

  Future<void> releaseBookings(String lessonId, {Session? session}) async {
    final conn = session ?? await _db.connection;
    await conn.execute(
      Sql.named('''
        UPDATE equipment_bookings SET status = 3
        WHERE lesson_id = CAST(@lessonId AS uuid) AND status IN (0, 1)
      '''),
      parameters: {'lessonId': lessonId},
    );
  }

  Future<void> rescheduleBookings({
    required String lessonId,
    required DateTime oldStart,
    required DateTime oldEnd,
    required DateTime start,
    required DateTime end,
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    await conn.execute(
      Sql.named('''
        UPDATE equipment_bookings SET
          start_time = start_time + (CAST(@startAt AS timestamptz)
            - CAST(@oldStartAt AS timestamptz)),
          end_time = CASE
            WHEN end_time - start_time =
              CAST(@oldEndAt AS timestamptz) - CAST(@oldStartAt AS timestamptz)
            THEN CAST(@finishAt AS timestamptz)
            ELSE end_time + (CAST(@startAt AS timestamptz)
              - CAST(@oldStartAt AS timestamptz))
          END
        WHERE lesson_id = CAST(@lessonId AS uuid) AND status IN (0, 1)
      '''),
      parameters: {
        'lessonId': lessonId,
        'oldStartAt': oldStart,
        'oldEndAt': oldEnd,
        'startAt': start,
        'finishAt': end,
      },
    );
  }

  /// Брони оборудования занятия с фактическими интервалами.
  Future<List<Map<String, dynamic>>> lessonEquipmentBookings(
    String lessonId, {
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        SELECT equipment_item_id, start_time, end_time
        FROM equipment_bookings
        WHERE lesson_id = CAST(@lessonId AS uuid) AND status IN (0, 1)
        ORDER BY start_time, equipment_item_id
      '''),
      parameters: {'lessonId': lessonId},
    );
    return result.map((row) => row.toColumnMap()).toList();
  }

  /// Экземпляры оборудования, забронированные под занятие.
  Future<List<String>> lessonEquipmentIds(
    String lessonId, {
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        SELECT equipment_item_id FROM equipment_bookings
        WHERE lesson_id = CAST(@lessonId AS uuid) AND status IN (0, 1)
      '''),
      parameters: {'lessonId': lessonId},
    );
    return [for (final row in result) row[0].toString()];
  }

  /// Занято ли оборудование другим занятием в новом интервале.
  Future<bool> hasBookingConflict({
    required String equipmentItemId,
    required String lessonId,
    required DateTime start,
    required DateTime end,
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        SELECT 1 FROM equipment_bookings b
        WHERE b.equipment_item_id = CAST(@itemId AS uuid)
          AND b.status IN (0, 1)
          AND (b.lesson_id IS NULL
               OR b.lesson_id <> CAST(@lessonId AS uuid))
          AND tstzrange(b.start_time, b.end_time, '[)')
              && tstzrange(
                   CAST(@startAt AS timestamptz)
                     - (COALESCE((SELECT buffer_minutes FROM center_settings LIMIT 1), 0)
                        * interval '1 minute'),
                   CAST(@finishAt AS timestamptz)
                     + (COALESCE((SELECT buffer_minutes FROM center_settings LIMIT 1), 0)
                        * interval '1 minute'), '[)')
        LIMIT 1
      '''),
      parameters: {
        'itemId': equipmentItemId,
        'lessonId': lessonId,
        'startAt': start,
        'finishAt': end,
      },
    );
    return result.isNotEmpty;
  }

  // ---------------------------------------------------------------------------
  // История занятия
  // ---------------------------------------------------------------------------
  Future<void> insertEvent({
    required String lessonId,
    required String eventType,
    DateTime? oldStartAt,
    DateTime? newStartAt,
    String? oldRoomId,
    String? newRoomId,
    String? reason,
    String? reasonCode,
    String? changedBy,
    String? requestId,
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    await conn.execute(
      Sql.named('''
        INSERT INTO lesson_events (
          lesson_id, event_type, old_start_at, new_start_at,
          old_room_id, new_room_id, reason, reason_code,
          changed_by, request_id
        ) VALUES (
          CAST(@lessonId AS uuid), @eventType,
          CAST(@oldStartAt AS timestamptz), CAST(@newStartAt AS timestamptz),
          CAST(@oldRoomId AS uuid), CAST(@newRoomId AS uuid),
          @reason, @reasonCode, CAST(@changedBy AS uuid),
          CAST(@requestId AS uuid)
        )
      '''),
      parameters: {
        'lessonId': lessonId,
        'eventType': eventType,
        'oldStartAt': oldStartAt,
        'newStartAt': newStartAt,
        'oldRoomId': oldRoomId,
        'newRoomId': newRoomId,
        'reason': reason,
        'reasonCode': reasonCode,
        'changedBy': _idOrNull(changedBy),
        'requestId': requestId,
      },
    );
  }

  Future<List<Map<String, dynamic>>> lessonEvents(
    String lessonId, {
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        SELECT id, event_type, old_start_at, new_start_at,
               old_room_id, new_room_id, reason, reason_code,
               changed_by, changed_at
        FROM lesson_events
        WHERE lesson_id = CAST(@lessonId AS uuid)
        ORDER BY changed_at DESC
      '''),
      parameters: {'lessonId': lessonId},
    );
    return result.map((row) => row.toColumnMap()).toList();
  }

  // ---------------------------------------------------------------------------
  // Вспомогательное
  // ---------------------------------------------------------------------------

  Map<String, Object?> _slotParameters(TrainingSlotInput input, String userId) {
    return {
      'format': input.format,
      'trainerId': input.trainerId,
      'instructorId': input.instructorId,
      'venueType': input.venueType,
      'roomId': input.roomId,
      'roomZoneId': input.roomZoneId,
      'meetingPoint': input.meetingPoint,
      'locationNote': input.locationNote,
      'capacityMin': input.capacityMin,
      'capacityMax': input.capacityMax,
      'durationMinutes': input.durationMinutes,
      'groupId': input.groupId,
      'planId': input.planId,
      'programMode': input.programMode,
      'subgroupCount': input.subgroupCount,
      'isTrial': input.isTrial,
      'equipmentTypeIds': input.equipmentTypeIds.join(','),
      'equipmentIntervals': jsonEncode([
        for (final interval in input.equipmentIntervals) interval.toJson(),
      ]),
      'createdBy': _idOrNull(userId),
    };
  }

  static String? _idOrNull(String? id) {
    if (id == null || id.isEmpty) return null;
    return id;
  }

  static String _closureReason(int kind) => switch (kind) {
    1 => 'holiday',
    2 => 'suspension',
    3 => 'technical',
    _ => 'closure',
  };

  static String _roomClosureReason(int kind) => switch (kind) {
    1 => 'suspension',
    2 => 'technical',
    _ => 'room_closure',
  };

  static bool _timeBefore(Object? left, Object? right) {
    if (left == null || right == null) return false;
    return _timeToMinutes(left) < _timeToMinutes(right);
  }

  static bool _timeAfter(Object? left, Object? right) {
    if (left == null || right == null) return false;
    return _timeToMinutes(left) > _timeToMinutes(right);
  }

  static int _timeToMinutes(Object value) {
    if (value is Time) return value.hour * 60 + value.minute;
    final text = value.toString();
    final parts = text.split(':');
    return int.parse(parts[0]) * 60 + int.parse(parts[1]);
  }

  static String _formatTime(Object? value) {
    if (value == null) return '';
    if (value is Time) {
      return '${value.hour.toString().padLeft(2, '0')}:'
          '${value.minute.toString().padLeft(2, '0')}';
    }
    final text = value.toString();
    return text.length >= 5 ? text.substring(0, 5) : text;
  }
}
