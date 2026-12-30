import 'package:fitman_backend/config/app_config.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/logging/app_logger.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:postgres/postgres.dart';

/// Код первого отчёта в `report_snapshots.report_code`.
const String trainerLoadReportCode = 'trainer_load';

/// Код отчёта «Динамика клиентской базы».
const String clientDynamicsReportCode = 'client_dynamics';

/// Код отчёта «Посещаемость и прогресс клиентов».
const String clientProgressReportCode = 'client_progress';

/// Код отчёта «Статистика занятий».
const String lessonStatsReportCode = 'lesson_stats';

/// Код отчёта «Выручка и платежи».
const String revenueReportCode = 'revenue';

/// Код отчёта «Загрузка залов».
const String roomLoadReportCode = 'room_load';

/// Код отчёта «Табель для расчёта зарплаты».
const String payrollReportCode = 'payroll';

/// Код отчёта «Анализ использования оборудования».
const String equipmentUsageReportCode = 'equipment_usage';

/// Код отчёта «Обслуживание оборудования».
const String maintenanceReportCode = 'maintenance';

/// Код отчёта «Продажи клубных карт».
const String clubCardSalesReportCode = 'club_card_sales';

/// Код отчёта «Услуги и пакеты».
const String serviceSalesReportCode = 'service_sales';

/// Код отчёта «Группы: состав и посещаемость».
const String groupActivityReportCode = 'group_activity';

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

/// Месячный факт отчёта «Посещаемость и прогресс клиентов» по клиенту.
class ClientProgressMonthFact {
  const ClientProgressMonthFact({
    required this.month,
    required this.clientId,
    required this.clientName,
    required this.plannedLessons,
    required this.attendedLessons,
    required this.missedLessons,
    required this.weightStart,
    required this.weightEnd,
    required this.shouldersStart,
    required this.shouldersEnd,
    required this.breastStart,
    required this.breastEnd,
    required this.waistStart,
    required this.waistEnd,
    required this.hipsStart,
    required this.hipsEnd,
    required this.caloriesConsumed,
    required this.caloriesBurned,
  });

  final String month;
  final String clientId;
  final String clientName;
  final int plannedLessons;
  final int attendedLessons;
  final int missedLessons;
  final double? weightStart;
  final double? weightEnd;
  final int? shouldersStart;
  final int? shouldersEnd;
  final int? breastStart;
  final int? breastEnd;
  final int? waistStart;
  final int? waistEnd;
  final int? hipsStart;
  final int? hipsEnd;
  final int caloriesConsumed;
  final int caloriesBurned;
}

/// Месячная посещаемость клиента в разрезе тренера/инструктора.
class ClientProgressTrainerFact {
  const ClientProgressTrainerFact({
    required this.month,
    required this.clientId,
    required this.trainerId,
    required this.plannedLessons,
    required this.attendedLessons,
    required this.missedLessons,
  });

  final String month;
  final String clientId;
  final String trainerId;
  final int plannedLessons;
  final int attendedLessons;
  final int missedLessons;
}

/// Факт отчёта «Статистика занятий» по одному занятию месяца.
class LessonStatsMonthFact {
  const LessonStatsMonthFact({
    required this.month,
    required this.lessonId,
    required this.weekday,
    required this.startHour,
    required this.format,
    required this.roomId,
    required this.goalName,
    required this.isCancelled,
    required this.isRescheduled,
    required this.isCompleted,
    required this.groupParticipants,
  });

  final String month;
  final String lessonId;
  final int weekday;
  final int startHour;
  final int format;
  final String? roomId;
  final String goalName;
  final bool isCancelled;
  final bool isRescheduled;
  final bool isCompleted;
  final int groupParticipants;
}

/// Факт выручки по одной оплаченной продаже месяца.
class RevenueMonthFact {
  const RevenueMonthFact({
    required this.month,
    required this.saleId,
    required this.kind,
    required this.title,
    required this.amount,
  });

  final String month;
  final String saleId;
  final int kind;
  final String title;
  final double amount;
}

/// Месячный факт загрузки одного помещения.
class RoomLoadMonthFact {
  const RoomLoadMonthFact({
    required this.month,
    required this.roomId,
    required this.roomName,
    required this.capacity,
    required this.lessonCount,
    required this.lessonMinutes,
    required this.participants,
  });

  final String month;
  final String roomId;
  final String roomName;
  final int capacity;
  final int lessonCount;
  final double lessonMinutes;
  final int participants;
}

/// Месячный факт расчётного табеля по сотруднику.
class PayrollMonthFact {
  const PayrollMonthFact({
    required this.month,
    required this.employeeId,
    required this.employeeName,
    required this.workedMinutes,
    required this.lessonCount,
    required this.individualLessons,
    required this.groupLessons,
  });

  final String month;
  final String employeeId;
  final String employeeName;
  final int workedMinutes;
  final int lessonCount;
  final int individualLessons;
  final int groupLessons;
}

/// Месячный факт использования типа оборудования.
class EquipmentUsageMonthFact {
  const EquipmentUsageMonthFact({
    required this.month,
    required this.typeId,
    required this.typeName,
    required this.itemsCount,
    required this.bookableCount,
    required this.usageHours,
    required this.averageCondition,
    required this.bookingCount,
    required this.bookingHours,
    required this.maintenanceCount,
    required this.maintenanceHours,
  });

  final String month;
  final String typeId;
  final String typeName;
  final int itemsCount;
  final int bookableCount;
  final int usageHours;
  final double averageCondition;
  final int bookingCount;
  final double bookingHours;
  final int maintenanceCount;
  final double maintenanceHours;
}

/// Месячный факт обслуживания по типу оборудования.
class MaintenanceMonthFact {
  const MaintenanceMonthFact({
    required this.month,
    required this.typeId,
    required this.typeName,
    required this.maintenanceCount,
    required this.completedCount,
    required this.actualHours,
    required this.standardHours,
    required this.downtimeHours,
  });

  final String month;
  final String typeId;
  final String typeName;
  final int maintenanceCount;
  final int completedCount;
  final double actualHours;
  final double standardHours;
  final double downtimeHours;
}

/// Месячный факт продаж клубных карт по тарифу.
class ClubCardSalesMonthFact {
  const ClubCardSalesMonthFact({
    required this.month,
    required this.tariffId,
    required this.tariffName,
    required this.soldCount,
    required this.paidCount,
    required this.revenue,
  });

  final String month;
  final String tariffId;
  final String tariffName;
  final int soldCount;
  final int paidCount;
  final double revenue;
}

/// Месячный факт продаж услуги/пакета.
class ServiceSalesMonthFact {
  const ServiceSalesMonthFact({
    required this.month,
    required this.serviceId,
    required this.serviceName,
    required this.serviceType,
    required this.soldCount,
    required this.paidCount,
    required this.revenue,
    required this.totalUses,
    required this.usedUses,
  });

  final String month;
  final String serviceId;
  final String serviceName;
  final String serviceType;
  final int soldCount;
  final int paidCount;
  final double revenue;
  final int totalUses;
  final int usedUses;
}

/// Месячный факт состава и посещаемости тренировочной группы.
class GroupActivityMonthFact {
  const GroupActivityMonthFact({
    required this.month,
    required this.groupId,
    required this.groupName,
    required this.maxParticipants,
    required this.membersCount,
    required this.joinedCount,
    required this.leftCount,
    required this.lessonCount,
    required this.completedLessons,
    required this.attendedCount,
  });

  final String month;
  final String groupId;
  final String groupName;
  final int maxParticipants;
  final int membersCount;
  final int joinedCount;
  final int leftCount;
  final int lessonCount;
  final int completedLessons;
  final int attendedCount;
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

  Future<void> deleteClientDynamicsFacts(String snapshotId, Session session);

  /// Строит факты клиентов за месяц и возвращает число строк.
  Future<int> insertClientDynamicsFacts({
    required String snapshotId,
    required String monthStart,
    required String timezone,
    required Session session,
  });

  /// Месячные точки отчёта в области видимости менеджера (или всего центра).
  Future<List<ClientDynamicsMonth>> getClientDynamicsMonths({
    required String startMonth,
    required String endMonth,
    String? managerId,
  });

  /// Уникальные активные клиенты за весь период (не сумма месяцев).
  Future<int> getClientDynamicsActiveClientsCount({
    required String startMonth,
    required String endMonth,
    String? managerId,
  });

  Future<void> deleteClientProgressFacts(String snapshotId, Session session);

  Future<int> insertClientProgressRows({
    required String snapshotId,
    required String monthStart,
    required String timezone,
    required Session session,
  });

  Future<int> insertClientProgressTrainerRows({
    required String snapshotId,
    required String monthStart,
    required String timezone,
    required Session session,
  });

  Future<List<ClientProgressMonthFact>> getClientProgressRows({
    required String startMonth,
    required String endMonth,
    String? clientId,
    String? managerId,
  });

  Future<List<ClientProgressTrainerFact>> getClientProgressTrainerRows({
    required String startMonth,
    required String endMonth,
    String? clientId,
    String? trainerId,
    String? managerId,
  });

  Future<void> deleteLessonStatsFacts(
    String snapshotId,
    Session session,
  );

  Future<int> insertLessonStatsRows({
    required String snapshotId,
    required String monthStart,
    required String timezone,
    required Session session,
  });

  Future<List<LessonStatsMonthFact>> getLessonStatsRows({
    required String startMonth,
    required String endMonth,
    int? format,
    String? roomId,
  });

  Future<void> deleteRevenueFacts(
    String snapshotId,
    Session session,
  );

