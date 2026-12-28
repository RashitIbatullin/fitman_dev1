import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/audit/audit_service.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/logging/app_logger.dart';
import 'package:fitman_backend/modules/reports/repositories/report_repository.dart';
import 'package:fitman_common/fitman_common.dart';

/// Сервис отчётности: месячные снимки и отчёт «Загрузка тренеров».
///
/// SQL-агрегации живут в [ReportRepository], здесь — границы месяца,
/// область видимости, итоги и транзакция «снимок + аудит».
class ReportService {
  ReportService(
    this._repository,
    this._database, [
    this._auditService = const AuditService(),
  ]);

  final ReportRepository _repository;
  final Database _database;
  final AuditService _auditService;

  static final RegExp _monthPattern = RegExp(r'^(\d{4})-(\d{2})$');
  static final RegExp _uuidPattern = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-'
    r'[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  /// Проверяет и нормализует месяц `YYYY-MM`.
  ///
  /// Пустое значение заменяется [fallbackMonth].
  static String parseMonth(String? raw, {required String fallbackMonth}) {
    final candidate = (raw == null || raw.trim().isEmpty)
        ? fallbackMonth
        : raw.trim();
    final match = _monthPattern.firstMatch(candidate);
    if (match == null) {
      throw const ValidationException(
        'Месяц отчёта должен быть в формате ГГГГ-ММ.',
      );
    }
    final month = int.parse(match.group(2)!);
    if (month < 1 || month > 12) {
      throw const ValidationException('Некорректный номер месяца отчёта.');
    }
    return candidate;
  }

  /// Предыдущий календарный месяц для ключа `YYYY-MM`.
  static String previousMonth(String month) {
    final year = int.parse(month.substring(0, 4));
    final monthNumber = int.parse(month.substring(5, 7));
    if (monthNumber == 1) {
      return '${(year - 1).toString().padLeft(4, '0')}-12';
    }
    return '$year-${(monthNumber - 1).toString().padLeft(2, '0')}';
  }

  /// Отчёт за запрошенный месяц; при отсутствии снимок строится на месте.
  Future<TrainerLoadReport> getTrainerLoad({
    required User user,
    required AuditContext audit,
    required bool canRebuild,
    String? month,
    String? trainerId,
  }) async {
    final timezone = await _repository.getCenterTimezone();
    final currentMonth = await _repository.getCurrentMonth(timezone);
    final requestedMonth = parseMonth(
      month,
      fallbackMonth: previousMonth(currentMonth),
    );
    if (requestedMonth.compareTo(currentMonth) > 0) {
      throw const ValidationException(
        'Нельзя построить отчёт за будущий месяц.',
      );
    }
    final requestedTrainerId = _normalizeTrainerId(trainerId);
    final monthStart = '$requestedMonth-01';

    var header = await _repository.findSnapshot(
      reportCode: trainerLoadReportCode,
      monthStart: monthStart,
    );
    // Закрытый месяц, посчитанный в прошлом как предварительный,
    // пересчитываем один раз; для текущего месяца оставляем снимок как есть.
    final needsFinalize =
        header != null && !header.isFinal && requestedMonth != currentMonth;
    if (header == null || needsFinalize) {
      header = await _buildSnapshot(
        monthStart: monthStart,
        timezone: timezone,
        currentMonth: currentMonth,
        audit: audit,
      );
    }

    final allRows = await _repository.getTrainerLoadRows(header.id);
    final allowedTrainerIds = await _allowedTrainerIds(user);
    Iterable<TrainerLoadRow> visible = allRows;
    if (allowedTrainerIds != null) {
      visible = visible.where(
        (row) => allowedTrainerIds.contains(row.trainerId),
      );
    }
    if (requestedTrainerId != null) {
      if (allowedTrainerIds != null &&
          !allowedTrainerIds.contains(requestedTrainerId)) {
        throw const ForbiddenException(
          'Тренер не входит в вашу область видимости.',
        );
      }
      visible = visible.where((row) => row.trainerId == requestedTrainerId);
    }
    final rows = visible.toList()
      ..sort((a, b) {
        final byLessons = b.completedLessons.compareTo(a.completedLessons);
        if (byLessons != 0) return byLessons;
        return a.trainerName.compareTo(b.trainerName);
      });

    return TrainerLoadReport(
      month: header.month,
      periodStart: header.periodStart,
      periodEnd: header.periodEnd,
      timezone: header.timezone,
      generatedAt: header.generatedAt,
      generatedBy: header.generatedBy,
      isProvisional: !header.isFinal,
      canRebuild: canRebuild,
      rows: rows,
      totals: totalsForRows(rows),
    );
  }

