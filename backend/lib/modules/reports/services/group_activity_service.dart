import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/audit/audit_service.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/logging/app_logger.dart';
import 'package:fitman_backend/modules/reports/repositories/report_repository.dart';
import 'package:fitman_backend/modules/reports/services/client_dynamics_service.dart';
import 'package:fitman_backend/security/access_policy.dart';
import 'package:fitman_common/fitman_common.dart';

/// Отчёт «Группы: состав и посещаемость».
class GroupActivityService {
  GroupActivityService(
    this._repository,
    this._database, [
    this._auditService = const AuditService(),
  ]);

  final ReportRepository _repository;
  final Database _database;
  final AuditService _auditService;

  Future<GroupActivityReport> getReport({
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
        reportCode: groupActivityReportCode,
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

    final facts = await _repository.getGroupActivityRows(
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

  Future<GroupActivityReport> rebuildReport({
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
      reportCode: groupActivityReportCode,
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

  GroupActivityReport _buildReport({
    required ClientDynamicsPeriod period,
    required String timezone,
    required DateTime generatedAt,
    required String currentMonth,
    required bool canRebuild,
    required List<GroupActivityMonthFact> facts,
  }) {
    final grouped = <String, _GroupAggregate>{};
    final sorted = [...facts]..sort((a, b) => a.month.compareTo(b.month));
    for (final fact in sorted) {
      final old = grouped[fact.groupId];
      if (old == null) {
        grouped[fact.groupId] = _GroupAggregate(
          groupId: fact.groupId,
          groupName: fact.groupName,
          maxParticipants: fact.maxParticipants,
          membersCount: fact.membersCount,
          joinedCount: fact.joinedCount,
          leftCount: fact.leftCount,
          lessonCount: fact.lessonCount,
          completedLessons: fact.completedLessons,
          attendedCount: fact.attendedCount,
        );
      } else {
        grouped[fact.groupId] = old.copy(
          groupName: fact.groupName,
          maxParticipants: fact.maxParticipants,
          membersCount: fact.membersCount,
          joinedCount: old.joinedCount + fact.joinedCount,
          leftCount: old.leftCount + fact.leftCount,
          lessonCount: old.lessonCount + fact.lessonCount,
          completedLessons: old.completedLessons + fact.completedLessons,
          attendedCount: old.attendedCount + fact.attendedCount,
        );
      }
    }

    var totalMembers = 0;
    var totalSeats = 0;
    var totalLessons = 0;
    var completedLessons = 0;
    var attendedCount = 0;
    for (final item in grouped.values) {
      totalMembers += item.membersCount;
      totalSeats += item.maxParticipants;
      totalLessons += item.lessonCount;
      completedLessons += item.completedLessons;
      attendedCount += item.attendedCount;
    }
    final groups =
        [
          for (final item in grouped.values)
            GroupActivityRow(
              groupId: item.groupId,
              groupName: item.groupName,
              maxParticipants: item.maxParticipants,
              membersCount: item.membersCount,
              joinedCount: item.joinedCount,
              leftCount: item.leftCount,
              lessonCount: item.lessonCount,
              completedLessons: item.completedLessons,
              attendedCount: item.attendedCount,
              fillPercent: _percent(item.membersCount, item.maxParticipants),
              attendancePercent: _percent(
                item.attendedCount,
                item.completedLessons * item.maxParticipants,
              ),
            ),
        ]..sort((a, b) {
          final byFill = b.fillPercent.compareTo(a.fillPercent);
          if (byFill != 0) return byFill;
          return a.groupName.compareTo(b.groupName);
        });

    return GroupActivityReport(
      periodStart: period.startDate,
      periodEnd: period.endDate,
      timezone: timezone,
      generatedAt: generatedAt,
      isProvisional: period.months.any(
        (monthStart) => monthStart.substring(0, 7) == currentMonth,
      ),
      canRebuild: canRebuild,
      metrics: GroupActivityMetrics(
        totalGroups: groups.length,
        totalMembers: totalMembers,
        totalSeats: totalSeats,
        averageFillPercent: _percent(totalMembers, totalSeats),
        totalLessons: totalLessons,
        completedLessons: completedLessons,
        attendedCount: attendedCount,
        attendancePercent: _percent(
          attendedCount,
          _completedCapacity(grouped.values),
        ),
      ),
      groups: groups,
    );
  }

  int _completedCapacity(Iterable<_GroupAggregate> items) {
    var value = 0;
    for (final item in items) {
      value += item.completedLessons * item.maxParticipants;
    }
    return value;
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
        reportCode: groupActivityReportCode,
        monthStart: monthStart,
        session: session,
      );
      final saved = await _repository.upsertSnapshotHeader(
        reportCode: groupActivityReportCode,
        monthStart: monthStart,
        timezone: timezone,
        isFinal: isFinal,
        generatedBy: audit.actorId,
        session: session,
      );
      await _repository.deleteGroupActivityFacts(saved.id, session);
      final rows = await _repository.insertGroupActivityRows(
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
          'report_code': groupActivityReportCode,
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
      'Месячный снимок групп: состав и посещаемость построен',
      fields: {
        'entity': 'report_snapshots',
        'entity_id': header.id,
        'report_code': groupActivityReportCode,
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

class _GroupAggregate {
  const _GroupAggregate({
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

  final String groupId;
  final String groupName;
  final int maxParticipants;
  final int membersCount;
  final int joinedCount;
  final int leftCount;
  final int lessonCount;
  final int completedLessons;
  final int attendedCount;

  _GroupAggregate copy({
    required String groupName,
    required int maxParticipants,
    required int membersCount,
    required int joinedCount,
    required int leftCount,
    required int lessonCount,
    required int completedLessons,
    required int attendedCount,
  }) {
    return _GroupAggregate(
      groupId: groupId,
      groupName: groupName,
      maxParticipants: maxParticipants,
      membersCount: membersCount,
      joinedCount: joinedCount,
      leftCount: leftCount,
      lessonCount: lessonCount,
      completedLessons: completedLessons,
      attendedCount: attendedCount,
    );
  }
}