  Future<int> insertRevenueRows({
    required String snapshotId,
    required String monthStart,
    required String timezone,
    required Session session,
  });

  Future<List<RevenueMonthFact>> getRevenueRows({
    required String startMonth,
    required String endMonth,
  });

  Future<void> deleteRoomLoadFacts(
    String snapshotId,
    Session session,
  );

  Future<int> insertRoomLoadRows({
    required String snapshotId,
    required String monthStart,
    required String timezone,
    required Session session,
  });

  Future<List<RoomLoadMonthFact>> getRoomLoadRows({
    required String startMonth,
    required String endMonth,
    String? roomId,
  });

  Future<void> deletePayrollFacts(
    String snapshotId,
    Session session,
  );

  Future<int> insertPayrollRows({
    required String snapshotId,
    required String monthStart,
    required String timezone,
    required Session session,
  });

  Future<List<PayrollMonthFact>> getPayrollRows({
    required String startMonth,
    required String endMonth,
  });

  Future<void> deleteEquipmentUsageFacts(
    String snapshotId,
    Session session,
  );

  Future<int> insertEquipmentUsageRows({
    required String snapshotId,
    required String monthStart,
    required String timezone,
    required Session session,
  });

  Future<List<EquipmentUsageMonthFact>> getEquipmentUsageRows({
    required String startMonth,
    required String endMonth,
    String? typeId,
  });

  Future<void> deleteMaintenanceFacts(
    String snapshotId,
    Session session,
  );

  Future<int> insertMaintenanceRows({
    required String snapshotId,
    required String monthStart,
    required String timezone,
    required Session session,
  });

  Future<List<MaintenanceMonthFact>> getMaintenanceRows({
    required String startMonth,
    required String endMonth,
  });

  Future<void> deleteClubCardSalesFacts(
    String snapshotId,
    Session session,
  );

  Future<int> insertClubCardSalesRows({
    required String snapshotId,
    required String monthStart,
    required String timezone,
    required Session session,
  });

  Future<List<ClubCardSalesMonthFact>> getClubCardSalesRows({
    required String startMonth,
    required String endMonth,
  });

  Future<void> deleteServiceSalesFacts(
    String snapshotId,
    Session session,
  );

  Future<int> insertServiceSalesRows({
    required String snapshotId,
    required String monthStart,
    required String timezone,
    required Session session,
  });

  Future<List<ServiceSalesMonthFact>> getServiceSalesRows({
    required String startMonth,
    required String endMonth,
  });

  Future<void> deleteGroupActivityFacts(
    String snapshotId,
    Session session,
  );

  Future<int> insertGroupActivityRows({
    required String snapshotId,
    required String monthStart,
    required String timezone,
    required Session session,
  });

