import 'package:freezed_annotation/freezed_annotation.dart';

part 'payroll_report.freezed.dart';
part 'payroll_report.g.dart';

/// Строка сотрудника в расчётном табеле.
@freezed
class PayrollEmployeeRow with _$PayrollEmployeeRow {
  const factory PayrollEmployeeRow({
    required String employeeId,
    required String employeeName,
    @Default(0) int workedMinutes,
    @Default(0) int lessonCount,
    @Default(0) int individualLessons,
    @Default(0) int groupLessons,
    @Default(0.0) double sharePercent,
  }) = _PayrollEmployeeRow;

  factory PayrollEmployeeRow.fromJson(Map<String, dynamic> json) =>
      _$PayrollEmployeeRowFromJson(json);
}

/// Итоги расчётного табеля.
@freezed
class PayrollMetrics with _$PayrollMetrics {
  const factory PayrollMetrics({
    @Default(0) int totalEmployees,
    @Default(0) int totalWorkedMinutes,
    @Default(0) int totalLessons,
    @Default(0) int totalIndividualLessons,
    @Default(0) int totalGroupLessons,
  }) = _PayrollMetrics;

  factory PayrollMetrics.fromJson(Map<String, dynamic> json) =>
      _$PayrollMetricsFromJson(json);
}

/// Ответ API отчёта «Табель для расчёта зарплаты».
@freezed
class PayrollReport with _$PayrollReport {
  const factory PayrollReport({
    required String periodStart,
    required String periodEnd,
    required String timezone,
    required DateTime generatedAt,
    @Default(false) bool isProvisional,
    @Default(false) bool canRebuild,
    required PayrollMetrics metrics,
    @Default(<PayrollEmployeeRow>[]) List<PayrollEmployeeRow> employees,
  }) = _PayrollReport;

  factory PayrollReport.fromJson(Map<String, dynamic> json) =>
      _$PayrollReportFromJson(json);
}
