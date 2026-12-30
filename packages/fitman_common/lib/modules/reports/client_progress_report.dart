import 'package:freezed_annotation/freezed_annotation.dart';

part 'client_progress_report.freezed.dart';
part 'client_progress_report.g.dart';

/// Строка клиента в отчёте «Посещаемость и прогресс клиентов».
@freezed
class ClientProgressClient with _$ClientProgressClient {
  const factory ClientProgressClient({
    required String clientId,
    required String clientName,
    @Default(0) int plannedLessons,
    @Default(0) int attendedLessons,
    @Default(0) int missedLessons,
    @Default(0.0) double attendancePercent,
    double? weightStart,
    double? weightEnd,
    double? weightChange,
    int? waistStart,
    int? waistEnd,
    int? waistChange,
    int? chestStart,
    int? chestEnd,
    int? chestChange,
    int? hipsStart,
    int? hipsEnd,
    int? hipsChange,
    int? shouldersStart,
    int? shouldersEnd,
    int? shouldersChange,
    @Default(0) int caloriesConsumed,
    @Default(0) int caloriesBurned,
    @Default(0) int calorieBalance,
  }) = _ClientProgressClient;

  factory ClientProgressClient.fromJson(Map<String, dynamic> json) =>
      _$ClientProgressClientFromJson(json);
}

/// Точка графика отчёта «Посещаемость и прогресс клиентов» за месяц.
@freezed
class ClientProgressChartPoint with _$ClientProgressChartPoint {
  const factory ClientProgressChartPoint({
    required String month,
    @Default(0) int activeClients,
    @Default(0) int plannedLessons,
    @Default(0) int attendedLessons,
    @Default(0.0) double attendancePercent,
    @Default(0) int caloriesConsumed,
    @Default(0) int caloriesBurned,
    @Default(0) int calorieBalance,
  }) = _ClientProgressChartPoint;

  factory ClientProgressChartPoint.fromJson(Map<String, dynamic> json) =>
      _$ClientProgressChartPointFromJson(json);
}

/// Итоги отчёта «Посещаемость и прогресс клиентов» за период.
@freezed
class ClientProgressMetrics with _$ClientProgressMetrics {
  const factory ClientProgressMetrics({
    @Default(0) int plannedLessons,
    @Default(0) int attendedLessons,
    @Default(0) int missedLessons,
    @Default(0.0) double attendancePercent,
    @Default(0) int activeClients,
    @Default(0.0) double avgLessonsPerWeekPerClient,
    @Default(0) int clientsWithMeasurements,
    double? avgWeightChange,
    double? avgWaistChange,
    @Default(0) int caloriesConsumed,
    @Default(0) int caloriesBurned,
    @Default(0) int calorieBalance,
  }) = _ClientProgressMetrics;

  factory ClientProgressMetrics.fromJson(Map<String, dynamic> json) =>
      _$ClientProgressMetricsFromJson(json);
}

/// Ответ API отчёта «Посещаемость и прогресс клиентов».
@freezed
class ClientProgressReport with _$ClientProgressReport {
  const factory ClientProgressReport({
    required String periodStart,
    required String periodEnd,
    required String timezone,
    required DateTime generatedAt,
    @Default(false) bool isProvisional,
    @Default(false) bool canRebuild,
    required ClientProgressMetrics metrics,
    @Default(<ClientProgressChartPoint>[]) List<ClientProgressChartPoint> chartData,
    @Default(<ClientProgressClient>[]) List<ClientProgressClient> clients,
  }) = _ClientProgressReport;

  factory ClientProgressReport.fromJson(Map<String, dynamic> json) =>
      _$ClientProgressReportFromJson(json);
}
