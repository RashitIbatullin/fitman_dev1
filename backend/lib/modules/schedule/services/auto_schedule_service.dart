import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/schedule/models/schedule_inputs.dart';
import 'package:fitman_backend/modules/schedule/repositories/training_slot_repository.dart';
import 'package:fitman_backend/modules/schedule/services/training_slot_service.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:postgres/postgres.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Автоматическое составление индивидуального расписания по предпочтениям.
///
/// Клиенты обрабатываются в порядке регистрации: более ранний клиент первым
/// получает свободное время, тренера и помещение. Для каждого клиента
/// создаются индивидуальные слоты с недельной повторяемостью и занятия на
/// выбранный период.
class AutoScheduleService {
  AutoScheduleService(this._db, this._slotService, this._slotRepository);

  final Database _db;
  final TrainingSlotService _slotService;
  final TrainingSlotRepository _slotRepository;

  static const int maxPeriodDays = 31;

  Future<AutoScheduleResult> build({
    required String startDate,
    required String endDate,
    required int sessionsPerWeek,
    required int durationMinutes,
    required bool onlyUnscheduled,
    required bool publish,
    Iterable<String>? clientIds,
    required AuditContext audit,
  }) async {
    _validateArgumentPeriod(startDate, endDate);
    if (sessionsPerWeek < 1 || sessionsPerWeek > 7) {
      throw const ValidationException(
        'Число занятий на клиента в неделю должно быть от 1 до 7',
      );
    }
    if (durationMinutes < 30 || durationMinutes > 180) {
      throw const ValidationException(
        'Длительность занятия должна быть от 30 до 180 минут',
      );
    }
    final start = _dateOnly(DateTime.parse(startDate));
    final end = _dateOnly(DateTime.parse(endDate));
    if (end.isBefore(start)) {
      throw const ValidationException(
        'Дата окончания не может быть раньше даты начала',
      );
    }
    if (end.difference(start).inDays > maxPeriodDays) {
      throw const ValidationException(
        'Период авторасписания не должен превышать $maxPeriodDays дней',
      );
    }

    tzdata.initializeTimeZones();
    final timezone = await _loadTimezone();
    final location = tz.getLocation(timezone);
    final now = tz.TZDateTime.now(location);
    final today = DateTime(now.year, now.month, now.day);
    final effectiveStart = start.isBefore(today) ? today : start;
    if (end.isBefore(effectiveStart)) {
      throw const ValidationException('Период авторасписания уже закончился');
    }
    final periodStart = tz.TZDateTime(
      location,
      effectiveStart.year,
      effectiveStart.month,
      effectiveStart.day,
    );
    final periodEndExclusive = tz.TZDateTime(
      location,
      end.year,
      end.month,
      end.day,
    ).add(const Duration(days: 1));

    final clients = await _loadClients(
      periodStart: periodStart,
      periodEndExclusive: periodEndExclusive,
      onlyUnscheduled: onlyUnscheduled,
      clientIds: clientIds,
    );
    final preferences = await _loadPreferences();
    final trainers = await _loadTrainers(
      periodStart: periodStart,
      periodEndExclusive: periodEndExclusive,
    );
    final rooms = await _loadRooms(
      periodStart: periodStart,
      periodEndExclusive: periodEndExclusive,
    );
    final dayLoads = await _loadDayLoads(
      periodStart: periodStart,
      periodEndExclusive: periodEndExclusive,
      timezone: timezone,
    );
    final issues = <AutoScheduleIssue>[];
    var clientsScheduled = 0;
    var slotsCreated = 0;
    var lessonsCreated = 0;
    final connection = await _db.connection;

    if (trainers.isEmpty || rooms.isEmpty) {
      throw const ValidationException(
        'Нет активных тренеров или помещений для составления расписания',
      );
    }

    for (final client in clients) {
      final clientPreferences = preferences[client.id] ?? const [];
      if (clientPreferences.isEmpty) {
        issues.add(
          AutoScheduleIssue(
            clientId: client.id,
            clientName: client.name,
            message: 'Не заданы предпочтения по времени',
          ),
        );
        continue;
      }
      final orderedPreferences = [...clientPreferences]
        ..sort((a, b) {
          final byLoad = (dayLoads[a.dayOfWeek] ?? 0).compareTo(
            dayLoads[b.dayOfWeek] ?? 0,
          );
          if (byLoad != 0) return byLoad;
          return a.dayOfWeek.compareTo(b.dayOfWeek);
        });
      var scheduledForClient = 0;
      final usedDays = <int>{};
      for (final preference in orderedPreferences) {
        if (scheduledForClient >= sessionsPerWeek) break;
        if (!usedDays.add(preference.dayOfWeek)) continue;
        final dates = _datesForWeekday(
          effectiveStart,
          end,
          preference.dayOfWeek,
        );
        if (dates.isEmpty) continue;
        final placement = await _findPlacement(
          client: client,
          preference: preference,
          dates: dates,
          durationMinutes: durationMinutes,
          location: location,
          now: now,
          trainers: trainers,
          rooms: rooms,
          connection: connection,
        );
        if (placement == null) continue;
        final created = await _createSlotAndLessons(
          client: client,
          placement: placement,
          durationMinutes: durationMinutes,
          audit: audit,
          publish: publish,
        );
        if (created == null) continue;
        scheduledForClient++;
        slotsCreated++;
        lessonsCreated += created.lessonsCreated;
        final trainer = trainers.firstWhere(
          (item) => item.id == placement.trainerId,
        );
        final room = rooms.firstWhere((item) => item.id == placement.roomId);
        trainer.load += placement.startTimes.length;
        room.load += placement.startTimes.length;
        dayLoads[preference.dayOfWeek] =
            (dayLoads[preference.dayOfWeek] ?? 0) + placement.startTimes.length;
      }
      if (scheduledForClient == 0) {
        issues.add(
          AutoScheduleIssue(
            clientId: client.id,
            clientName: client.name,
            message: 'Не найдено свободное время, тренер и помещение',
          ),
        );
      } else {
        clientsScheduled++;
        if (scheduledForClient < sessionsPerWeek) {
          issues.add(
            AutoScheduleIssue(
              clientId: client.id,
              clientName: client.name,
              message:
                  'Запланировано $scheduledForClient из $sessionsPerWeek '
                  'занятий в неделю',
            ),
          );
        }
      }
    }

    return AutoScheduleResult(
      periodStart: _isoDate(effectiveStart),
      periodEnd: _isoDate(end),
      sessionsPerWeek: sessionsPerWeek,
      durationMinutes: durationMinutes,
      onlyUnscheduled: onlyUnscheduled,
      publish: publish,
      clientsConsidered: clients.length,
      clientsScheduled: clientsScheduled,
      clientsSkipped: clients.length - clientsScheduled,
      slotsCreated: slotsCreated,
      lessonsCreated: lessonsCreated,
      issues: issues,
    );
  }

