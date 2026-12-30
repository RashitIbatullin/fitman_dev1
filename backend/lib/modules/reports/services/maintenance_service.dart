import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/audit/audit_service.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/logging/app_logger.dart';
import 'package:fitman_backend/modules/reports/repositories/report_repository.dart';
import 'package:fitman_backend/modules/reports/services/client_dynamics_service.dart';
import 'package:fitman_backend/security/access_policy.dart';
import 'package:fitman_common/fitman_common.dart';

/// Отчёт «Обслуживание оборудования» (трудозатраты и простои).
class MaintenanceReportService {
  MaintenanceReportService(
    this._repository,
    this._database, [
    this._auditService = const AuditService(),
  ]);

  final ReportRepository _repository;
  final Database _database;
  final AuditService _auditService;

  Future<MaintenanceReport> getReport({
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
        reportCode: maintenanceReportCode,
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

    final facts = await _repository.getMaintenanceRows(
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

  Future<MaintenanceReport> rebuildReport({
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
      reportCode: maintenanceReportCode,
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

  MaintenanceReport _buildReport({
    required ClientDynamicsPeriod period,
    required String timezone,
    required DateTime generatedAt,
    required String currentMonth,
    required bool canRebuild,
    required List<MaintenanceMonthFact> facts,
  }) {
    final grouped = <String, _MaintenanceAggregate>{};
    for (final fact in facts) {
      final old = grouped[fact.typeId];
      if (old == null) {
        grouped[fact.typeId] = _MaintenanceAggregate(
          typeId: fact.typeId,
          typeName: fact.typeName,
          maintenanceCount: fact.maintenanceCount,
          completedCount: fact.completedCount,
          actualHours: fact.actualHours,
          standardHours: fact.standardHours,
          downtimeHours: fact.downtimeHours,
        );
      } else {
        grouped[fact.typeId] = old.copy(
          typeName: fact.typeName,
          maintenanceCount: old.maintenanceCount + fact.maintenanceCount,
          completedCount: old.completedCount + fact.completedCount,
          actualHours: old.actualHours + fact.actualHours,
          standardHours: old.standardHours + fact.standardHours,
          downtimeHours: old.downtimeHours + fact.downtimeHours,
        );
      }
    }
    final types =
        [
          for (final item in grouped.values)
            MaintenanceTypeRow(
              typeId: item.typeId,
              typeName: item.typeName,
              maintenanceCount: item.maintenanceCount,
              completedCount: item.completedCount,
              actualHours: item.actualHours,
              standardHours: item.standardHours,
              downtimeHours: item.downtimeHours,
            ),
        ]..sort((a, b) {
          final byCount = b.maintenanceCount.compareTo(a.maintenanceCount);
          if (byCount != 0) return byCount;
          final byHours = b.actualHours.compareTo(a.actualHours);
          if (byHours != 0) return byHours;
          return a.typeName.compareTo(b.typeName);
        });

    var totalCount = 0;
    var completedCount = 0;
    var actualHours = 0.0;
    var standardHours = 0.0;
    var downtimeHours = 0.0;
    for (final type in types) {
      totalCount += type.maintenanceCount;
      completedCount += type.completedCount;
      actualHours += type.actualHours;
      standardHours += type.standardHours;
      downtimeHours += type.downtimeHours;
    }

    return MaintenanceReport(
      periodStart: period.startDate,
      periodEnd: period.endDate,
      timezone: timezone,
      generatedAt: generatedAt,
      isProvisional: period.months.any(
        (monthStart) => monthStart.substring(0, 7) == currentMonth,
      ),
      canRebuild: canRebuild,
      metrics: MaintenanceMetrics(
        totalCount: totalCount,
        completedCount: completedCount,
        actualHours: actualHours,
        standardHours: standardHours,
        downtimeHours: downtimeHours,
      ),
      types: types,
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
        reportCode: maintenanceReportCode,
        monthStart: monthStart,
        session: session,
      );
      final saved = await _repository.upsertSnapshotHeader(
        reportCode: maintenanceReportCode,
        monthStart: monthStart,
        timezone: timezone,
        isFinal: isFinal,
        generatedBy: audit.actorId,
        session: session,
      );
      await _repository.deleteMaintenanceFacts(saved.id, session);
      final rows = await _repository.insertMaintenanceRows(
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
          'report_code': maintenanceReportCode,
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
      'Месячный снимок обслуживания оборудования построен',
      fields: {
        'entity': 'report_snapshots',
        'entity_id': header.id,
        'report_code': maintenanceReportCode,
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

class _MaintenanceAggregate {
  const _MaintenanceAggregate({
    required this.typeId,
    required this.typeName,
    required this.maintenanceCount,
    required this.completedCount,
    required this.actualHours,
    required this.standardHours,
    required this.downtimeHours,
  });

  final String typeId;
  final String typeName;
  final int maintenanceCount;
  final int completedCount;
  final double actualHours;
  final double standardHours;
  final double downtimeHours;

  _MaintenanceAggregate copy({
    required String typeName,
    required int maintenanceCount,
    required int completedCount,
    required double actualHours,
    required double standardHours,
    required double downtimeHours,
  }) {
    return _MaintenanceAggregate(
      typeId: typeId,
      typeName: typeName,
      maintenanceCount: maintenanceCount,
      completedCount: completedCount,
      actualHours: actualHours,
      standardHours: standardHours,
      downtimeHours: downtimeHours,
    );
  }
}
