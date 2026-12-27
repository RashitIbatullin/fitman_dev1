import 'package:fitman_common/modules/clients/anthropometry/anthropometry_fixed.dart';
import 'package:fitman_common/modules/clients/anthropometry/anthropometry_measurement.dart';
import 'package:postgres/postgres.dart';

import '../../../config/database.dart';
import 'package:fitman_backend/logging/app_logger.dart';

/// Статистика дашборда клиента, посчитанная по реальным данным БД.
class ClientDashboardStats {
  const ClientDashboardStats({
    required this.totalTrainings,
    required this.completedTrainings,
    required this.missedTrainings,
    required this.caloriesBurned,
    required this.goalName,
    required this.nextTrainingTitle,
    required this.nextTrainingTime,
  });

  final int totalTrainings;
  final int completedTrainings;
  final int missedTrainings;
  final int caloriesBurned;
  final String? goalName;
  final String? nextTrainingTitle;
  final DateTime? nextTrainingTime;
}

abstract class ClientRepository {
  Future<List<AnthropometryMeasurement>> getAnthropometryMeasurements(
    String clientId, {
    bool includeArchived,
    int? limit,
  });
  Future<AnthropometryMeasurement> saveAnthropometryMeasurement(
    AnthropometryMeasurement measurement,
  );
  Future<AnthropometryFixed?> getFixedAnthropometry(String clientId);
  Future<AnthropometryFixed> saveFixedAnthropometry(
      AnthropometryFixed fixedData);
  Future<void> archiveAnthropometryMeasurement(
      String measurementId, String archivedBy, String archivedReason);
  Future<void> unarchiveAnthropometryMeasurement(String measurementId);

  Future<List<Map<String, dynamic>>> getCalorieTrackingData(
    String clientId, {
    Session? session,
  });
  Future<Map<String, dynamic>?> getCalorieTrackingEntryById(
    String id, {
    Session? session,
  });
  Future<bool> hasCalorieTrackingEntryForLesson({
    required String clientId,
    required String lessonId,
    String? excludeId,
    Session? session,
  });
  Future<String> addCalorieTrackingEntry({
    required String clientId,
    required String createdBy,
    required DateTime date,
    required String training,
    required int consumed,
    required int burned,
    String? lessonId,
    Session? session,
  });
  Future<void> updateCalorieTrackingEntry({
    required String id,
    required String updatedBy,
    required DateTime date,
    required String training,
    required int consumed,
    required int burned,
    String? lessonId,
    Session? session,
  });
  Future<void> archiveCalorieTrackingEntry({
    required String id,
    required String archivedBy,
    required String reason,
    Session? session,
  });
  Future<Map<String, dynamic>> getProgressData(String clientId);
  Future<Map<String, dynamic>> getBioimpedanceData(String clientId);

  /// Сводка для дашборда клиента: занятия, калории, цель и ближайшее занятие.
  Future<ClientDashboardStats> getDashboardStats(String clientId);

  /// Fetches a single anthropometry measurement by its unique ID.
  Future<AnthropometryMeasurement?> getAnthropometryMeasurementById(
      String measurementId);

  /// Fetches multiple anthropometry measurements by their unique IDs.
  Future<List<AnthropometryMeasurement>> getMeasurementsByIds(
      List<String> ids);
}

class ClientRepositoryImpl implements ClientRepository {  ClientRepositoryImpl(this._db);

  final Database _db;

  Future<Connection> get _connection => _db.connection;

  @override
  Future<void> archiveAnthropometryMeasurement(
      String measurementId, String archivedBy, String archivedReason) async {
    try {
      final conn = await _connection;
      await conn.execute(
        Sql.named('''
          UPDATE anthropometry_measurements
          SET archived_at = NOW(), archived_by = @archivedBy, archived_reason = @archivedReason
          WHERE id = @measurementId
        '''),
        parameters: {
          'measurementId': measurementId,
          'archivedBy': archivedBy,
          'archivedReason': archivedReason,
        },
      );
    } catch (e) {
      appLog.error('❌ archiveAnthropometryMeasurement error: $e');
      rethrow;
    }
  }

