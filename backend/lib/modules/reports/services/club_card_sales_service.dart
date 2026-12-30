import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/audit/audit_service.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/logging/app_logger.dart';
import 'package:fitman_backend/modules/reports/repositories/report_repository.dart';
import 'package:fitman_backend/modules/reports/services/client_dynamics_service.dart';
import 'package:fitman_backend/security/access_policy.dart';
import 'package:fitman_common/fitman_common.dart';

/// Отчёт «Продажи клубных карт».
class ClubCardSalesService {
  ClubCardSalesService(
    this._repository,
    this._database, [
    this._auditService = const AuditService(),
  ]);

  final ReportRepository _repository;
  final Database _database;
  final AuditService _auditService;

  Future<ClubCardSalesReport> getReport({
    required User user,
    required AuditContext audit,
    required bool canRebuild,
    required String startDate,
    required String endDate,
  }) async {
    final timezone = await _repository.getCenterTimezone();
    final currentMonth = await _repository.getCurrentMonth(timezone);
    final period = ClientDynamicsService.parsePeriod(
      startDate: startDate,
      endDate: endDate,
      currentMonth: currentMonth,
    );
    _checkAccess(user);

    ReportSnapshotHeader? lastHeader;
    for (final monthStart in period.months) {
      var header = await _repository.findSnapshot(
        reportCode: clubCardSalesReportCode,
        monthStart: monthStart,
      );
      final month = monthStart.substring(0, 7);
      final needsFinalize =
          header != null && !header.isFinal && month != currentMonth;
      if (header == null || needsFinalize) {
        header = await _buildSnapshot(
          monthStart: monthStart,
          timezone: timezone,
          currentMonth: currentMonth,
          audit: audit,
        );
      }
      lastHeader = header;
    }

    final facts = await _repository.getClubCardSalesRows(
      startMonth: period.startMonth,
      endMonth: period.endMonth,
    );
    return _buildReport(
      period: period,
      timezone: timezone,
      generatedAt: lastHeader?.generatedAt ?? DateTime.now().toUtc(),
      currentMonth: currentMonth,
      canRebuild: canRebuild,
      facts: facts,
    );
  }

  Future<ClubCardSalesReport> rebuildReport({
    required User user,
    required AuditContext audit,
    required bool canRebuild,
    required String startDate,
    required String endDate,
  }) async {
    final timezone = await _repository.getCenterTimezone();
    final currentMonth = await _repository.getCurrentMonth(timezone);
    final period = ClientDynamicsService.parsePeriod(
      startDate: startDate,
      endDate: endDate,
      currentMonth: currentMonth,
    );
    _checkAccess(user);
    for (final monthStart in period.months) {
      await _buildSnapshot(
        monthStart: monthStart,
        timezone: timezone,
        currentMonth: currentMonth,
        audit: audit,
      );
    }
    return getReport(
      user: user,
      audit: audit,
      canRebuild: canRebuild,
      startDate: startDate,
      endDate: endDate,
    );
  }

  Future<bool> ensurePreviousMonthSnapshot() async {
    final timezone = await _repository.getCenterTimezone();
    final currentMonth = await _repository.getCurrentMonth(timezone);
    final previous = _previousMonth(currentMonth);
    final monthStart = '$previous-01';
    final existing = await _repository.findSnapshot(
      reportCode: clubCardSalesReportCode,
      monthStart: monthStart,
    );
    if (existing != null && existing.isFinal) return false;
    await _buildSnapshot(
      monthStart: monthStart,
      timezone: timezone,
      currentMonth: currentMonth,
      audit: AuditContext.system(),
    );
    return true;
  }

  ClubCardSalesReport _buildReport({
    required ClientDynamicsPeriod period,
    required String timezone,
    required DateTime generatedAt,
    required String currentMonth,
    required bool canRebuild,
    required List<ClubCardSalesMonthFact> facts,
  }) {
    final byTariff = <String, _TariffAggregate>{};
    final byMonth = <String, ClubCardSalesMonthPoint>{};
    for (final fact in facts) {
      final old = byTariff[fact.tariffId];
      if (old == null) {
        byTariff[fact.tariffId] = _TariffAggregate(
          tariffId: fact.tariffId,
          tariffName: fact.tariffName,
          soldCount: fact.soldCount,
          paidCount: fact.paidCount,
          revenue: fact.revenue,
        );
      } else {
        byTariff[fact.tariffId] = old.copy(
          tariffName: fact.tariffName,
          soldCount: old.soldCount + fact.soldCount,
          paidCount: old.paidCount + fact.paidCount,
          revenue: old.revenue + fact.revenue,
        );
      }
      final oldMonth = byMonth[fact.month];
      if (oldMonth == null) {
        byMonth[fact.month] = ClubCardSalesMonthPoint(
          month: fact.month,
          soldCount: fact.soldCount,
          paidCount: fact.paidCount,
          revenue: fact.revenue,
        );
      } else {
        byMonth[fact.month] = oldMonth.copyWith(
          soldCount: oldMonth.soldCount + fact.soldCount,
          paidCount: oldMonth.paidCount + fact.paidCount,
          revenue: oldMonth.revenue + fact.revenue,
        );
      }
    }

    var totalSold = 0;
    var totalPaid = 0;
    var totalRevenue = 0.0;
    for (final item in byTariff.values) {
      totalSold += item.soldCount;
      totalPaid += item.paidCount;
      totalRevenue += item.revenue;
    }
    final tariffs =
        [
          for (final item in byTariff.values)
            ClubCardSalesTariffRow(
              tariffId: item.tariffId,
              tariffName: item.tariffName,
              soldCount: item.soldCount,
              paidCount: item.paidCount,
              revenue: item.revenue,
              sharePercent: totalRevenue > 0
                  ? item.revenue * 100 / totalRevenue
                  : 0,
            ),
        ]..sort((a, b) {
          final byRevenue = b.revenue.compareTo(a.revenue);
          if (byRevenue != 0) return byRevenue;
          final bySold = b.soldCount.compareTo(a.soldCount);
          if (bySold != 0) return bySold;
          return a.tariffName.compareTo(b.tariffName);
        });

    return ClubCardSalesReport(
      periodStart: period.startDate,
      periodEnd: period.endDate,
      timezone: timezone,
      generatedAt: generatedAt,
      isProvisional: period.months.any(
        (monthStart) => monthStart.substring(0, 7) == currentMonth,
      ),
      canRebuild: canRebuild,
      metrics: ClubCardSalesMetrics(
        totalSold: totalSold,
        totalPaid: totalPaid,
        totalRevenue: totalRevenue,
        averagePrice: totalPaid > 0 ? totalRevenue / totalPaid : 0,
      ),
      tariffs: tariffs,
      monthly: [
        for (final monthStart in period.months)
          byMonth[monthStart.substring(0, 7)] ??
              ClubCardSalesMonthPoint(month: monthStart.substring(0, 7)),
      ],
    );
  }

