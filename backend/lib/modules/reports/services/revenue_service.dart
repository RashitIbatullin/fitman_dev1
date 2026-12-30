import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/audit/audit_service.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/logging/app_logger.dart';
import 'package:fitman_backend/modules/reports/repositories/report_repository.dart';
import 'package:fitman_backend/modules/reports/services/client_dynamics_service.dart';
import 'package:fitman_backend/security/access_policy.dart';
import 'package:fitman_common/fitman_common.dart';

/// Отчёт «Выручка и платежи».
class RevenueService {
  RevenueService(
    this._repository,
    this._database, [
    this._auditService = const AuditService(),
  ]);

  final ReportRepository _repository;
  final Database _database;
  final AuditService _auditService;

  Future<RevenueReport> getReport({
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
    final previous = _previousPeriod(period);

    ReportSnapshotHeader? lastHeader;
    for (final monthStart in period.months) {
      final header = await _ensureMonth(
        monthStart: monthStart,
        timezone: timezone,
        currentMonth: currentMonth,
        audit: audit,
        force: false,
      );
      lastHeader = header;
    }
    for (final monthStart in previous.months) {
      await _ensureMonth(
        monthStart: monthStart,
        timezone: timezone,
        currentMonth: currentMonth,
        audit: audit,
        force: false,
      );
    }

    final facts = await _repository.getRevenueRows(
      startMonth: period.startMonth,
      endMonth: period.endMonth,
    );
    final previousFacts = await _repository.getRevenueRows(
      startMonth: previous.startMonth,
      endMonth: previous.endMonth,
    );
    return _buildReport(
      period: period,
      previous: previous,
      timezone: timezone,
      generatedAt: lastHeader?.generatedAt ?? DateTime.now().toUtc(),
      currentMonth: currentMonth,
      canRebuild: canRebuild,
      facts: facts,
      previousFacts: previousFacts,
    );
  }

  Future<RevenueReport> rebuildReport({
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
    final previous = _previousPeriod(period);
    for (final monthStart in [...period.months, ...previous.months]) {
      await _ensureMonth(
        monthStart: monthStart,
        timezone: timezone,
        currentMonth: currentMonth,
        audit: audit,
        force: true,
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
      reportCode: revenueReportCode,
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

  RevenueReport _buildReport({
    required ClientDynamicsPeriod period,
    required ClientDynamicsPeriod previous,
    required String timezone,
    required DateTime generatedAt,
    required String currentMonth,
    required bool canRebuild,
    required List<RevenueMonthFact> facts,
    required List<RevenueMonthFact> previousFacts,
  }) {
    var total = 0.0;
    var serviceRevenue = 0.0;
    var clubCardRevenue = 0.0;
    var paidSales = 0;
    var serviceSales = 0;
    var clubCardSales = 0;
    final byTitle = <String, ({double amount, int count})>{};
    final byMonth = <String, RevenueMonthPoint>{};

    for (final fact in facts) {
      total += fact.amount;
      paidSales++;
      if (fact.kind == 1) {
        serviceRevenue += fact.amount;
        serviceSales++;
      } else if (fact.kind == 2) {
        clubCardRevenue += fact.amount;
        clubCardSales++;
      }
      final old = byTitle[fact.title];
      byTitle[fact.title] = (
        amount: (old?.amount ?? 0) + fact.amount,
        count: (old?.count ?? 0) + 1,
      );
      final oldMonth = byMonth[fact.month];
      if (oldMonth == null) {
        byMonth[fact.month] = RevenueMonthPoint(
          month: fact.month,
          serviceRevenue: fact.kind == 1 ? fact.amount : 0,
          clubCardRevenue: fact.kind == 2 ? fact.amount : 0,
          totalRevenue: fact.amount,
          paidSalesCount: 1,
        );
      } else {
        byMonth[fact.month] = oldMonth.copyWith(
          serviceRevenue:
              oldMonth.serviceRevenue + (fact.kind == 1 ? fact.amount : 0),
          clubCardRevenue:
              oldMonth.clubCardRevenue + (fact.kind == 2 ? fact.amount : 0),
          totalRevenue: oldMonth.totalRevenue + fact.amount,
          paidSalesCount: oldMonth.paidSalesCount + 1,
        );
      }
    }

    final previousRevenue = previousFacts.fold<double>(
      0,
      (sum, fact) => sum + fact.amount,
    );
    final growth = previousRevenue > 0
        ? (total - previousRevenue) * 100 / previousRevenue
        : null;
    final breakdown =
        [
          for (final entry in byTitle.entries)
            RevenueBreakdown(
              key: 'title:${entry.key}',
              label: entry.key,
              amount: entry.value.amount,
              count: entry.value.count,
              sharePercent: total > 0 ? entry.value.amount * 100 / total : 0,
            ),
        ]..sort((a, b) {
          final byAmount = b.amount.compareTo(a.amount);
          if (byAmount != 0) return byAmount;
          return a.label.compareTo(b.label);
        });

    return RevenueReport(
      periodStart: period.startDate,
      periodEnd: period.endDate,
      timezone: timezone,
      generatedAt: generatedAt,
      isProvisional: period.months.any(
        (monthStart) => monthStart.substring(0, 7) == currentMonth,
      ),
      canRebuild: canRebuild,
      metrics: RevenueMetrics(
        totalRevenue: total,
        serviceRevenue: serviceRevenue,
        clubCardRevenue: clubCardRevenue,
        paidSalesCount: paidSales,
        serviceSalesCount: serviceSales,
        clubCardSalesCount: clubCardSales,
        averageCheck: paidSales > 0 ? total / paidSales : 0,
        previousPeriodRevenue: previousRevenue,
        revenueGrowthPercent: growth,
      ),
      breakdown: breakdown,
      monthly: [
        for (final monthStart in period.months)
          byMonth[monthStart.substring(0, 7)] ??
              RevenueMonthPoint(month: monthStart.substring(0, 7)),
      ],
    );
  }

  Future<ReportSnapshotHeader> _ensureMonth({
    required String monthStart,
    required String timezone,
    required String currentMonth,
    required AuditContext audit,
    required bool force,
  }) async {
    final existing = await _repository.findSnapshot(
      reportCode: revenueReportCode,
      monthStart: monthStart,
    );
    final month = monthStart.substring(0, 7);
    final needsFinalize =
        existing != null && !existing.isFinal && month != currentMonth;
    if (!force && existing != null && !needsFinalize) return existing;
    return _buildSnapshot(
      monthStart: monthStart,
      timezone: timezone,
      currentMonth: currentMonth,
      audit: audit,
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
        reportCode: revenueReportCode,
        monthStart: monthStart,
        session: session,
      );
      final saved = await _repository.upsertSnapshotHeader(
        reportCode: revenueReportCode,
        monthStart: monthStart,
        timezone: timezone,
        isFinal: isFinal,
        generatedBy: audit.actorId,
        session: session,
      );
      await _repository.deleteRevenueFacts(saved.id, session);
      final rows = await _repository.insertRevenueRows(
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
          'report_code': revenueReportCode,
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
      'Месячный снимок выручки и платежей построен',
      fields: {
        'entity': 'report_snapshots',
        'entity_id': header.id,
        'report_code': revenueReportCode,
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

  ClientDynamicsPeriod _previousPeriod(ClientDynamicsPeriod period) {
    final start = DateTime.parse(period.startDate);
    final count = period.months.length;
    final previousStart = DateTime.utc(start.year, start.month - count, 1);
    final previousEndMonth = DateTime.utc(start.year, start.month - 1, 1);
    final previousEnd = DateTime.utc(
      previousEndMonth.year,
      previousEndMonth.month + 1,
      0,
    );
    final months = <String>[];
    var cursor = DateTime.utc(previousStart.year, previousStart.month, 1);
    final lastMonth = DateTime.utc(
      previousEndMonth.year,
      previousEndMonth.month,
      1,
    );
    while (!cursor.isAfter(lastMonth)) {
      months.add(
        '${cursor.year.toString().padLeft(4, '0')}-'
        '${cursor.month.toString().padLeft(2, '0')}-01',
      );
      cursor = DateTime.utc(cursor.year, cursor.month + 1, 1);
    }
    return ClientDynamicsPeriod(
      startDate: _isoDate(previousStart),
      endDate: _isoDate(previousEnd),
      startMonth: months.first,
      endMonth: months.last,
      months: months,
    );
  }

  static String _isoDate(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  static String _previousMonth(String month) {
    final year = int.parse(month.substring(0, 4));
    final monthNumber = int.parse(month.substring(5, 7));
    if (monthNumber == 1) {
      return '${(year - 1).toString().padLeft(4, '0')}-12';
    }
    return '$year-${(monthNumber - 1).toString().padLeft(2, '0')}';
  }
}