  Future<_CreatedSlot?> _createSlotAndLessons({
    required _ClientCandidate client,
    required _Placement placement,
    required int durationMinutes,
    required AuditContext audit,
    required bool publish,
  }) async {
    String? slotId;
    try {
      final slot = await _slotService.create(
        TrainingSlotInput(
          format: 1,
          trainerId: placement.trainerId,
          instructorId: null,
          venueType: 1,
          roomId: placement.roomId,
          roomZoneId: null,
          meetingPoint: null,
          locationNote: null,
          capacityMin: 1,
          capacityMax: 1,
          durationMinutes: durationMinutes,
          groupId: null,
          planId: null,
          programMode: 1,
          subgroupCount: 1,
          isTrial: false,
          equipmentTypeIds: const [],
          equipmentIntervals: const [],
          schedule: [
            SlotScheduleInput(
              dayOfWeek: placement.dayOfWeek,
              startTime: _clock(placement.startMinutes),
              endTime: _clock(placement.startMinutes + durationMinutes),
            ),
          ],
        ),
        audit,
      );
      slotId = slot['id']?.toString();
      if (slotId == null || slotId.isEmpty) return null;
      final result = await _slotService.createLessons(
        slotId,
        dates: placement.startTimes,
        participants: [SlotParticipantInput(clientId: client.id)],
        durationMinutes: durationMinutes,
        audit: audit,
      );
      if (result.hasConflicts || result.lessons.isEmpty) {
        await _safeArchive(slotId, audit);
        return null;
      }
      if (publish) {
        try {
          await _slotService.publish(slotId, audit);
        } catch (_) {
          // Слот и занятия уже созданы; публикацию можно повторить вручную.
        }
      }
      return _CreatedSlot(lessonsCreated: result.lessons.length);
    } catch (_) {
      if (slotId != null) {
        await _safeArchive(slotId, audit);
      }
      return null;
    }
  }