  @override
  Future<void> unarchiveAnthropometryMeasurement(String measurementId) async {
    try {
      final conn = await _connection;
      await conn.execute(
        Sql.named('''
          UPDATE anthropometry_measurements
          SET archived_at = NULL, archived_by = NULL, archived_reason = NULL
          WHERE id = @measurementId
        '''),
        parameters: {
          'measurementId': measurementId,
        },
      );
    } catch (e) {
      appLog.error('❌ unarchiveAnthropometryMeasurement error: $e');
      rethrow;
    }
  }

  @override
  Future<List<AnthropometryMeasurement>> getAnthropometryMeasurements(
    String clientId, {
    bool includeArchived = false,
    int? limit,
  }) async {
    try {
      final conn = await _connection;
      final params = <String, dynamic>{'clientId': clientId};
      var query = '''
          SELECT id, user_id, date_time, 
                 weight, shoulders_circ, breast_circ, waist_circ, hips_circ,
                 fat_percentage, muscle_mass,
                 company_id, created_at, updated_at, created_by, updated_by, 
                 archived_at, archived_by, archived_reason
          FROM anthropometry_measurements 
          WHERE user_id = @clientId
        ''';

      if (includeArchived) {
        query += ' AND archived_at IS NOT NULL';
      } else {
        query += ' AND archived_at IS NULL';
      }

      query += ' ORDER BY date_time DESC';

      if (limit != null) {
        query += ' LIMIT @limit';
        params['limit'] = limit;
      }

      final result = await conn.execute(
        Sql.named(query),
        parameters: params,
      );

      return result.map((row) {
        try {
          return AnthropometryMeasurement.fromJson(_convertDateTimeToString(row.toColumnMap()));
        } catch (e, s) {
          appLog.error('❌ Failed to parse anthropometry measurement row:');
          // Тела записей, SQL и ПДн в лог не пишем.
          appLog.error('Ошибка', error: e);
          appLog.debug('Стек ошибки', stackTrace: s);
          return null;
        }
      }).whereType<AnthropometryMeasurement>().toList();
    } catch (e) {
      appLog.error('❌ getAnthropometryMeasurements error: $e');
      rethrow;
    }
  }

  @override
  Future<AnthropometryMeasurement> saveAnthropometryMeasurement(
    AnthropometryMeasurement measurement,
  ) async {
    try {
      final conn = await _connection;
      final params = measurement.toJson()
        ..remove('created_at')
        ..remove('updated_at')
        ..remove('archived_at')
        ..remove('archived_by')
        ..remove('archived_reason');

      final result = await conn.execute(
        Sql.named('''
          INSERT INTO anthropometry_measurements (
            id, user_id, date_time,
            weight, shoulders_circ, breast_circ, waist_circ, hips_circ,
            fat_percentage, muscle_mass,
            company_id, updated_at, created_by, updated_by
          )
          VALUES (
            COALESCE(@id, gen_random_uuid()), @user_id, @date_time,
            @weight, @shoulders_circ, 
            @breast_circ, @waist_circ, @hips_circ, 
            @fat_percentage, @muscle_mass,
            @company_id, NOW(), 
            @created_by, @updated_by
          )
          ON CONFLICT (id) DO UPDATE SET
            date_time = EXCLUDED.date_time,
            weight = EXCLUDED.weight,
            shoulders_circ = EXCLUDED.shoulders_circ,
            breast_circ = EXCLUDED.breast_circ,
            waist_circ = EXCLUDED.waist_circ,
            hips_circ = EXCLUDED.hips_circ,
            fat_percentage = EXCLUDED.fat_percentage,
            muscle_mass = EXCLUDED.muscle_mass,
            updated_at = NOW(),
            updated_by = EXCLUDED.updated_by
          RETURNING *;
        '''),
        parameters: params,
      );

      if (result.isEmpty) {
        throw Exception('Failed to save anthropometry measurement.');
      }

      return AnthropometryMeasurement.fromJson(_convertDateTimeToString(result.first.toColumnMap()));
    } catch (e) {
      appLog.error('❌ saveAnthropometryMeasurement error: $e');
      rethrow;
    }
  }

