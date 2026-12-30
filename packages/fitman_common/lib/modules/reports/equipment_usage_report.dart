import 'package:freezed_annotation/freezed_annotation.dart';

part 'equipment_usage_report.freezed.dart';
part 'equipment_usage_report.g.dart';

/// Строка типа оборудования в отчёте использования.
@freezed
class EquipmentUsageTypeRow with _$EquipmentUsageTypeRow {
  const factory EquipmentUsageTypeRow({
    required String typeId,
    required String typeName,
    @Default(0) int itemsCount,
    @Default(0) int bookableCount,
    @Default(0) int usageHours,
    @Default(0.0) double averageCondition,
    @Default(0) int bookingCount,
    @Default(0.0) double bookingHours,
    @Default(0) int maintenanceCount,
    @Default(0.0) double maintenanceHours,
  }) = _EquipmentUsageTypeRow;

  factory EquipmentUsageTypeRow.fromJson(Map<String, dynamic> json) =>
      _$EquipmentUsageTypeRowFromJson(json);
}

/// Итоги отчёта «Анализ использования оборудования».
@freezed
class EquipmentUsageMetrics with _$EquipmentUsageMetrics {
  const factory EquipmentUsageMetrics({
    @Default(0) int totalTypes,
    @Default(0) int totalItems,
    @Default(0) int totalBookable,
    @Default(0) int totalUsageHours,
    @Default(0.0) double averageCondition,
    @Default(0) int totalBookingCount,
    @Default(0.0) double totalBookingHours,
    @Default(0) int totalMaintenanceCount,
    @Default(0.0) double totalMaintenanceHours,
  }) = _EquipmentUsageMetrics;

  factory EquipmentUsageMetrics.fromJson(Map<String, dynamic> json) =>
      _$EquipmentUsageMetricsFromJson(json);
}

/// Ответ API отчёта «Анализ использования оборудования».
@freezed
class EquipmentUsageReport with _$EquipmentUsageReport {
  const factory EquipmentUsageReport({
    required String periodStart,
    required String periodEnd,
    required String timezone,
    required DateTime generatedAt,
    @Default(false) bool isProvisional,
    @Default(false) bool canRebuild,
    required EquipmentUsageMetrics metrics,
    @Default(<EquipmentUsageTypeRow>[]) List<EquipmentUsageTypeRow> types,
  }) = _EquipmentUsageReport;

  factory EquipmentUsageReport.fromJson(Map<String, dynamic> json) =>
      _$EquipmentUsageReportFromJson(json);
}