  Future<void> _safeArchive(String slotId, AuditContext audit) async {
    try {
      await _slotService.archive(
        slotId,
        'Авторасписание: не удалось создать занятия',
        audit,
      );
    } catch (_) {
      // Оставляем исходную ошибку авторасписания.
    }
  }

  Future<_Placement?> _findPlacement({
    required _ClientCandidate client,
    required _Preference preference,
    required List<DateTime> dates,
    required int durationMinutes,
    required tz.Location location,
    required tz.TZDateTime now,
    required List<_Resource> trainers,
    required List<_Resource> rooms,
    required Session connection,
  }) async {
    final orderedTrainers = [...trainers]
      ..sort((a, b) {
        final aPreferred = a.id == client.trainerId ? 0 : 1;
        final bPreferred = b.id == client.trainerId ? 0 : 1;
        if (aPreferred != bPreferred) return aPreferred.compareTo(bPreferred);
        final byLoad = a.load.compareTo(b.load);
        if (byLoad != 0) return byLoad;
        return a.name.compareTo(b.name);
      });
    final orderedRooms = [...rooms]
      ..sort((a, b) {
        final byLoad = a.load.compareTo(b.load);
        if (byLoad != 0) return byLoad;
        return a.name.compareTo(b.name);
      });
    final startMinutes = preference.startMinutes;
    final lastStart = preference.endMinutes - durationMinutes;
    for (var minutes = startMinutes; minutes <= lastStart; minutes += 30) {
      final validDates = dates.where((date) {
        final candidate = tz.TZDateTime(
          location,
          date.year,
          date.month,
          date.day,
          minutes ~/ 60,
          minutes % 60,
        );
        return candidate.isAfter(now);
      }).toList();
      if (validDates.isEmpty) continue;
      for (final trainer in orderedTrainers) {
        if (trainer.id == client.id) continue;
        for (final room in orderedRooms) {
          var available = true;
          for (final date in validDates) {
            final start = tz.TZDateTime(
              location,
              date.year,
              date.month,
              date.day,
              minutes ~/ 60,
              minutes % 60,
            );
            final end = start.add(Duration(minutes: durationMinutes));
            final conflicts = await _slotRepository.findConflicts(
              connection,
              slot: {
                'trainer_id': trainer.id,
                'instructor_id': null,
                'room_id': room.id,
                'room_zone_id': null,
              },
              start: start,
              end: end,
              clientIds: [client.id],
            );
            if (conflicts.isNotEmpty) {
              available = false;
              break;
            }
          }
          if (available) {
            final startTimes = [
              for (final date in validDates)
                tz.TZDateTime(
                  location,
                  date.year,
                  date.month,
                  date.day,
                  minutes ~/ 60,
                  minutes % 60,
                ),
            ];
            return _Placement(
              trainerId: trainer.id,
              roomId: room.id,
              dayOfWeek: preference.dayOfWeek,
              startMinutes: minutes,
              startTimes: startTimes,
            );
          }
        }
      }
    }
    return null;
  }

  List<DateTime> _datesForWeekday(DateTime start, DateTime end, int weekday) {
    final result = <DateTime>[];
    var cursor = start;
    while (!cursor.isAfter(end)) {
      if (cursor.weekday == weekday) result.add(cursor);
      cursor = cursor.add(const Duration(days: 1));
    }
    return result;
  }

