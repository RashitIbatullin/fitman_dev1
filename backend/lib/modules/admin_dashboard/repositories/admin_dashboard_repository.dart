import 'package:fitman_backend/config/database.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:postgres/postgres.dart';

/// Текущее состояние центра для шапки администратора.
class AdminDashboardCenterSnapshot {
  const AdminDashboardCenterSnapshot({
    required this.timezone,
    required this.isOpen,
    required this.hasSchedule,
    required this.isDayOff,
    required this.localTime,
    this.startTime,
    this.endTime,
    this.activeClosureTitle,
  });

  final String timezone;
  final bool isOpen;
  final bool hasSchedule;
  final bool isDayOff;
  final String localTime;
  final String? startTime;
  final String? endTime;
  final String? activeClosureTitle;
}

/// Ближайшее закрытие центра.
class AdminDashboardClosureData {
  const AdminDashboardClosureData({
    required this.title,
    required this.startsAt,
    this.endsAt,
  });

  final String title;
  final DateTime startsAt;
  final DateTime? endsAt;
}

/// Данные сводки, полученные из БД.
class AdminDashboardData {
  const AdminDashboardData({
    required this.center,
    required this.clientsActive,
    required this.clientsNewThisMonth,
    required this.staffActive,
    required this.groupsActive,
    required this.slotsActive,
    required this.lessonsToday,
    required this.leadsNew,
    required this.cardsActive,
    required this.cardsDebt,
    required this.cardsExpiringSoon,
    required this.equipmentActive,
    required this.maintenanceOpen,
    required this.closuresUpcoming,
    required this.upcomingLessons,
    this.nearestClosure,
  });

  final AdminDashboardCenterSnapshot center;
  final int clientsActive;
  final int clientsNewThisMonth;
  final int staffActive;
  final int groupsActive;
  final int slotsActive;
  final int lessonsToday;
  final int leadsNew;
  final int cardsActive;
  final int cardsDebt;
  final int cardsExpiringSoon;
  final int equipmentActive;
  final int maintenanceOpen;
  final int closuresUpcoming;
  final List<PublicScheduleLesson> upcomingLessons;
  final AdminDashboardClosureData? nearestClosure;
}

/// Источник сводки для главного экрана администратора.
abstract class AdminDashboardRepository {
  Future<AdminDashboardData> getData({String? managerId, String? trainerId});
}

class AdminDashboardRepositoryImpl implements AdminDashboardRepository {
  AdminDashboardRepositoryImpl(this._db);

  final Database _db;

  @override
  Future<AdminDashboardData> getData({
    String? managerId,
    String? trainerId,
  }) async {
    final connection = await _db.connection;
    final center = await _getCenter(connection);
    final counts = await _getCounts(
      connection,
      center.timezone,
      managerId,
      trainerId,
    );
    final upcomingLessons = await _getUpcomingLessons(
      connection,
      center.timezone,
      managerId,
      trainerId,
    );
    final closure = await _getClosureSummary(connection);

    return AdminDashboardData(
      center: center,
      clientsActive: counts.clientsActive,
      clientsNewThisMonth: counts.clientsNewThisMonth,
      staffActive: counts.staffActive,
      groupsActive: counts.groupsActive,
      slotsActive: counts.slotsActive,
      lessonsToday: counts.lessonsToday,
      leadsNew: counts.leadsNew,
      cardsActive: counts.cardsActive,
      cardsDebt: counts.cardsDebt,
      cardsExpiringSoon: counts.cardsExpiringSoon,
      equipmentActive: counts.equipmentActive,
      maintenanceOpen: counts.maintenanceOpen,
      closuresUpcoming: closure.upcomingCount,
      nearestClosure: closure.nearest,
      upcomingLessons: upcomingLessons,
    );
  }

