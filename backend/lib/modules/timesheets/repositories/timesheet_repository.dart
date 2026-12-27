import 'package:fitman_backend/config/app_config.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/logging/app_logger.dart';
import 'package:postgres/postgres.dart';

/// SQL-слой табелей: сотрудники и завершённые занятия за локальный период.
class TimesheetRepository {
  TimesheetRepository(this._db);

  final Database _db;

  Future<Connection> get _connection => _db.connection;

  /// Часовой пояс центра из настроек (с запасным значением из конфигурации).
  Future<String> getCenterTimezone() async {
    try {
      final conn = await _connection;
      final result = await conn.execute(
        Sql.named('''
          SELECT COALESCE(
            NULLIF(TRIM((SELECT timezone FROM center_settings LIMIT 1)), ''),
            @fallback
          ) AS zone
        '''),
        parameters: {'fallback': AppConfig.instance.centerTimezone},
      );
      final value = result.first[0]?.toString().trim() ?? '';
      return value.isEmpty ? AppConfig.instance.centerTimezone : value;
    } catch (e) {
      appLog.error('❌ getCenterTimezone error: $e');
      rethrow;
    }
  }

  /// Сотрудники, которые могут иметь табель: тренеры и инструкторы.
  Future<List<Map<String, dynamic>>> getEmployees({
    required bool includeArchived,
  }) async {
    try {
      final conn = await _connection;
      final result = await conn.execute(
        Sql.named('''
          SELECT
            u.id::text AS id,
            u.last_name,
            u.first_name,
            u.middle_name,
            u.phone,
            u.archived_at,
            ARRAY_AGG(DISTINCT r.name ORDER BY r.name) AS role_names
          FROM users u
          JOIN user_roles ur ON ur.user_id = u.id
          JOIN roles r ON r.id = ur.role_id
          WHERE r.name IN ('trainer', 'instructor')
            AND (CAST(@includeArchived AS boolean) OR u.archived_at IS NULL)
          GROUP BY u.id
          ORDER BY u.last_name NULLS LAST, u.first_name NULLS LAST,
                   u.middle_name NULLS LAST, u.id
        '''),
        parameters: {'includeArchived': includeArchived},
      );
      return result.map((row) {
        final map = row.toColumnMap();
        return <String, dynamic>{
          'id': map['id']?.toString(),
          'last_name': map['last_name'],
          'first_name': map['first_name'],
          'middle_name': map['middle_name'],
          'phone': map['phone'],
          'archived_at': map['archived_at'] == null
              ? null
              : (map['archived_at'] as DateTime).toIso8601String(),
          'role_names': [
            for (final role in (map['role_names'] as List? ?? const []))
              role.toString(),
          ],
        };
      }).toList();
    } catch (e) {
      appLog.error('❌ getTimesheetEmployees error: $e');
      rethrow;
    }
  }

  /// Завершённые занятия в локальном периоде центра.
  Future<List<Map<String, dynamic>>> getCompletedLessons({
    required String fromDate,
    required String toDate,
    required String timezone,
    bool includeParticipants = true,
  }) async {
    try {
      final conn = await _connection;
      final participantsSelect = includeParticipants
          ? ''',
            ARRAY(
              SELECT lp.client_id::text
              FROM lesson_participants lp
              WHERE lp.lesson_id = l.id
                AND COALESCE(lp.status, 0) <> 3
            ) AS participant_ids'''
          : ', NULL::text[] AS participant_ids';
      final result = await conn.execute(
        Sql.named('''
          SELECT
            l.id::text AS id,
            l.trainer_id::text AS trainer_id,
            l.instructor_id::text AS instructor_id,
            l.client_id::text AS client_id,
            l.start_plan_at,
            l.finish_plan_at,
            to_char(l.start_plan_at AT TIME ZONE @zone, 'YYYY-MM-DD')
              AS local_date,
            GREATEST(
              ROUND(
                EXTRACT(
                  EPOCH FROM (
                    COALESCE(
                      l.finish_plan_at,
                      l.start_plan_at + INTERVAL '1 hour'
                    ) - l.start_plan_at
                  )
                ) / 60.0
              )::int,
              0
            ) AS minutes,
            COALESCE(tpt.name, g.name, tspt.name, 'Занятие') AS lesson_title
            $participantsSelect
          FROM lessons l
          LEFT JOIN client_training_plans ctp
            ON ctp.id = l.client_training_plan_id
          LEFT JOIN training_plan_templates tpt
            ON tpt.id = ctp.training_plan_template_id
          LEFT JOIN training_slots ts ON ts.id = l.training_slot_id
          LEFT JOIN training_plan_templates tspt ON tspt.id = ts.plan_id
          LEFT JOIN training_groups g ON g.id = l.group_id
          WHERE l.archived_at IS NULL
            AND l.complete = 1
            AND l.start_plan_at >= (
              CAST(@fromDate AS date)::timestamp AT TIME ZONE @zone
            )
            AND l.start_plan_at < (
              (CAST(@toDate AS date) + 1)::timestamp AT TIME ZONE @zone
            )
          ORDER BY l.start_plan_at, l.id
        '''),
        parameters: {
          'zone': timezone,
          'fromDate': fromDate,
          'toDate': toDate,
        },
      );
      return result.map((row) {
        final map = row.toColumnMap();
        return <String, dynamic>{
          'id': map['id']?.toString(),
          'trainer_id': map['trainer_id']?.toString(),
          'instructor_id': map['instructor_id']?.toString(),
          'client_id': map['client_id']?.toString(),
          'start_at': (map['start_plan_at'] as DateTime?)?.toUtc()
              .toIso8601String(),
          'end_at': (map['finish_plan_at'] as DateTime?)?.toUtc()
              .toIso8601String(),
          'local_date': map['local_date']?.toString(),
          'minutes': (map['minutes'] as num?)?.toInt() ?? 0,
          'title': map['lesson_title']?.toString() ?? 'Занятие',
          'participant_ids': [
            for (final id in (map['participant_ids'] as List? ?? const []))
              id.toString(),
          ],
        };
      }).toList();
    } catch (e) {
      appLog.error('❌ getTimesheetLessons error: $e');
      rethrow;
    }
  }

  /// Контакты клиентов для строк одиночного табеля.
  Future<Map<String, Map<String, dynamic>>> getUserContacts(
    List<String> ids,
  ) async {
    if (ids.isEmpty) return {};
    try {
      final conn = await _connection;
      final result = await conn.execute(
        Sql.named('''
          SELECT u.id::text AS id, u.last_name, u.first_name, u.middle_name,
                 u.phone
          FROM users u
          WHERE u.id = ANY(CAST(@ids AS uuid[]))
        '''),
        parameters: {'ids': ids},
      );
      final contacts = <String, Map<String, dynamic>>{};
      for (final row in result) {
        final map = row.toColumnMap();
        final id = map['id']?.toString();
        if (id == null) continue;
        contacts[id] = {
          'last_name': map['last_name'],
          'first_name': map['first_name'],
          'middle_name': map['middle_name'],
          'phone': map['phone'],
        };
      }
      return contacts;
    } catch (e) {
      appLog.error('❌ getTimesheetUserContacts error: $e');
      rethrow;
    }
  }
}
