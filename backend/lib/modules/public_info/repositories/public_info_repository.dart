import 'package:fitman_backend/config/database.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:postgres/postgres.dart';

/// Публичные данные для страницы входа: загрузка центра и группа-расписание
/// на выбранную дату. Клиенты, состав групп и служебные поля не выбираются.
abstract class PublicInfoRepository {
  Future<CenterLoad> getCenterLoad();

  Future<PublicSchedule> getSchedule({String? date});

  Future<List<PublicDirection>> getDirections();

  Future<List<PublicScheduleLesson>> getUpcomingLessons({int limit = 3});

  Future<List<PublicStaffMember>> getStaff();
}

class PublicInfoRepositoryImpl implements PublicInfoRepository {
  PublicInfoRepositoryImpl(this._db);

  final Database _db;

  Future<CenterLoad> getCenterLoad() async {
    final conn = await _db.connection;
    final result = await conn.execute('''
      SELECT
        COALESCE(SUM(current.participants), 0)::int AS participants,
        (
          SELECT COALESCE(SUM(max_capacity), 0)::int
            FROM rooms
           WHERE archived_at IS NULL
             AND is_active
             AND is_load_tracked
        ) AS capacity
      FROM (
        SELECT l.id,
               (
                 SELECT COUNT(*)::int
                   FROM lesson_participants lp
                  WHERE lp.lesson_id = l.id
                    AND lp.status <> 3
               ) AS participants
          FROM lessons l
          JOIN rooms r ON r.id = l.room_id
         WHERE l.archived_at IS NULL
           AND COALESCE(l.complete, 0) = 0
           AND l.cancelled_at IS NULL
           AND l.start_plan_at <= NOW()
           AND l.finish_plan_at > NOW()
           AND r.archived_at IS NULL
           AND r.is_active
           AND r.is_load_tracked
      ) current
    ''');

    final row = result.first;
    final participants = (row[0] as num?)?.toInt() ?? 0;
    final capacity = (row[1] as num?)?.toInt() ?? 0;
    final percent = capacity <= 0
        ? 0
        : ((participants * 100) / capacity).round().clamp(0, 100);
    final status = await _getCenterStatus(conn);
    return CenterLoad(
      percent: percent,
      asOf: DateTime.now().toUtc(),
      isOpen: status.isOpen,
      statusText: status.statusText,
    );
  }

  /// Состояние центра по расписанию, текущему времени и закрытиям.
  Future<({bool isOpen, String statusText})> _getCenterStatus(
    Connection connection,
  ) async {
    final rows = await connection.execute('''
      WITH settings AS (
        SELECT COALESCE(
          (SELECT timezone FROM center_settings LIMIT 1),
          'Asia/Yekaterinburg'
        ) AS tz
      ),
      clock AS (
        SELECT s.tz, NOW() AT TIME ZONE s.tz AS local_now
          FROM settings s
      ),
      active_closure AS (
        SELECT cc.id, cc.title
          FROM center_closures cc
         WHERE cc.status = 1
           AND cc.starts_at <= NOW()
           AND (cc.ends_at IS NULL OR cc.ends_at > NOW())
         ORDER BY cc.starts_at DESC
         LIMIT 1
      ),
      schedule AS (
        SELECT ws.id, ws.start_time, ws.end_time, ws.is_day_off
          FROM work_schedules ws, clock c
         WHERE ws.day_of_week = EXTRACT(ISODOW FROM c.local_now)::int
           AND ws.archived_at IS NULL
         LIMIT 1
      )
      SELECT
        to_char(clock.local_now, 'HH24:MI') AS local_time,
        active_closure.title AS closure_title,
        to_char(schedule.start_time, 'HH24:MI') AS start_time,
        to_char(schedule.end_time, 'HH24:MI') AS end_time,
        COALESCE(schedule.is_day_off, FALSE) AS is_day_off,
        (schedule.id IS NOT NULL) AS has_schedule,
        CASE
          WHEN active_closure.id IS NOT NULL THEN FALSE
          WHEN schedule.id IS NULL OR schedule.is_day_off THEN FALSE
          WHEN clock.local_now::time >= schedule.start_time
           AND clock.local_now::time < schedule.end_time THEN TRUE
          ELSE FALSE
        END AS is_open
      FROM clock
      LEFT JOIN active_closure ON TRUE
      LEFT JOIN schedule ON TRUE
    ''');
    final row = rows.first.toColumnMap();
    final isOpen = row['is_open'] == true;
    final activeClosureTitle = row['closure_title']?.toString();
    final hasSchedule = row['has_schedule'] == true;
    final isDayOff = row['is_day_off'] == true;
    final localTime = row['local_time']?.toString() ?? '00:00';
    final startTime = row['start_time']?.toString();
    final endTime = row['end_time']?.toString();

    final String statusText;
    if (activeClosureTitle != null && activeClosureTitle.isNotEmpty) {
      statusText = 'Закрыт: $activeClosureTitle';
    } else if (isOpen) {
      statusText = endTime == null ? 'Открыт' : 'Открыт до $endTime';
    } else if (!hasSchedule) {
      statusText = 'Нет расписания на сегодня';
    } else if (isDayOff) {
      statusText = 'Сегодня выходной';
    } else if (startTime != null && localTime.compareTo(startTime) < 0) {
      statusText = 'Откроется в $startTime';
    } else {
      statusText = 'Закрыт';
    }
    return (isOpen: isOpen, statusText: statusText);
  }