  Future<AdminDashboardCenterSnapshot> _getCenter(Connection connection) async {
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
        clock.tz AS timezone,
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
    return AdminDashboardCenterSnapshot(
      timezone: row['timezone']?.toString() ?? 'Asia/Yekaterinburg',
      isOpen: row['is_open'] == true,
      hasSchedule: row['has_schedule'] == true,
      isDayOff: row['is_day_off'] == true,
      localTime: row['local_time']?.toString() ?? '00:00',
      startTime: row['start_time']?.toString(),
      endTime: row['end_time']?.toString(),
      activeClosureTitle: row['closure_title']?.toString(),
    );
  }

  Future<_AdminDashboardCounts> _getCounts(
    Connection connection,
    String timezone,
    String? managerId,
    String? trainerId,
  ) async {
    final isTrainer = trainerId != null;
    final clientsFilter = isTrainer
        ? '''
          AND id IN (
            SELECT tsb.client_id
              FROM training_slot_bookings tsb
              JOIN training_slots ts ON ts.id = tsb.slot_id
             WHERE (
                 ts.trainer_id = CAST(@trainerId AS uuid)
                 OR ts.instructor_id = CAST(@trainerId AS uuid)
               )
               AND ts.archived_at IS NULL
               AND tsb.status = 0
            UNION
            SELECT tgm.user_id
              FROM training_group_members tgm
              JOIN training_groups tg ON tg.id = tgm.training_group_id
             WHERE (
                 tg.primary_trainer_id = CAST(@trainerId AS uuid)
                 OR tg.primary_instructor_id = CAST(@trainerId AS uuid)
               )
               AND tg.archived_at IS NULL
               AND COALESCE(tg.is_active, TRUE)
               AND tgm.left_at IS NULL
          )
        '''
        : managerId == null
        ? ''
        : '''
          AND id IN (
            SELECT mc.client_id
              FROM manager_clients mc
             WHERE mc.manager_id = CAST(@managerId AS uuid)
          )
        ''';
    final groupsFilter = isTrainer
        ? '''
          AND (
            primary_trainer_id = CAST(@trainerId AS uuid)
            OR primary_instructor_id = CAST(@trainerId AS uuid)
          )
        '''
        : managerId == null
        ? ''
        : 'AND responsible_manager_id = CAST(@managerId AS uuid)';
    final lessonsFilter = isTrainer
        ? '''
          AND (
            l.trainer_id = CAST(@trainerId AS uuid)
            OR l.instructor_id = CAST(@trainerId AS uuid)
          )
        '''
        : managerId == null
        ? ''
        : '''
          AND (
            l.group_id IN (
              SELECT tg.id
                FROM training_groups tg
               WHERE tg.responsible_manager_id = CAST(@managerId AS uuid)
            )
            OR l.client_id IN (
              SELECT mc.client_id
                FROM manager_clients mc
               WHERE mc.manager_id = CAST(@managerId AS uuid)
            )
            OR EXISTS (
              SELECT 1
                FROM lesson_participants lp
                JOIN manager_clients mc ON mc.client_id = lp.client_id
               WHERE lp.lesson_id = l.id
                 AND lp.status <> 3
                 AND mc.manager_id = CAST(@managerId AS uuid)
            )
          )
        ''';
    final slotsFilter = isTrainer
        ? '''
          AND (
            trainer_id = CAST(@trainerId AS uuid)
            OR instructor_id = CAST(@trainerId AS uuid)
          )
        '''
        : '';
    final rows = await connection.execute(
      Sql.named('''
        WITH role_users AS (
          SELECT u.id,
                 u.created_at,
                 BOOL_OR(r.name = 'client') AS is_client,
                 BOOL_OR(r.name <> 'client') AS is_staff
            FROM users u
            JOIN user_roles ur ON ur.user_id = u.id
            JOIN roles r ON r.id = ur.role_id
           WHERE u.archived_at IS NULL
           GROUP BY u.id, u.created_at
        )
        SELECT
          (SELECT COUNT(*)::int
             FROM role_users
            WHERE is_client
              $clientsFilter
          ) AS clients_active,
          (SELECT COUNT(*)::int
             FROM role_users
            WHERE is_client
              AND created_at >=
                  date_trunc('month', NOW() AT TIME ZONE @zone)
                  AT TIME ZONE @zone
              $clientsFilter
          ) AS clients_new_month,
          (SELECT COUNT(*)::int FROM role_users WHERE is_staff) AS staff_active,
          (SELECT COUNT(*)::int
             FROM training_groups
            WHERE archived_at IS NULL
              AND COALESCE(is_active, TRUE)
              $groupsFilter
          ) AS groups_active,
          (SELECT COUNT(*)::int
             FROM training_slots
            WHERE archived_at IS NULL
              AND COALESCE(is_active, TRUE)
              $slotsFilter
          ) AS slots_active,
          (SELECT COUNT(*)::int
             FROM lessons l
             LEFT JOIN training_groups g ON g.id = l.group_id
            WHERE l.archived_at IS NULL
              AND COALESCE(l.complete, 0) <> 2
              AND l.cancelled_at IS NULL
              AND l.start_plan_at IS NOT NULL
              AND (l.start_plan_at AT TIME ZONE @zone)::date
                  = (NOW() AT TIME ZONE @zone)::date
              AND (l.group_id IS NULL
                   OR (g.archived_at IS NULL
                       AND COALESCE(g.is_active, TRUE)))
              $lessonsFilter
          ) AS lessons_today,
          (SELECT COUNT(*)::int FROM login_leads WHERE status = 0) AS leads_new,
          (SELECT COUNT(*)::int
             FROM client_club_cards
            WHERE archived_at IS NULL AND status = 1) AS cards_active,
          (SELECT COUNT(*)::int
             FROM client_club_cards
            WHERE archived_at IS NULL AND payment_status = 2) AS cards_debt,
          (SELECT COUNT(*)::int
             FROM client_club_cards
            WHERE archived_at IS NULL
              AND status = 1
              AND expires_at IS NOT NULL
              AND expires_at >= NOW()
              AND expires_at <= NOW() + INTERVAL '7 days') AS cards_expiring,
          (SELECT COUNT(*)::int
             FROM equipment_items
            WHERE archived_at IS NULL) AS equipment_active,
          (SELECT COUNT(*)::int
             FROM equipment_maintenance_history
            WHERE archived_at IS NULL AND status < 3) AS maintenance_open
      '''),
      parameters: {
        'zone': timezone,
        if (managerId != null) 'managerId': managerId,
        if (trainerId != null) 'trainerId': trainerId,
      },
    );
    final row = rows.first.toColumnMap();
    return _AdminDashboardCounts(
      clientsActive: _asInt(row['clients_active']),
      clientsNewThisMonth: _asInt(row['clients_new_month']),
      staffActive: _asInt(row['staff_active']),
      groupsActive: _asInt(row['groups_active']),
      slotsActive: _asInt(row['slots_active']),
      lessonsToday: _asInt(row['lessons_today']),
      leadsNew: trainerId == null ? _asInt(row['leads_new']) : 0,
      cardsActive: trainerId == null ? _asInt(row['cards_active']) : 0,
      cardsDebt: trainerId == null ? _asInt(row['cards_debt']) : 0,
      cardsExpiringSoon: trainerId == null ? _asInt(row['cards_expiring']) : 0,
      equipmentActive: _asInt(row['equipment_active']),
      maintenanceOpen: _asInt(row['maintenance_open']),
    );
  }

