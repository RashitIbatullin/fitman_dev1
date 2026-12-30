import 'package:freezed_annotation/freezed_annotation.dart';

part 'service_sales_report.freezed.dart';
part 'service_sales_report.g.dart';

/// Строка услуги/пакета в отчёте продаж.
@freezed
class ServiceSalesRow with _$ServiceSalesRow {
  const factory ServiceSalesRow({
    required String serviceId,
    required String serviceName,
    @Default('Прочие услуги') String serviceType,
    @Default(0) int soldCount,
    @Default(0) int paidCount,
    @Default(0.0) double revenue,
    @Default(0) int totalUses,
    @Default(0) int usedUses,
    @Default(0) int remainingUses,
    @Default(0.0) double utilizationPercent,
    @Default(0.0) double sharePercent,
  }) = _ServiceSalesRow;

  factory ServiceSalesRow.fromJson(Map<String, dynamic> json) =>
      _$ServiceSalesRowFromJson(json);
}

/// Итоги отчёта «Услуги и пакеты».
@freezed
class ServiceSalesMetrics with _$ServiceSalesMetrics {
  const factory ServiceSalesMetrics({
    @Default(0) int totalSold,
    @Default(0) int totalPaid,
    @Default(0.0) double totalRevenue,
    @Default(0.0) double averagePrice,
    @Default(0) int totalUses,
    @Default(0) int usedUses,
    @Default(0) int remainingUses,
    @Default(0.0) double utilizationPercent,
  }) = _ServiceSalesMetrics;

  factory ServiceSalesMetrics.fromJson(Map<String, dynamic> json) =>
      _$ServiceSalesMetricsFromJson(json);
}

/// Ответ API отчёта «Услуги и пакеты».
@freezed
class ServiceSalesReport with _$ServiceSalesReport {
  const factory ServiceSalesReport({
    required String periodStart,
    required String periodEnd,
    required String timezone,
    required DateTime generatedAt,
    @Default(false) bool isProvisional,
    @Default(false) bool canRebuild,
    required ServiceSalesMetrics metrics,
    @Default(<ServiceSalesRow>[]) List<ServiceSalesRow> services,
  }) = _ServiceSalesReport;

  factory ServiceSalesReport.fromJson(Map<String, dynamic> json) =>
      _$ServiceSalesReportFromJson(json);
}