  @override
  Future<AnthropometryFixed?> getFixedAnthropometry(String clientId) async {
    try {
      final conn = await _connection;
      final result = await conn.execute(
        Sql.named('SELECT * FROM anthropometry_fix WHERE user_id = @clientId'),
        parameters: {'clientId': clientId},
      );
      if (result.isEmpty) {
        return null;
      }
      return AnthropometryFixed.fromJson(_convertDateTimeToString(result.first.toColumnMap()));
    } catch (e) {
      appLog.error('❌ getFixedAnthropometry error: $e');
      rethrow;
    }
  }

  @override
  Future<AnthropometryFixed> saveFixedAnthropometry(
      AnthropometryFixed fixedData) async {
    try {
      final conn = await _connection;
      final params = fixedData.toJson()
        ..remove('created_at')
        ..remove('updated_at');

      final result = await conn.execute(
        Sql.named('''
        INSERT INTO anthropometry_fix (id, user_id, height, wrist_circ, ankle_circ, created_by, updated_by, company_id, updated_at)
        VALUES (COALESCE(@id, gen_random_uuid()), @user_id, @height, @wrist_circ, @ankle_circ, @created_by, @updated_by, @company_id, NOW())
        ON CONFLICT (user_id) DO UPDATE
        SET 
          height = EXCLUDED.height,
          wrist_circ = EXCLUDED.wrist_circ,
          ankle_circ = EXCLUDED.ankle_circ,
          updated_at = NOW(),
          updated_by = EXCLUDED.updated_by
        RETURNING *;
      '''),
        parameters: params,
      );

      if (result.isEmpty) {
        throw Exception('Failed to save fixed anthropometry.');
      }
      return AnthropometryFixed.fromJson(_convertDateTimeToString(result.first.toColumnMap()));
    } catch (e) {
      appLog.error('❌ saveFixedAnthropometry error: $e');
      rethrow;
    }
  }

  @override
  Future<List<Map<String, dynamic>>> getCalorieTrackingData(
    String clientId, {
    Session? session,
  }) async {
    try {
      final conn = session ?? await _connection;
      final result = await conn.execute(
        Sql.named('''
          SELECT e.id, e.user_id, e.date, e.created_at, e.created_by,
                 e.lesson_id, e.training, e.consumed, e.burned,
                 e.consumed - e.burned AS balance,
                 COALESCE(l.format, ts.format) AS lesson_format,
                 CASE
                   WHEN COALESCE(l.format, ts.format) = 2 THEN 'Мини-группа'
                   WHEN COALESCE(l.format, ts.format) = 3 THEN 'Групповое'
                   WHEN COALESCE(l.format, ts.format) = 1
                     THEN 'Индивидуальное'
                   ELSE NULL
                 END AS lesson_format_title,
                 ts.id AS training_slot_id,
                 CASE
                   WHEN ts.id IS NULL THEN NULL
                   ELSE CONCAT_WS(
                     ' · ',
                     COALESCE(
                       g.name,
                       tp.name,
                       NULLIF(e.training, ''),
                       'Слот'
                     ),
                     NULLIF(r.name, ''),
                     NULLIF(
                       TRIM(
                         CONCAT_WS(
                           ' ',
                           NULLIF(tr.last_name, ''),
                           CASE
                             WHEN NULLIF(tr.first_name, '') IS NOT NULL
                               THEN LEFT(tr.first_name, 1) || '.'
                             ELSE NULL
                           END
                         )
                       ),
                       ''
                     )
                   )
                 END AS training_slot_title
            FROM calorie_tracking_entries e
            LEFT JOIN lessons l ON l.id = e.lesson_id
            LEFT JOIN training_slots ts ON ts.id = l.training_slot_id
            LEFT JOIN training_plan_templates tp ON tp.id = ts.plan_id
            LEFT JOIN training_groups g ON g.id = ts.group_id
            LEFT JOIN rooms r ON r.id = ts.room_id
            LEFT JOIN users tr ON tr.id = ts.trainer_id
           WHERE e.user_id = CAST(@clientId AS uuid)
             AND e.archived_at IS NULL
           ORDER BY e.date DESC, e.created_at DESC
        '''),
        parameters: {'clientId': clientId},
      );

      return result.map((row) {
        return _calorieTrackingRowToMap(row.toColumnMap());
      }).toList();
    } catch (e) {
      appLog.error('❌ getCalorieTrackingData error: $e');
      rethrow;
    }
  }