  Future<PublicSchedule> getSchedule({String? date}) async {
    final conn = await _db.connection;
    final zoneResult = await conn.execute('''
      SELECT COALESCE(
        (SELECT timezone FROM center_settings LIMIT 1),
        'Asia/Yekaterinburg'
      )
    ''');
    final timezone = zoneResult.first[0] as String;
    final todayResult = await conn.execute(
      Sql.named("SELECT to_char(NOW() AT TIME ZONE @zone, 'YYYY-MM-DD')"),
      parameters: {'zone': timezone},
    );
    final today = todayResult.first[0] as String;
    final targetDate = date ?? today;

    final result = await conn.execute(
      Sql.named('''
        SELECT l.id,
               COALESCE(g.name, 'Занятие') AS title,
               COALESCE(g.name, '') AS group_name,
               r.name AS room_name,
               NULLIF(TRIM(COALESCE(tr.first_name, '') || ' ' ||
                           COALESCE(tr.last_name, '')), '') AS trainer_name,
               l.start_plan_at,
               l.finish_plan_at,
               COALESCE(ts.capacity_max, g.max_participants, 0)::int
                 AS capacity,
               (
                 SELECT COUNT(*)::int
                   FROM lesson_participants lp
                  WHERE lp.lesson_id = l.id
                    AND lp.status <> 3
               ) AS participants
          FROM lessons l
          JOIN training_groups g ON g.id = l.group_id
          LEFT JOIN rooms r ON r.id = l.room_id
          LEFT JOIN training_slots ts ON ts.id = l.training_slot_id
          LEFT JOIN users tr
            ON tr.id = COALESCE(l.trainer_id, l.instructor_id)
         WHERE l.archived_at IS NULL
           AND COALESCE(l.complete, 0) <> 2
           AND l.cancelled_at IS NULL
           AND l.published_at IS NOT NULL
           AND g.archived_at IS NULL
           AND COALESCE(g.is_active, TRUE)
           AND (l.start_plan_at AT TIME ZONE @zone)::date
               = CAST(@date AS date)
         ORDER BY l.start_plan_at
      '''),
      parameters: {'zone': timezone, 'date': targetDate},
    );

    return PublicSchedule(
      date: targetDate,
      timezone: timezone,
      lessons: [
        for (final row in result)
          PublicScheduleLesson(
            id: row[0].toString(),
            title: row[1]?.toString() ?? 'Занятие',
            groupName: row[2]?.toString() ?? '',
            roomName: row[3]?.toString(),
            trainerName: row[4]?.toString(),
            startAt: (row[5] as DateTime).toUtc(),
            finishAt: (row[6] as DateTime).toUtc(),
            capacity: (row[7] as num?)?.toInt() ?? 0,
            participants: (row[8] as num?)?.toInt() ?? 0,
          ),
      ],
    );
  }

  @override
  Future<List<PublicDirection>> getDirections() async {
    final conn = await _db.connection;
    final result = await conn.execute('''
      SELECT g.id, g.name, COALESCE(g.description, ''),
             g.photo_urls->>0 AS photo_url,
             next_lesson.start_plan_at
        FROM training_groups g
        LEFT JOIN LATERAL (
          SELECT l.start_plan_at
            FROM lessons l
           WHERE l.group_id = g.id
             AND l.archived_at IS NULL
             AND COALESCE(l.complete, 0) <> 2
             AND l.cancelled_at IS NULL
             AND l.published_at IS NOT NULL
             AND l.start_plan_at >= NOW()
           ORDER BY l.start_plan_at
           LIMIT 1
        ) next_lesson ON TRUE
       WHERE g.archived_at IS NULL
         AND COALESCE(g.is_active, TRUE)
       ORDER BY next_lesson.start_plan_at NULLS LAST, g.name
       LIMIT 6
    ''');
    return [
      for (final row in result)
        PublicDirection(
          id: row[0].toString(),
          name: row[1]?.toString() ?? '',
          description: row[2]?.toString() ?? '',
          photoUrl: row[3]?.toString(),
          nextLessonAt: row[4] as DateTime?,
        ),
    ];
  }

