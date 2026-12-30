import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/audit/audit_service.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/logging/app_logger.dart';
import 'package:fitman_backend/modules/reports/repositories/report_repository.dart';
import 'package:fitman_backend/modules/reports/services/client_dynamics_service.dart';
import 'package:fitman_backend/security/access_policy.dart';
import 'package:fitman_common/fitman_common.dart';

/// Отчёт «Услуги и пакеты».
class ServiceSalesService {
  ServiceSalesService(
    this._repository,
    this._database, [
    this._auditService = const AuditService(),
  ]);

  final ReportRepository _repository;
  final Database _database;
  final AuditService _auditService;

  Future<ServiceSalesReport> getReport({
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
        reportCode: serviceSalesReportCode,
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

    final facts = await _repository.getServiceSalesRows(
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

  Future<ServiceSalesReport> rebuildReport({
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
      reportCode: serviceSalesReportCode,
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

  ServiceSalesReport _buildReport({
    required ClientDynamicsPeriod period,
    required String timezone,
    required DateTime generatedAt,
    required String currentMonth,
    required bool canRebuild,
    required List<ServiceSalesMonthFact> facts,
  }) {
    final grouped = <String, _ServiceAggregate>{};
    for (final fact in facts) {
      final old = grouped[fact.serviceId];
      if (old == null) {
        grouped[fact.serviceId] = _ServiceAggregate(
          serviceId: fact.serviceId,
          serviceName: fact.serviceName,
          serviceType: fact.serviceType,
          soldCount: fact.soldCount,
          paidCount: fact.paidCount,
          revenue: fact.revenue,
          totalUses: fact.totalUses,
          usedUses: fact.usedUses,
        );
      } else {
        grouped[fact.serviceId] = old.copy(
          serviceName: fact.serviceName,
          serviceType: fact.serviceType,
          soldCount: old.soldCount + fact.soldCount,
          paidCount: old.paidCount + fact.paidCount,
          revenue: old.revenue + fact.revenue,
          totalUses: old.totalUses + fact.totalUses,
          usedUses: old.usedUses + fact.usedUses,
        );
      }
    }

    var totalSold = 0;
    var totalPaid = 0;
    var totalRevenue = 0.0;
    var totalUses = 0;
    var usedUses = 0;
    for (final item in grouped.values) {
      totalSold += item.soldCount;
      totalPaid += item.paidCount;
      totalRevenue += item.revenue;
      totalUses += item.totalUses;
      usedUses += item.usedUses;
    }
    final services =
        [
          for (final item in grouped.values)
            ServiceSalesRow(
              serviceId: item.serviceId,
              serviceName: item.serviceName,
              serviceType: item.serviceType,
              soldCount: item.soldCount,
              paidCount: item.paidCount,
              revenue: item.revenue,
              totalUses: item.totalUses,
              usedUses: item.usedUses,
              remainingUses: item.remainingUses,
              utilizationPercent: _percent(item.usedUses, item.totalUses),
              sharePercent: _percent(item.revenue, totalRevenue),
            ),
        ]..sort((a, b) {
          final byRevenue = b.revenue.compareTo(a.revenue);
          if (byRevenue != 0) return byRevenue;
          final bySold = b.soldCount.compareTo(a.soldCount);
          if (bySold != 0) return bySold;
          return a.serviceName.compareTo(b.serviceName);
        });

    return ServiceSalesReport(
      periodStart: period.startDate,
      periodEnd: period.endDate,
      timezone: timezone,
      generatedAt: generatedAt,
      isProvisional: period.months.any(
        (monthStart) => monthStart.substring(0, 7) == currentMonth,
      ),
      canRebuild: canRebuild,
      metrics: ServiceSalesMetrics(
        totalSold: totalSold,
        totalPaid: totalPaid,
        totalRevenue: totalRevenue,
        averagePrice: totalPaid > 0 ? totalRevenue / totalPaid : 0,
        totalUses: totalUses,
        usedUses: usedUses,
        remainingUses: totalUses > 0 ? totalUses - usedUses : 0,
        utilizationPercent: _percent(usedUses, totalUses),
      ),
      services: services,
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
        reportCode: serviceSalesReportCode,
        monthStart: monthStart,
        session: session,
      );
      final saved = await _repository.upsertSnapshotHeader(
        reportCode: serviceSalesReportCode,
        monthStart: monthStart,
        timezone: timezone,
        isFinal: isFinal,
        generatedBy: audit.actorId,
        session: session,
      );
      await _repository.deleteServiceSalesFacts(saved.id, session);
      final rows = await _repository.insertServiceSalesRows(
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
          'report_code': serviceSalesReportCode,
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
      'Месячный снимок продаж услуг и пакетов построен',
      fields: {
        'entity': 'report_snapshots',
        'entity_id': header.id,
        'report_code': serviceSalesReportCode,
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

  static double _percent(num numerator, num denominator) {
    if (denominator <= 0) return 0;
    return numerator * 100 / denominator;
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

class _ServiceAggregate {
  const _ServiceAggregate({
    required this.serviceId,
    required this.serviceName,
    required this.serviceType,
    required this.soldCount,
    required this.paidCount,
    required this.revenue,
    required this.totalUses,
    required this.usedUses,
  });

  final String serviceId;
  final String serviceName;
  final String serviceType;
  final int soldCount;
  final int paidCount;
  final double revenue;
  final int totalUses;
  final int usedUses;

  int get remainingUses => totalUses > 0 ? totalUses - usedUses : 0;

  _ServiceAggregate copy({
    required String serviceName,
    required String serviceType,
    required int soldCount,
    required int paidCount,
    required double revenue,
    required int totalUses,
    required int usedUses,
  }) {
    return _ServiceAggregate(
      serviceId: serviceId,
      serviceName: serviceName,
      serviceType: serviceType,
      soldCount: soldCount,
      paidCount: paidCount,
      revenue: revenue,
      totalUses: totalUses,
      usedUses: usedUses,
    );
  }
}