  @override
  Future<Map<String, dynamic>?> getCalorieTrackingEntryById(
    String id, {
    Session? session,
  }) async {
    try {
      final conn = session ?? await _connection;
      final result = await conn.execute(
        Sql.named('''
          SELECT id, user_id, date, created_at, created_by, lesson_id,
                 training, consumed, burned,
                 consumed - burned AS balance,
                 archived_at, archived_by, archived_reason
            FROM calorie_tracking_entries
           WHERE id = CAST(@id AS uuid)
        '''),
        parameters: {'id': id},
      );
      if (result.isEmpty) return null;
      return _calorieTrackingRowToMap(result.first.toColumnMap());
    } catch (e) {
      appLog.error('❌ getCalorieTrackingEntryById error: $e');
      rethrow;
    }
  }

  @override
  Future<bool> hasCalorieTrackingEntryForLesson({
    required String clientId,
    required String lessonId,
    String? excludeId,
    Session? session,
  }) async {
    try {
      final conn = session ?? await _connection;
      final result = await conn.execute(
        Sql.named('''
          SELECT 1
            FROM calorie_tracking_entries
           WHERE user_id = CAST(@clientId AS uuid)
             AND lesson_id = CAST(@lessonId AS uuid)
             AND archived_at IS NULL
             AND (CAST(@excludeId AS uuid) IS NULL
                  OR id <> CAST(@excludeId AS uuid))
           LIMIT 1
        '''),
        parameters: {
          'clientId': clientId,
          'lessonId': lessonId,
          'excludeId': excludeId,
        },
      );
      return result.isNotEmpty;
    } catch (e) {
      appLog.error('❌ hasCalorieTrackingEntryForLesson error: $e');
      rethrow;
    }
  }

  @override
  Future<String> addCalorieTrackingEntry({
    required String clientId,
    required String createdBy,
    required DateTime date,
    required String training,
    required int consumed,
    required int burned,
    String? lessonId,
    Session? session,
  }) async {
    try {
      final conn = session ?? await _connection;
      final result = await conn.execute(
        Sql.named('''
          INSERT INTO calorie_tracking_entries (
            user_id, date, training, consumed, burned, lesson_id,
            created_by, updated_by
          ) VALUES (
            CAST(@clientId AS uuid), CAST(@date AS timestamptz), @training,
            @consumed, @burned, CAST(@lessonId AS uuid),
            CAST(@createdBy AS uuid), CAST(@createdBy AS uuid)
          )
          RETURNING id
        '''),
        parameters: {
          'clientId': clientId,
          'createdBy': createdBy,
          'date': date,
          'training': training,
          'consumed': consumed,
          'burned': burned,
          'lessonId': lessonId,
        },
      );
      return result.first[0].toString();
    } catch (e) {
      appLog.error('❌ addCalorieTrackingEntry error: $e');
      rethrow;
    }
  }