  Future<List<_ClientCandidate>> _loadClients({
    required DateTime periodStart,
    required DateTime periodEndExclusive,
    required bool onlyUnscheduled,
    Iterable<String>? clientIds,
  }) async {
    final conn = await _db.connection;
    final ids = clientIds
        ?.map((id) => id.trim())
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList();
    final clientFilter = ids == null || ids.isEmpty
        ? ''
        : 'AND u.id = ANY(CAST(@clientIds AS uuid[]))';
    final scheduleFilter = onlyUnscheduled
        ? '''
          AND NOT EXISTS (
            SELECT 1 FROM lessons l
            WHERE l.start_plan_at >= @periodStart
              AND l.start_plan_at < @periodEnd
              AND l.archived_at IS NULL
              AND COALESCE(l.complete, 0) <> 2
              AND (
                l.client_id = u.id
                OR EXISTS (
                  SELECT 1 FROM lesson_participants lp
                  WHERE lp.lesson_id = l.id AND lp.client_id = u.id
                )
              )
          )
          '''
        : '';
    final rows = await conn.execute(
      Sql.named('''
        SELECT u.id, u.first_name, u.last_name, u.created_at, cp.trainer_id
        FROM users u
        JOIN client_profiles cp ON cp.user_id = u.id
        WHERE u.archived_at IS NULL
          AND EXISTS (
            SELECT 1 FROM user_roles ur
            JOIN roles r ON r.id = ur.role_id
            WHERE ur.user_id = u.id AND r.name = 'client'
          )
          AND EXISTS (
            SELECT 1 FROM client_schedule_preferences p
            WHERE p.client_id = u.id AND p.archived_at IS NULL
          )
          $clientFilter
          $scheduleFilter
        ORDER BY u.created_at, u.id
      '''),
      parameters: {
        'periodStart': periodStart,
        'periodEnd': periodEndExclusive,
        if (ids != null && ids.isNotEmpty) 'clientIds': '{${ids.join(',')}}',
      },
    );
    return [
      for (final row in rows)
        _ClientCandidate(
          id: row[0].toString(),
          name: '${row[1]} ${row[2]}'.trim(),
          trainerId: row[4]?.toString(),
        ),
    ];
  }

  Future<Map<String, List<_Preference>>> _loadPreferences() async {
    final conn = await _db.connection;
    final rows = await conn.execute(
      Sql.named('''
        SELECT client_id, day_of_week, preferred_start_time,
               preferred_end_time
        FROM client_schedule_preferences
        WHERE archived_at IS NULL
        ORDER BY client_id, day_of_week
      '''),
    );
    final result = <String, List<_Preference>>{};
    for (final row in rows) {
      result
          .putIfAbsent(row[0].toString(), () => [])
          .add(
            _Preference(
              dayOfWeek: (row[1] as num).toInt(),
              startMinutes: _minutesFromTime(row[2]),
              endMinutes: _minutesFromTime(row[3]),
            ),
          );
    }
    return result;
  }

  Future<List<_Resource>> _loadTrainers({
    required DateTime periodStart,
    required DateTime periodEndExclusive,
  }) async {
    final conn = await _db.connection;
    final rows = await conn.execute(
      Sql.named('''
        SELECT u.id, u.first_name, u.last_name,
          (
            SELECT COUNT(*) FROM lessons l
            WHERE l.trainer_id = u.id
              AND l.archived_at IS NULL
              AND COALESCE(l.complete, 0) <> 2
              AND l.start_plan_at >= @periodStart
              AND l.start_plan_at < @periodEnd
          )::int AS load
        FROM users u
        WHERE u.archived_at IS NULL
          AND EXISTS (
            SELECT 1 FROM user_roles ur
            JOIN roles r ON r.id = ur.role_id
            WHERE ur.user_id = u.id
              AND r.name IN ('trainer', 'instructor')
          )
        ORDER BY load, u.last_name, u.first_name, u.id
      '''),
      parameters: {'periodStart': periodStart, 'periodEnd': periodEndExclusive},
    );
    return [
      for (final row in rows)
        _Resource(
          id: row[0].toString(),
          name: '${row[1]} ${row[2]}'.trim(),
          load: (row[3] as num).toInt(),
        ),
    ];
  }

