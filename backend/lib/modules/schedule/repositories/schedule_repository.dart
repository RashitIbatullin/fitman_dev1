import 'package:fitman_common/fitman_common.dart';
import 'package:postgres/postgres.dart';

import '../../../config/database.dart';
import 'package:fitman_backend/logging/app_logger.dart';

abstract class ScheduleRepository {
  Future<List<Map<String, dynamic>>> getScheduleForUser(
    String userId, {
    required bool onlyPublished,
    required DateTime from,
    required DateTime to,
  });
  Future<List<Map<String, dynamic>>> getScheduleForManager(
    String managerId, {
    required bool onlyPublished,
    required DateTime from,
    required DateTime to,
  });
  Future<List<Map<String, dynamic>>> getAllSchedule({
    required bool onlyPublished,
    required DateTime from,
    required DateTime to,
  });
}

/// Единое расписание пользователя: клиент видит занятия, где он участник,
/// тренер и инструктор — свои занятия.
class ScheduleRepositoryImpl implements ScheduleRepository {
  ScheduleRepositoryImpl(this._db);

  final Database _db;

  Future<Connection> get _connection => _db.connection;

  @override
  Future<List<Map<String, dynamic>>> getScheduleForUser(
    String userId, {
    required bool onlyPublished,
    required DateTime from,
    required DateTime to,
  }) {
    return _getSchedule(
      scope: '''
        (
          l.trainer_id = CAST(@userId AS uuid)
          OR l.instructor_id = CAST(@userId AS uuid)
          OR l.client_id = CAST(@userId AS uuid)
          OR EXISTS (
            SELECT 1 FROM lesson_participants lp
            WHERE lp.lesson_id = l.id
              AND lp.client_id = CAST(@userId AS uuid)
          )
        )
      ''',
      scopeParameters: {'userId': userId},
      onlyPublished: onlyPublished,
      from: from,
      to: to,
    );
  }

  @override
  Future<List<Map<String, dynamic>>> getScheduleForManager(
    String managerId, {
    required bool onlyPublished,
    required DateTime from,
    required DateTime to,
  }) {
    return _getSchedule(
      scope: '''
        (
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
      ''',
      scopeParameters: {'managerId': managerId},
      onlyPublished: onlyPublished,
      from: from,
      to: to,
    );
  }

  @override
  Future<List<Map<String, dynamic>>> getAllSchedule({
    required bool onlyPublished,
    required DateTime from,
    required DateTime to,
  }) {
    return _getSchedule(
      scope: 'TRUE',
      scopeParameters: const {},
      onlyPublished: onlyPublished,
      from: from,
      to: to,
    );
  }