  @override
  Future<void> updateCalorieTrackingEntry({
    required String id,
    required String updatedBy,
    required DateTime date,
    required String training,
    required int consumed,
    required int burned,
    String? lessonId,
    Session? session,
  }) async {
    try {
      final conn = session ?? await _connection;
      await conn.execute(
        Sql.named('''
          UPDATE calorie_tracking_entries
             SET date = CAST(@date AS timestamptz),
                 training = @training,
                 consumed = @consumed,
                 burned = @burned,
                 lesson_id = CAST(@lessonId AS uuid),
                 updated_at = NOW(),
                 updated_by = CAST(@updatedBy AS uuid)
           WHERE id = CAST(@id AS uuid)
             AND archived_at IS NULL
        '''),
        parameters: {
          'id': id,
          'updatedBy': updatedBy,
          'date': date,
          'training': training,
          'consumed': consumed,
          'burned': burned,
          'lessonId': lessonId,
        },
      );
    } catch (e) {
      appLog.error('❌ updateCalorieTrackingEntry error: $e');
      rethrow;
    }
  }

  @override
  Future<void> archiveCalorieTrackingEntry({
    required String id,
    required String archivedBy,
    required String reason,
    Session? session,
  }) async {
    try {
      final conn = session ?? await _connection;
      await conn.execute(
        Sql.named('''
          UPDATE calorie_tracking_entries
             SET archived_at = NOW(),
                 archived_by = CAST(@archivedBy AS uuid),
                 archived_reason = @reason,
                 updated_at = NOW(),
                 updated_by = CAST(@archivedBy AS uuid)
           WHERE id = CAST(@id AS uuid)
             AND archived_at IS NULL
        '''),
        parameters: {
          'id': id,
          'archivedBy': archivedBy,
          'reason': reason,
        },
      );
    } catch (e) {
      appLog.error('❌ archiveCalorieTrackingEntry error: $e');
      rethrow;
    }
  }

  /// Преобразует строку `calorie_tracking_entries` в JSON-контракт модели.
  Map<String, dynamic> _calorieTrackingRowToMap(Map<String, dynamic> map) {
    return <String, dynamic>{
      'id': map['id']?.toString(),
      'user_id': map['user_id']?.toString(),
      'lesson_id': map['lesson_id']?.toString(),
      'lesson_format': (map['lesson_format'] as num?)?.toInt(),
      'lesson_format_title': map['lesson_format_title'] as String?,
      'training_slot_id': map['training_slot_id']?.toString(),
      'training_slot_title': map['training_slot_title'] as String?,
      'date': (map['date'] as DateTime).toIso8601String(),
      'created_at': (map['created_at'] as DateTime).toIso8601String(),
      'created_by': map['created_by']?.toString(),
      'training': map['training'] as String? ?? '',
      'consumed': (map['consumed'] as num?)?.toInt() ?? 0,
      'burned': (map['burned'] as num?)?.toInt() ?? 0,
      'balance': (map['balance'] as num?)?.toInt() ?? 0,
      'archived_at': map['archived_at'] == null
          ? null
          : (map['archived_at'] as DateTime).toIso8601String(),
      'archived_by': map['archived_by']?.toString(),
      'archived_reason': map['archived_reason'],
    };
  }

  @override
  Future<Map<String, dynamic>> getProgressData(String clientId) async {
    // TODO: Implement actual database query
    appLog.debug('Загрузка прогресса', fields: {'user_id': clientId});
    // Placeholder implementation
    return {
      'weight': [{'date': '2025-10-01', 'value': 85}],
      'calories': [],
      'balance': [],
      'kpi': {
        'avgWeight': 0,
        'weightChange': 0,
        'avgCalories': 0,
      },
      'recommendations': 'Нет данных для рекомендаций.',
    };
  }

