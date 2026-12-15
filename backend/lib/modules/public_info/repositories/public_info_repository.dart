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
    return CenterLoad(percent: percent, asOf: DateTime.now().toUtc());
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