  @override
  Future<List<PublicScheduleLesson>> getUpcomingLessons({int limit = 3}) async {
    final conn = await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        SELECT l.id,
               COALESCE(g.name, 'Занятие') AS title,
               COALESCE(g.name, '') AS group_name,
               r.name AS room_name,
               NULLIF(TRIM(COALESCE(tr.first_name, '') || ' ' ||
                           COALESCE(tr.last_name, '')), '') AS trainer_name,
               l.start_plan_at,
               l.finish_plan_at,
               COALESCE(ts.capacity_max, g.max_participants, 0)::int
                 AS capacity,
               (
                 SELECT COUNT(*)::int
                   FROM lesson_participants lp
                  WHERE lp.lesson_id = l.id
                    AND lp.status <> 3
               ) AS participants
          FROM lessons l
          JOIN training_groups g ON g.id = l.group_id
          LEFT JOIN rooms r ON r.id = l.room_id
          LEFT JOIN training_slots ts ON ts.id = l.training_slot_id
          LEFT JOIN users tr
            ON tr.id = COALESCE(l.trainer_id, l.instructor_id)
         WHERE l.archived_at IS NULL
           AND COALESCE(l.complete, 0) <> 2
           AND l.cancelled_at IS NULL
           AND l.published_at IS NOT NULL
           AND g.archived_at IS NULL
           AND COALESCE(g.is_active, TRUE)
           AND l.start_plan_at >= NOW()
         ORDER BY l.start_plan_at
         LIMIT @limit
      '''),
      parameters: {'limit': limit.clamp(1, 6)},
    );
    return [
      for (final row in result)
        PublicScheduleLesson(
          id: row[0].toString(),
          title: row[1]?.toString() ?? 'Занятие',
          groupName: row[2]?.toString() ?? '',
          roomName: row[3]?.toString(),
          trainerName: row[4]?.toString(),
          startAt: (row[5] as DateTime).toUtc(),
          finishAt: (row[6] as DateTime).toUtc(),
          capacity: (row[7] as num?)?.toInt() ?? 0,
          participants: (row[8] as num?)?.toInt() ?? 0,
        ),
    ];
  }

  @override
  Future<List<PublicStaffMember>> getStaff() async {
    final conn = await _db.connection;
    final result = await conn.execute('''
      WITH staff AS (
        SELECT DISTINCT ON (u.id)
               u.id,
               NULLIF(TRIM(
                 COALESCE(u.last_name, '') || ' ' ||
                 COALESCE(u.first_name, '') || ' ' ||
                 COALESCE(u.middle_name, '')
               ), '') AS name,
               r.name AS role,
               COALESCE(ep.specialization, '') AS specialization,
               ep.work_experience,
               u.photo_url
          FROM users u
          JOIN user_roles ur
            ON ur.user_id = u.id AND ur.archived_at IS NULL
          JOIN roles r
            ON r.id = ur.role_id AND r.archived_at IS NULL
          LEFT JOIN employee_profiles ep
            ON ep.user_id = u.id AND ep.archived_at IS NULL
         WHERE u.archived_at IS NULL
           AND r.name IN ('trainer', 'instructor', 'manager')
         ORDER BY u.id,
                  CASE r.name
                    WHEN 'trainer' THEN 1
                    WHEN 'instructor' THEN 2
                    ELSE 3
                  END
      )
      SELECT id, name, role, specialization, work_experience, photo_url
        FROM staff
       WHERE name IS NOT NULL AND name <> ''
       ORDER BY CASE role
                  WHEN 'trainer' THEN 1
                  WHEN 'instructor' THEN 2
                  ELSE 3
                END,
                name
    ''');
    return [
      for (final row in result)
        PublicStaffMember(
          id: row[0].toString(),
          name: row[1].toString(),
          role: row[2].toString(),
          specialization: row[3]?.toString() ?? '',
          workExperience: (row[4] as num?)?.toInt(),
          photoUrl: row[5]?.toString(),
        ),
    ];
  }
}
