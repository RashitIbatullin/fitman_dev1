import 'package:fitman_backend/config/app_config.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/logging/app_logger.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:postgres/postgres.dart';

/// Код первого отчёта в `report_snapshots.report_code`.
const String trainerLoadReportCode = 'trainer_load';

/// Шапка сохранённого месячного снимка.
class ReportSnapshotHeader {
  const ReportSnapshotHeader({
    required this.id,
    required this.reportCode,
    required this.month,
    required this.periodStart,
    required this.periodEnd,
    required this.timezone,
    required this.isFinal,
    required this.generatedAt,
    required this.generatedBy,
    required this.rowCount,
  });

  final String id;
  final String reportCode;
  final String month;
  final String periodStart;
  final String periodEnd;
  final String timezone;
  final bool isFinal;
  final DateTime generatedAt;
  final String? generatedBy;
  final int rowCount;
}

/// SQL-слой отчётности: снимки в основной базе, без сателлита.
abstract class ReportRepository {
  Future<String> getCenterTimezone();

  Future<String> getCurrentMonth(String timezone);

  Future<ReportSnapshotHeader?> findSnapshot({
    required String reportCode,
    required String monthStart,
    Session? session,
  });

  Future<List<TrainerLoadRow>> getTrainerLoadRows(
    String snapshotId, {
    Session? session,
  });

  Future<ReportSnapshotHeader> upsertSnapshotHeader({
    required String reportCode,
    required String monthStart,
    required String timezone,
    required bool isFinal,
    required String? generatedBy,
    required Session session,
  });

  Future<void> deleteTrainerLoadRows(String snapshotId, Session session);

  Future<int> insertTrainerLoadRows({
    required String snapshotId,
    required String monthStart,
    required String timezone,
    required Session session,
  });

  Future<void> updateSnapshotRowCount({
    required String snapshotId,
    required int rowCount,
    required Session session,
  });

  /// Тренеры, закреплённые за менеджером (`manager_trainers`, без архивных).
  Future<Set<String>> getManagedTrainerIds(String managerId);
}

class ReportRepositoryImpl implements ReportRepository {
  ReportRepositoryImpl(this._db);

  final Database _db;

  Future<Connection> get _connection => _db.connection;

  @override
  Future<String> getCenterTimezone() async {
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
  }

  @override
  Future<String> getCurrentMonth(String timezone) async {
    final conn = await _connection;
    final result = await conn.execute(
      Sql.named(
        "SELECT to_char(NOW() AT TIME ZONE @zone, 'YYYY-MM') AS month",
      ),
      parameters: {'zone': timezone},
    );
    return result.first[0].toString();
  }

  @override
  Future<ReportSnapshotHeader?> findSnapshot({
    required String reportCode,
    required String monthStart,
    Session? session,
  }) async {
    try {
      final conn = session ?? await _connection;
      final result = await conn.execute(
        Sql.named('''
          SELECT
            s.id::text AS id,
            s.report_code,
            to_char(s.period_month, 'YYYY-MM') AS month,
            to_char(s.period_start, 'YYYY-MM-DD') AS period_start,
            to_char(s.period_end, 'YYYY-MM-DD') AS period_end,
            s.timezone,
            s.is_final,
            s.generated_at,
            s.generated_by::text AS generated_by,
            s.row_count
          FROM report_snapshots s
          WHERE s.report_code = @reportCode
            AND s.period_month = CAST(@monthStart AS date)
        '''),
        parameters: {'reportCode': reportCode, 'monthStart': monthStart},
      );
      if (result.isEmpty) return null;
      return _headerFromRow(result.first.toColumnMap());
    } catch (error) {
      appLog.error('❌ findSnapshot error: $error');
      rethrow;
    }
  }

