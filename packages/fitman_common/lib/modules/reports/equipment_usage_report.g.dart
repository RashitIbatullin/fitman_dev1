// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'equipment_usage_report.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$EquipmentUsageTypeRowImpl _$$EquipmentUsageTypeRowImplFromJson(
  Map<String, dynamic> json,
) => _$EquipmentUsageTypeRowImpl(
  typeId: json['type_id'] as String,
  typeName: json['type_name'] as String,
  itemsCount: (json['items_count'] as num?)?.toInt() ?? 0,
  bookableCount: (json['bookable_count'] as num?)?.toInt() ?? 0,
  usageHours: (json['usage_hours'] as num?)?.toInt() ?? 0,
  averageCondition: (json['average_condition'] as num?)?.toDouble() ?? 0.0,
  bookingCount: (json['booking_count'] as num?)?.toInt() ?? 0,
  bookingHours: (json['booking_hours'] as num?)?.toDouble() ?? 0.0,
  maintenanceCount: (json['maintenance_count'] as num?)?.toInt() ?? 0,
  maintenanceHours: (json['maintenance_hours'] as num?)?.toDouble() ?? 0.0,
);

Map<String, dynamic> _$$EquipmentUsageTypeRowImplToJson(
  _$EquipmentUsageTypeRowImpl instance,
) => <String, dynamic>{
  'type_id': instance.typeId,
  'type_name': instance.typeName,
  'items_count': instance.itemsCount,
  'bookable_count': instance.bookableCount,
  'usage_hours': instance.usageHours,
  'average_condition': instance.averageCondition,
  'booking_count': instance.bookingCount,
  'booking_hours': instance.bookingHours,
  'maintenance_count': instance.maintenanceCount,
  'maintenance_hours': instance.maintenanceHours,
};

_$EquipmentUsageMetricsImpl _$$EquipmentUsageMetricsImplFromJson(
  Map<String, dynamic> json,
) => _$EquipmentUsageMetricsImpl(
  totalTypes: (json['total_types'] as num?)?.toInt() ?? 0,
  totalItems: (json['total_items'] as num?)?.toInt() ?? 0,
  totalBookable: (json['total_bookable'] as num?)?.toInt() ?? 0,
  totalUsageHours: (json['total_usage_hours'] as num?)?.toInt() ?? 0,
  averageCondition: (json['average_condition'] as num?)?.toDouble() ?? 0.0,
  totalBookingCount: (json['total_booking_count'] as num?)?.toInt() ?? 0,
  totalBookingHours: (json['total_booking_hours'] as num?)?.toDouble() ?? 0.0,
  totalMaintenanceCount:
      (json['total_maintenance_count'] as num?)?.toInt() ?? 0,
  totalMaintenanceHours:
      (json['total_maintenance_hours'] as num?)?.toDouble() ?? 0.0,
);

Map<String, dynamic> _$$EquipmentUsageMetricsImplToJson(
  _$EquipmentUsageMetricsImpl instance,
) => <String, dynamic>{
  'total_types': instance.totalTypes,
  'total_items': instance.totalItems,
  'total_bookable': instance.totalBookable,
  'total_usage_hours': instance.totalUsageHours,
  'average_condition': instance.averageCondition,
  'total_booking_count': instance.totalBookingCount,
  'total_booking_hours': instance.totalBookingHours,
  'total_maintenance_count': instance.totalMaintenanceCount,
  'total_maintenance_hours': instance.totalMaintenanceHours,
};

_$EquipmentUsageReportImpl _$$EquipmentUsageReportImplFromJson(
  Map<String, dynamic> json,
) => _$EquipmentUsageReportImpl(
  periodStart: json['period_start'] as String,
  periodEnd: json['period_end'] as String,
  timezone: json['timezone'] as String,
  generatedAt: DateTime.parse(json['generated_at'] as String),
  isProvisional: json['is_provisional'] as bool? ?? false,
  canRebuild: json['can_rebuild'] as bool? ?? false,
  metrics: EquipmentUsageMetrics.fromJson(
    json['metrics'] as Map<String, dynamic>,
  ),
  types:
      (json['types'] as List<dynamic>?)
          ?.map(
            (e) => EquipmentUsageTypeRow.fromJson(e as Map<String, dynamic>),
          )
          .toList() ??
      const <EquipmentUsageTypeRow>[],
);

Map<String, dynamic> _$$EquipmentUsageReportImplToJson(
  _$EquipmentUsageReportImpl instance,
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