  /// Принудительный пересчёт снимка (POST, право `reports.create`).
  Future<TrainerLoadReport> rebuildTrainerLoad({
    required User user,
    required AuditContext audit,
    required bool canRebuild,
    String? month,
  }) async {
    final timezone = await _repository.getCenterTimezone();
    final currentMonth = await _repository.getCurrentMonth(timezone);
    final requestedMonth = parseMonth(
      month,
      fallbackMonth: previousMonth(currentMonth),
    );
    if (requestedMonth.compareTo(currentMonth) > 0) {
      throw const ValidationException(
        'Нельзя построить отчёт за будущий месяц.',
      );
    }
    await _buildSnapshot(
      monthStart: '$requestedMonth-01',
      timezone: timezone,
      currentMonth: currentMonth,
      audit: audit,
    );
    return getTrainerLoad(
      user: user,
      audit: audit,
      canRebuild: canRebuild,
      month: requestedMonth,
    );
  }

  /// Фоновый запуск: гарантирует закрытый снимок за предыдущий месяц.
  ///
  /// Возвращает `true`, если снимок был построен или пересчитан.
  Future<bool> ensurePreviousMonthSnapshot() async {
    final timezone = await _repository.getCenterTimezone();
    final currentMonth = await _repository.getCurrentMonth(timezone);
    final previous = previousMonth(currentMonth);
    final monthStart = '$previous-01';
    final existing = await _repository.findSnapshot(
      reportCode: trainerLoadReportCode,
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

  /// Итоги пересчитываются по уже отфильтрованным строкам.
  static TrainerLoadTotals totalsForRows(List<TrainerLoadRow> rows) {
    var completedLessons = 0;
    var completedMinutes = 0;
    var plannedLessons = 0;
    var cancelledLessons = 0;
    var individualLessons = 0;
    var groupLessons = 0;
    var clientsStart = 0;
    var clientsEnd = 0;
    var activeClients = 0;
    var serviceRevenue = 0.0;
    var clubCardRevenue = 0.0;
    var totalRevenue = 0.0;

    for (final row in rows) {
      completedLessons += row.completedLessons;
      completedMinutes += row.completedMinutes;
      plannedLessons += row.plannedLessons;
      cancelledLessons += row.cancelledLessons;
      individualLessons += row.individualLessons;
      groupLessons += row.groupLessons;
      clientsStart += row.clientsStart;
      clientsEnd += row.clientsEnd;
      activeClients += row.activeClients;
      serviceRevenue += row.serviceRevenue;
      clubCardRevenue += row.clubCardRevenue;
      totalRevenue += row.totalRevenue;
    }

    return TrainerLoadTotals(
      trainers: rows.length,
      completedLessons: completedLessons,
      completedMinutes: completedMinutes,
      plannedLessons: plannedLessons,
      cancelledLessons: cancelledLessons,
      individualLessons: individualLessons,
      groupLessons: groupLessons,
      clientsStart: clientsStart,
      clientsEnd: clientsEnd,
      activeClients: activeClients,
      serviceRevenue: _roundMoney(serviceRevenue),
      clubCardRevenue: _roundMoney(clubCardRevenue),
      totalRevenue: _roundMoney(totalRevenue),
      avgRevenuePerClient: clientsEnd > 0
          ? _roundMoney(totalRevenue / clientsEnd)
          : 0,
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
        reportCode: trainerLoadReportCode,
        monthStart: monthStart,
        session: session,
      );
      final saved = await _repository.upsertSnapshotHeader(
        reportCode: trainerLoadReportCode,
        monthStart: monthStart,
        timezone: timezone,
        isFinal: isFinal,
        generatedBy: audit.actorId,
        session: session,
      );
      await _repository.deleteTrainerLoadRows(saved.id, session);
      final rowCount = await _repository.insertTrainerLoadRows(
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
          'report_code': trainerLoadReportCode,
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
      'Месячный снимок отчёта построен',
      fields: {
        'entity': 'report_snapshots',
        'entity_id': header.id,
        'report_code': trainerLoadReportCode,
        'period_month': month,
        'row_count': header.rowCount,
        'action': isFinal ? 'final' : 'provisional',
        'actor_id': audit.actorId,
        'request_id': audit.requestId,
      },
    );
    return header;
  }

  /// `null` — администратору видно всё; иначе допустимые id тренеров.
  Future<Set<String>?> _allowedTrainerIds(User user) async {
    final roles = user.roles.map((role) => role.name).toSet();
    if (roles.contains('admin')) return null;
    if (roles.contains('manager')) {
      final managed = await _repository.getManagedTrainerIds(user.id);
      if (roles.contains('trainer')) managed.add(user.id);
      return managed;
    }
    if (roles.contains('trainer')) return {user.id};
    return const <String>{};
  }

  String? _normalizeTrainerId(String? raw) {
    final value = raw?.trim();
    if (value == null || value.isEmpty) return null;
    if (!_uuidPattern.hasMatch(value)) {
      throw const ValidationException('Некорректный идентификатор тренера.');
    }
    return value;
  }

  static double _roundMoney(double value) => (value * 100).round() / 100;
}