  @override
  Future<List<TrainerLoadRow>> getTrainerLoadRows(
    String snapshotId, {
    Session? session,
  }) async {
    try {
      final conn = session ?? await _connection;
      final result = await conn.execute(
        Sql.named('''
          SELECT
            trainer_id::text AS trainer_id,
            trainer_name,
            trainer_archived,
            completed_lessons,
            completed_minutes,
            planned_lessons,
            cancelled_lessons,
            individual_lessons,
            group_lessons,
            clients_start,
            clients_end,
            active_clients,
            service_revenue::float8 AS service_revenue,
            club_card_revenue::float8 AS club_card_revenue,
            total_revenue::float8 AS total_revenue,
            avg_revenue_per_client::float8 AS avg_revenue_per_client
          FROM report_trainer_load_rows
          WHERE snapshot_id = CAST(@snapshotId AS uuid)
          ORDER BY trainer_name, trainer_id
        '''),
        parameters: {'snapshotId': snapshotId},
      );
      return result.map((row) {
        final map = row.toColumnMap();
        return TrainerLoadRow(
          trainerId: map['trainer_id'].toString(),
          trainerName: map['trainer_name'].toString(),
          archived: map['trainer_archived'] == true,
          completedLessons: _asInt(map['completed_lessons']),
          completedMinutes: _asInt(map['completed_minutes']),
          plannedLessons: _asInt(map['planned_lessons']),
          cancelledLessons: _asInt(map['cancelled_lessons']),
          individualLessons: _asInt(map['individual_lessons']),
          groupLessons: _asInt(map['group_lessons']),
          clientsStart: _asInt(map['clients_start']),
          clientsEnd: _asInt(map['clients_end']),
          activeClients: _asInt(map['active_clients']),
          serviceRevenue: _asDouble(map['service_revenue']),
          clubCardRevenue: _asDouble(map['club_card_revenue']),
          totalRevenue: _asDouble(map['total_revenue']),
          avgRevenuePerClient: _asDouble(map['avg_revenue_per_client']),
        );
      }).toList();
    } catch (error) {
      appLog.error('❌ getTrainerLoadRows error: $error');
      rethrow;
    }
  }

  @override
  Future<ReportSnapshotHeader> upsertSnapshotHeader({
    required String reportCode,
    required String monthStart,
    required String timezone,
    required bool isFinal,
    required String? generatedBy,
    required Session session,
  }) async {
    try {
      final result = await session.execute(
        Sql.named('''
          INSERT INTO report_snapshots (
            report_code, period_month, period_start, period_end,
            timezone, is_final, generated_at, generated_by, row_count
          )
          VALUES (
            @reportCode,
            CAST(@monthStart AS date),
            CAST(@monthStart AS date),
            (CAST(@monthStart AS date) + INTERVAL '1 month - 1 day')::date,
            @timezone, @isFinal, NOW(), CAST(@generatedBy AS uuid), 0
          )
          ON CONFLICT (report_code, period_month) DO UPDATE SET
            period_start = EXCLUDED.period_start,
            period_end = EXCLUDED.period_end,
            timezone = EXCLUDED.timezone,
            is_final = EXCLUDED.is_final,
            generated_at = NOW(),
            generated_by = EXCLUDED.generated_by,
            updated_at = NOW()
          RETURNING
            id::text AS id,
            report_code,
            to_char(period_month, 'YYYY-MM') AS month,
            to_char(period_start, 'YYYY-MM-DD') AS period_start,
            to_char(period_end, 'YYYY-MM-DD') AS period_end,
            timezone,
            is_final,
            generated_at,
            generated_by::text AS generated_by,
            row_count
        '''),
        parameters: {
          'reportCode': reportCode,
          'monthStart': monthStart,
          'timezone': timezone,
          'isFinal': isFinal,
          'generatedBy': generatedBy,
        },
      );
      return _headerFromRow(result.first.toColumnMap());
    } catch (error) {
      appLog.error('❌ upsertSnapshotHeader error: $error');
      rethrow;
    }
  }