  Future<List<Map<String, dynamic>>> _getSchedule({
    required String scope,
    required Map<String, dynamic> scopeParameters,
    required bool onlyPublished,
    required DateTime from,
    required DateTime to,
  }) async {
    try {
      final conn = await _connection;
      final result = await conn.execute(
        Sql.named('''
          WITH template_calories AS (
            SELECT t.id AS template_id,
                   COALESCE(SUM(
                     COALESCE(se.calories_out, e.calories_out, 0)
                     * COALESCE(s.calorie_multiplier, lvl.calorie_multiplier, 1.0)
                   ), 0) AS kcal
              FROM training_plan_templates t
              JOIN training_plan__templates_set_exercises_templates r
                ON r.training_plan_template_id = t.id
              JOIN sets_exercises_templates s
                ON s.id = r.set_exercises_template_id
              JOIN set_exercises_templates_exercis_templates se
                ON se.set_exercises_template_id = s.id
              JOIN exercises_templates e
                ON e.id = se.exercis_template_id
              LEFT JOIN levels_training lvl
                ON lvl.id = s.level_training_id
             GROUP BY t.id
          )
          SELECT
            l.id,
            l.start_plan_at,
            l.finish_plan_at,
            l.complete,
            l.format,
            l.published_at,
            l.cancel_reason_code,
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
              ORDER BY e.changed_at DESC LIMIT 1) AS reschedule_reason_code,
            COALESCE(tpt.name, g.name, tspt.name, 'Занятие') AS training_plan_name,
            COALESCE(tc.kcal, 0)::int AS calories_out,
            r.name AS room_name,
            rz.name AS zone_name,
            g.name AS group_name,
            NULLIF(TRIM(COALESCE(tr.first_name, '') || ' ' ||
                        COALESCE(tr.last_name, '')), '') AS trainer_name,
            NULLIF(TRIM(COALESCE(ins.first_name, '') || ' ' ||
                        COALESCE(ins.last_name, '')), '') AS instructor_name,
            NULLIF(TRIM(COALESCE(cl.first_name, '') || ' ' ||
                        COALESCE(cl.last_name, '')), '') AS client_name,
            ARRAY(
              SELECT TRIM(COALESCE(pu.last_name, '') || ' ' ||
                          COALESCE(pu.first_name, ''))
              FROM lesson_participants lp
              JOIN users pu ON pu.id = lp.client_id
              WHERE lp.lesson_id = l.id AND lp.status <> 3
              ORDER BY pu.last_name, pu.first_name
            ) AS participant_names,
            (SELECT COUNT(*)::int FROM lesson_participants lp
              WHERE lp.lesson_id = l.id) AS participants_count
          FROM lessons l
          LEFT JOIN training_slots ts
            ON ts.id = l.training_slot_id
          LEFT JOIN client_training_plans ctp
            ON ctp.id = l.client_training_plan_id
          LEFT JOIN training_plan_templates tpt
            ON tpt.id = ctp.training_plan_template_id
          LEFT JOIN training_plan_templates tspt
            ON tspt.id = ts.plan_id
          LEFT JOIN training_groups g ON g.id = l.group_id
          LEFT JOIN template_calories tc
            ON tc.template_id = COALESCE(
              ctp.training_plan_template_id,
              ts.plan_id,
              g.program_id
            )
          LEFT JOIN rooms r ON r.id = l.room_id
          LEFT JOIN room_zones rz ON rz.id = l.room_zone_id
          LEFT JOIN users tr ON tr.id = l.trainer_id
          LEFT JOIN users ins ON ins.id = l.instructor_id
          LEFT JOIN users cl ON cl.id = l.client_id
          WHERE l.archived_at IS NULL
            AND l.start_plan_at >= CAST(@from AS timestamptz)
            AND l.start_plan_at < CAST(@to AS timestamptz)
            AND (NOT @onlyPublished OR l.published_at IS NOT NULL)
            AND $scope
          ORDER BY l.start_plan_at, l.id
        '''),
        parameters: {
          ...scopeParameters,
          'onlyPublished': onlyPublished,
          'from': from,
          'to': to,
        },
      );

      return result.map((row) {
        final map = row.toColumnMap();
        final complete = (map['complete'] as num?)?.toInt() ?? 0;
        final format = (map['format'] as num?)?.toInt() ?? 1;
        return {
          'id': map['id'].toString(),
          'training_plan_name': map['training_plan_name'] ?? 'Занятие',
          'calories_out': (map['calories_out'] as num?)?.toInt() ?? 0,
          'start_time': (map['start_plan_at'] as DateTime).toIso8601String(),
          'end_time': (map['finish_plan_at'] as DateTime).toIso8601String(),
          'status': _statusToString(complete),
          'status_title': switch (complete) {
            1 => 'Завершено',
            2 => 'Отменено',
            _ => 'Запланировано',
          },
          'format': format,
          'format_title': switch (format) {
            2 => 'Мини-группа',
            3 => 'Групповое',
            _ => 'Индивидуальное',
          },
          'room_name': map['room_name'],
          'zone_name': map['zone_name'],
          'group_name': map['group_name'],
          'trainer_name': map['trainer_name'] ?? 'Не назначен',
          'instructor_name': map['instructor_name'],
          'client_name': map['client_name'],
          'participant_names': [
            for (final name in (map['participant_names'] as List? ?? const []))
              name.toString(),
          ],
          'participants_count':
              (map['participants_count'] as num?)?.toInt() ?? 0,
          'is_draft': map['published_at'] == null,
          'cancel_reason_title': map['cancel_reason_code'] == null
              ? null
              : LessonCancelReasons.label(map['cancel_reason_code'].toString()),
          'rescheduled_from': (map['rescheduled_from'] as DateTime?)
              ?.toIso8601String(),
          'reschedule_reason': map['reschedule_reason'],
          'reschedule_reason_title': map['reschedule_reason_code'] == null
              ? null
              : LessonRescheduleReasons.label(
                  map['reschedule_reason_code'].toString(),
                ),
        };
      }).toList();
    } catch (e) {
      appLog.error('❌ getSchedule error: $e');
      rethrow;
    }
  }

  String _statusToString(int status) {
    switch (status) {
      case 1:
        return 'completed';
      case 2:
        return 'canceled';
      default:
        return 'scheduled';
    }
  }
}