  Future<ReportSnapshotHeader> _buildSnapshot({
    required String monthStart,
    required String timezone,
    required String currentMonth,
    required AuditContext audit,
  }) async {
    final month = monthStart.substring(0, 7);
    final isFinal = month.compareTo(currentMonth) < 0;
    final header = await _database.runTx((session) async {
      final existing = await _repository.findSnapshot(
        reportCode: clubCardSalesReportCode,
        monthStart: monthStart,
        session: session,
      );
      final saved = await _repository.upsertSnapshotHeader(
        reportCode: clubCardSalesReportCode,
        monthStart: monthStart,
        timezone: timezone,
        isFinal: isFinal,
        generatedBy: audit.actorId,
        session: session,
      );
      await _repository.deleteClubCardSalesFacts(saved.id, session);
      final rows = await _repository.insertClubCardSalesRows(
        snapshotId: saved.id,
        monthStart: monthStart,
        timezone: timezone,
        session: session,
      );
      await _repository.updateSnapshotRowCount(
        snapshotId: saved.id,
        rowCount: rows,
        session: session,
      );
      await _auditService.record(
        session: session,
        tableName: 'report_snapshots',
        rowPk: saved.id,
        action: existing == null ? 'INSERT' : 'REBUILD',
        context: audit,
        oldValues: existing == null
            ? null
            : {
                'report_code': existing.reportCode,
                'period_month': existing.month,
                'period_start': existing.periodStart,
                'period_end': existing.periodEnd,
                'timezone': existing.timezone,
                'is_final': existing.isFinal,
                'row_count': existing.rowCount,
                'generated_at': existing.generatedAt.toUtc().toIso8601String(),
              },
        newValues: {
          'report_code': clubCardSalesReportCode,
          'period_month': month,
          'period_start': saved.periodStart,
          'period_end': saved.periodEnd,
          'timezone': timezone,
          'is_final': isFinal,
          'row_count': rows,
        },
      );
      return ReportSnapshotHeader(
        id: saved.id,
        reportCode: saved.reportCode,
        month: saved.month,
        periodStart: saved.periodStart,
        periodEnd: saved.periodEnd,
        timezone: saved.timezone,
        isFinal: saved.isFinal,
        generatedAt: saved.generatedAt,
        generatedBy: saved.generatedBy,
        rowCount: rows,
      );
    });
    appLog.info(
      'Месячный снимок продаж клубных карт построен',
      fields: {
        'entity': 'report_snapshots',
        'entity_id': header.id,
        'report_code': clubCardSalesReportCode,
        'period_month': month,
        'row_count': header.rowCount,
        'action': isFinal ? 'final' : 'provisional',
        'actor_id': audit.actorId,
        'request_id': audit.requestId,
      },
    );
    return header;
  }

  void _checkAccess(User user) {
    if (!AccessPolicy.isManagerOrAdmin(user)) {
      throw const ForbiddenException(
        'Отчёт доступен администратору и менеджеру.',
      );
    }
  }

  static String _previousMonth(String month) {
    final year = int.parse(month.substring(0, 4));
    final monthNumber = int.parse(month.substring(5, 7));
    if (monthNumber == 1) {
      return '${(year - 1).toString().padLeft(4, '0')}-12';
    }
    return '$year-${(monthNumber - 1).toString().padLeft(2, '0')}';
  }
}

class _TariffAggregate {
  const _TariffAggregate({
    required this.tariffId,
    required this.tariffName,
    required this.soldCount,
    required this.paidCount,
    required this.revenue,
  });

  final String tariffId;
  final String tariffName;
  final int soldCount;
  final int paidCount;
  final double revenue;

  _TariffAggregate copy({
    required String tariffName,
    required int soldCount,
    required int paidCount,
    required double revenue,
  }) {
    return _TariffAggregate(
      tariffId: tariffId,
      tariffName: tariffName,
      soldCount: soldCount,
      paidCount: paidCount,
      revenue: revenue,
    );
  }
}