  Future<List<GroupActivityMonthFact>> getGroupActivityRows({
    required String startMonth,
    required String endMonth,
  });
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
      Sql.named("SELECT to_char(NOW() AT TIME ZONE @zone, 'YYYY-MM') AS month"),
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
  Future<void> deleteTrainerLoadRows(String snapshotId, Session session) async {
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

  @override
  Future<void> deleteClientDynamicsFacts(
    String snapshotId,
    Session session,
  ) async {
    await session.execute(
      Sql.named('''
        DELETE FROM report_client_dynamics_clients
        WHERE snapshot_id = CAST(@snapshotId AS uuid)
      '''),
      parameters: {'snapshotId': snapshotId},
    );
  }

  @override
  Future<int> insertClientDynamicsFacts({
    required String snapshotId,
    required String monthStart,
    required String timezone,
    required Session session,
  }) async {
    try {
      final result = await session.execute(
        Sql.named('''
          INSERT INTO report_client_dynamics_clients (
            snapshot_id, client_id, is_new, is_active, is_churned, in_base_end
          )
          WITH bounds AS (
            SELECT
              (CAST(@monthStart AS date)::timestamp AT TIME ZONE @timezone)
                AS starts_at,
              (
                (CAST(@monthStart AS date) + INTERVAL '1 month')::timestamp
                AT TIME ZONE @timezone
              ) AS ends_at,
              (
                (
                  CAST(@monthStart AS date) + INTERVAL '1 month'
                    - INTERVAL '1 day'
                )::date - 30
              )::timestamp AT TIME ZONE @timezone AS churn_cutoff
          ),
          client_role AS (
            SELECT DISTINCT ur.user_id
            FROM user_roles ur
            JOIN roles r ON r.id = ur.role_id
            WHERE r.name = 'client'
          ),
          ever_clients AS (
            SELECT u.id AS client_id, u.archived_at
            FROM users u
            JOIN client_role cr ON cr.user_id = u.id
            CROSS JOIN bounds b
            WHERE u.created_at < b.ends_at
          ),
          base_clients AS (
            SELECT e.client_id
            FROM ever_clients e
            CROSS JOIN bounds b
            WHERE e.archived_at IS NULL OR e.archived_at >= b.ends_at
          ),
          archived_clients AS (
            SELECT e.client_id
            FROM ever_clients e
            CROSS JOIN bounds b
            WHERE e.archived_at IS NOT NULL AND e.archived_at < b.ends_at
          ),
          new_clients AS (
            SELECT DISTINCT u.id AS client_id
            FROM users u
            JOIN client_role cr ON cr.user_id = u.id
            CROSS JOIN bounds b
            WHERE u.created_at >= b.starts_at
              AND u.created_at < b.ends_at
          ),
          visit_events AS (
            SELECT
              l.client_id,
              COALESCE(l.start_fact_at, l.start_plan_at) AS visited_at
            FROM lessons l
            CROSS JOIN bounds b
            WHERE l.complete = 1
              AND l.archived_at IS NULL
              AND l.client_id IS NOT NULL
              AND COALESCE(l.start_fact_at, l.start_plan_at) < b.ends_at
            UNION ALL
            SELECT
              lp.client_id,
              COALESCE(l.start_fact_at, l.start_plan_at) AS visited_at
            FROM lessons l
            JOIN lesson_participants lp ON lp.lesson_id = l.id
            CROSS JOIN bounds b
            WHERE l.complete = 1
              AND l.archived_at IS NULL
              AND COALESCE(lp.status, 0) <> 3
              AND COALESCE(l.start_fact_at, l.start_plan_at) < b.ends_at
          ),
          active_clients AS (
            SELECT DISTINCT v.client_id
            FROM visit_events v
            CROSS JOIN bounds b
            WHERE v.client_id IS NOT NULL
              AND v.visited_at >= b.starts_at
          ),
          last_attendance AS (
            SELECT client_id, MAX(visited_at) AS last_at
            FROM visit_events
            WHERE client_id IS NOT NULL
            GROUP BY client_id
          ),
          universe AS (
            SELECT client_id FROM ever_clients
            UNION
            SELECT client_id FROM active_clients
          )
          SELECT
            CAST(@snapshotId AS uuid),
            u.client_id,
            u.client_id IN (SELECT client_id FROM new_clients),
            u.client_id IN (SELECT client_id FROM active_clients),
            (
              u.client_id IN (SELECT client_id FROM archived_clients)
              OR (
                u.client_id IN (SELECT client_id FROM base_clients)
                AND la.last_at IS NOT NULL
                AND la.last_at < b.churn_cutoff
              )
            ),
            u.client_id IN (SELECT client_id FROM base_clients)
          FROM universe u
          CROSS JOIN bounds b
          LEFT JOIN last_attendance la ON la.client_id = u.client_id
          WHERE u.client_id IN (SELECT client_id FROM ever_clients)
             OR u.client_id IN (SELECT client_id FROM active_clients)
        '''),
        parameters: {
          'snapshotId': snapshotId,
          'monthStart': monthStart,
          'timezone': timezone,
        },
      );
      return result.affectedRows;
    } catch (error) {
      appLog.error('❌ insertClientDynamicsFacts error: $error');
      rethrow;
    }
  }

  @override
  Future<List<ClientDynamicsMonth>> getClientDynamicsMonths({
    required String startMonth,
    required String endMonth,
    String? managerId,
  }) async {
    try {
      final conn = await _connection;
      final managerJoin = managerId == null
          ? ''
          : '''
            JOIN manager_clients mc
              ON mc.client_id = f.client_id
             AND mc.manager_id = CAST(@managerId AS uuid)
          ''';
      final result = await conn.execute(
        Sql.named('''
          SELECT
            to_char(s.period_month, 'YYYY-MM') AS month,
            COUNT(DISTINCT f.client_id) FILTER (WHERE f.is_new)::int
              AS new_clients,
            COUNT(DISTINCT f.client_id) FILTER (WHERE f.is_active)::int
              AS active_clients,
            COUNT(DISTINCT f.client_id) FILTER (WHERE f.is_churned)::int
              AS churned_clients,
            COUNT(DISTINCT f.client_id) FILTER (WHERE f.in_base_end)::int
              AS total_clients_end
          FROM report_snapshots s
          JOIN report_client_dynamics_clients f ON f.snapshot_id = s.id
          $managerJoin
          WHERE s.report_code = @reportCode
            AND s.period_month >= CAST(@startMonth AS date)
            AND s.period_month <= CAST(@endMonth AS date)
          GROUP BY s.period_month
          ORDER BY s.period_month
        '''),
        parameters: {
          'reportCode': clientDynamicsReportCode,
          'startMonth': startMonth,
          'endMonth': endMonth,
          if (managerId != null) 'managerId': managerId,
        },
      );
      return [
        for (final row in result)
          ClientDynamicsMonth(
            month: row[0].toString(),
            newClients: _asInt(row[1]),
            activeClients: _asInt(row[2]),
            churnedClients: _asInt(row[3]),
            totalClientsEnd: _asInt(row[4]),
          ),
      ];
    } catch (error) {
      appLog.error('❌ getClientDynamicsMonths error: $error');
      rethrow;
    }
  }

  @override
  Future<int> getClientDynamicsActiveClientsCount({
    required String startMonth,
    required String endMonth,
    String? managerId,
  }) async {
    try {
      final conn = await _connection;
      final managerJoin = managerId == null
          ? ''
          : '''
            JOIN manager_clients mc
              ON mc.client_id = f.client_id
             AND mc.manager_id = CAST(@managerId AS uuid)
          ''';
      final result = await conn.execute(
        Sql.named('''
          SELECT COUNT(DISTINCT f.client_id)::int
          FROM report_snapshots s
          JOIN report_client_dynamics_clients f ON f.snapshot_id = s.id
          $managerJoin
          WHERE s.report_code = @reportCode
            AND s.period_month >= CAST(@startMonth AS date)
            AND s.period_month <= CAST(@endMonth AS date)
            AND f.is_active
        '''),
        parameters: {
          'reportCode': clientDynamicsReportCode,
          'startMonth': startMonth,
          'endMonth': endMonth,
          if (managerId != null) 'managerId': managerId,
        },
      );
      return _asInt(result.first[0]);
    } catch (error) {
      appLog.error('❌ getClientDynamicsActiveClientsCount error: $error');
      rethrow;
    }
  }

  @override
  Future<void> deleteClientProgressFacts(
    String snapshotId,
    Session session,
  ) async {
    await session.execute(
      Sql.named('''
        DELETE FROM report_client_progress_trainers
        WHERE snapshot_id = CAST(@snapshotId AS uuid)
      '''),
      parameters: {'snapshotId': snapshotId},
    );
    await session.execute(
      Sql.named('''
        DELETE FROM report_client_progress_rows
        WHERE snapshot_id = CAST(@snapshotId AS uuid)
      '''),
      parameters: {'snapshotId': snapshotId},
    );
  }

  @override
  Future<int> insertClientProgressRows({
    required String snapshotId,
    required String monthStart,
    required String timezone,
    required Session session,
  }) async {
    try {
      final result = await session.execute(
        Sql.named('''
          INSERT INTO report_client_progress_rows (
            snapshot_id, client_id, planned_lessons, attended_lessons,
            missed_lessons, weight_start, weight_end, shoulders_start,
            shoulders_end, breast_start, breast_end, waist_start, waist_end,
            hips_start, hips_end, calories_consumed, calories_burned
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
          client_role AS (
            SELECT DISTINCT ur.user_id
            FROM user_roles ur
            JOIN roles r ON r.id = ur.role_id
            WHERE r.name = 'client'
          ),
          ever_clients AS (
            SELECT u.id AS client_id
            FROM users u
            JOIN client_role cr ON cr.user_id = u.id
            CROSS JOIN bounds b
            WHERE u.created_at < b.ends_at
          ),
          attendance AS (
            SELECT
              l.client_id,
              l.complete,
              NULL::smallint AS participant_status,
              TRUE AS is_direct,
              l.trainer_id,
              l.instructor_id
            FROM lessons l
            CROSS JOIN bounds b
            WHERE l.archived_at IS NULL
              AND l.published_at IS NOT NULL
              AND l.start_plan_at >= b.starts_at
              AND l.start_plan_at < b.ends_at
              AND l.client_id IS NOT NULL
              AND NOT EXISTS (
                SELECT 1
                FROM lesson_participants lp
                WHERE lp.lesson_id = l.id
                  AND lp.client_id = l.client_id
              )
            UNION ALL
            SELECT
              lp.client_id,
              l.complete,
              lp.status,
              FALSE,
              l.trainer_id,
              l.instructor_id
            FROM lessons l
            JOIN lesson_participants lp ON lp.lesson_id = l.id
            CROSS JOIN bounds b
            WHERE l.archived_at IS NULL
              AND l.published_at IS NOT NULL
              AND l.start_plan_at >= b.starts_at
              AND l.start_plan_at < b.ends_at
              AND COALESCE(lp.status, 0) <> 3
          ),
          stats AS (
            SELECT
              client_id,
              COUNT(*)::int AS planned_lessons,
              COUNT(*) FILTER (
                WHERE complete = 1
                  AND (
                    participant_status IN (1, 4)
                    OR (participant_status IS NULL AND is_direct)
                  )
              )::int AS attended_lessons,
              COUNT(*) FILTER (
                WHERE complete = 1 AND participant_status = 2
              )::int AS missed_lessons
            FROM attendance
            GROUP BY client_id
          ),
          calories AS (
            SELECT
              c.user_id AS client_id,
              COALESCE(SUM(c.consumed), 0)::int AS consumed,
              COALESCE(SUM(c.burned), 0)::int AS burned
            FROM calorie_tracking_entries c
            CROSS JOIN bounds b
            WHERE c.archived_at IS NULL
              AND c.date >= b.starts_at
              AND c.date < b.ends_at
            GROUP BY c.user_id
          )
          SELECT
            CAST(@snapshotId AS uuid),
            ec.client_id,
            COALESCE(st.planned_lessons, 0),
            COALESCE(st.attended_lessons, 0),
            COALESCE(st.missed_lessons, 0),
            ms.weight,
            me.weight,
            ms.shoulders_circ,
            me.shoulders_circ,
            ms.breast_circ,
            me.breast_circ,
            ms.waist_circ,
            me.waist_circ,
            ms.hips_circ,
            me.hips_circ,
            COALESCE(cal.consumed, 0),
            COALESCE(cal.burned, 0)
          FROM ever_clients ec
          CROSS JOIN bounds b
          LEFT JOIN stats st ON st.client_id = ec.client_id
          LEFT JOIN calories cal ON cal.client_id = ec.client_id
          LEFT JOIN LATERAL (
            SELECT
              m.weight,
              m.shoulders_circ,
              m.breast_circ,
              m.waist_circ,
              m.hips_circ
            FROM anthropometry_measurements m
            WHERE m.user_id = ec.client_id
              AND m.archived_at IS NULL
              AND m.date_time >= b.starts_at
              AND m.date_time < b.ends_at
            ORDER BY m.date_time ASC
            LIMIT 1
          ) ms ON TRUE
          LEFT JOIN LATERAL (
            SELECT
              m.weight,
              m.shoulders_circ,
              m.breast_circ,
              m.waist_circ,
              m.hips_circ
            FROM anthropometry_measurements m
            WHERE m.user_id = ec.client_id
              AND m.archived_at IS NULL
              AND m.date_time >= b.starts_at
              AND m.date_time < b.ends_at
            ORDER BY m.date_time DESC
            LIMIT 1
          ) me ON TRUE
        '''),
        parameters: {
          'snapshotId': snapshotId,
          'monthStart': monthStart,
          'timezone': timezone,
        },
      );
      return result.affectedRows;
    } catch (error) {
      appLog.error('❌ insertClientProgressRows error: $error');
      rethrow;
    }
  }

  @override
  Future<int> insertClientProgressTrainerRows({
    required String snapshotId,
    required String monthStart,
    required String timezone,
    required Session session,
  }) async {
    try {
      final result = await session.execute(
        Sql.named('''
          INSERT INTO report_client_progress_trainers (
            snapshot_id, client_id, trainer_id,
            planned_lessons, attended_lessons, missed_lessons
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
          client_role AS (
            SELECT DISTINCT ur.user_id
            FROM user_roles ur
            JOIN roles r ON r.id = ur.role_id
            WHERE r.name = 'client'
          ),
          ever_clients AS (
            SELECT u.id AS client_id
            FROM users u
            JOIN client_role cr ON cr.user_id = u.id
            CROSS JOIN bounds b
            WHERE u.created_at < b.ends_at
          ),
          attendance AS (
            SELECT
              l.client_id,
              l.complete,
              NULL::smallint AS participant_status,
              TRUE AS is_direct,
              l.trainer_id,
              l.instructor_id
            FROM lessons l
            CROSS JOIN bounds b
            WHERE l.archived_at IS NULL
              AND l.published_at IS NOT NULL
              AND l.start_plan_at >= b.starts_at
              AND l.start_plan_at < b.ends_at
              AND l.client_id IS NOT NULL
              AND NOT EXISTS (
                SELECT 1
                FROM lesson_participants lp
                WHERE lp.lesson_id = l.id
                  AND lp.client_id = l.client_id
              )
            UNION ALL
            SELECT
              lp.client_id,
              l.complete,
              lp.status,
              FALSE,
              l.trainer_id,
              l.instructor_id
            FROM lessons l
            JOIN lesson_participants lp ON lp.lesson_id = l.id
            CROSS JOIN bounds b
            WHERE l.archived_at IS NULL
              AND l.published_at IS NOT NULL
              AND l.start_plan_at >= b.starts_at
              AND l.start_plan_at < b.ends_at
              AND COALESCE(lp.status, 0) <> 3
          ),
          trainer_links AS (
            SELECT
              a.client_id,
              t.trainer_id,
              a.complete,
              a.participant_status,
              a.is_direct
            FROM attendance a
            JOIN ever_clients ec ON ec.client_id = a.client_id
            CROSS JOIN LATERAL (
              SELECT a.trainer_id AS trainer_id
              WHERE a.trainer_id IS NOT NULL
              UNION
              SELECT a.instructor_id
              WHERE a.instructor_id IS NOT NULL
            ) t
          )
          SELECT
            CAST(@snapshotId AS uuid),
            tl.client_id,
            tl.trainer_id,
            COUNT(*)::int,
            COUNT(*) FILTER (
              WHERE tl.complete = 1
                AND (
                  tl.participant_status IN (1, 4)
                  OR (tl.participant_status IS NULL AND tl.is_direct)
                )
            )::int,
            COUNT(*) FILTER (
              WHERE tl.complete = 1 AND tl.participant_status = 2
            )::int
          FROM trainer_links tl
          GROUP BY tl.client_id, tl.trainer_id
        '''),
        parameters: {
          'snapshotId': snapshotId,
          'monthStart': monthStart,
          'timezone': timezone,
        },
      );
      return result.affectedRows;
    } catch (error) {
      appLog.error('❌ insertClientProgressTrainerRows error: $error');
      rethrow;
    }
  }

  @override
  Future<List<ClientProgressMonthFact>> getClientProgressRows({
    required String startMonth,
    required String endMonth,
    String? clientId,
    String? managerId,
  }) async {
    try {
      final conn = await _connection;
      final managerJoin = managerId == null
          ? ''
          : '''
            JOIN manager_clients mc
              ON mc.client_id = f.client_id
             AND mc.manager_id = CAST(@managerId AS uuid)
          ''';
      final clientFilter = clientId == null
          ? ''
          : 'AND f.client_id = CAST(@clientId AS uuid)';
      final result = await conn.execute(
        Sql.named('''
          SELECT
            to_char(s.period_month, 'YYYY-MM') AS month,
            f.client_id::text AS client_id,
            COALESCE(
              NULLIF(
                TRIM(
                  CONCAT_WS(' ', u.last_name, u.first_name, u.middle_name)
                ),
                ''
              ),
              NULLIF(TRIM(u.phone), ''),
              'Клиент'
            ) AS client_name,
            f.planned_lessons,
            f.attended_lessons,
            f.missed_lessons,
            f.weight_start,
            f.weight_end,
            f.shoulders_start,
            f.shoulders_end,
            f.breast_start,
            f.breast_end,
            f.waist_start,
            f.waist_end,
            f.hips_start,
            f.hips_end,
            f.calories_consumed,
            f.calories_burned
          FROM report_snapshots s
          JOIN report_client_progress_rows f ON f.snapshot_id = s.id
          JOIN users u ON u.id = f.client_id
          $managerJoin
          WHERE s.report_code = @reportCode
            AND s.period_month >= CAST(@startMonth AS date)
            AND s.period_month <= CAST(@endMonth AS date)
            $clientFilter
          ORDER BY s.period_month, u.last_name NULLS LAST,
                   u.first_name NULLS LAST, f.client_id
        '''),
        parameters: {
          'reportCode': clientProgressReportCode,
          'startMonth': startMonth,
          'endMonth': endMonth,
          if (clientId != null) 'clientId': clientId,
          if (managerId != null) 'managerId': managerId,
        },
      );
      return [
        for (final row in result)
          ClientProgressMonthFact(
            month: row[0].toString(),
            clientId: row[1].toString(),
            clientName: row[2]?.toString() ?? 'Клиент',
            plannedLessons: _asInt(row[3]),
            attendedLessons: _asInt(row[4]),
            missedLessons: _asInt(row[5]),
            weightStart: _asNullableDouble(row[6]),
            weightEnd: _asNullableDouble(row[7]),
            shouldersStart: _asNullableInt(row[8]),
            shouldersEnd: _asNullableInt(row[9]),
            breastStart: _asNullableInt(row[10]),
            breastEnd: _asNullableInt(row[11]),
            waistStart: _asNullableInt(row[12]),
            waistEnd: _asNullableInt(row[13]),
            hipsStart: _asNullableInt(row[14]),
            hipsEnd: _asNullableInt(row[15]),
            caloriesConsumed: _asInt(row[16]),
            caloriesBurned: _asInt(row[17]),
          ),
      ];
    } catch (error) {
      appLog.error('❌ getClientProgressRows error: $error');
      rethrow;
    }
  }

  @override
  Future<List<ClientProgressTrainerFact>> getClientProgressTrainerRows({
    required String startMonth,
    required String endMonth,
    String? clientId,
    String? trainerId,
    String? managerId,
  }) async {
    try {
      final conn = await _connection;
      final managerJoin = managerId == null
          ? ''
          : '''
            JOIN manager_clients mc
              ON mc.client_id = t.client_id
             AND mc.manager_id = CAST(@managerId AS uuid)
          ''';
      final clientFilter = clientId == null
          ? ''
          : 'AND t.client_id = CAST(@clientId AS uuid)';
      final trainerFilter = trainerId == null
          ? ''
          : 'AND t.trainer_id = CAST(@trainerId AS uuid)';
      final result = await conn.execute(
        Sql.named('''
          SELECT
            to_char(s.period_month, 'YYYY-MM') AS month,
            t.client_id::text AS client_id,
            t.trainer_id::text AS trainer_id,
            t.planned_lessons,
            t.attended_lessons,
            t.missed_lessons
          FROM report_snapshots s
          JOIN report_client_progress_trainers t ON t.snapshot_id = s.id
          $managerJoin
          WHERE s.report_code = @reportCode
            AND s.period_month >= CAST(@startMonth AS date)
            AND s.period_month <= CAST(@endMonth AS date)
            $clientFilter
            $trainerFilter
          ORDER BY s.period_month, t.client_id, t.trainer_id
        '''),
        parameters: {
          'reportCode': clientProgressReportCode,
          'startMonth': startMonth,
          'endMonth': endMonth,
          if (clientId != null) 'clientId': clientId,
          if (trainerId != null) 'trainerId': trainerId,
          if (managerId != null) 'managerId': managerId,
        },
      );
      return [
        for (final row in result)
          ClientProgressTrainerFact(
            month: row[0].toString(),
            clientId: row[1].toString(),
            trainerId: row[2].toString(),
            plannedLessons: _asInt(row[3]),
            attendedLessons: _asInt(row[4]),
            missedLessons: _asInt(row[5]),
          ),
      ];
    } catch (error) {
      appLog.error('❌ getClientProgressTrainerRows error: $error');
      rethrow;
    }
  }

  @override
  Future<void> deleteLessonStatsFacts(
    String snapshotId,
    Session session,
  ) async {
    await session.execute(
      Sql.named('''
        DELETE FROM report_lesson_stats_rows
        WHERE snapshot_id = CAST(@snapshotId AS uuid)
      '''),
      parameters: {'snapshotId': snapshotId},
    );
  }

  @override
  Future<int> insertLessonStatsRows({
    required String snapshotId,
    required String monthStart,
    required String timezone,
    required Session session,
  }) async {
    try {
      final result = await session.execute(
        Sql.named('''
          INSERT INTO report_lesson_stats_rows (
            snapshot_id, lesson_id, start_at, weekday, start_hour, format,
            room_id, goal_name, is_cancelled, is_rescheduled, is_completed,
            group_participants
          )
          WITH bounds AS (
            SELECT
              (CAST(@monthStart AS date)::timestamp AT TIME ZONE @timezone)
                AS starts_at,
              (
                (CAST(@monthStart AS date) + INTERVAL '1 month')::timestamp
                AT TIME ZONE @timezone
              ) AS ends_at
          )
          SELECT
            CAST(@snapshotId AS uuid),
            l.id,
            l.start_plan_at,
            EXTRACT(
              ISODOW FROM l.start_plan_at AT TIME ZONE @timezone
            )::int,
            EXTRACT(HOUR FROM l.start_plan_at AT TIME ZONE @timezone)::int,
            COALESCE(l.format, ts.format, 1)::int,
            COALESCE(l.room_id, ts.room_id),
            COALESCE(
              NULLIF(TRIM(ctp.goal), ''),
              gt.name,
              ggt.name,
              pg.name,
              'Без цели'
            ),
            COALESCE(le.event_type = 'cancel', l.complete = 2),
            EXISTS (
              SELECT 1
              FROM lesson_events e
              WHERE e.lesson_id = l.id AND e.event_type = 'reschedule'
            ),
            l.complete = 1,
            CASE
              WHEN COALESCE(l.format, ts.format, 1) IN (2, 3)
                AND l.complete = 1
              THEN COALESCE(gp.cnt, 0)
              ELSE 0
            END
          FROM lessons l
          CROSS JOIN bounds b
          LEFT JOIN training_slots ts ON ts.id = l.training_slot_id
          LEFT JOIN client_training_plans ctp
            ON ctp.id = l.client_training_plan_id
          LEFT JOIN training_plan_templates tpt ON tpt.id = ts.plan_id
          LEFT JOIN goals_training gt ON gt.id = tpt.goal_training_id
          LEFT JOIN training_groups tg ON tg.id = l.group_id
          LEFT JOIN goals_training ggt ON ggt.id = tg.goal_id
          LEFT JOIN training_plan_templates tgg ON tgg.id = tg.program_id
          LEFT JOIN goals_training pg ON pg.id = tgg.goal_training_id
          LEFT JOIN LATERAL (
            SELECT e.event_type
            FROM lesson_events e
            WHERE e.lesson_id = l.id
            ORDER BY e.changed_at DESC, e.id DESC
            LIMIT 1
          ) le ON TRUE
          LEFT JOIN LATERAL (
            SELECT COUNT(*)::int AS cnt
            FROM lesson_participants lp
            WHERE lp.lesson_id = l.id
              AND lp.status IN (1, 4)
          ) gp ON TRUE
          WHERE l.archived_at IS NULL
            AND l.published_at IS NOT NULL
            AND l.start_plan_at >= b.starts_at
            AND l.start_plan_at < b.ends_at
        '''),
        parameters: {
          'snapshotId': snapshotId,
          'monthStart': monthStart,
          'timezone': timezone,
        },
      );
      return result.affectedRows;
    } catch (error) {
      appLog.error('❌ insertLessonStatsRows error: $error');
      rethrow;
    }
  }

  @override
  Future<List<LessonStatsMonthFact>> getLessonStatsRows({
    required String startMonth,
    required String endMonth,
    int? format,
    String? roomId,
  }) async {
    try {
      final conn = await _connection;
      final formatFilter = format == null ? '' : 'AND f.format = @format';
      final roomFilter = roomId == null
          ? ''
          : 'AND f.room_id = CAST(@roomId AS uuid)';
      final result = await conn.execute(
        Sql.named('''
          SELECT
            to_char(s.period_month, 'YYYY-MM') AS month,
            f.lesson_id::text AS lesson_id,
            f.weekday,
            f.start_hour,
            f.format,
            f.room_id::text AS room_id,
            f.goal_name,
            f.is_cancelled,
            f.is_rescheduled,
            f.is_completed,
            f.group_participants
          FROM report_snapshots s
          JOIN report_lesson_stats_rows f ON f.snapshot_id = s.id
          WHERE s.report_code = @reportCode
            AND s.period_month >= CAST(@startMonth AS date)
            AND s.period_month <= CAST(@endMonth AS date)
            $formatFilter
            $roomFilter
          ORDER BY s.period_month, f.start_at, f.lesson_id
        '''),
        parameters: {
          'reportCode': lessonStatsReportCode,
          'startMonth': startMonth,
          'endMonth': endMonth,
          if (format != null) 'format': format,
          if (roomId != null) 'roomId': roomId,
        },
      );
      return [
        for (final row in result)
          LessonStatsMonthFact(
            month: row[0].toString(),
            lessonId: row[1].toString(),
            weekday: _asInt(row[2]),
            startHour: _asInt(row[3]),
            format: _asInt(row[4]),
            roomId: row[5]?.toString(),
            goalName: row[6]?.toString() ?? 'Без цели',
            isCancelled: row[7] == true,
            isRescheduled: row[8] == true,
            isCompleted: row[9] == true,
            groupParticipants: _asInt(row[10]),
          ),
      ];
    } catch (error) {
      appLog.error('❌ getLessonStatsRows error: $error');
      rethrow;
    }
  }

  @override
  Future<void> deleteRevenueFacts(
    String snapshotId,
    Session session,
  ) async {
    await session.execute(
      Sql.named('''
        DELETE FROM report_revenue_rows
        WHERE snapshot_id = CAST(@snapshotId AS uuid)
      '''),
      parameters: {'snapshotId': snapshotId},
    );
  }

  @override
  Future<int> insertRevenueRows({
    required String snapshotId,
    required String monthStart,
    required String timezone,
    required Session session,
  }) async {
    try {
      final result = await session.execute(
        Sql.named('''
          INSERT INTO report_revenue_rows (
            snapshot_id, sale_id, kind, title, amount
          )
          WITH bounds AS (
            SELECT
              (CAST(@monthStart AS date)::timestamp AT TIME ZONE @timezone)
                AS starts_at,
              (
                (CAST(@monthStart AS date) + INTERVAL '1 month')::timestamp
                AT TIME ZONE @timezone
              ) AS ends_at
          )
          SELECT
            CAST(@snapshotId AS uuid),
            p.id,
            1,
            COALESCE(NULLIF(TRIM(st.title), ''), 'Прочие услуги'),
            COALESCE(
              p.final_price,
              GREATEST(
                COALESCE(p.purchase_price, 0)
                  - COALESCE(p.discount_amount, 0),
                0
              )
            )
          FROM service_purchases p
          JOIN services s ON s.id = p.service_id
          LEFT JOIN service_types st ON st.id = s.service_type_id
          CROSS JOIN bounds b
          WHERE p.archived_at IS NULL
            AND p.payment_status = 1
            AND p.status NOT IN (0, 5, 6)
            AND p.purchase_date >= b.starts_at
            AND p.purchase_date < b.ends_at
          UNION ALL
          SELECT
            CAST(@snapshotId AS uuid),
            c.id,
            2,
            'Клубные карты',
            c.price
          FROM client_club_cards c
          CROSS JOIN bounds b
          WHERE c.archived_at IS NULL
            AND c.payment_status = 1
            AND c.purchase_date >= b.starts_at
            AND c.purchase_date < b.ends_at
        '''),
        parameters: {
          'snapshotId': snapshotId,
          'monthStart': monthStart,
          'timezone': timezone,
        },
      );
      return result.affectedRows;
    } catch (error) {
      appLog.error('❌ insertRevenueRows error: $error');
      rethrow;
    }
  }

  @override
  Future<List<RevenueMonthFact>> getRevenueRows({
    required String startMonth,
    required String endMonth,
  }) async {
    try {
      final conn = await _connection;
      final result = await conn.execute(
        Sql.named('''
          SELECT
            to_char(s.period_month, 'YYYY-MM') AS month,
            f.sale_id::text AS sale_id,
            f.kind,
            f.title,
            f.amount::float8 AS amount
          FROM report_snapshots s
          JOIN report_revenue_rows f ON f.snapshot_id = s.id
          WHERE s.report_code = @reportCode
            AND s.period_month >= CAST(@startMonth AS date)
            AND s.period_month <= CAST(@endMonth AS date)
          ORDER BY s.period_month, f.kind, f.title, f.sale_id
        '''),
        parameters: {
          'reportCode': revenueReportCode,
          'startMonth': startMonth,
          'endMonth': endMonth,
        },
      );
      return [
        for (final row in result)
          RevenueMonthFact(
            month: row[0].toString(),
            saleId: row[1].toString(),
            kind: _asInt(row[2]),
            title: row[3]?.toString() ?? 'Прочие услуги',
            amount: _asDouble(row[4]),
          ),
      ];
    } catch (error) {
      appLog.error('❌ getRevenueRows error: $error');
      rethrow;
    }
  }

  @override
  Future<void> deleteRoomLoadFacts(
    String snapshotId,
    Session session,
  ) async {
    await session.execute(
      Sql.named('''
        DELETE FROM report_room_load_rows
        WHERE snapshot_id = CAST(@snapshotId AS uuid)
      '''),
      parameters: {'snapshotId': snapshotId},
    );
  }

  @override
  Future<int> insertRoomLoadRows({
    required String snapshotId,
    required String monthStart,
    required String timezone,
    required Session session,
  }) async {
    try {
      final result = await session.execute(
        Sql.named('''
          INSERT INTO report_room_load_rows (
            snapshot_id, room_id, room_name, capacity,
            lesson_count, lesson_minutes, participants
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
          tracked_rooms AS (
            SELECT
              r.id AS room_id,
              r.name AS room_name,
              GREATEST(COALESCE(r.max_capacity, 0), 0)::int AS capacity
            FROM rooms r
            WHERE r.archived_at IS NULL
              AND r.is_active
              AND r.is_load_tracked
          ),
          lessons_in_month AS (
            SELECT
              l.id,
              l.room_id,
              GREATEST(
                COALESCE(
                  EXTRACT(
                    EPOCH FROM (
                      COALESCE(
                        l.finish_plan_at,
                        l.start_plan_at + INTERVAL '60 minutes'
                      ) - l.start_plan_at
                    )
                  ) / 60,
                  0
                ),
                0
              )::float8 AS minutes,
              (
                (
                  SELECT COUNT(*)::int
                  FROM lesson_participants lp
                  WHERE lp.lesson_id = l.id AND lp.status <> 3
                )
                + CASE
                    WHEN l.client_id IS NOT NULL
                      AND NOT EXISTS (
                        SELECT 1
                        FROM lesson_participants lp2
                        WHERE lp2.lesson_id = l.id
                          AND lp2.client_id = l.client_id
                      )
                    THEN 1
                    ELSE 0
                  END
              )::int AS participants
            FROM lessons l
            CROSS JOIN bounds b
            WHERE l.archived_at IS NULL
              AND l.published_at IS NOT NULL
              AND COALESCE(l.complete, 0) <> 2
              AND l.room_id IS NOT NULL
              AND l.start_plan_at >= b.starts_at
              AND l.start_plan_at < b.ends_at
          )
          SELECT
            CAST(@snapshotId AS uuid),
            tr.room_id,
            tr.room_name,
            tr.capacity,
            COUNT(lim.id)::int,
            COALESCE(SUM(lim.minutes), 0)::float8,
            COALESCE(SUM(lim.participants), 0)::int
          FROM tracked_rooms tr
          LEFT JOIN lessons_in_month lim ON lim.room_id = tr.room_id
          GROUP BY tr.room_id, tr.room_name, tr.capacity
        '''),
        parameters: {
          'snapshotId': snapshotId,
          'monthStart': monthStart,
          'timezone': timezone,
        },
      );
      return result.affectedRows;
    } catch (error) {
      appLog.error('❌ insertRoomLoadRows error: $error');
      rethrow;
    }
  }

  @override
  Future<List<RoomLoadMonthFact>> getRoomLoadRows({
    required String startMonth,
    required String endMonth,
    String? roomId,
  }) async {
    try {
      final conn = await _connection;
      final roomFilter = roomId == null
          ? ''
          : 'AND f.room_id = CAST(@roomId AS uuid)';
      final result = await conn.execute(
        Sql.named('''
          SELECT
            to_char(s.period_month, 'YYYY-MM') AS month,
            f.room_id::text AS room_id,
            f.room_name,
            f.capacity,
            f.lesson_count,
            f.lesson_minutes,
            f.participants
          FROM report_snapshots s
          JOIN report_room_load_rows f ON f.snapshot_id = s.id
          WHERE s.report_code = @reportCode
            AND s.period_month >= CAST(@startMonth AS date)
            AND s.period_month <= CAST(@endMonth AS date)
            $roomFilter
          ORDER BY s.period_month, f.room_name, f.room_id
        '''),
        parameters: {
          'reportCode': roomLoadReportCode,
          'startMonth': startMonth,
          'endMonth': endMonth,
          if (roomId != null) 'roomId': roomId,
        },
      );
      return [
        for (final row in result)
          RoomLoadMonthFact(
            month: row[0].toString(),
            roomId: row[1].toString(),
            roomName: row[2]?.toString() ?? 'Зал',
            capacity: _asInt(row[3]),
            lessonCount: _asInt(row[4]),
            lessonMinutes: _asDouble(row[5]),
            participants: _asInt(row[6]),
          ),
      ];
    } catch (error) {
      appLog.error('❌ getRoomLoadRows error: $error');
      rethrow;
    }
  }

  @override
  Future<void> deletePayrollFacts(
    String snapshotId,
    Session session,
  ) async {
    await session.execute(
      Sql.named('''
        DELETE FROM report_payroll_rows
        WHERE snapshot_id = CAST(@snapshotId AS uuid)
      '''),
      parameters: {'snapshotId': snapshotId},
    );
  }

  @override
  Future<int> insertPayrollRows({
    required String snapshotId,
    required String monthStart,
    required String timezone,
    required Session session,
  }) async {
    try {
      final result = await session.execute(
        Sql.named('''
          INSERT INTO report_payroll_rows (
            snapshot_id, employee_id, employee_name, worked_minutes,
            lesson_count, individual_lessons, group_lessons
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
          employees AS (
            SELECT DISTINCT
              u.id AS employee_id,
              COALESCE(
                NULLIF(
                  TRIM(
                    CONCAT_WS(' ', u.last_name, u.first_name, u.middle_name)
                  ),
                  ''
                ),
                NULLIF(TRIM(u.phone), ''),
                'Сотрудник'
              ) AS employee_name
            FROM users u
            JOIN user_roles ur ON ur.user_id = u.id
            JOIN roles r ON r.id = ur.role_id
            WHERE r.name IN ('trainer', 'instructor')
          ),
          lesson_base AS (
            SELECT
              l.id,
              l.trainer_id,
              l.instructor_id,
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
              COALESCE(l.format, ts.format, 1)::int AS format
            FROM lessons l
            LEFT JOIN training_slots ts ON ts.id = l.training_slot_id
            CROSS JOIN bounds b
            WHERE l.archived_at IS NULL
              AND l.complete = 1
              AND l.start_plan_at >= b.starts_at
              AND l.start_plan_at < b.ends_at
          ),
          links AS (
            SELECT id, trainer_id AS employee_id, minutes, format
            FROM lesson_base
            WHERE trainer_id IS NOT NULL
            UNION
            SELECT id, instructor_id AS employee_id, minutes, format
            FROM lesson_base
            WHERE instructor_id IS NOT NULL
          ),
          stats AS (
            SELECT
              employee_id,
              COALESCE(SUM(minutes), 0)::int AS worked_minutes,
              COUNT(*)::int AS lesson_count,
              COUNT(*) FILTER (WHERE format = 1)::int AS individual_lessons,
              COUNT(*) FILTER (WHERE format IN (2, 3))::int AS group_lessons
            FROM links
            GROUP BY employee_id
          )
          SELECT
            CAST(@snapshotId AS uuid),
            e.employee_id,
            e.employee_name,
            COALESCE(st.worked_minutes, 0),
            COALESCE(st.lesson_count, 0),
            COALESCE(st.individual_lessons, 0),
            COALESCE(st.group_lessons, 0)
          FROM employees e
          LEFT JOIN stats st ON st.employee_id = e.employee_id
        '''),
        parameters: {
          'snapshotId': snapshotId,
          'monthStart': monthStart,
          'timezone': timezone,
        },
      );
      return result.affectedRows;
    } catch (error) {
      appLog.error('❌ insertPayrollRows error: $error');
      rethrow;
    }
  }

  @override
  Future<List<PayrollMonthFact>> getPayrollRows({
    required String startMonth,
    required String endMonth,
  }) async {
    try {
      final conn = await _connection;
      final result = await conn.execute(
        Sql.named('''
          SELECT
            to_char(s.period_month, 'YYYY-MM') AS month,
            f.employee_id::text AS employee_id,
            f.employee_name,
            f.worked_minutes,
            f.lesson_count,
            f.individual_lessons,
            f.group_lessons
          FROM report_snapshots s
          JOIN report_payroll_rows f ON f.snapshot_id = s.id
          WHERE s.report_code = @reportCode
            AND s.period_month >= CAST(@startMonth AS date)
            AND s.period_month <= CAST(@endMonth AS date)
          ORDER BY s.period_month, f.employee_name, f.employee_id
        '''),
        parameters: {
          'reportCode': payrollReportCode,
          'startMonth': startMonth,
          'endMonth': endMonth,
        },
      );
      return [
        for (final row in result)
          PayrollMonthFact(
            month: row[0].toString(),
            employeeId: row[1].toString(),
            employeeName: row[2]?.toString() ?? 'Сотрудник',
            workedMinutes: _asInt(row[3]),
            lessonCount: _asInt(row[4]),
            individualLessons: _asInt(row[5]),
            groupLessons: _asInt(row[6]),
          ),
      ];
    } catch (error) {
      appLog.error('❌ getPayrollRows error: $error');
      rethrow;
    }
  }

  @override
  Future<void> deleteEquipmentUsageFacts(
    String snapshotId,
    Session session,
  ) async {
    await session.execute(
      Sql.named('''
        DELETE FROM report_equipment_usage_rows
        WHERE snapshot_id = CAST(@snapshotId AS uuid)
      '''),
      parameters: {'snapshotId': snapshotId},
    );
  }

  @override
  Future<int> insertEquipmentUsageRows({
    required String snapshotId,
    required String monthStart,
    required String timezone,
    required Session session,
  }) async {
    try {
      final result = await session.execute(
        Sql.named('''
          INSERT INTO report_equipment_usage_rows (
            snapshot_id, type_id, type_name, items_count, bookable_count,
            usage_hours, average_condition, booking_count,
            booking_hours, maintenance_count, maintenance_hours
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
          item_stats AS (
            SELECT
              t.id AS type_id,
              t.name AS type_name,
              COUNT(i.id) FILTER (WHERE i.archived_at IS NULL)::int
                AS items_count,
              COUNT(i.id) FILTER (
                WHERE i.archived_at IS NULL AND i.bookable
              )::int AS bookable_count,
              COALESCE(
                SUM(i.usage_hours) FILTER (WHERE i.archived_at IS NULL),
                0
              )::int AS usage_hours,
              COALESCE(
                AVG(i.condition_rating) FILTER (WHERE i.archived_at IS NULL),
                0
              )::float8 AS average_condition
            FROM equipment_types t
            LEFT JOIN equipment_items i ON i.type_id = t.id
            GROUP BY t.id, t.name
          ),
          booking_stats AS (
            SELECT
              i.type_id,
              COUNT(b.id)::int AS booking_count,
              COALESCE(
                SUM(
                  EXTRACT(EPOCH FROM (b.end_time - b.start_time)) / 3600
                ),
                0
              )::float8 AS booking_hours
            FROM equipment_bookings b
            JOIN equipment_items i ON i.id = b.equipment_item_id
            CROSS JOIN bounds bnd
            WHERE b.archived_at IS NULL
              AND b.status <> 3
              AND b.start_time >= bnd.starts_at
              AND b.start_time < bnd.ends_at
            GROUP BY i.type_id
          ),
          maintenance_stats AS (
            SELECT
              i.type_id,
              COUNT(m.id)::int AS maintenance_count,
              COALESCE(SUM(m.actual_duration_hours), 0)::float8
                AS maintenance_hours
            FROM equipment_maintenance_history m
            JOIN equipment_items i ON i.id = m.equipment_item_id
            CROSS JOIN bounds bnd
            WHERE m.archived_at IS NULL
              AND m.created_at >= bnd.starts_at
              AND m.created_at < bnd.ends_at
            GROUP BY i.type_id
          )
          SELECT
            CAST(@snapshotId AS uuid),
            ist.type_id,
            ist.type_name,
            ist.items_count,
            ist.bookable_count,
            ist.usage_hours,
            ist.average_condition,
            COALESCE(bs.booking_count, 0),
            COALESCE(bs.booking_hours, 0),
            COALESCE(ms.maintenance_count, 0),
            COALESCE(ms.maintenance_hours, 0)
          FROM item_stats ist
          LEFT JOIN booking_stats bs ON bs.type_id = ist.type_id
          LEFT JOIN maintenance_stats ms ON ms.type_id = ist.type_id
        '''),
        parameters: {
          'snapshotId': snapshotId,
          'monthStart': monthStart,
          'timezone': timezone,
        },
      );
      return result.affectedRows;
    } catch (error) {
      appLog.error('❌ insertEquipmentUsageRows error: $error');
      rethrow;
    }
  }

  @override
  Future<List<EquipmentUsageMonthFact>> getEquipmentUsageRows({
    required String startMonth,
    required String endMonth,
    String? typeId,
  }) async {
    try {
      final conn = await _connection;
      final typeFilter = typeId == null
          ? ''
          : 'AND f.type_id = CAST(@typeId AS uuid)';
      final result = await conn.execute(
        Sql.named('''
          SELECT
            to_char(s.period_month, 'YYYY-MM') AS month,
            f.type_id::text AS type_id,
            f.type_name,
            f.items_count,
            f.bookable_count,
            f.usage_hours,
            f.average_condition,
            f.booking_count,
            f.booking_hours,
            f.maintenance_count,
            f.maintenance_hours
          FROM report_snapshots s
          JOIN report_equipment_usage_rows f ON f.snapshot_id = s.id
          WHERE s.report_code = @reportCode
            AND s.period_month >= CAST(@startMonth AS date)
            AND s.period_month <= CAST(@endMonth AS date)
            $typeFilter
          ORDER BY s.period_month, f.type_name, f.type_id
        '''),
        parameters: {
          'reportCode': equipmentUsageReportCode,
          'startMonth': startMonth,
          'endMonth': endMonth,
          if (typeId != null) 'typeId': typeId,
        },
      );
      return [
        for (final row in result)
          EquipmentUsageMonthFact(
            month: row[0].toString(),
            typeId: row[1].toString(),
            typeName: row[2]?.toString() ?? 'Оборудование',
            itemsCount: _asInt(row[3]),
            bookableCount: _asInt(row[4]),
            usageHours: _asInt(row[5]),
            averageCondition: _asDouble(row[6]),
            bookingCount: _asInt(row[7]),
            bookingHours: _asDouble(row[8]),
            maintenanceCount: _asInt(row[9]),
            maintenanceHours: _asDouble(row[10]),
          ),
      ];
    } catch (error) {
      appLog.error('❌ getEquipmentUsageRows error: $error');
      rethrow;
    }
  }

  @override
  Future<void> deleteMaintenanceFacts(
    String snapshotId,
    Session session,
  ) async {
    await session.execute(
      Sql.named('''
        DELETE FROM report_maintenance_rows
        WHERE snapshot_id = CAST(@snapshotId AS uuid)
      '''),
      parameters: {'snapshotId': snapshotId},
    );
  }

  @override
  Future<int> insertMaintenanceRows({
    required String snapshotId,
    required String monthStart,
    required String timezone,
    required Session session,
  }) async {
    try {
      final result = await session.execute(
        Sql.named('''
          INSERT INTO report_maintenance_rows (
            snapshot_id, type_id, type_name, maintenance_count,
            completed_count, actual_hours, standard_hours, downtime_hours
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
          maintenance_month AS (
            SELECT
              i.type_id,
              t.name AS type_name,
              m.status,
              COALESCE(m.actual_duration_hours, 0)::float8 AS actual_hours,
              COALESCE(rts.standard_duration_hours, 0)::float8
                AS standard_hours,
              CASE
                WHEN m.caused_downtime THEN GREATEST(
                  COALESCE(
                    EXTRACT(
                      EPOCH FROM (
                        COALESCE(
                          m.equipment_available_from,
                          m.completed_at,
                          NOW()
                        ) - COALESCE(m.started_at, m.created_at)
                      )
                    ) / 3600,
                    0
                  ),
                  0
                )
                ELSE 0
              END::float8 AS downtime_hours
            FROM equipment_maintenance_history m
            JOIN equipment_items i ON i.id = m.equipment_item_id
            JOIN equipment_types t ON t.id = i.type_id
            LEFT JOIN repair_time_standards rts
              ON rts.id = m.repair_time_standard_id
            CROSS JOIN bounds b
            WHERE m.archived_at IS NULL
              AND m.status <> 4
              AND m.created_at >= b.starts_at
              AND m.created_at < b.ends_at
          )
          SELECT
            CAST(@snapshotId AS uuid),
            type_id,
            type_name,
            COUNT(*)::int AS maintenance_count,
            COUNT(*) FILTER (WHERE status = 3)::int AS completed_count,
            COALESCE(SUM(actual_hours), 0)::float8 AS actual_hours,
            COALESCE(SUM(standard_hours), 0)::float8 AS standard_hours,
            COALESCE(SUM(downtime_hours), 0)::float8 AS downtime_hours
          FROM maintenance_month
          GROUP BY type_id, type_name
        '''),
        parameters: {
          'snapshotId': snapshotId,
          'monthStart': monthStart,
          'timezone': timezone,
        },
      );
      return result.affectedRows;
    } catch (error) {
      appLog.error('❌ insertMaintenanceRows error: $error');
      rethrow;
    }
  }

  @override
  Future<List<MaintenanceMonthFact>> getMaintenanceRows({
    required String startMonth,
    required String endMonth,
  }) async {
    try {
      final conn = await _connection;
      final result = await conn.execute(
        Sql.named('''
          SELECT
            to_char(s.period_month, 'YYYY-MM') AS month,
            f.type_id::text AS type_id,
            f.type_name,
            f.maintenance_count,
            f.completed_count,
            f.actual_hours,
            f.standard_hours,
            f.downtime_hours
          FROM report_snapshots s
          JOIN report_maintenance_rows f ON f.snapshot_id = s.id
          WHERE s.report_code = @reportCode
            AND s.period_month >= CAST(@startMonth AS date)
            AND s.period_month <= CAST(@endMonth AS date)
          ORDER BY s.period_month, f.type_name, f.type_id
        '''),
        parameters: {
          'reportCode': maintenanceReportCode,
          'startMonth': startMonth,
          'endMonth': endMonth,
        },
      );
      return [
        for (final row in result)
          MaintenanceMonthFact(
            month: row[0].toString(),
            typeId: row[1].toString(),
            typeName: row[2]?.toString() ?? 'Оборудование',
            maintenanceCount: _asInt(row[3]),
            completedCount: _asInt(row[4]),
            actualHours: _asDouble(row[5]),
            standardHours: _asDouble(row[6]),
            downtimeHours: _asDouble(row[7]),
          ),
      ];
    } catch (error) {
      appLog.error('❌ getMaintenanceRows error: $error');
      rethrow;
    }
  }

  @override
  Future<void> deleteClubCardSalesFacts(
    String snapshotId,
    Session session,
  ) async {
    await session.execute(
      Sql.named('''
        DELETE FROM report_club_card_sales_rows
        WHERE snapshot_id = CAST(@snapshotId AS uuid)
      '''),
      parameters: {'snapshotId': snapshotId},
    );
  }

  @override
  Future<int> insertClubCardSalesRows({
    required String snapshotId,
    required String monthStart,
    required String timezone,
    required Session session,
  }) async {
    try {
      final result = await session.execute(
        Sql.named('''
          INSERT INTO report_club_card_sales_rows (
            snapshot_id, tariff_id, tariff_name, sold_count, paid_count,
            revenue
          )
          WITH bounds AS (
            SELECT
              (CAST(@monthStart AS date)::timestamp AT TIME ZONE @timezone)
                AS starts_at,
              (
                (CAST(@monthStart AS date) + INTERVAL '1 month')::timestamp
                AT TIME ZONE @timezone
              ) AS ends_at
          )
          SELECT
            CAST(@snapshotId AS uuid),
            c.tariff_id,
            COALESCE(NULLIF(TRIM(c.tariff_name), ''), 'Без названия'),
            COUNT(*)::int,
            COUNT(*) FILTER (WHERE c.payment_status = 1)::int,
            COALESCE(
              SUM(c.price) FILTER (WHERE c.payment_status = 1),
              0
            )::float8
          FROM client_club_cards c
          CROSS JOIN bounds b
          WHERE c.archived_at IS NULL
            AND c.purchase_date >= b.starts_at
            AND c.purchase_date < b.ends_at
          GROUP BY c.tariff_id, c.tariff_name
        '''),
        parameters: {
          'snapshotId': snapshotId,
          'monthStart': monthStart,
          'timezone': timezone,
        },
      );
      return result.affectedRows;
    } catch (error) {
      appLog.error('❌ insertClubCardSalesRows error: $error');
      rethrow;
    }
  }

  @override
  Future<List<ClubCardSalesMonthFact>> getClubCardSalesRows({
    required String startMonth,
    required String endMonth,
  }) async {
    try {
      final conn = await _connection;
      final result = await conn.execute(
        Sql.named('''
          SELECT
            to_char(s.period_month, 'YYYY-MM') AS month,
            f.tariff_id::text AS tariff_id,
            f.tariff_name,
            f.sold_count,
            f.paid_count,
            f.revenue
          FROM report_snapshots s
          JOIN report_club_card_sales_rows f ON f.snapshot_id = s.id
          WHERE s.report_code = @reportCode
            AND s.period_month >= CAST(@startMonth AS date)
            AND s.period_month <= CAST(@endMonth AS date)
          ORDER BY s.period_month, f.tariff_name, f.tariff_id
        '''),
        parameters: {
          'reportCode': clubCardSalesReportCode,
          'startMonth': startMonth,
          'endMonth': endMonth,
        },
      );
      return [
        for (final row in result)
          ClubCardSalesMonthFact(
            month: row[0].toString(),
            tariffId: row[1].toString(),
            tariffName: row[2]?.toString() ?? 'Без названия',
            soldCount: _asInt(row[3]),
            paidCount: _asInt(row[4]),
            revenue: _asDouble(row[5]),
          ),
      ];
    } catch (error) {
      appLog.error('❌ getClubCardSalesRows error: $error');
      rethrow;
    }
  }

  @override
  Future<void> deleteServiceSalesFacts(
    String snapshotId,
    Session session,
  ) async {
    await session.execute(
      Sql.named('''
        DELETE FROM report_service_sales_rows
        WHERE snapshot_id = CAST(@snapshotId AS uuid)
      '''),
      parameters: {'snapshotId': snapshotId},
    );
  }

  @override
  Future<int> insertServiceSalesRows({
    required String snapshotId,
    required String monthStart,
    required String timezone,
    required Session session,
  }) async {
    try {
      final result = await session.execute(
        Sql.named('''
          INSERT INTO report_service_sales_rows (
            snapshot_id, service_id, service_name, service_type, sold_count,
            paid_count, revenue, total_uses, used_uses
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
          purchase_month AS (
            SELECT
              p.service_id,
              p.payment_status,
              p.total_uses,
              p.used_uses,
              COALESCE(
                p.final_price,
                GREATEST(
                  COALESCE(p.purchase_price, 0)
                    - COALESCE(p.discount_amount, 0),
                  0
                )
              ) AS amount
            FROM service_purchases p
            CROSS JOIN bounds b
            WHERE p.archived_at IS NULL
              AND p.status NOT IN (0, 5, 6)
              AND p.purchase_date >= b.starts_at
              AND p.purchase_date < b.ends_at
          )
          SELECT
            CAST(@snapshotId AS uuid),
            s.id,
            s.name,
            COALESCE(NULLIF(TRIM(st.title), ''), 'Прочие услуги'),
            COUNT(pm.service_id)::int,
            COUNT(*) FILTER (WHERE pm.payment_status = 1)::int,
            COALESCE(
              SUM(pm.amount) FILTER (WHERE pm.payment_status = 1),
              0
            )::float8,
            COALESCE(SUM(pm.total_uses), 0)::int,
            COALESCE(SUM(pm.used_uses), 0)::int
          FROM purchase_month pm
          JOIN services s ON s.id = pm.service_id
          LEFT JOIN service_types st ON st.id = s.service_type_id
          GROUP BY s.id, s.name, st.title
        '''),
        parameters: {
          'snapshotId': snapshotId,
          'monthStart': monthStart,
          'timezone': timezone,
        },
      );
      return result.affectedRows;
    } catch (error) {
      appLog.error('❌ insertServiceSalesRows error: $error');
      rethrow;
    }
  }

  @override
  Future<List<ServiceSalesMonthFact>> getServiceSalesRows({
    required String startMonth,
    required String endMonth,
  }) async {
    try {
      final conn = await _connection;
      final result = await conn.execute(
        Sql.named('''
          SELECT
            to_char(s.period_month, 'YYYY-MM') AS month,
            f.service_id::text AS service_id,
            f.service_name,
            f.service_type,
            f.sold_count,
            f.paid_count,
            f.revenue,
            f.total_uses,
            f.used_uses
          FROM report_snapshots s
          JOIN report_service_sales_rows f ON f.snapshot_id = s.id
          WHERE s.report_code = @reportCode
            AND s.period_month >= CAST(@startMonth AS date)
            AND s.period_month <= CAST(@endMonth AS date)
          ORDER BY s.period_month, f.service_name, f.service_id
        '''),
        parameters: {
          'reportCode': serviceSalesReportCode,
          'startMonth': startMonth,
          'endMonth': endMonth,
        },
      );
      return [
        for (final row in result)
          ServiceSalesMonthFact(
            month: row[0].toString(),
            serviceId: row[1].toString(),
            serviceName: row[2]?.toString() ?? 'Услуга',
            serviceType: row[3]?.toString() ?? 'Прочие услуги',
            soldCount: _asInt(row[4]),
            paidCount: _asInt(row[5]),
            revenue: _asDouble(row[6]),
            totalUses: _asInt(row[7]),
            usedUses: _asInt(row[8]),
          ),
      ];
    } catch (error) {
      appLog.error('❌ getServiceSalesRows error: $error');
      rethrow;
    }
  }

  @override
  Future<void> deleteGroupActivityFacts(
    String snapshotId,
    Session session,
  ) async {
    await session.execute(
      Sql.named('''
        DELETE FROM report_group_activity_rows
        WHERE snapshot_id = CAST(@snapshotId AS uuid)
      '''),
      parameters: {'snapshotId': snapshotId},
    );
  }

  @override
  Future<int> insertGroupActivityRows({
    required String snapshotId,
    required String monthStart,
    required String timezone,
    required Session session,
  }) async {
    try {
      final result = await session.execute(
        Sql.named('''
          INSERT INTO report_group_activity_rows (
            snapshot_id, group_id, group_name, max_participants,
            members_count, joined_count, left_count, lesson_count,
            completed_lessons, attended_count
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
          groups AS (
            SELECT
              g.id AS group_id,
              g.name AS group_name,
              GREATEST(COALESCE(g.max_participants, 0), 0)::int
                AS max_participants
            FROM training_groups g
            WHERE g.archived_at IS NULL
          ),
          member_stats AS (
            SELECT
              tgm.training_group_id AS group_id,
              COUNT(*) FILTER (
                WHERE tgm.joined_at < b.ends_at
                  AND (
                    tgm.left_at IS NULL
                    OR tgm.left_at >= b.ends_at
                  )
              )::int AS members_count,
              COUNT(*) FILTER (
                WHERE tgm.joined_at >= b.starts_at
                  AND tgm.joined_at < b.ends_at
              )::int AS joined_count,
              COUNT(*) FILTER (
                WHERE tgm.left_at >= b.starts_at
                  AND tgm.left_at < b.ends_at
              )::int AS left_count
            FROM training_group_members tgm
            CROSS JOIN bounds b
            GROUP BY tgm.training_group_id
          ),
          lesson_base AS (
            SELECT
              l.id,
              l.group_id,
              l.complete,
              COALESCE(
                (
                  SELECT COUNT(*)::int
                  FROM lesson_participants lp
                  WHERE lp.lesson_id = l.id
                    AND lp.status IN (1, 4)
                ),
                0
              ) AS attended
            FROM lessons l
            CROSS JOIN bounds b
            WHERE l.archived_at IS NULL
              AND l.published_at IS NOT NULL
              AND l.group_id IS NOT NULL
              AND COALESCE(l.complete, 0) <> 2
              AND l.start_plan_at >= b.starts_at
              AND l.start_plan_at < b.ends_at
          ),
          lesson_stats AS (
            SELECT
              group_id,
              COUNT(*)::int AS lesson_count,
              COUNT(*) FILTER (WHERE complete = 1)::int
                AS completed_lessons,
              COALESCE(
                SUM(CASE WHEN complete = 1 THEN attended ELSE 0 END),
                0
              )::int AS attended_count
            FROM lesson_base
            GROUP BY group_id
          )
          SELECT
            CAST(@snapshotId AS uuid),
            g.group_id,
            g.group_name,
            g.max_participants,
            COALESCE(ms.members_count, 0),
            COALESCE(ms.joined_count, 0),
            COALESCE(ms.left_count, 0),
            COALESCE(ls.lesson_count, 0),
            COALESCE(ls.completed_lessons, 0),
            COALESCE(ls.attended_count, 0)
          FROM groups g
          LEFT JOIN member_stats ms ON ms.group_id = g.group_id
          LEFT JOIN lesson_stats ls ON ls.group_id = g.group_id
        '''),
        parameters: {
          'snapshotId': snapshotId,
          'monthStart': monthStart,
          'timezone': timezone,
        },
      );
      return result.affectedRows;
    } catch (error) {
      appLog.error('❌ insertGroupActivityRows error: $error');
      rethrow;
    }
  }

  @override
  Future<List<GroupActivityMonthFact>> getGroupActivityRows({
    required String startMonth,
    required String endMonth,
  }) async {
    try {
      final conn = await _connection;
      final result = await conn.execute(
        Sql.named('''
          SELECT
            to_char(s.period_month, 'YYYY-MM') AS month,
            f.group_id::text AS group_id,
            f.group_name,
            f.max_participants,
            f.members_count,
            f.joined_count,
            f.left_count,
            f.lesson_count,
            f.completed_lessons,
            f.attended_count
          FROM report_snapshots s
          JOIN report_group_activity_rows f ON f.snapshot_id = s.id
          WHERE s.report_code = @reportCode
            AND s.period_month >= CAST(@startMonth AS date)
            AND s.period_month <= CAST(@endMonth AS date)
          ORDER BY s.period_month, f.group_name, f.group_id
        '''),
        parameters: {
          'reportCode': groupActivityReportCode,
          'startMonth': startMonth,
          'endMonth': endMonth,
        },
      );
      return [
        for (final row in result)
          GroupActivityMonthFact(
            month: row[0].toString(),
            groupId: row[1].toString(),
            groupName: row[2]?.toString() ?? 'Группа',
            maxParticipants: _asInt(row[3]),
            membersCount: _asInt(row[4]),
            joinedCount: _asInt(row[5]),
            leftCount: _asInt(row[6]),
            lessonCount: _asInt(row[7]),
            completedLessons: _asInt(row[8]),
            attendedCount: _asInt(row[9]),
          ),
      ];
    } catch (error) {
      appLog.error('❌ getGroupActivityRows error: $error');
      rethrow;
    }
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

  static int? _asNullableInt(Object? value) => (value as num?)?.toInt();

  static double? _asNullableDouble(Object? value) =>
      (value as num?)?.toDouble();
}