  @override
  Future<void> deleteTrainerLoadRows(
    String snapshotId,
    Session session,
  ) async {
    await session.execute(
      Sql.named('''
        DELETE FROM report_trainer_load_rows
        WHERE snapshot_id = CAST(@snapshotId AS uuid)
      '''),
      parameters: {'snapshotId': snapshotId},
    );
  }

  @override
  Future<int> insertTrainerLoadRows({
    required String snapshotId,
    required String monthStart,
    required String timezone,
    required Session session,
  }) async {
    try {
      final result = await session.execute(
        Sql.named('''
          INSERT INTO report_trainer_load_rows (
            snapshot_id, trainer_id, trainer_name, trainer_archived,
            completed_lessons, completed_minutes, planned_lessons,
            cancelled_lessons, individual_lessons, group_lessons,
            clients_start, clients_end, active_clients,
            service_revenue, club_card_revenue, total_revenue,
            avg_revenue_per_client
          )
          WITH bounds AS (
            SELECT
              (CAST(@monthStart AS date)::timestamp AT TIME ZONE @timezone)
                AS starts_at,
              (
                (CAST(@monthStart AS date) + INTERVAL '1 month')::timestamp
                AT TIME ZONE @timezone
              ) AS ends_at
          ),
          lesson_base AS (
            SELECT
              l.trainer_id,
              l.complete,
              l.archived_at,
              l.cancelled_at,
              l.group_id,
              CASE
                WHEN l.finish_plan_at IS NOT NULL
                 AND l.finish_plan_at > l.start_plan_at
                THEN GREATEST(
                  ROUND(
                    EXTRACT(
                      EPOCH FROM (l.finish_plan_at - l.start_plan_at)
                    ) / 60.0
                  )::int,
                  0
                )
                ELSE 60
              END AS minutes
            FROM lessons l
            JOIN bounds b ON TRUE
            WHERE l.trainer_id IS NOT NULL
              AND l.start_plan_at >= b.starts_at
              AND l.start_plan_at < b.ends_at
          ),
          lesson_stats AS (
            SELECT
              trainer_id,
              COUNT(*) FILTER (
                WHERE complete = 1 AND archived_at IS NULL
              )::int AS completed_lessons,
              COALESCE(
                SUM(minutes) FILTER (
                  WHERE complete = 1 AND archived_at IS NULL
                ),
                0
              )::int AS completed_minutes,
              COUNT(*) FILTER (
                WHERE archived_at IS NULL
                  AND cancelled_at IS NULL
                  AND COALESCE(complete, 0) <> 2
              )::int AS planned_lessons,
              COUNT(*) FILTER (
                WHERE archived_at IS NULL
                  AND (cancelled_at IS NOT NULL OR complete = 2)
              )::int AS cancelled_lessons,
              COUNT(*) FILTER (
                WHERE complete = 1
                  AND archived_at IS NULL
                  AND group_id IS NULL
              )::int AS individual_lessons,
              COUNT(*) FILTER (
                WHERE complete = 1
                  AND archived_at IS NULL
                  AND group_id IS NOT NULL
              )::int AS group_lessons
            FROM lesson_base
            GROUP BY trainer_id
          ),
          active_clients AS (
            SELECT
              l.trainer_id,
              COUNT(DISTINCT c.client_id)::int AS active_clients
            FROM lessons l
            JOIN bounds b ON TRUE
            CROSS JOIN LATERAL (
              SELECT l.client_id AS client_id
              UNION
              SELECT lp.client_id
              FROM lesson_participants lp
              WHERE lp.lesson_id = l.id
                AND COALESCE(lp.status, 0) <> 3
            ) c
            WHERE l.trainer_id IS NOT NULL
              AND l.complete = 1
              AND l.archived_at IS NULL
              AND l.start_plan_at >= b.starts_at
              AND l.start_plan_at < b.ends_at
              AND c.client_id IS NOT NULL
            GROUP BY l.trainer_id
          ),
          service_revenue AS (
            SELECT
              attribution.trainer_id,
              COALESCE(
                SUM(
                  COALESCE(
                    p.final_price,
                    GREATEST(
                      COALESCE(p.purchase_price, 0)
                        - COALESCE(p.discount_amount, 0),
                      0
                    )
                  )
                ),
                0
              )::numeric(14, 2) AS amount
            FROM service_purchases p
            JOIN bounds b ON TRUE
            LEFT JOIN LATERAL (
              SELECT COALESCE(
                p.trainer_id,
                (
                  SELECT h.trainer_id
                  FROM client_trainer_assignment_history h
                  WHERE h.client_id = p.client_id
                    AND h.assigned_at <= p.purchase_date
                    AND (
                      h.unassigned_at IS NULL
                      OR h.unassigned_at > p.purchase_date
                    )
                  ORDER BY h.assigned_at DESC
                  LIMIT 1
                )
              ) AS trainer_id
            ) attribution ON attribution.trainer_id IS NOT NULL
            WHERE TRUE
              AND p.archived_at IS NULL
              AND p.payment_status = 1
              AND p.status NOT IN (0, 5, 6)
              AND p.purchase_date >= b.starts_at
              AND p.purchase_date < b.ends_at
            GROUP BY attribution.trainer_id
          ),
          club_card_revenue AS (
            SELECT
              h.trainer_id,
              COALESCE(SUM(c.price), 0)::numeric(14, 2) AS amount
            FROM client_club_cards c
            JOIN bounds b ON TRUE
            JOIN client_trainer_assignment_history h
              ON h.client_id = c.client_id
             AND h.assigned_at <= c.purchase_date
             AND (h.unassigned_at IS NULL OR h.unassigned_at > c.purchase_date)
            WHERE c.archived_at IS NULL
              AND c.payment_status = 1
              AND c.purchase_date >= b.starts_at
              AND c.purchase_date < b.ends_at
            GROUP BY h.trainer_id
          ),
          trainers AS (
            SELECT
              u.id AS trainer_id,
              COALESCE(
                NULLIF(
                  TRIM(
                    CONCAT_WS(' ', u.last_name, u.first_name, u.middle_name)
                  ),
                  ''
                ),
                NULLIF(TRIM(u.phone), ''),
                'Тренер'
              ) AS trainer_name,
              (u.archived_at IS NOT NULL) AS archived
            FROM users u
            WHERE EXISTS (
                SELECT 1
                FROM user_roles ur
                JOIN roles r ON r.id = ur.role_id
                WHERE ur.user_id = u.id AND r.name = 'trainer'
              )
              OR EXISTS (
                SELECT 1
                FROM lessons l
                JOIN bounds b ON TRUE
                WHERE l.trainer_id = u.id
                  AND l.start_plan_at >= b.starts_at
                  AND l.start_plan_at < b.ends_at
              )
              OR EXISTS (
                SELECT 1
                FROM service_purchases p
                JOIN bounds b ON TRUE
                WHERE p.trainer_id = u.id
                  AND p.purchase_date >= b.starts_at
                  AND p.purchase_date < b.ends_at
              )
              OR EXISTS (
                SELECT 1
                FROM client_trainer_assignment_history h
                JOIN bounds b ON TRUE
                WHERE h.trainer_id = u.id
                  AND h.assigned_at <= LEAST(b.ends_at, NOW())
                  AND (
                    h.unassigned_at IS NULL
                    OR h.unassigned_at >= b.starts_at
                  )
              )
          ),
          client_counts AS (
            SELECT
              t.trainer_id,
              (
                SELECT COUNT(DISTINCT h.client_id)::int
                FROM client_trainer_assignment_history h
                JOIN bounds b ON TRUE
                WHERE h.trainer_id = t.trainer_id
                  AND h.assigned_at <= b.starts_at
                  AND (
                    h.unassigned_at IS NULL OR h.unassigned_at > b.starts_at
                  )
              ) AS clients_start,
              (
                SELECT COUNT(DISTINCT h.client_id)::int
                FROM client_trainer_assignment_history h
                JOIN bounds b ON TRUE
                WHERE h.trainer_id = t.trainer_id
                  AND h.assigned_at < LEAST(b.ends_at, NOW())
                  AND (
                    h.unassigned_at IS NULL
                    OR h.unassigned_at >= LEAST(b.ends_at, NOW())
                  )
              ) AS clients_end
            FROM trainers t
          )
          SELECT
            CAST(@snapshotId AS uuid),
            t.trainer_id,
            t.trainer_name,
            t.archived,
            COALESCE(ls.completed_lessons, 0),
            COALESCE(ls.completed_minutes, 0),
            COALESCE(ls.planned_lessons, 0),
            COALESCE(ls.cancelled_lessons, 0),
            COALESCE(ls.individual_lessons, 0),
            COALESCE(ls.group_lessons, 0),
            COALESCE(cc.clients_start, 0),
            COALESCE(cc.clients_end, 0),
            COALESCE(ac.active_clients, 0),
            COALESCE(sr.amount, 0)::numeric(14, 2),
            COALESCE(cr.amount, 0)::numeric(14, 2),
            (COALESCE(sr.amount, 0) + COALESCE(cr.amount, 0))::numeric(14, 2),
            CASE
              WHEN COALESCE(cc.clients_end, 0) > 0
              THEN ROUND(
                (COALESCE(sr.amount, 0) + COALESCE(cr.amount, 0))
                  / cc.clients_end,
                2
              )
              ELSE 0
            END::numeric(14, 2)
          FROM trainers t
          LEFT JOIN lesson_stats ls ON ls.trainer_id = t.trainer_id
          LEFT JOIN active_clients ac ON ac.trainer_id = t.trainer_id
          LEFT JOIN service_revenue sr ON sr.trainer_id = t.trainer_id
          LEFT JOIN club_card_revenue cr ON cr.trainer_id = t.trainer_id
          LEFT JOIN client_counts cc ON cc.trainer_id = t.trainer_id
        '''),
        parameters: {
          'snapshotId': snapshotId,
          'monthStart': monthStart,
          'timezone': timezone,
        },
      );
      return result.affectedRows;
    } catch (error) {
      appLog.error('❌ insertTrainerLoadRows error: $error');
      rethrow;
    }
  }

