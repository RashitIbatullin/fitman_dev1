import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/audit/audit_service.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/logging/app_logger.dart';
import 'package:fitman_backend/modules/reports/repositories/report_repository.dart';
import 'package:fitman_backend/modules/reports/services/client_dynamics_service.dart';
import 'package:fitman_backend/security/access_policy.dart';
import 'package:fitman_common/fitman_common.dart';

/// Отчёт «Табель для расчёта зарплаты».
class PayrollService {
  PayrollService(
    this._repository,
    this._database, [
    this._auditService = const AuditService(),
  ]);

  final ReportRepository _repository;
  final Database _database;
  final AuditService _auditService;

  Future<PayrollReport> getReport({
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
        reportCode: payrollReportCode,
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

    final facts = await _repository.getPayrollRows(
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

  Future<PayrollReport> rebuildReport({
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
      reportCode: payrollReportCode,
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

  PayrollReport _buildReport({
    required ClientDynamicsPeriod period,
    required String timezone,
    required DateTime generatedAt,
    required String currentMonth,
    required bool canRebuild,
    required List<PayrollMonthFact> facts,
  }) {
    final grouped = <String, _PayrollAggregate>{};
    for (final fact in facts) {
      final old = grouped[fact.employeeId];
      if (old == null) {
        grouped[fact.employeeId] = _PayrollAggregate(
          employeeId: fact.employeeId,
          employeeName: fact.employeeName,
          workedMinutes: fact.workedMinutes,
          lessonCount: fact.lessonCount,
          individualLessons: fact.individualLessons,
          groupLessons: fact.groupLessons,
        );
      } else {
        grouped[fact.employeeId] = old.copy(
          workedMinutes: old.workedMinutes + fact.workedMinutes,
          lessonCount: old.lessonCount + fact.lessonCount,
          individualLessons: old.individualLessons + fact.individualLessons,
          groupLessons: old.groupLessons + fact.groupLessons,
          employeeName: fact.employeeName,
        );
      }
    }
    final employees =
        [
          for (final item in grouped.values)
            PayrollEmployeeRow(
              employeeId: item.employeeId,
              employeeName: item.employeeName,
              workedMinutes: item.workedMinutes,
              lessonCount: item.lessonCount,
              individualLessons: item.individualLessons,
              groupLessons: item.groupLessons,
            ),
        ]..sort((a, b) {
          final byName = a.employeeName.compareTo(b.employeeName);
          if (byName != 0) return byName;
          return a.employeeId.compareTo(b.employeeId);
        });

    var totalWorkedMinutes = 0;
    var totalLessons = 0;
    var totalIndividual = 0;
    var totalGroup = 0;
    for (final employee in employees) {
      totalWorkedMinutes += employee.workedMinutes;
      totalLessons += employee.lessonCount;
      totalIndividual += employee.individualLessons;
      totalGroup += employee.groupLessons;
    }
    final employeesWithShare = [
      for (final employee in employees)
        employee.copyWith(
          sharePercent: totalWorkedMinutes > 0
              ? employee.workedMinutes * 100 / totalWorkedMinutes
              : 0,
        ),
    ];

    return PayrollReport(
      periodStart: period.startDate,
      periodEnd: period.endDate,
      timezone: timezone,
      generatedAt: generatedAt,
      isProvisional: period.months.any(
        (monthStart) => monthStart.substring(0, 7) == currentMonth,
      ),
      canRebuild: canRebuild,
      metrics: PayrollMetrics(
        totalEmployees: employees.length,
        totalWorkedMinutes: totalWorkedMinutes,
        totalLessons: totalLessons,
        totalIndividualLessons: totalIndividual,
        totalGroupLessons: totalGroup,
      ),
      employees: employeesWithShare,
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
        reportCode: payrollReportCode,
        monthStart: monthStart,
        session: session,
      );
      final saved = await _repository.upsertSnapshotHeader(
        reportCode: payrollReportCode,
        monthStart: monthStart,
        timezone: timezone,
        isFinal: isFinal,
        generatedBy: audit.actorId,
        session: session,
      );
      await _repository.deletePayrollFacts(saved.id, session);
      final rows = await _repository.insertPayrollRows(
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
          'report_code': payrollReportCode,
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
      'Месячный снимок расчётного табеля построен',
      fields: {
        'entity': 'report_snapshots',
        'entity_id': header.id,
        'report_code': payrollReportCode,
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

class _PayrollAggregate {
  const _PayrollAggregate({
    required this.employeeId,
    required this.employeeName,
    required this.workedMinutes,
    required this.lessonCount,
    required this.individualLessons,
    required this.groupLessons,
  });

  final String employeeId;
  final String employeeName;
  final int workedMinutes;
  final int lessonCount;
  final int individualLessons;
  final int groupLessons;

  _PayrollAggregate copy({
    required String employeeName,
    required int workedMinutes,
    required int lessonCount,
    required int individualLessons,
    required int groupLessons,
  }) {
    return _PayrollAggregate(
      employeeId: employeeId,
      employeeName: employeeName,
      workedMinutes: workedMinutes,
      lessonCount: lessonCount,
      individualLessons: individualLessons,
      groupLessons: groupLessons,
    );
  }
}
