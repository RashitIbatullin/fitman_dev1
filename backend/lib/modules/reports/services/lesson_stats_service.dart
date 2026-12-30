import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/audit/audit_service.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/logging/app_logger.dart';
import 'package:fitman_backend/modules/reports/repositories/report_repository.dart';
import 'package:fitman_backend/modules/reports/services/client_dynamics_service.dart';
import 'package:fitman_backend/security/access_policy.dart';
import 'package:fitman_common/fitman_common.dart';

/// Отчёт «Статистика занятий».
class LessonStatsService {
  LessonStatsService(
    this._repository,
    this._database, [
    this._auditService = const AuditService(),
  ]);

  final ReportRepository _repository;
  final Database _database;
  final AuditService _auditService;

  static final RegExp _uuidPattern = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-'
    r'[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  static const Map<int, String> _formatLabels = {
    1: 'Индивидуальные',
    2: 'Мини-группы',
    3: 'Групповые',
  };

  Future<LessonStatsReport> getReport({
    required User user,
    required AuditContext audit,
    required bool canRebuild,
    required String startDate,
    required String endDate,
    int? format,
    String? roomId,
  }) async {
    final timezone = await _repository.getCenterTimezone();
    final currentMonth = await _repository.getCurrentMonth(timezone);
    final period = ClientDynamicsService.parsePeriod(
      startDate: startDate,
      endDate: endDate,
      currentMonth: currentMonth,
    );
    _checkAccess(user);
    _validateFormat(format);
    final normalizedRoomId = _normalizeUuid(roomId);

    ReportSnapshotHeader? lastHeader;
    for (final monthStart in period.months) {
      var header = await _repository.findSnapshot(
        reportCode: lessonStatsReportCode,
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

    final facts = await _repository.getLessonStatsRows(
      startMonth: period.startMonth,
      endMonth: period.endMonth,
      format: format,
      roomId: normalizedRoomId,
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

  Future<LessonStatsReport> rebuildReport({
    required User user,
    required AuditContext audit,
    required bool canRebuild,
    required String startDate,
    required String endDate,
    int? format,
    String? roomId,
  }) async {
    final timezone = await _repository.getCenterTimezone();
    final currentMonth = await _repository.getCurrentMonth(timezone);
    final period = ClientDynamicsService.parsePeriod(
      startDate: startDate,
      endDate: endDate,
      currentMonth: currentMonth,
    );
    _checkAccess(user);
    _validateFormat(format);
    _normalizeUuid(roomId);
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
      format: format,
      roomId: roomId,
    );
  }

  Future<bool> ensurePreviousMonthSnapshot() async {
    final timezone = await _repository.getCenterTimezone();
    final currentMonth = await _repository.getCurrentMonth(timezone);
    final previous = _previousMonth(currentMonth);
    final monthStart = '$previous-01';
    final existing = await _repository.findSnapshot(
      reportCode: lessonStatsReportCode,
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

  LessonStatsReport _buildReport({
    required ClientDynamicsPeriod period,
    required String timezone,
    required DateTime generatedAt,
    required String currentMonth,
    required bool canRebuild,
    required List<LessonStatsMonthFact> facts,
  }) {
    final total = facts.length;
    final canceled = facts.where((fact) => fact.isCancelled).length;
    final rescheduled = facts.where((fact) => fact.isRescheduled).length;
    final combined = facts
        .where((fact) => fact.isCancelled || fact.isRescheduled)
        .length;
    final completedGroupFacts = facts
        .where(
          (fact) => fact.isCompleted && (fact.format == 2 || fact.format == 3),
        )
        .toList();
    final groupParticipants = completedGroupFacts.fold<int>(
      0,
      (sum, fact) => sum + fact.groupParticipants,
    );

    final formatCounts = <int, int>{1: 0, 2: 0, 3: 0};
    final goalCounts = <String, int>{};
    for (final fact in facts) {
      formatCounts[fact.format] = (formatCounts[fact.format] ?? 0) + 1;
      goalCounts[fact.goalName] = (goalCounts[fact.goalName] ?? 0) + 1;
    }

    final formatDistribution = [
      for (final entry in formatCounts.entries)
        LessonStatsBreakdown(
          key: 'format:${entry.key}',
          label: _formatLabels[entry.key] ?? 'Другое',
          count: entry.value,
          sharePercent: _share(entry.value, total),
        ),
    ];
    final goalDistribution =
        [
          for (final entry in goalCounts.entries)
            LessonStatsBreakdown(
              key: 'goal:${entry.key}',
              label: entry.key,
              count: entry.value,
              sharePercent: _share(entry.value, total),
            ),
        ]..sort((a, b) {
          final byCount = b.count.compareTo(a.count);
          if (byCount != 0) return byCount;
          return a.label.compareTo(b.label);
        });

    final heatmapCounts = <String, int>{};
    for (final fact in facts) {
      if (fact.isCancelled) continue;
      final slot = _timeSlot(fact.startHour);
      final key = '${fact.weekday}:$slot';
      heatmapCounts[key] = (heatmapCounts[key] ?? 0) + 1;
    }
    final heatmap = [
      for (var weekday = 1; weekday <= 7; weekday++)
        for (var slot = 0; slot < 4; slot++)
          LessonStatsHeatCell(
            weekday: weekday,
            timeSlot: slot,
            lessons: heatmapCounts['$weekday:$slot'] ?? 0,
          ),
    ];

    return LessonStatsReport(
      periodStart: period.startDate,
      periodEnd: period.endDate,
      timezone: timezone,
      generatedAt: generatedAt,
      isProvisional: period.months.any(
        (monthStart) => monthStart.substring(0, 7) == currentMonth,
      ),
      canRebuild: canRebuild,
      metrics: LessonStatsMetrics(
        totalLessons: total,
        canceledLessons: canceled,
        rescheduledLessons: rescheduled,
        canceledOrRescheduledLessons: combined,
        canceledOrRescheduledPercent: _share(combined, total),
        completedGroupLessons: completedGroupFacts.length,
        groupParticipants: groupParticipants,
        averageGroupParticipants: completedGroupFacts.isEmpty
            ? 0
            : groupParticipants / completedGroupFacts.length,
      ),
      formatDistribution: formatDistribution,
      goalDistribution: goalDistribution,
      heatmap: heatmap,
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
        reportCode: lessonStatsReportCode,
        monthStart: monthStart,
        session: session,
      );
      final saved = await _repository.upsertSnapshotHeader(
        reportCode: lessonStatsReportCode,
        monthStart: monthStart,
        timezone: timezone,
        isFinal: isFinal,
        generatedBy: audit.actorId,
        session: session,
      );
      await _repository.deleteLessonStatsFacts(saved.id, session);
      final rows = await _repository.insertLessonStatsRows(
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
          'report_code': lessonStatsReportCode,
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
      'Месячный снимок статистики занятий построен',
      fields: {
        'entity': 'report_snapshots',
        'entity_id': header.id,
        'report_code': lessonStatsReportCode,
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

  void _validateFormat(int? format) {
    if (format != null && !_formatLabels.containsKey(format)) {
      throw const ValidationException('Некорректный формат занятия.');
    }
  }

  String? _normalizeUuid(String? raw) {
    final value = raw?.trim();
    if (value == null || value.isEmpty) return null;
    if (!_uuidPattern.hasMatch(value)) {
      throw const ValidationException('Некорректный идентификатор зала.');
    }
    return value;
  }

  static String _previousMonth(String month) {
    final year = int.parse(month.substring(0, 4));
    final monthNumber = int.parse(month.substring(5, 7));
    if (monthNumber == 1) {
      return '${(year - 1).toString().padLeft(4, '0')}-12';
    }
    return '$year-${(monthNumber - 1).toString().padLeft(2, '0')}';
  }

  static double _share(int count, int total) {
    if (total <= 0) return 0;
    return count * 100 / total;
  }

  /// 0 — утро (06–12), 1 — день (12–17), 2 — вечер (17–22), 3 — ночь.
  static int _timeSlot(int hour) {
    if (hour >= 6 && hour < 12) return 0;
    if (hour >= 12 && hour < 17) return 1;
    if (hour >= 17 && hour < 22) return 2;
    return 3;
  }
}