  @override
  Future<void> updateSnapshotRowCount({
    required String snapshotId,
    required int rowCount,
    required Session session,
  }) async {
    await session.execute(
      Sql.named('''
        UPDATE report_snapshots
        SET row_count = @rowCount, updated_at = NOW()
        WHERE id = CAST(@snapshotId AS uuid)
      '''),
      parameters: {'snapshotId': snapshotId, 'rowCount': rowCount},
    );
  }

  @override
  Future<Set<String>> getManagedTrainerIds(String managerId) async {
    final conn = await _connection;
    final result = await conn.execute(
      Sql.named('''
        SELECT trainer_id::text AS trainer_id
        FROM manager_trainers
        WHERE manager_id = CAST(@managerId AS uuid)
          AND archived_at IS NULL
      '''),
      parameters: {'managerId': managerId},
    );
    return {for (final row in result) row[0].toString()};
  }

  ReportSnapshotHeader _headerFromRow(Map<String, dynamic> map) {
    return ReportSnapshotHeader(
      id: map['id'].toString(),
      reportCode: map['report_code'].toString(),
      month: map['month'].toString(),
      periodStart: map['period_start'].toString(),
      periodEnd: map['period_end'].toString(),
      timezone: map['timezone'].toString(),
      isFinal: map['is_final'] == true,
      generatedAt: map['generated_at'] as DateTime,
      generatedBy: map['generated_by']?.toString(),
      rowCount: _asInt(map['row_count']),
    );
  }

  static int _asInt(Object? value) => (value as num?)?.toInt() ?? 0;

  static double _asDouble(Object? value) => (value as num?)?.toDouble() ?? 0;
}
