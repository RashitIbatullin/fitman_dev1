import 'package:freezed_annotation/freezed_annotation.dart';

part 'revenue_report.freezed.dart';
part 'revenue_report.g.dart';

/// Структура выручки по типу услуги/клубной карты.
@freezed
class RevenueBreakdown with _$RevenueBreakdown {
  const factory RevenueBreakdown({
    required String key,
    required String label,
    @Default(0.0) double amount,
    @Default(0) int count,
    @Default(0.0) double sharePercent,
  }) = _RevenueBreakdown;

  factory RevenueBreakdown.fromJson(Map<String, dynamic> json) =>
      _$RevenueBreakdownFromJson(json);
}

/// Выручка за месяц.
@freezed
class RevenueMonthPoint with _$RevenueMonthPoint {
  const factory RevenueMonthPoint({
    required String month,
    @Default(0.0) double serviceRevenue,
    @Default(0.0) double clubCardRevenue,
    @Default(0.0) double totalRevenue,
    @Default(0) int paidSalesCount,
  }) = _RevenueMonthPoint;

  factory RevenueMonthPoint.fromJson(Map<String, dynamic> json) =>
      _$RevenueMonthPointFromJson(json);
}

/// Итоги отчёта «Выручка и платежи».
@freezed
class RevenueMetrics with _$RevenueMetrics {
  const factory RevenueMetrics({
    @Default(0.0) double totalRevenue,
    @Default(0.0) double serviceRevenue,
    @Default(0.0) double clubCardRevenue,
    @Default(0) int paidSalesCount,
    @Default(0) int serviceSalesCount,
    @Default(0) int clubCardSalesCount,
    @Default(0.0) double averageCheck,
    @Default(0.0) double previousPeriodRevenue,
    double? revenueGrowthPercent,
  }) = _RevenueMetrics;

  factory RevenueMetrics.fromJson(Map<String, dynamic> json) =>
      _$RevenueMetricsFromJson(json);
}

/// Ответ API отчёта «Выручка и платежи».
@freezed
class RevenueReport with _$RevenueReport {
  const factory RevenueReport({
    required String periodStart,
    required String periodEnd,
    required String timezone,
    required DateTime generatedAt,
    @Default(false) bool isProvisional,
    @Default(false) bool canRebuild,
    required RevenueMetrics metrics,
    @Default(<RevenueBreakdown>[]) List<RevenueBreakdown> breakdown,
    @Default(<RevenueMonthPoint>[]) List<RevenueMonthPoint> monthly,
  }) = _RevenueReport;

  factory RevenueReport.fromJson(Map<String, dynamic> json) =>
      _$RevenueReportFromJson(json);
}