  Future<List<PublicScheduleLesson>> _getUpcomingLessons(
    Connection connection,
    String timezone,
    String? managerId,
    String? trainerId,
  ) async {
    final scopeFilter = trainerId != null
        ? '''
          AND (
            l.trainer_id = CAST(@trainerId AS uuid)
            OR l.instructor_id = CAST(@trainerId AS uuid)
          )
        '''
        : managerId == null
        ? ''
        : '''
          AND (
            l.group_id IN (
              SELECT tg.id
                FROM training_groups tg
               WHERE tg.responsible_manager_id = CAST(@managerId AS uuid)
            )
            OR l.client_id IN (
              SELECT mc.client_id
                FROM manager_clients mc
               WHERE mc.manager_id = CAST(@managerId AS uuid)
            )
            OR EXISTS (
              SELECT 1
                FROM lesson_participants lp
                JOIN manager_clients mc ON mc.client_id = lp.client_id
               WHERE lp.lesson_id = l.id
                 AND lp.status <> 3
                 AND mc.manager_id = CAST(@managerId AS uuid)
            )
          )
        ''';
    final rows = await connection.execute(
      Sql.named('''
        SELECT
          l.id,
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
        LEFT JOIN training_groups g ON g.id = l.group_id
        LEFT JOIN rooms r ON r.id = l.room_id
        LEFT JOIN training_slots ts ON ts.id = l.training_slot_id
        LEFT JOIN users tr
          ON tr.id = COALESCE(l.trainer_id, l.instructor_id)
        WHERE l.archived_at IS NULL
          AND l.cancelled_at IS NULL
          AND COALESCE(l.complete, 0) = 0
          AND l.start_plan_at IS NOT NULL
          AND l.finish_plan_at IS NOT NULL
          AND l.finish_plan_at >= NOW()
          AND (l.start_plan_at AT TIME ZONE @zone)::date
              = (NOW() AT TIME ZONE @zone)::date
          AND (l.group_id IS NULL
               OR (g.archived_at IS NULL
                   AND COALESCE(g.is_active, TRUE)))
          $scopeFilter
        ORDER BY l.start_plan_at
        LIMIT 4
      '''),
      parameters: {
        'zone': timezone,
        if (managerId != null) 'managerId': managerId,
        if (trainerId != null) 'trainerId': trainerId,
      },
    );
    return [
      for (final row in rows)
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

  Future<_AdminDashboardClosureSummary> _getClosureSummary(
    Connection connection,
  ) async {
    final rows = await connection.execute('''
      WITH upcoming AS (
        SELECT cc.title, cc.starts_at, cc.ends_at
          FROM center_closures cc
         WHERE cc.status = 1
           AND (cc.ends_at IS NULL OR cc.ends_at > NOW())
           AND cc.starts_at <= NOW() + INTERVAL '30 days'
      ),
      nearest AS (
        SELECT title, starts_at, ends_at
          FROM upcoming
         ORDER BY starts_at
         LIMIT 1
      )
      SELECT
        (SELECT COUNT(*)::int FROM upcoming) AS upcoming_count,
        nearest.title,
        nearest.starts_at,
        nearest.ends_at
      FROM (SELECT 1) AS dummy
      LEFT JOIN nearest ON TRUE
    ''');
    final row = rows.first.toColumnMap();
    final startsAt = row['starts_at'] as DateTime?;
    return _AdminDashboardClosureSummary(
      upcomingCount: _asInt(row['upcoming_count']),
      nearest: startsAt == null
          ? null
          : AdminDashboardClosureData(
              title: row['title']?.toString() ?? 'Закрытие центра',
              startsAt: startsAt.toUtc(),
              endsAt: (row['ends_at'] as DateTime?)?.toUtc(),
            ),
    );
  }

  static int _asInt(Object? value) => (value as num?)?.toInt() ?? 0;
}

class _AdminDashboardCounts {
  const _AdminDashboardCounts({
    required this.clientsActive,
    required this.clientsNewThisMonth,
    required this.staffActive,
    required this.groupsActive,
    required this.slotsActive,
    required this.lessonsToday,
    required this.leadsNew,
    required this.cardsActive,
    required this.cardsDebt,
    required this.cardsExpiringSoon,
    required this.equipmentActive,
    required this.maintenanceOpen,
  });

  final int clientsActive;
  final int clientsNewThisMonth;
  final int staffActive;
  final int groupsActive;
  final int slotsActive;
  final int lessonsToday;
  final int leadsNew;
  final int cardsActive;
  final int cardsDebt;
  final int cardsExpiringSoon;
  final int equipmentActive;
  final int maintenanceOpen;
}

class _AdminDashboardClosureSummary {
  const _AdminDashboardClosureSummary({
    required this.upcomingCount,
    required this.nearest,
  });

  final int upcomingCount;
  final AdminDashboardClosureData? nearest;
}
