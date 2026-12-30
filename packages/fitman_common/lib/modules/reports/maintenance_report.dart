import 'package:freezed_annotation/freezed_annotation.dart';

part 'maintenance_report.freezed.dart';
part 'maintenance_report.g.dart';

/// Строка типа оборудования в отчёте обслуживания.
@freezed
class MaintenanceTypeRow with _$MaintenanceTypeRow {
  const factory MaintenanceTypeRow({
    required String typeId,
    required String typeName,
    @Default(0) int maintenanceCount,
    @Default(0) int completedCount,
    @Default(0.0) double actualHours,
    @Default(0.0) double standardHours,
    @Default(0.0) double downtimeHours,
  }) = _MaintenanceTypeRow;

  factory MaintenanceTypeRow.fromJson(Map<String, dynamic> json) =>
      _$MaintenanceTypeRowFromJson(json);
}

/// Итоги отчёта обслуживания оборудования.
@freezed
class MaintenanceMetrics with _$MaintenanceMetrics {
  const factory MaintenanceMetrics({
    @Default(0) int totalCount,
    @Default(0) int completedCount,
    @Default(0.0) double actualHours,
    @Default(0.0) double standardHours,
    @Default(0.0) double downtimeHours,
  }) = _MaintenanceMetrics;

  factory MaintenanceMetrics.fromJson(Map<String, dynamic> json) =>
      _$MaintenanceMetricsFromJson(json);
}

/// Ответ API отчёта «Обслуживание оборудования».
@freezed
class MaintenanceReport with _$MaintenanceReport {
  const factory MaintenanceReport({
    required String periodStart,
    required String periodEnd,
    required String timezone,
    required DateTime generatedAt,
    @Default(false) bool isProvisional,
    @Default(false) bool canRebuild,
    required MaintenanceMetrics metrics,
    @Default(<MaintenanceTypeRow>[]) List<MaintenanceTypeRow> types,
  }) = _MaintenanceReport;

  factory MaintenanceReport.fromJson(Map<String, dynamic> json) =>
      _$MaintenanceReportFromJson(json);
}
