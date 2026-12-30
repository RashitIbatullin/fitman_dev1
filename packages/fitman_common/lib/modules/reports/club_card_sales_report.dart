import 'package:freezed_annotation/freezed_annotation.dart';

part 'club_card_sales_report.freezed.dart';
part 'club_card_sales_report.g.dart';

/// Продажи по одному тарифу клубных карт.
@freezed
class ClubCardSalesTariffRow with _$ClubCardSalesTariffRow {
  const factory ClubCardSalesTariffRow({
    required String tariffId,
    required String tariffName,
    @Default(0) int soldCount,
    @Default(0) int paidCount,
    @Default(0.0) double revenue,
    @Default(0.0) double sharePercent,
  }) = _ClubCardSalesTariffRow;

  factory ClubCardSalesTariffRow.fromJson(Map<String, dynamic> json) =>
      _$ClubCardSalesTariffRowFromJson(json);
}

/// Продажи клубных карт за месяц.
@freezed
class ClubCardSalesMonthPoint with _$ClubCardSalesMonthPoint {
  const factory ClubCardSalesMonthPoint({
    required String month,
    @Default(0) int soldCount,
    @Default(0) int paidCount,
    @Default(0.0) double revenue,
  }) = _ClubCardSalesMonthPoint;

  factory ClubCardSalesMonthPoint.fromJson(Map<String, dynamic> json) =>
      _$ClubCardSalesMonthPointFromJson(json);
}

/// Итоги продаж клубных карт.
@freezed
class ClubCardSalesMetrics with _$ClubCardSalesMetrics {
  const factory ClubCardSalesMetrics({
    @Default(0) int totalSold,
    @Default(0) int totalPaid,
    @Default(0.0) double totalRevenue,
    @Default(0.0) double averagePrice,
  }) = _ClubCardSalesMetrics;

  factory ClubCardSalesMetrics.fromJson(Map<String, dynamic> json) =>
      _$ClubCardSalesMetricsFromJson(json);
}

/// Ответ API отчёта «Продажи клубных карт».
@freezed
class ClubCardSalesReport with _$ClubCardSalesReport {
  const factory ClubCardSalesReport({
    required String periodStart,
    required String periodEnd,
    required String timezone,
    required DateTime generatedAt,
    @Default(false) bool isProvisional,
    @Default(false) bool canRebuild,
    required ClubCardSalesMetrics metrics,
    @Default(<ClubCardSalesTariffRow>[]) List<ClubCardSalesTariffRow> tariffs,
    @Default(<ClubCardSalesMonthPoint>[]) List<ClubCardSalesMonthPoint> monthly,
  }) = _ClubCardSalesReport;

  factory ClubCardSalesReport.fromJson(Map<String, dynamic> json) =>
      _$ClubCardSalesReportFromJson(json);
}
