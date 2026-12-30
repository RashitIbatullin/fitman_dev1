import 'package:freezed_annotation/freezed_annotation.dart';

part 'client_dynamics_report.freezed.dart';
part 'client_dynamics_report.g.dart';

/// Точка графика отчёта «Динамика клиентской базы» за месяц.
@freezed
class ClientDynamicsMonth with _$ClientDynamicsMonth {
  const factory ClientDynamicsMonth({
    /// Месяц в формате `YYYY-MM`.
    required String month,
    @Default(0) int newClients,
    @Default(0) int activeClients,
    @Default(0) int churnedClients,
    @Default(0) int totalClientsEnd,
  }) = _ClientDynamicsMonth;

  factory ClientDynamicsMonth.fromJson(Map<String, dynamic> json) =>
      _$ClientDynamicsMonthFromJson(json);
}

/// Итоги отчёта «Динамика клиентской базы» за выбранный период.
@freezed
class ClientDynamicsMetrics with _$ClientDynamicsMetrics {
  const factory ClientDynamicsMetrics({
    @Default(0) int newClients,
    @Default(0) int activeClients,
    @Default(0) int churnedClients,
    @Default(0) int totalClientsEnd,
  }) = _ClientDynamicsMetrics;

  factory ClientDynamicsMetrics.fromJson(Map<String, dynamic> json) =>
      _$ClientDynamicsMetricsFromJson(json);
}

/// Ответ API отчёта «Динамика клиентской базы».
@freezed
class ClientDynamicsReport with _$ClientDynamicsReport {
  const factory ClientDynamicsReport({
    required String periodStart,
    required String periodEnd,
    required String timezone,
    required int churnDays,
    required DateTime generatedAt,
    @Default(false) bool isProvisional,
    @Default(false) bool canRebuild,
    required ClientDynamicsMetrics metrics,
    @Default(<ClientDynamicsMonth>[]) List<ClientDynamicsMonth> chartData,
  }) = _ClientDynamicsReport;

  factory ClientDynamicsReport.fromJson(Map<String, dynamic> json) =>
      _$ClientDynamicsReportFromJson(json);
}
