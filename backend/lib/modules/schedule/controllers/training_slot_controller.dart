import 'dart:convert';

import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:postgres/postgres.dart';
import 'package:shelf/shelf.dart';

/// Обобщённые слоты расписания и создание конкретных занятий.
///
/// Слот — шаблон: формат, тренер, место, вместимость, длительность.
/// Индивидуальные занятия создаются серией конкретных дат; групповые
/// берут состав из training_group_members.
class TrainingSlotController {
  const TrainingSlotController._();

  static Future<Response> list(Request request) async {
    try {
      final db = Database();
      final connection = await db.connection;
      final result = await connection.execute(
        'SELECT * FROM training_slots '
        'WHERE archived_at IS NULL ORDER BY created_at DESC',
      );
      final slots = <Map<String, dynamic>>[];
      for (final row in result) {
        final map = row.toColumnMap();
        final schedule = await _loadSchedule(connection, map['id'].toString());
        slots.add(_slotJson(map, schedule));
      }
      return _json({'slots': slots});
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  /// Помещения для выбора в слоте. Отдельный маршрут, чтобы менеджеру и
  /// тренеру не требовалось право на весь модуль помещений.
  static Future<Response> rooms(Request request) async {
    try {
      final db = Database();
      final connection = await db.connection;
      final result = await connection.execute(
        'SELECT id, name FROM rooms '
        'WHERE archived_at IS NULL AND is_active = TRUE ORDER BY name',
      );
      return _json({
        'rooms': [
          for (final row in result)
            {'id': row[0].toString(), 'name': row[1]},
        ],
      });
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  static Future<Response> create(Request request) async {
    try {
      final user = _user(request);
      final data = await _readJson(request);
      final input = _validateSlot(data);

      final db = Database();
      final connection = await db.connection;
      final result = await connection.runTx((session) async {
        final inserted = await session.execute(
          Sql.named('''
            INSERT INTO training_slots (
              format, trainer_id, instructor_id, venue_type, room_id,
              meeting_point, location_note, capacity_min, capacity_max,
              duration_minutes, group_id, plan_id, created_by, updated_by
            ) VALUES (
              @format, CAST(@trainerId AS uuid), CAST(@instructorId AS uuid),
              @venueType, CAST(@roomId AS uuid), @meetingPoint, @locationNote,
              @capacityMin, @capacityMax, @durationMinutes,
              CAST(@groupId AS uuid), CAST(@planId AS uuid),
              CAST(@createdBy AS uuid), CAST(@createdBy AS uuid)
            ) RETURNING *
          '''),
          parameters: {
            'format': input.format,
            'trainerId': input.trainerId,
            'instructorId': input.instructorId,
            'venueType': input.venueType,
            'roomId': input.roomId,
            'meetingPoint': input.meetingPoint,
            'locationNote': input.locationNote,
            'capacityMin': input.capacityMin,
            'capacityMax': input.capacityMax,
            'durationMinutes': input.durationMinutes,
            'groupId': input.groupId,
            'planId': input.planId,
            'createdBy': user.id,
          },
        );
        final map = inserted.first.toColumnMap();
        final slotId = map['id'].toString();
        await _replaceSchedule(session, slotId, input.schedule);
        final scheduleJson = [
          for (final item in input.schedule)
            {
              'day_of_week': item.dayOfWeek,
              'start_time': item.startTime,
              'end_time': item.endTime,
              'is_active': true,
            },
        ];
        return _slotJson(map, scheduleJson);
      });

      return _json({'slot': result}, status: 201);
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  /// Создаёт серию занятий по слоту на переданные даты.
  static Future<Response> createLessons(
    Request request,
    String slotId,
  ) async {
    try {
      final user = _user(request);
      final data = await _readJson(request);
      final dates = _parseDates(data['dates']);
      final participants = _parseParticipants(data['participants']);

      final db = Database();
      final connection = await db.connection;
      final slotResult = await connection.execute(
        Sql.named(
          'SELECT * FROM training_slots WHERE id = CAST(@id AS uuid) '
          'AND archived_at IS NULL',
        ),
        parameters: {'id': slotId},
      );
      if (slotResult.isEmpty) {
        throw const NotFoundException('Слот не найден');
      }
      final slot = slotResult.first.toColumnMap();
      final format = (slot['format'] as num).toInt();
      final capacityMin = (slot['capacity_min'] as num).toInt();
      final capacityMax = (slot['capacity_max'] as num).toInt();

      final effectiveParticipants = participants.isNotEmpty
          ? participants
          : await _groupParticipants(connection, slot['group_id']?.toString());

      if (effectiveParticipants.length < capacityMin ||
          effectiveParticipants.length > capacityMax) {
        throw ValidationException(
          'Количество участников должно быть от $capacityMin до $capacityMax',
        );
      }

      final requestedDuration = data['duration_minutes'];
      final duration = requestedDuration == null
          ? (slot['duration_minutes'] as num).toInt()
          : _asInt(requestedDuration, 'duration_minutes');
      if (duration < 5 || duration > 480) {
        throw const ValidationException(
          'Длительность должна быть от 5 до 480 минут',
        );
      }
      _ensureNoInternalOverlap(dates, Duration(minutes: duration));

      final conflicts = <Map<String, dynamic>>[];
      for (final start in dates) {
        final end = start.add(Duration(minutes: duration));
        final found = await _findConflicts(
          connection,
          slot: slot,
          start: start,
          end: end,
          clients: effectiveParticipants
              .map((participant) => participant.clientId)
              .toList(),
        );
        conflicts.addAll(found);
      }

      if (conflicts.isNotEmpty) {
        return _json({
          'error': 'Есть конфликты расписания',
          'conflicts': conflicts,
        }, status: 409);
      }

      final lessonIds = await connection.runTx((session) async {
        final ids = <Map<String, dynamic>>[];
        for (final start in dates) {
          final end = start.add(Duration(minutes: duration));
          final firstPlan = effectiveParticipants.isNotEmpty
              ? effectiveParticipants.first.planId
              : null;
          final legacyClient = format == 3
              ? null
              : effectiveParticipants.first.clientId;

          final inserted = await session.execute(
            Sql.named('''
              INSERT INTO lessons (
                training_slot_id, client_training_plan_id, client_id,
                instructor_id, trainer_id, start_plan_at, finish_plan_at,
                complete, format, venue_type, room_id, meeting_point,
                location_note, group_id, created_by
              ) VALUES (
                CAST(@slotId AS uuid), CAST(@planId AS uuid),
                CAST(@clientId AS uuid), CAST(@instructorId AS uuid),
                CAST(@trainerId AS uuid), @startAt, @finishAt, 0,
                @format, @venueType, CAST(@roomId AS uuid), @meetingPoint,
                @locationNote, CAST(@groupId AS uuid), CAST(@createdBy AS uuid)
              ) RETURNING id
            '''),
            parameters: {
              'slotId': slotId,
              'planId': firstPlan,
              'clientId': legacyClient,
              'instructorId': slot['instructor_id'],
              'trainerId': slot['trainer_id'],
              'startAt': start,
              'finishAt': end,
              'format': format,
              'venueType': slot['venue_type'],
              'roomId': slot['room_id'],
              'meetingPoint': slot['meeting_point'],
              'locationNote': slot['location_note'],
              'groupId': slot['group_id'],
              'createdBy': user.id,
            },
          );
          final lessonId = inserted.first.first.toString();

          for (final participant in effectiveParticipants) {
            await session.execute(
              Sql.named('''
                INSERT INTO lesson_participants (
                  lesson_id, client_id, client_training_plan_id,
                  service_purchase_id, status
                ) VALUES (
                  CAST(@lessonId AS uuid), CAST(@clientId AS uuid),
                  CAST(@planId AS uuid), CAST(@serviceId AS uuid), 0
                )
              '''),
              parameters: {
                'lessonId': lessonId,
                'clientId': participant.clientId,
                'planId': participant.planId,
                'serviceId': participant.serviceId,
              },
            );
          }
          ids.add({
            'id': lessonId,
            'start_at': start.toUtc().toIso8601String(),
            'finish_at': end.toUtc().toIso8601String(),
          });
        }
        return ids;
      });

      return _json({'lessons': lessonIds}, status: 201);
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  static Future<List<Map<String, dynamic>>> _findConflicts(
    Session session, {
    required Map<String, dynamic> slot,
    required DateTime start,
    required DateTime end,
    required List<String> clients,
  }) async {
    final conflicts = <Map<String, dynamic>>[];
    final trainerId = slot['trainer_id']?.toString();
    final instructorId = slot['instructor_id']?.toString();
    final roomId = slot['room_id']?.toString();

    if (trainerId != null || instructorId != null) {
      final rows = await session.execute(
        Sql.named('''
          SELECT id, start_plan_at, finish_plan_at,
                 CASE WHEN trainer_id = CAST(@trainerId AS uuid)
                      THEN 'trainer' ELSE 'instructor' END AS kind
          FROM lessons
          WHERE archived_at IS NULL AND COALESCE(complete, 0) <> 2
            AND tstzrange(start_plan_at, finish_plan_at, '[)')
                && tstzrange(@startAt, @finishAt, '[)')
            AND (
              trainer_id = CAST(@trainerId AS uuid)
              OR instructor_id = CAST(@instructorId AS uuid)
            )
        '''),
        parameters: {
          'trainerId': trainerId,
          'instructorId': instructorId,
          'startAt': start,
          'finishAt': end,
        },
      );
      for (final row in rows) {
        conflicts.add({
          'kind': row[3],
          'lesson_id': row[0].toString(),
          'start_at': (row[1] as DateTime).toIso8601String(),
          'finish_at': (row[2] as DateTime).toIso8601String(),
        });
      }
    }

    if (roomId != null) {
      final rows = await session.execute(
        Sql.named('''
          SELECT id, start_plan_at, finish_plan_at
          FROM lessons
          WHERE archived_at IS NULL AND COALESCE(complete, 0) <> 2
            AND room_id = CAST(@roomId AS uuid)
            AND tstzrange(start_plan_at, finish_plan_at, '[)')
                && tstzrange(@startAt, @finishAt, '[)')
        '''),
        parameters: {'roomId': roomId, 'startAt': start, 'finishAt': end},
      );
      for (final row in rows) {
        conflicts.add({
          'kind': 'room',
          'lesson_id': row[0].toString(),
          'start_at': (row[1] as DateTime).toIso8601String(),
          'finish_at': (row[2] as DateTime).toIso8601String(),
        });
      }
    }

    for (final clientId in clients) {
      final rows = await session.execute(
        Sql.named('''
          SELECT l.id, l.start_plan_at, l.finish_plan_at
          FROM lessons l
          WHERE l.archived_at IS NULL AND COALESCE(l.complete, 0) <> 2
            AND tstzrange(l.start_plan_at, l.finish_plan_at, '[)')
                && tstzrange(@startAt, @finishAt, '[)')
            AND (
              l.client_id = CAST(@clientId AS uuid)
              OR EXISTS (
                SELECT 1 FROM lesson_participants lp
                WHERE lp.lesson_id = l.id
                  AND lp.client_id = CAST(@clientId AS uuid)
              )
            )
        '''),
        parameters: {
          'clientId': clientId,
          'startAt': start,
          'finishAt': end,
        },
      );
      for (final row in rows) {
        conflicts.add({
          'kind': 'client',
          'client_id': clientId,
          'lesson_id': row[0].toString(),
          'start_at': (row[1] as DateTime).toIso8601String(),
          'finish_at': (row[2] as DateTime).toIso8601String(),
        });
      }
    }

    conflicts.addAll(
      await _findAvailabilityConflicts(
        session,
        slot: slot,
        start: start,
        end: end,
      ),
    );

    return conflicts;
  }

  static Future<List<Map<String, dynamic>>> _findAvailabilityConflicts(
    Session session, {
    required Map<String, dynamic> slot,
    required DateTime start,
    required DateTime end,
  }) async {
    final conflicts = <Map<String, dynamic>>[];
    final roomId = slot['room_id']?.toString();
    final trainerId = slot['trainer_id']?.toString();
    final instructorId = slot['instructor_id']?.toString();

    final centerRows = await session.execute(
      Sql.named('''
        WITH cfg AS (
          SELECT COALESCE(
            (SELECT timezone FROM center_settings LIMIT 1),
            'Asia/Yekaterinburg'
          ) AS zone
        ), local AS (
          SELECT
            EXTRACT(ISODOW FROM @startAt AT TIME ZONE cfg.zone)::int AS dow,
            (@startAt AT TIME ZONE cfg.zone)::time AS start_local,
            (@finishAt AT TIME ZONE cfg.zone)::time AS finish_local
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
            SELECT EXTRACT(ISODOW FROM @startAt AT TIME ZONE cfg.zone)::int AS dow
            FROM cfg
          )
          SELECT w.start_time, w.end_time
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
      final open = row[0];
      final close = row[1];
      final outside = _timeBefore(startLocal, open) || _timeAfter(finishLocal, close);
      if (outside) {
        conflicts.add({
          'kind': 'center',
          'name': 'Центр',
          'reason': 'outside_hours',
          'start_at': start.toUtc().toIso8601String(),
          'finish_at': end.toUtc().toIso8601String(),
          'open_time': _formatTime(open),
          'close_time': _formatTime(close),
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
              EXTRACT(ISODOW FROM @startAt AT TIME ZONE cfg.zone)::int AS dow,
              (@startAt AT TIME ZONE cfg.zone)::time AS start_local,
              (@finishAt AT TIME ZONE cfg.zone)::time AS finish_local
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
        final open = row[2];
        final close = row[3];
        final startLocal = row[4];
        final finishLocal = row[5];
        final outside =
            _timeBefore(startLocal, open) || _timeAfter(finishLocal, close);
        if (!working || outside) {
          conflicts.add({
            'kind': 'room',
            'name': row[0]?.toString() ?? 'Помещение',
            'reason': working ? 'outside_hours' : 'day_off',
            'start_at': start.toUtc().toIso8601String(),
            'finish_at': end.toUtc().toIso8601String(),
            'open_time': _formatTime(open),
            'close_time': _formatTime(close),
          });
        }
      }
    }

    if (trainerId != null || instructorId != null) {
      final groupRows = await session.execute(
        Sql.named('''
          WITH cfg AS (
            SELECT COALESCE(
              (SELECT timezone FROM center_settings LIMIT 1),
              'Asia/Yekaterinburg'
            ) AS zone
          ), local AS (
            SELECT
              EXTRACT(ISODOW FROM @startAt AT TIME ZONE cfg.zone)::int AS dow,
              (@startAt AT TIME ZONE cfg.zone)::time AS start_local,
              (@finishAt AT TIME ZONE cfg.zone)::time AS finish_local
            FROM cfg
          )
          SELECT g.id, g.name, s.start_time, s.end_time
          FROM group_schedule_slots s
          JOIN training_groups g ON g.id = s.group_id
          CROSS JOIN local l
          WHERE s.day_of_week = l.dow
            AND COALESCE(s.is_active, true) = true
            AND COALESCE(g.is_active, true) = true
            AND (g.end_date IS NULL OR g.end_date >= @startAt)
            AND (
              g.primary_trainer_id = CAST(@trainerId AS uuid)
              OR g.primary_instructor_id = CAST(@instructorId AS uuid)
            )
            AND s.start_time < l.finish_local
            AND s.end_time > l.start_local
        '''),
        parameters: {
          'startAt': start,
          'finishAt': end,
          'trainerId': trainerId,
          'instructorId': instructorId,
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

    return conflicts;
  }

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

  static _SlotInput _validateSlot(Map<String, dynamic> data) {
    final format = _asInt(data['format'], 'format');
    if (![1, 2, 3].contains(format)) {
      throw const ValidationException('Формат должен быть 1, 2 или 3');
    }
    final trainerId = data['trainer_id']?.toString();
    if (trainerId == null || trainerId.isEmpty) {
      throw const ValidationException('Укажите тренера');
    }
    final venueType = _asInt(data['venue_type'] ?? 1, 'venue_type');
    if (![1, 2, 3, 4].contains(venueType)) {
      throw const ValidationException('Неверный тип места');
    }
    final roomId = data['room_id']?.toString();
    if (venueType == 1 && (roomId == null || roomId.isEmpty)) {
      throw const ValidationException('Для помещения укажите room_id');
    }
    if (venueType != 1 && roomId != null && roomId.isNotEmpty) {
      throw const ValidationException('Для улицы или онлайна room_id не нужен');
    }
    final groupId = data['group_id']?.toString();
    if (format == 3 && (groupId == null || groupId.isEmpty)) {
      throw const ValidationException('Для группового слота укажите group_id');
    }
    if (format != 3 && groupId != null && groupId.isNotEmpty) {
      throw const ValidationException('group_id допустим только для группы');
    }

    final capacityMin = _asInt(data['capacity_min'] ?? 1, 'capacity_min');
    final capacityMax =
        _asInt(data['capacity_max'] ?? capacityMin, 'capacity_max');
    if (capacityMin < 1 || capacityMax < capacityMin) {
      throw const ValidationException('Неверная вместимость слота');
    }
    if (format == 1 && capacityMax != 1) {
      throw const ValidationException(
        'Для индивидуального занятия capacity_max = 1',
      );
    }
    if (format == 2 && (capacityMax < 2 || capacityMax > 4)) {
      throw const ValidationException(
        'Для полуперсонального занятия capacity_max от 2 до 4',
      );
    }
    if (format == 3 && capacityMax < 2) {
      throw const ValidationException(
        'Для группового занятия capacity_max не меньше 2',
      );
    }

    final duration = _asInt(data['duration_minutes'] ?? 60, 'duration_minutes');
    if (duration < 5 || duration > 480) {
      throw const ValidationException(
        'Длительность должна быть от 5 до 480 минут',
      );
    }

    final schedule = _parseSchedule(data['schedule']);
    return _SlotInput(
      format: format,
      trainerId: trainerId,
      instructorId: data['instructor_id']?.toString(),
      venueType: venueType,
      roomId: venueType == 1 ? roomId : null,
      meetingPoint: data['meeting_point']?.toString(),
      locationNote: data['location_note']?.toString(),
      capacityMin: capacityMin,
      capacityMax: capacityMax,
      durationMinutes: duration,
      groupId: format == 3 ? groupId : null,
      planId: data['plan_id']?.toString(),
      schedule: schedule,
    );
  }

  static List<_ScheduleInput> _parseSchedule(Object? value) {
    if (value == null) return const [];
    if (value is! List) {
      throw const ValidationException('schedule должен быть списком');
    }
    final result = <_ScheduleInput>[];
    for (final item in value) {
      if (item is! Map) {
        throw const ValidationException('Неверный элемент schedule');
      }
      final map = item.cast<String, dynamic>();
      final day = _asInt(map['day_of_week'], 'day_of_week');
      final start = _time(map['start_time'], 'start_time');
      final end = _time(map['end_time'], 'end_time');
      if (day < 1 || day > 7) {
        throw const ValidationException('day_of_week от 1 до 7');
      }
      if (_minutes(start) >= _minutes(end)) {
        throw const ValidationException('Начало должно быть раньше окончания');
      }
      result.add(_ScheduleInput(day, start, end));
    }
    return result;
  }

  static List<DateTime> _parseDates(Object? value) {
    if (value is! List || value.isEmpty) {
      throw const ValidationException('Передайте список дат занятий');
    }
    final result = <DateTime>[];
    for (final item in value) {
      final parsed = DateTime.tryParse(item.toString());
      if (parsed == null) {
        throw const ValidationException('Неверный формат даты занятия');
      }
      result.add(parsed);
    }
    result.sort();
    return result;
  }

  static List<_ParticipantInput> _parseParticipants(Object? value) {
    if (value == null) return const [];
    if (value is! List) {
      throw const ValidationException('participants должен быть списком');
    }
    final result = <_ParticipantInput>[];
    final seen = <String>{};
    for (final item in value) {
      if (item is! Map) {
        throw const ValidationException('Неверный участник');
      }
      final map = item.cast<String, dynamic>();
      final clientId = map['client_id']?.toString();
      if (clientId == null || clientId.isEmpty) {
        throw const ValidationException('У участника не указан client_id');
      }
      if (!seen.add(clientId)) {
        throw const ValidationException('Участник указан дважды');
      }
      result.add(
        _ParticipantInput(
          clientId: clientId,
          planId: map['client_training_plan_id']?.toString(),
          serviceId: map['service_purchase_id']?.toString(),
        ),
      );
    }
    return result;
  }

  static Future<List<_ParticipantInput>> _groupParticipants(
    Session session,
    String? groupId,
  ) async {
    if (groupId == null || groupId.isEmpty) return const [];
    final rows = await session.execute(
      Sql.named('''
        SELECT user_id FROM training_group_members
        WHERE training_group_id = CAST(@groupId AS uuid)
          AND left_at IS NULL
        ORDER BY joined_at
      '''),
      parameters: {'groupId': groupId},
    );
    return rows
        .map(
          (row) => _ParticipantInput(clientId: row[0].toString()),
        )
        .toList();
  }

  static void _ensureNoInternalOverlap(
    List<DateTime> dates,
    Duration duration,
  ) {
    for (var i = 1; i < dates.length; i++) {
      if (dates[i].isBefore(dates[i - 1].add(duration))) {
        throw const ValidationException(
          'Даты занятий пересекаются или повторяются',
        );
      }
    }
  }

  static Future<Map<String, dynamic>> _readJson(Request request) async {
    final body = await request.readAsString();
    if (body.isEmpty) {
      throw const ValidationException('Пустое тело запроса');
    }
    final decoded = jsonDecode(body);
    if (decoded is! Map<String, dynamic>) {
      throw const ValidationException('Ожидается JSON-объект');
    }
    return decoded;
  }

  static User _user(Request request) {
    final user = request.context['user'] as User?;
    if (user == null) {
      throw const UnauthorizedException('Требуется авторизация');
    }
    return user;
  }

  static Future<List<Map<String, dynamic>>> _loadSchedule(
    Session session,
    String slotId,
  ) async {
    final rows = await session.execute(
      Sql.named('''
        SELECT day_of_week, start_time, end_time, is_active
        FROM schedule_slots
        WHERE training_slot_id = CAST(@slotId AS uuid) AND is_active = TRUE
        ORDER BY day_of_week, start_time
      '''),
      parameters: {'slotId': slotId},
    );
    return rows
        .map(
          (row) => {
            'day_of_week': (row[0] as num).toInt(),
            'start_time': _formatTime(row[1]),
            'end_time': _formatTime(row[2]),
            'is_active': row[3],
          },
        )
        .toList();
  }

  static Future<void> _replaceSchedule(
    Session session,
    String slotId,
    List<_ScheduleInput> schedule,
  ) async {
    await session.execute(
      Sql.named(
        'DELETE FROM schedule_slots WHERE training_slot_id = CAST(@slotId AS uuid)',
      ),
      parameters: {'slotId': slotId},
    );
    for (final item in schedule) {
      await session.execute(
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

  static Map<String, dynamic> _slotJson(
    Map<String, dynamic> row,
    List<Map<String, dynamic>> schedule,
  ) {
    final result = Map<String, dynamic>.from(row);
    result['id'] = result['id'].toString();
    for (final field in ['created_at', 'updated_at', 'archived_at']) {
      if (result[field] is DateTime) {
        result[field] = (result[field] as DateTime).toIso8601String();
      }
    }
    result['schedule'] = schedule;
    return result;
  }

  static int _asInt(Object? value, String field) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    final parsed = int.tryParse(value?.toString() ?? '');
    if (parsed == null) {
      throw ValidationException('Поле $field должно быть числом');
    }
    return parsed;
  }

  static String _time(Object? value, String field) {
    final text = value?.toString() ?? '';
    if (!RegExp(r'^([01]\d|2[0-3]):([0-5]\d)$').hasMatch(text)) {
      throw ValidationException('Поле $field должно быть в формате ЧЧ:ММ');
    }
    return text;
  }

  static int _minutes(String time) {
    final parts = time.split(':');
    return int.parse(parts[0]) * 60 + int.parse(parts[1]);
  }

  static String _formatTime(Object? value) {
    if (value is Time) {
      return '${value.hour.toString().padLeft(2, '0')}:'
          '${value.minute.toString().padLeft(2, '0')}';
    }
    final text = value.toString();
    return text.length >= 5 ? text.substring(0, 5) : text;
  }

  static Response _json(Map<String, dynamic> body, {int status = 200}) {
    return Response(
      status,
      body: jsonEncode(body),
      headers: {'Content-Type': 'application/json'},
    );
  }
}

class _SlotInput {
  const _SlotInput({
    required this.format,
    required this.trainerId,
    required this.instructorId,
    required this.venueType,
    required this.roomId,
    required this.meetingPoint,
    required this.locationNote,
    required this.capacityMin,
    required this.capacityMax,
    required this.durationMinutes,
    required this.groupId,
    required this.planId,
    required this.schedule,
  });

  final int format;
  final String trainerId;
  final String? instructorId;
  final int venueType;
  final String? roomId;
  final String? meetingPoint;
  final String? locationNote;
  final int capacityMin;
  final int capacityMax;
  final int durationMinutes;
  final String? groupId;
  final String? planId;
  final List<_ScheduleInput> schedule;
}

class _ScheduleInput {
  const _ScheduleInput(this.dayOfWeek, this.startTime, this.endTime);

  final int dayOfWeek;
  final String startTime;
  final String endTime;
}

class _ParticipantInput {
  const _ParticipantInput({
    required this.clientId,
    this.planId,
    this.serviceId,
  });

  final String clientId;
  final String? planId;
  final String? serviceId;
}