  Future<List<_Resource>> _loadRooms({
    required DateTime periodStart,
    required DateTime periodEndExclusive,
  }) async {
    final conn = await _db.connection;
    final rows = await conn.execute(
      Sql.named('''
        SELECT r.id, r.name,
          (
            SELECT COUNT(*) FROM lessons l
            WHERE l.room_id = r.id
              AND l.archived_at IS NULL
              AND COALESCE(l.complete, 0) <> 2
              AND l.start_plan_at >= @periodStart
              AND l.start_plan_at < @periodEnd
          )::int AS load
        FROM rooms r
        WHERE r.archived_at IS NULL
          AND r.is_active = true
          AND r.is_load_tracked = true
        ORDER BY load, r.name
      '''),
      parameters: {'periodStart': periodStart, 'periodEnd': periodEndExclusive},
    );
    return [
      for (final row in rows)
        _Resource(
          id: row[0].toString(),
          name: row[1].toString(),
          load: (row[2] as num).toInt(),
        ),
    ];
  }

  Future<Map<int, int>> _loadDayLoads({
    required DateTime periodStart,
    required DateTime periodEndExclusive,
    required String timezone,
  }) async {
    final conn = await _db.connection;
    final rows = await conn.execute(
      Sql.named('''
        SELECT EXTRACT(
                 ISODOW FROM l.start_plan_at AT TIME ZONE @timezone
               )::int AS day,
               COUNT(*)::int
        FROM lessons l
        WHERE l.archived_at IS NULL
          AND COALESCE(l.complete, 0) <> 2
          AND l.start_plan_at >= @periodStart
          AND l.start_plan_at < @periodEnd
        GROUP BY 1
      '''),
      parameters: {
        'periodStart': periodStart,
        'periodEnd': periodEndExclusive,
        'timezone': timezone,
      },
    );
    return {
      for (final row in rows) (row[0] as num).toInt(): (row[1] as num).toInt(),
    };
  }

  Future<String> _loadTimezone() async {
    final conn = await _db.connection;
    final rows = await conn.execute(
      Sql.named('''
        SELECT COALESCE(
          (SELECT timezone FROM center_settings LIMIT 1),
          'Asia/Yekaterinburg'
        )
      '''),
    );
    return rows.first[0].toString();
  }

  void _validateArgumentPeriod(String startDate, String endDate) {
    if (DateTime.tryParse(startDate) == null ||
        DateTime.tryParse(endDate) == null) {
      throw const ValidationException('Укажите корректные даты периода');
    }
  }

  static int _minutesFromTime(dynamic value) {
    if (value is Time) {
      return value.hour * 60 + value.minute;
    }
    if (value is DateTime) {
      return value.hour * 60 + value.minute;
    }
    final text = value.toString();
    final parts = text.split(':');
    if (parts.length < 2) {
      throw const ValidationException('Некорректное время');
    }
    return (int.tryParse(parts[0]) ?? 0) * 60 + (int.tryParse(parts[1]) ?? 0);
  }

  static String _clock(int minutes) {
    final normalized = minutes % (24 * 60);
    return '${(normalized ~/ 60).toString().padLeft(2, '0')}:'
        '${(normalized % 60).toString().padLeft(2, '0')}';
  }

  static DateTime _dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  static String _isoDate(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-'
      '${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';
}

class _ClientCandidate {
  const _ClientCandidate({
    required this.id,
    required this.name,
    required this.trainerId,
  });

  final String id;
  final String name;
  final String? trainerId;
}

class _Preference {
  const _Preference({
    required this.dayOfWeek,
    required this.startMinutes,
    required this.endMinutes,
  });

  final int dayOfWeek;
  final int startMinutes;
  final int endMinutes;
}

class _Resource {
  _Resource({required this.id, required this.name, required this.load});

  final String id;
  final String name;
  int load;
}

class _Placement {
  const _Placement({
    required this.trainerId,
    required this.roomId,
    required this.dayOfWeek,
    required this.startMinutes,
    required this.startTimes,
  });

  final String trainerId;
  final String roomId;
  final int dayOfWeek;
  final int startMinutes;
  final List<DateTime> startTimes;
}

class _CreatedSlot {
  const _CreatedSlot({required this.lessonsCreated});

  final int lessonsCreated;
}
