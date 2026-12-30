import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/audit/audit_service.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/logging/app_logger.dart';
import 'package:fitman_backend/modules/reports/repositories/report_repository.dart';
import 'package:fitman_backend/security/access_policy.dart';
import 'package:fitman_common/fitman_common.dart';

/// Проверенный период отчёта «Динамика клиентской базы»: полные месяцы.
class ClientDynamicsPeriod {
  const ClientDynamicsPeriod({
    required this.startDate,
    required this.endDate,
    required this.startMonth,
    required this.endMonth,
    required this.months,
  });

  final String startDate;
  final String endDate;

  /// Первый день первого месяца (`YYYY-MM-DD`).
  final String startMonth;

  /// Первый день последнего месяца (`YYYY-MM-DD`).
  final String endMonth;

  /// Первые дни всех месяцев периода в порядке возрастания.
  final List<String> months;
}

/// Отчёт «Динамика клиентской базы»: месячные снимки + выборка периода.
class ClientDynamicsService {
  ClientDynamicsService(
    this._repository,
    this._database, [
    this._auditService = const AuditService(),
  ]);

  final ReportRepository _repository;
  final Database _database;
  final AuditService _auditService;

  static const int churnDays = 30;

  static final RegExp _datePattern = RegExp(r'^\d{4}-\d{2}-\d{2}$');

  /// Проверяет `start_date`/`end_date` и возвращает месяцы периода.
  static ClientDynamicsPeriod parsePeriod({
    required String startDate,
    required String endDate,
    required String currentMonth,
  }) {
    final startRaw = startDate.trim();
    final endRaw = endDate.trim();
    final start = _parseDate(startRaw, 'начала периода');
    final end = _parseDate(endRaw, 'окончания периода');

    if (start.day != 1) {
      throw const ValidationException(
        'Начало периода должно быть первым числом месяца.',
      );
    }
    final lastDay = DateTime.utc(end.year, end.month + 1, 0).day;
    if (end.day != lastDay) {
      throw const ValidationException(
        'Окончание периода должно быть последним числом месяца.',
      );
    }
    if (end.isBefore(start)) {
      throw const ValidationException(
        'Дата окончания не может быть раньше даты начала.',
      );
    }

    final months = <String>[];
    var cursor = DateTime.utc(start.year, start.month);
    final lastMonth = DateTime.utc(end.year, end.month);
    while (!cursor.isAfter(lastMonth)) {
      final key =
          '${cursor.year.toString().padLeft(4, '0')}-'
          '${cursor.month.toString().padLeft(2, '0')}';
      if (key.compareTo(currentMonth) > 0) {
        throw const ValidationException(
          'Нельзя построить отчёт за будущий месяц.',
        );
      }
      months.add('$key-01');
      cursor = DateTime.utc(cursor.year, cursor.month + 1);
    }

    return ClientDynamicsPeriod(
      startDate: startRaw,
      endDate: endRaw,
      startMonth: months.first,
      endMonth: months.last,
      months: months,
    );
  }

  /// Отчёт за период; отсутствующие месячные снимки строятся по запросу.
  Future<ClientDynamicsReport> getReport({
    required User user,
    required AuditContext audit,
    required bool canRebuild,
    required String startDate,
    required String endDate,
  }) async {
    final timezone = await _repository.getCenterTimezone();
    final currentMonth = await _repository.getCurrentMonth(timezone);
    final period = parsePeriod(
      startDate: startDate,
      endDate: endDate,
      currentMonth: currentMonth,
    );
    _checkAccess(user);
    final managerId = AccessPolicy.isAdmin(user) ? null : user.id;

    ReportSnapshotHeader? lastHeader;
    for (final monthStart in period.months) {
      var header = await _repository.findSnapshot(
        reportCode: clientDynamicsReportCode,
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

    final rows = await _repository.getClientDynamicsMonths(
      startMonth: period.startMonth,
      endMonth: period.endMonth,
      managerId: managerId,
    );
    final byMonth = {for (final row in rows) row.month: row};
    final chartData = <ClientDynamicsMonth>[
      for (final monthStart in period.months)
        byMonth[monthStart.substring(0, 7)] ??
            ClientDynamicsMonth(month: monthStart.substring(0, 7)),
    ];
    final activeClients = await _repository.getClientDynamicsActiveClientsCount(
      startMonth: period.startMonth,
      endMonth: period.endMonth,
      managerId: managerId,
    );
    final newClients = rows.fold<int>(0, (sum, row) => sum + row.newClients);
    final last = chartData.isEmpty ? null : chartData.last;

    return ClientDynamicsReport(
      periodStart: period.startDate,
      periodEnd: period.endDate,
      timezone: timezone,
      churnDays: churnDays,
      generatedAt: lastHeader?.generatedAt ?? DateTime.now().toUtc(),
      isProvisional: period.months.any(
        (monthStart) => monthStart.substring(0, 7) == currentMonth,
      ),
      canRebuild: canRebuild,
      metrics: ClientDynamicsMetrics(
        newClients: newClients,
        activeClients: activeClients,
        churnedClients: last?.churnedClients ?? 0,
        totalClientsEnd: last?.totalClientsEnd ?? 0,
      ),
      chartData: chartData,
    );
  }

  /// Принудительный пересчёт всех месяцев периода (POST).
  Future<ClientDynamicsReport> rebuildReport({
    required User user,
    required AuditContext audit,
    required bool canRebuild,
    required String startDate,
    required String endDate,
  }) async {
    final timezone = await _repository.getCenterTimezone();
    final currentMonth = await _repository.getCurrentMonth(timezone);
    final period = parsePeriod(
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

  /// Фоновый запуск: строит закрытый снимок предыдущего месяца.
  Future<bool> ensurePreviousMonthSnapshot() async {
    final timezone = await _repository.getCenterTimezone();
    final currentMonth = await _repository.getCurrentMonth(timezone);
    final previous = _previousMonth(currentMonth);
    final monthStart = '$previous-01';
    final existing = await _repository.findSnapshot(
      reportCode: clientDynamicsReportCode,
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
        reportCode: clientDynamicsReportCode,
        monthStart: monthStart,
        session: session,
      );
      final saved = await _repository.upsertSnapshotHeader(
        reportCode: clientDynamicsReportCode,
        monthStart: monthStart,
        timezone: timezone,
        isFinal: isFinal,
        generatedBy: audit.actorId,
        session: session,
      );
      await _repository.deleteClientDynamicsFacts(saved.id, session);
      final rowCount = await _repository.insertClientDynamicsFacts(
        snapshotId: saved.id,
        monthStart: monthStart,
        timezone: timezone,
        session: session,
      );
      await _repository.updateSnapshotRowCount(
        snapshotId: saved.id,
        rowCount: rowCount,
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
          'report_code': clientDynamicsReportCode,
          'period_month': month,
          'period_start': saved.periodStart,
          'period_end': saved.periodEnd,
          'timezone': timezone,
          'is_final': isFinal,
          'row_count': rowCount,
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
        rowCount: rowCount,
      );
    });
    appLog.info(
      'Месячный снимок динамики клиентов построен',
      fields: {
        'entity': 'report_snapshots',
        'entity_id': header.id,
        'report_code': clientDynamicsReportCode,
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

  static DateTime _parseDate(String raw, String field) {
    if (!_datePattern.hasMatch(raw)) {
      throw ValidationException(
        'Некорректная дата $field. Ожидается ГГГГ-ММ-ДД.',
      );
    }
    final parsed = DateTime.tryParse('${raw}T00:00:00Z');
    if (parsed == null) {
      throw ValidationException('Некорректная дата $field.');
    }
    return parsed;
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
