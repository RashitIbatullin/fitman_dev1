// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'maintenance_report.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$MaintenanceTypeRowImpl _$$MaintenanceTypeRowImplFromJson(
  Map<String, dynamic> json,
) => _$MaintenanceTypeRowImpl(
  typeId: json['type_id'] as String,
  typeName: json['type_name'] as String,
  maintenanceCount: (json['maintenance_count'] as num?)?.toInt() ?? 0,
  completedCount: (json['completed_count'] as num?)?.toInt() ?? 0,
  actualHours: (json['actual_hours'] as num?)?.toDouble() ?? 0.0,
  standardHours: (json['standard_hours'] as num?)?.toDouble() ?? 0.0,
  downtimeHours: (json['downtime_hours'] as num?)?.toDouble() ?? 0.0,
);

Map<String, dynamic> _$$MaintenanceTypeRowImplToJson(
  _$MaintenanceTypeRowImpl instance,
) => <String, dynamic>{
  'type_id': instance.typeId,
  'type_name': instance.typeName,
  'maintenance_count': instance.maintenanceCount,
  'completed_count': instance.completedCount,
  'actual_hours': instance.actualHours,
  'standard_hours': instance.standardHours,
  'downtime_hours': instance.downtimeHours,
};

_$MaintenanceMetricsImpl _$$MaintenanceMetricsImplFromJson(
  Map<String, dynamic> json,
) => _$MaintenanceMetricsImpl(
  totalCount: (json['total_count'] as num?)?.toInt() ?? 0,
  completedCount: (json['completed_count'] as num?)?.toInt() ?? 0,
  actualHours: (json['actual_hours'] as num?)?.toDouble() ?? 0.0,
  standardHours: (json['standard_hours'] as num?)?.toDouble() ?? 0.0,
  downtimeHours: (json['downtime_hours'] as num?)?.toDouble() ?? 0.0,
);

Map<String, dynamic> _$$MaintenanceMetricsImplToJson(
  _$MaintenanceMetricsImpl instance,
) => <String, dynamic>{
  'total_count': instance.totalCount,
  'completed_count': instance.completedCount,
  'actual_hours': instance.actualHours,
  'standard_hours': instance.standardHours,
  'downtime_hours': instance.downtimeHours,
};

_$MaintenanceReportImpl _$$MaintenanceReportImplFromJson(
  Map<String, dynamic> json,
) => _$MaintenanceReportImpl(
  periodStart: json['period_start'] as String,
  periodEnd: json['period_end'] as String,
  timezone: json['timezone'] as String,
  generatedAt: DateTime.parse(json['generated_at'] as String),
  isProvisional: json['is_provisional'] as bool? ?? false,
  canRebuild: json['can_rebuild'] as bool? ?? false,
  metrics: MaintenanceMetrics.fromJson(json['metrics'] as Map<String, dynamic>),
  types:
      (json['types'] as List<dynamic>?)
          ?.map((e) => MaintenanceTypeRow.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <MaintenanceTypeRow>[],
);

Map<String, dynamic> _$$MaintenanceReportImplToJson(
  _$MaintenanceReportImpl instance,
) => <String, dynamic>{
  'period_start': instance.periodStart,
  'period_end': instance.periodEnd,
  'timezone': instance.timezone,
  'generated_at': instance.generatedAt.toIso8601String(),
  'is_provisional': instance.isProvisional,
  'can_rebuild': instance.canRebuild,
  'metrics': instance.metrics,
  'types': instance.types,
};
