import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/audit/audit_service.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/logging/app_logger.dart';
import 'package:fitman_backend/modules/reports/repositories/report_repository.dart';
import 'package:fitman_backend/modules/reports/services/client_dynamics_service.dart';
import 'package:fitman_backend/security/access_policy.dart';
import 'package:fitman_common/fitman_common.dart';

/// Отчёт «Анализ использования оборудования».
class EquipmentUsageService {
  EquipmentUsageService(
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

  Future<EquipmentUsageReport> getReport({
    required User user,
    required AuditContext audit,
    required bool canRebuild,
    required String startDate,
    required String endDate,
    String? typeId,
  }) async {
    final timezone = await _repository.getCenterTimezone();
    final currentMonth = await _repository.getCurrentMonth(timezone);
    final period = ClientDynamicsService.parsePeriod(
      startDate: startDate,
      endDate: endDate,
      currentMonth: currentMonth,
    );
    _checkAccess(user);
    final normalizedTypeId = _normalizeUuid(typeId);

    ReportSnapshotHeader? lastHeader;
    for (final monthStart in period.months) {
      var header = await _repository.findSnapshot(
        reportCode: equipmentUsageReportCode,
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

    final facts = await _repository.getEquipmentUsageRows(
      startMonth: period.startMonth,
      endMonth: period.endMonth,
      typeId: normalizedTypeId,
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

  Future<EquipmentUsageReport> rebuildReport({
    required User user,
    required AuditContext audit,
    required bool canRebuild,
    required String startDate,
    required String endDate,
    String? typeId,
  }) async {
    final timezone = await _repository.getCenterTimezone();
    final currentMonth = await _repository.getCurrentMonth(timezone);
    final period = ClientDynamicsService.parsePeriod(
      startDate: startDate,
      endDate: endDate,
      currentMonth: currentMonth,
    );
    _checkAccess(user);
    _normalizeUuid(typeId);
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
      typeId: typeId,
    );
  }

  Future<bool> ensurePreviousMonthSnapshot() async {
    final timezone = await _repository.getCenterTimezone();
    final currentMonth = await _repository.getCurrentMonth(timezone);
    final previous = _previousMonth(currentMonth);
    final monthStart = '$previous-01';
    final existing = await _repository.findSnapshot(
      reportCode: equipmentUsageReportCode,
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

  EquipmentUsageReport _buildReport({
    required ClientDynamicsPeriod period,
    required String timezone,
    required DateTime generatedAt,
    required String currentMonth,
    required bool canRebuild,
    required List<EquipmentUsageMonthFact> facts,
  }) {
    final grouped = <String, _EquipmentAggregate>{};
    final sorted = [...facts]..sort((a, b) => a.month.compareTo(b.month));
    for (final fact in sorted) {
      final old = grouped[fact.typeId];
      if (old == null) {
        grouped[fact.typeId] = _EquipmentAggregate(
          typeId: fact.typeId,
          typeName: fact.typeName,
          itemsCount: fact.itemsCount,
          bookableCount: fact.bookableCount,
          usageHours: fact.usageHours,
          averageCondition: fact.averageCondition,
          bookingCount: fact.bookingCount,
          bookingHours: fact.bookingHours,
          maintenanceCount: fact.maintenanceCount,
          maintenanceHours: fact.maintenanceHours,
        );
      } else {
        grouped[fact.typeId] = old.copy(
          typeName: fact.typeName,
          itemsCount: fact.itemsCount,
          bookableCount: fact.bookableCount,
          usageHours: fact.usageHours,
          averageCondition: fact.averageCondition,
          bookingCount: old.bookingCount + fact.bookingCount,
          bookingHours: old.bookingHours + fact.bookingHours,
          maintenanceCount: old.maintenanceCount + fact.maintenanceCount,
          maintenanceHours: old.maintenanceHours + fact.maintenanceHours,
        );
      }
    }

    final types =
        [
          for (final item in grouped.values)
            EquipmentUsageTypeRow(
              typeId: item.typeId,
              typeName: item.typeName,
              itemsCount: item.itemsCount,
              bookableCount: item.bookableCount,
              usageHours: item.usageHours,
              averageCondition: item.averageCondition,
              bookingCount: item.bookingCount,
              bookingHours: item.bookingHours,
              maintenanceCount: item.maintenanceCount,
              maintenanceHours: item.maintenanceHours,
            ),
        ]..sort((a, b) {
          final byUsage = b.usageHours.compareTo(a.usageHours);
          if (byUsage != 0) return byUsage;
          final byItems = b.itemsCount.compareTo(a.itemsCount);
          if (byItems != 0) return byItems;
          return a.typeName.compareTo(b.typeName);
        });

    var totalItems = 0;
    var totalBookable = 0;
    var totalUsageHours = 0;
    var totalBookingCount = 0;
    var totalBookingHours = 0.0;
    var totalMaintenanceCount = 0;
    var totalMaintenanceHours = 0.0;
    var conditionWeight = 0.0;
    for (final type in types) {
      totalItems += type.itemsCount;
      totalBookable += type.bookableCount;
      totalUsageHours += type.usageHours;
      totalBookingCount += type.bookingCount;
      totalBookingHours += type.bookingHours;
      totalMaintenanceCount += type.maintenanceCount;
      totalMaintenanceHours += type.maintenanceHours;
      conditionWeight += type.averageCondition * type.itemsCount;
    }

    return EquipmentUsageReport(
      periodStart: period.startDate,
      periodEnd: period.endDate,
      timezone: timezone,
      generatedAt: generatedAt,
      isProvisional: period.months.any(
        (monthStart) => monthStart.substring(0, 7) == currentMonth,
      ),
      canRebuild: canRebuild,
      metrics: EquipmentUsageMetrics(
        totalTypes: types.length,
        totalItems: totalItems,
        totalBookable: totalBookable,
        totalUsageHours: totalUsageHours,
        averageCondition: totalItems > 0 ? conditionWeight / totalItems : 0,
        totalBookingCount: totalBookingCount,
        totalBookingHours: totalBookingHours,
        totalMaintenanceCount: totalMaintenanceCount,
        totalMaintenanceHours: totalMaintenanceHours,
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
        reportCode: equipmentUsageReportCode,
        monthStart: monthStart,
        session: session,
      );
      final saved = await _repository.upsertSnapshotHeader(
        reportCode: equipmentUsageReportCode,
        monthStart: monthStart,
        timezone: timezone,
        isFinal: isFinal,
        generatedBy: audit.actorId,
        session: session,
      );
      await _repository.deleteEquipmentUsageFacts(saved.id, session);
      final rows = await _repository.insertEquipmentUsageRows(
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
          'report_code': equipmentUsageReportCode,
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
      'Месячный снимок использования оборудования построен',
      fields: {
        'entity': 'report_snapshots',
        'entity_id': header.id,
        'report_code': equipmentUsageReportCode,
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

  String? _normalizeUuid(String? raw) {
    final value = raw?.trim();
    if (value == null || value.isEmpty) return null;
    if (!_uuidPattern.hasMatch(value)) {
      throw const ValidationException(
        'Некорректный идентификатор типа оборудования.',
      );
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
}

class _EquipmentAggregate {
  const _EquipmentAggregate({
    required this.typeId,
    required this.typeName,
    required this.itemsCount,
    required this.bookableCount,
    required this.usageHours,
    required this.averageCondition,
    required this.bookingCount,
    required this.bookingHours,
    required this.maintenanceCount,
    required this.maintenanceHours,
  });

  final String typeId;
  final String typeName;
  final int itemsCount;
  final int bookableCount;
  final int usageHours;
  final double averageCondition;
  final int bookingCount;
  final double bookingHours;
  final int maintenanceCount;
  final double maintenanceHours;

  _EquipmentAggregate copy({
    required String typeName,
    required int itemsCount,
    required int bookableCount,
    required int usageHours,
    required double averageCondition,
    required int bookingCount,
    required double bookingHours,
    required int maintenanceCount,
    required double maintenanceHours,
  }) {
    return _EquipmentAggregate(
      typeId: typeId,
      typeName: typeName,
      itemsCount: itemsCount,
      bookableCount: bookableCount,
      usageHours: usageHours,
      averageCondition: averageCondition,
      bookingCount: bookingCount,
      bookingHours: bookingHours,
      maintenanceCount: maintenanceCount,
      maintenanceHours: maintenanceHours,
    );
  }
}
