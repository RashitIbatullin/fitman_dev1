// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'client_dynamics_report.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$ClientDynamicsMonthImpl _$$ClientDynamicsMonthImplFromJson(
  Map<String, dynamic> json,
) => _$ClientDynamicsMonthImpl(
  month: json['month'] as String,
  newClients: (json['new_clients'] as num?)?.toInt() ?? 0,
  activeClients: (json['active_clients'] as num?)?.toInt() ?? 0,
  churnedClients: (json['churned_clients'] as num?)?.toInt() ?? 0,
  totalClientsEnd: (json['total_clients_end'] as num?)?.toInt() ?? 0,
);

Map<String, dynamic> _$$ClientDynamicsMonthImplToJson(
  _$ClientDynamicsMonthImpl instance,
) => <String, dynamic>{
  'month': instance.month,
  'new_clients': instance.newClients,
  'active_clients': instance.activeClients,
  'churned_clients': instance.churnedClients,
  'total_clients_end': instance.totalClientsEnd,
};

_$ClientDynamicsMetricsImpl _$$ClientDynamicsMetricsImplFromJson(
  Map<String, dynamic> json,
) => _$ClientDynamicsMetricsImpl(
  newClients: (json['new_clients'] as num?)?.toInt() ?? 0,
  activeClients: (json['active_clients'] as num?)?.toInt() ?? 0,
  churnedClients: (json['churned_clients'] as num?)?.toInt() ?? 0,
  totalClientsEnd: (json['total_clients_end'] as num?)?.toInt() ?? 0,
);

Map<String, dynamic> _$$ClientDynamicsMetricsImplToJson(
  _$ClientDynamicsMetricsImpl instance,
) => <String, dynamic>{
  'new_clients': instance.newClients,
  'active_clients': instance.activeClients,
  'churned_clients': instance.churnedClients,
  'total_clients_end': instance.totalClientsEnd,
};

_$ClientDynamicsReportImpl _$$ClientDynamicsReportImplFromJson(
  Map<String, dynamic> json,
) => _$ClientDynamicsReportImpl(
  periodStart: json['period_start'] as String,
  periodEnd: json['period_end'] as String,
  timezone: json['timezone'] as String,
  churnDays: (json['churn_days'] as num).toInt(),
  generatedAt: DateTime.parse(json['generated_at'] as String),
  isProvisional: json['is_provisional'] as bool? ?? false,
  canRebuild: json['can_rebuild'] as bool? ?? false,
  metrics: ClientDynamicsMetrics.fromJson(
    json['metrics'] as Map<String, dynamic>,
  ),
  chartData:
      (json['chart_data'] as List<dynamic>?)
          ?.map((e) => ClientDynamicsMonth.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <ClientDynamicsMonth>[],
);

Map<String, dynamic> _$$ClientDynamicsReportImplToJson(
  _$ClientDynamicsReportImpl instance,
) => <String, dynamic>{
  'period_start': instance.periodStart,
  'period_end': instance.periodEnd,
  'timezone': instance.timezone,
  'churn_days': instance.churnDays,
  'generated_at': instance.generatedAt.toIso8601String(),
  'is_provisional': instance.isProvisional,
  'can_rebuild': instance.canRebuild,
  'metrics': instance.metrics,
  'chart_data': instance.chartData,
};