  @override
  Future<Map<String, dynamic>> getBioimpedanceData(String clientId) async {
    try {
      final conn = await _connection;
      final startResult = await conn.execute(
        Sql.named('SELECT * FROM bioimpedance_start WHERE user_id = @clientId'),
        parameters: {'clientId': clientId},
      );
      final finishResult = await conn.execute(
        Sql.named('SELECT * FROM bioimpedance_finish WHERE user_id = @clientId'),
        parameters: {'clientId': clientId},
      );

      final startData = startResult.isNotEmpty
          ? _convertDateTimeToString(startResult.first.toColumnMap())
          : {};
      final finishData = finishResult.isNotEmpty
          ? _convertDateTimeToString(finishResult.first.toColumnMap())
          : {};

      return {
        'start': startData,
        'finish': finishData,
      };
    } catch (e) {
      appLog.error('❌ getBioimpedanceData error: $e');
      rethrow;
    }
  }

  @override
  Future<ClientDashboardStats> getDashboardStats(String clientId) async {
    try {
      final conn = await _connection;

      // Занятия клиента: он либо указан в занятии напрямую, либо участник.
      // Отменённые занятия не входят в общее количество.
      final statsResult = await conn.execute(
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
          ),
          client_lessons AS (
            SELECT l.id,
                   l.complete,
                   (l.client_id = CAST(@clientId AS uuid)) AS is_direct_client,
                   lp.status AS participant_status,
                   COALESCE(
                     lp_ctp.training_plan_template_id,
                     l_ctp.training_plan_template_id,
                     ts.plan_id,
                     g.program_id
                   ) AS template_id
              FROM lessons l
              LEFT JOIN lesson_participants lp
                ON lp.lesson_id = l.id
               AND lp.client_id = CAST(@clientId AS uuid)
              LEFT JOIN client_training_plans lp_ctp
                ON lp_ctp.id = lp.client_training_plan_id
              LEFT JOIN client_training_plans l_ctp
                ON l_ctp.id = l.client_training_plan_id
              LEFT JOIN training_slots ts
                ON ts.id = l.training_slot_id
              LEFT JOIN training_groups g ON g.id = l.group_id
             WHERE l.archived_at IS NULL
               AND l.published_at IS NOT NULL
               AND (l.client_id = CAST(@clientId AS uuid)
                    OR lp.client_id IS NOT NULL)
          )
          SELECT
            COUNT(*) FILTER (
              WHERE complete <> 2 AND COALESCE(participant_status, 0) <> 3
            )::int AS total_trainings,
            COUNT(*) FILTER (
              WHERE complete = 1
                AND (participant_status IN (1, 4)
                     OR (participant_status IS NULL AND is_direct_client))
            )::int AS completed_trainings,
            COUNT(*) FILTER (
              WHERE complete = 1 AND participant_status = 2
            )::int AS missed_trainings,
            COALESCE(SUM(ROUND(pc.kcal)) FILTER (
              WHERE complete = 1
                AND (participant_status IN (1, 4)
                     OR (participant_status IS NULL AND is_direct_client))
            ), 0)::int AS calories_burned
          FROM client_lessons cl
          LEFT JOIN template_calories pc ON pc.template_id = cl.template_id
        '''),
        parameters: {'clientId': clientId},
      );

      // Цель клиента: сначала справочник целей тренировок, затем цель плана.
      final goalResult = await conn.execute(
        Sql.named('''
          SELECT COALESCE(
            (SELECT g.name
               FROM client_profiles cp
               JOIN goals_training g ON g.id = cp.goal_training_id
              WHERE cp.user_id = CAST(@clientId AS uuid)),
            (SELECT ctp.goal
               FROM client_training_plans ctp
              WHERE ctp.user_id = CAST(@clientId AS uuid)
                AND ctp.archived_at IS NULL
                AND ctp.is_active
                AND NULLIF(TRIM(ctp.goal), '') IS NOT NULL
              ORDER BY ctp.assigned_at DESC NULLS LAST,
                       ctp.created_at DESC
              LIMIT 1)
          ) AS goal_name
        '''),
        parameters: {'clientId': clientId},
      );

      // Ближайшее будущее занятие клиента.
      final nextResult = await conn.execute(
        Sql.named('''
          SELECT l.start_plan_at AS start_at,
                 COALESCE(tpt.name, g.name, 'Занятие') AS title
            FROM lessons l
            LEFT JOIN lesson_participants lp
              ON lp.lesson_id = l.id
             AND lp.client_id = CAST(@clientId AS uuid)
            LEFT JOIN client_training_plans lp_ctp
              ON lp_ctp.id = lp.client_training_plan_id
            LEFT JOIN client_training_plans l_ctp
              ON l_ctp.id = l.client_training_plan_id
            LEFT JOIN training_slots ts
              ON ts.id = l.training_slot_id
            LEFT JOIN training_plan_templates tpt
              ON tpt.id = COALESCE(
                lp_ctp.training_plan_template_id,
                l_ctp.training_plan_template_id,
                ts.plan_id
              )
            LEFT JOIN training_groups g ON g.id = l.group_id
           WHERE l.archived_at IS NULL
             AND l.published_at IS NOT NULL
             AND (l.client_id = CAST(@clientId AS uuid)
                  OR lp.client_id IS NOT NULL)
             AND l.complete = 0
             AND COALESCE(lp.status, 0) <> 3
             AND l.start_plan_at >= NOW()
           ORDER BY l.start_plan_at, l.id
           LIMIT 1
        '''),
        parameters: {'clientId': clientId},
      );

      final statsRow = statsResult.first.toColumnMap();
      final goalRow = goalResult.first.toColumnMap();
      final nextRow = nextResult.isEmpty ? null : nextResult.first.toColumnMap();

      return ClientDashboardStats(
        totalTrainings: (statsRow['total_trainings'] as num?)?.toInt() ?? 0,
        completedTrainings:
            (statsRow['completed_trainings'] as num?)?.toInt() ?? 0,
        missedTrainings: (statsRow['missed_trainings'] as num?)?.toInt() ?? 0,
        caloriesBurned: (statsRow['calories_burned'] as num?)?.toInt() ?? 0,
        goalName: goalRow['goal_name'] as String?,
        nextTrainingTitle: nextRow?['title'] as String?,
        nextTrainingTime: nextRow?['start_at'] as DateTime?,
      );
    } catch (e) {
      appLog.error('❌ getDashboardStats error: $e');
      rethrow;
    }
  }

  /// Fetches a single anthropometry measurement by its unique ID.
  @override
  Future<AnthropometryMeasurement?> getAnthropometryMeasurementById(
      String measurementId) async {
    try {
      final conn = await _connection;
      final result = await conn.execute(
        Sql.named('SELECT * FROM anthropometry_measurements WHERE id = @id LIMIT 1'),
        parameters: {'id': measurementId},
      );

      if (result.isEmpty) {
        return null;
      }

      return AnthropometryMeasurement.fromJson(
          _convertDateTimeToString(result.first.toColumnMap()));
    } catch (e) {
      appLog.error('❌ getAnthropometryMeasurementById error: $e');
      rethrow;
    }
  }

  Map<String, dynamic> _convertDateTimeToString(Map<String, dynamic> map) {
    final newMap = <String, dynamic>{};
    map.forEach((key, value) {
      if (value is DateTime) {
        newMap[key] = value.toIso8601String();
      } else {
        newMap[key] = value;
      }
    });
    return newMap;
  }

  @override
  Future<List<AnthropometryMeasurement>> getMeasurementsByIds(
      List<String> ids) async {
    if (ids.isEmpty) {
      return [];
    }
    try {
      final conn = await _connection;
      final result = await conn.execute(
        Sql.named('SELECT * FROM anthropometry_measurements WHERE id = ANY(@ids)'),
        parameters: {'ids': ids},
      );

      return result.map((row) {
        return AnthropometryMeasurement.fromJson(
            _convertDateTimeToString(row.toColumnMap()));
      }).toList();
    } catch (e) {
      appLog.error('❌ getMeasurementsByIds error: $e');
      rethrow;
    }
  }
}
