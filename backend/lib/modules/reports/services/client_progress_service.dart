import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/audit/audit_service.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/logging/app_logger.dart';
import 'package:fitman_backend/modules/reports/repositories/report_repository.dart';
import 'package:fitman_backend/modules/reports/services/client_dynamics_service.dart';
import 'package:fitman_backend/security/access_policy.dart';
import 'package:fitman_common/fitman_common.dart';

/// Отчёт «Посещаемость и прогресс клиентов».
class ClientProgressService {
  ClientProgressService(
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

  Future<ClientProgressReport> getReport({
    required User user,
    required AuditContext audit,
    required bool canRebuild,
    required String startDate,
    required String endDate,
    String? clientId,
    String? trainerId,
  }) async {
    final timezone = await _repository.getCenterTimezone();
    final currentMonth = await _repository.getCurrentMonth(timezone);
    final period = ClientDynamicsService.parsePeriod(
      startDate: startDate,
      endDate: endDate,
      currentMonth: currentMonth,
    );
    _checkAccess(user);
    final managerId = AccessPolicy.isAdmin(user) ? null : user.id;
    final normalizedClientId = _normalizeUuid(clientId, 'клиента');
    final normalizedTrainerId = _normalizeUuid(trainerId, 'тренера');

    ReportSnapshotHeader? lastHeader;
    for (final monthStart in period.months) {
      var header = await _repository.findSnapshot(
        reportCode: clientProgressReportCode,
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

    var clientFacts = await _repository.getClientProgressRows(
      startMonth: period.startMonth,
      endMonth: period.endMonth,
      clientId: normalizedClientId,
      managerId: managerId,
    );
    List<ClientProgressTrainerFact> trainerFacts = const [];
    if (normalizedTrainerId != null) {
      trainerFacts = await _repository.getClientProgressTrainerRows(
        startMonth: period.startMonth,
        endMonth: period.endMonth,
        clientId: normalizedClientId,
        trainerId: normalizedTrainerId,
        managerId: managerId,
      );
      final scopedIds = {for (final fact in trainerFacts) fact.clientId};
      clientFacts = clientFacts
          .where((fact) => scopedIds.contains(fact.clientId))
          .toList();
    }

    final result = _buildReport(
      period: period,
      timezone: timezone,
      generatedAt: lastHeader?.generatedAt ?? DateTime.now().toUtc(),
      currentMonth: currentMonth,
      canRebuild: canRebuild,
      clientFacts: clientFacts,
      trainerFacts: trainerFacts,
      trainerFilterActive: normalizedTrainerId != null,
      clientFilterActive: normalizedClientId != null,
    );
    return result;
  }

  /// Принудительный пересчёт всех месяцев периода (POST).
  Future<ClientProgressReport> rebuildReport({
    required User user,
    required AuditContext audit,
    required bool canRebuild,
    required String startDate,
    required String endDate,
    String? clientId,
    String? trainerId,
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
      clientId: clientId,
      trainerId: trainerId,
    );
  }

  /// Фоновый запуск: закрытый снимок предыдущего месяца.
  Future<bool> ensurePreviousMonthSnapshot() async {
    final timezone = await _repository.getCenterTimezone();
    final currentMonth = await _repository.getCurrentMonth(timezone);
    final previous = _previousMonth(currentMonth);
    final monthStart = '$previous-01';
    final existing = await _repository.findSnapshot(
      reportCode: clientProgressReportCode,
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

  ClientProgressReport _buildReport({
    required ClientDynamicsPeriod period,
    required String timezone,
    required DateTime generatedAt,
    required String currentMonth,
    required bool canRebuild,
    required List<ClientProgressMonthFact> clientFacts,
    required List<ClientProgressTrainerFact> trainerFacts,
    required bool trainerFilterActive,
    required bool clientFilterActive,
  }) {
    final sortedClientFacts = [...clientFacts]
      ..sort((a, b) => a.month.compareTo(b.month));

    final factsByClientMonth = <String, Map<String, ClientProgressMonthFact>>{};
    for (final fact in sortedClientFacts) {
      factsByClientMonth.putIfAbsent(fact.clientId, () => {})[fact.month] =
          fact;
    }
    final trainerByClientMonth =
        <String, Map<String, ClientProgressTrainerFact>>{};
    if (trainerFilterActive) {
      for (final fact in trainerFacts) {
        trainerByClientMonth.putIfAbsent(fact.clientId, () => {})[fact.month] =
            fact;
      }
    }

    final clientIds = trainerFilterActive
        ? trainerByClientMonth.keys.where(factsByClientMonth.containsKey)
        : factsByClientMonth.keys;
    final clients = <ClientProgressClient>[];
    for (final clientId in clientIds) {
      final months =
          factsByClientMonth[clientId] ??
          const <String, ClientProgressMonthFact>{};
      var planned = 0;
      var attended = 0;
      var missed = 0;
      if (trainerFilterActive) {
        for (final fact
            in (trainerByClientMonth[clientId] ??
                    const <String, ClientProgressTrainerFact>{})
                .values) {
          planned += fact.plannedLessons;
          attended += fact.attendedLessons;
          missed += fact.missedLessons;
        }
      } else {
        for (final fact in months.values) {
          planned += fact.plannedLessons;
          attended += fact.attendedLessons;
          missed += fact.missedLessons;
        }
      }
      var consumed = 0;
      var burned = 0;
      for (final fact in months.values) {
        consumed += fact.caloriesConsumed;
        burned += fact.caloriesBurned;
      }
      final measurements = _aggregateMeasurements(months.values);
      final hasActivity =
          planned > 0 ||
          attended > 0 ||
          consumed > 0 ||
          burned > 0 ||
          measurements.hasMeasurements;
      if (!hasActivity && !clientFilterActive) continue;

      final first = months.values.isEmpty ? null : months.values.first;
      clients.add(
        ClientProgressClient(
          clientId: clientId,
          clientName: first?.clientName ?? 'Клиент',
          plannedLessons: planned,
          attendedLessons: attended,
          missedLessons: missed,
          attendancePercent: _percent(attended, planned),
          weightStart: measurements.weightStart,
          weightEnd: measurements.weightEnd,
          weightChange: _change(
            measurements.weightStart,
            measurements.weightEnd,
          ),
          waistStart: measurements.waistStart,
          waistEnd: measurements.waistEnd,
          waistChange: _changeInt(
            measurements.waistStart,
            measurements.waistEnd,
          ),
          chestStart: measurements.chestStart,
          chestEnd: measurements.chestEnd,
          chestChange: _changeInt(
            measurements.chestStart,
            measurements.chestEnd,
          ),
          hipsStart: measurements.hipsStart,
          hipsEnd: measurements.hipsEnd,
          hipsChange: _changeInt(measurements.hipsStart, measurements.hipsEnd),
          shouldersStart: measurements.shouldersStart,
          shouldersEnd: measurements.shouldersEnd,
          shouldersChange: _changeInt(
            measurements.shouldersStart,
            measurements.shouldersEnd,
          ),
          caloriesConsumed: consumed,
          caloriesBurned: burned,
          calorieBalance: consumed - burned,
        ),
      );
    }
    clients.sort((a, b) {
      final byAttended = b.attendedLessons.compareTo(a.attendedLessons);
      if (byAttended != 0) return byAttended;
      return a.clientName.compareTo(b.clientName);
    });

    var totalPlanned = 0;
    var totalAttended = 0;
    var totalMissed = 0;
    var totalConsumed = 0;
    var totalBurned = 0;
    final activeClientIds = <String>{};
    final measuredClients = <String>{};
    final weightChanges = <double>[];
    final waistChanges = <int>[];
    for (final client in clients) {
      totalPlanned += client.plannedLessons;
      totalAttended += client.attendedLessons;
      totalMissed += client.missedLessons;
      totalConsumed += client.caloriesConsumed;
      totalBurned += client.caloriesBurned;
      if (client.attendedLessons > 0) activeClientIds.add(client.clientId);
      if (client.weightChange != null) {
        measuredClients.add(client.clientId);
        weightChanges.add(client.weightChange!);
      } else if (client.waistChange != null ||
          client.chestChange != null ||
          client.hipsChange != null ||
          client.shouldersChange != null) {
        measuredClients.add(client.clientId);
      }
      if (client.waistChange != null) {
        waistChanges.add(client.waistChange!);
      }
    }
    final days =
        DateTime.parse(
          '${period.endDate}T00:00:00Z',
        ).difference(DateTime.parse('${period.startDate}T00:00:00Z')).inDays +
        1;
    final weeks = days / 7;
    final activeCount = activeClientIds.length;

    final monthlyPoints = <ClientProgressChartPoint>[];
    for (final monthStart in period.months) {
      final month = monthStart.substring(0, 7);
      var planned = 0;
      var attended = 0;
      var consumed = 0;
      var burned = 0;
      final active = <String>{};
      for (final clientId in clientIds) {
        if (trainerFilterActive) {
          final fact = trainerByClientMonth[clientId]?[month];
          if (fact != null) {
            planned += fact.plannedLessons;
            attended += fact.attendedLessons;
            if (fact.attendedLessons > 0) active.add(clientId);
          }
        } else {
          final fact = factsByClientMonth[clientId]?[month];
          if (fact != null) {
            planned += fact.plannedLessons;
            attended += fact.attendedLessons;
            if (fact.attendedLessons > 0) active.add(clientId);
          }
        }
        final clientFact = factsByClientMonth[clientId]?[month];
        if (clientFact != null) {
          consumed += clientFact.caloriesConsumed;
          burned += clientFact.caloriesBurned;
        }
      }
      monthlyPoints.add(
        ClientProgressChartPoint(
          month: month,
          activeClients: active.length,
          plannedLessons: planned,
          attendedLessons: attended,
          attendancePercent: _percent(attended, planned),
          caloriesConsumed: consumed,
          caloriesBurned: burned,
          calorieBalance: consumed - burned,
        ),
      );
    }

    return ClientProgressReport(
      periodStart: period.startDate,
      periodEnd: period.endDate,
      timezone: timezone,
      generatedAt: generatedAt,
      isProvisional: period.months.any(
        (monthStart) => monthStart.substring(0, 7) == currentMonth,
      ),
      canRebuild: canRebuild,
      metrics: ClientProgressMetrics(
        plannedLessons: totalPlanned,
        attendedLessons: totalAttended,
        missedLessons: totalMissed,
        attendancePercent: _percent(totalAttended, totalPlanned),
        activeClients: activeCount,
        avgLessonsPerWeekPerClient: activeCount > 0 && weeks > 0
            ? totalAttended / weeks / activeCount
            : 0,
        clientsWithMeasurements: measuredClients.length,
        avgWeightChange: _average(weightChanges),
        avgWaistChange: _averageInt(waistChanges),
        caloriesConsumed: totalConsumed,
        caloriesBurned: totalBurned,
        calorieBalance: totalConsumed - totalBurned,
      ),
      chartData: monthlyPoints,
      clients: clients,
    );
  }

  _MeasurementsAggregate _aggregateMeasurements(
    Iterable<ClientProgressMonthFact> months,
  ) {
    double? weightStart;
    double? weightEnd;
    int? shouldersStart;
    int? shouldersEnd;
    int? chestStart;
    int? chestEnd;
    int? waistStart;
    int? waistEnd;
    int? hipsStart;
    int? hipsEnd;
    for (final month in months) {
      weightStart ??= month.weightStart;
      shouldersStart ??= month.shouldersStart;
      chestStart ??= month.breastStart;
      waistStart ??= month.waistStart;
      hipsStart ??= month.hipsStart;
      if (month.weightEnd != null) weightEnd = month.weightEnd;
      if (month.shouldersEnd != null) shouldersEnd = month.shouldersEnd;
      if (month.breastEnd != null) chestEnd = month.breastEnd;
      if (month.waistEnd != null) waistEnd = month.waistEnd;
      if (month.hipsEnd != null) hipsEnd = month.hipsEnd;
    }
    return _MeasurementsAggregate(
      weightStart: weightStart,
      weightEnd: weightEnd,
      shouldersStart: shouldersStart,
      shouldersEnd: shouldersEnd,
      chestStart: chestStart,
      chestEnd: chestEnd,
      waistStart: waistStart,
      waistEnd: waistEnd,
      hipsStart: hipsStart,
      hipsEnd: hipsEnd,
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
        reportCode: clientProgressReportCode,
        monthStart: monthStart,
        session: session,
      );
      final saved = await _repository.upsertSnapshotHeader(
        reportCode: clientProgressReportCode,
        monthStart: monthStart,
        timezone: timezone,
        isFinal: isFinal,
        generatedBy: audit.actorId,
        session: session,
      );
      await _repository.deleteClientProgressFacts(saved.id, session);
      final clientRows = await _repository.insertClientProgressRows(
        snapshotId: saved.id,
        monthStart: monthStart,
        timezone: timezone,
        session: session,
      );
      await _repository.insertClientProgressTrainerRows(
        snapshotId: saved.id,
        monthStart: monthStart,
        timezone: timezone,
        session: session,
      );
      await _repository.updateSnapshotRowCount(
        snapshotId: saved.id,
        rowCount: clientRows,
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
          'report_code': clientProgressReportCode,
          'period_month': month,
          'period_start': saved.periodStart,
          'period_end': saved.periodEnd,
          'timezone': timezone,
          'is_final': isFinal,
          'row_count': clientRows,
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
        rowCount: clientRows,
      );
    });
    appLog.info(
      'Месячный снимок посещаемости и прогресса клиентов построен',
      fields: {
        'entity': 'report_snapshots',
        'entity_id': header.id,
        'report_code': clientProgressReportCode,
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

  String? _normalizeUuid(String? raw, String field) {
    final value = raw?.trim();
    if (value == null || value.isEmpty) return null;
    if (!_uuidPattern.hasMatch(value)) {
      throw ValidationException('Некорректный идентификатор $field.');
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

  static double _percent(int numerator, int denominator) {
    if (denominator <= 0) return 0;
    return numerator * 100 / denominator;
  }

  static double? _change(double? start, double? end) {
    if (start == null || end == null) return null;
    return ((end - start) * 10).round() / 10;
  }

  static int? _changeInt(int? start, int? end) {
    if (start == null || end == null) return null;
    return end - start;
  }

  static double? _average(List<double> values) {
    if (values.isEmpty) return null;
    return (values.reduce((a, b) => a + b) / values.length * 10).round() / 10;
  }

  static double? _averageInt(List<int> values) {
    if (values.isEmpty) return null;
    return (values.reduce((a, b) => a + b) / values.length * 10).round() / 10;
  }
}

class _MeasurementsAggregate {
  const _MeasurementsAggregate({
    required this.weightStart,
    required this.weightEnd,
    required this.shouldersStart,
    required this.shouldersEnd,
    required this.chestStart,
    required this.chestEnd,
    required this.waistStart,
    required this.waistEnd,
    required this.hipsStart,
    required this.hipsEnd,
  });

  final double? weightStart;
  final double? weightEnd;
  final int? shouldersStart;
  final int? shouldersEnd;
  final int? chestStart;
  final int? chestEnd;
  final int? waistStart;
  final int? waistEnd;
  final int? hipsStart;
  final int? hipsEnd;

  bool get hasMeasurements =>
      weightStart != null ||
      weightEnd != null ||
      shouldersStart != null ||
      shouldersEnd != null ||
      chestStart != null ||
      chestEnd != null ||
      waistStart != null ||
      waistEnd != null ||
      hipsStart != null ||
      hipsEnd != null;
}
