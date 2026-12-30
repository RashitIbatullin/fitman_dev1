// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'service_sales_report.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$ServiceSalesRowImpl _$$ServiceSalesRowImplFromJson(
  Map<String, dynamic> json,
) => _$ServiceSalesRowImpl(
  serviceId: json['service_id'] as String,
  serviceName: json['service_name'] as String,
  serviceType: json['service_type'] as String? ?? 'Прочие услуги',
  soldCount: (json['sold_count'] as num?)?.toInt() ?? 0,
  paidCount: (json['paid_count'] as num?)?.toInt() ?? 0,
  revenue: (json['revenue'] as num?)?.toDouble() ?? 0.0,
  totalUses: (json['total_uses'] as num?)?.toInt() ?? 0,
  usedUses: (json['used_uses'] as num?)?.toInt() ?? 0,
  remainingUses: (json['remaining_uses'] as num?)?.toInt() ?? 0,
  utilizationPercent: (json['utilization_percent'] as num?)?.toDouble() ?? 0.0,
  sharePercent: (json['share_percent'] as num?)?.toDouble() ?? 0.0,
);

Map<String, dynamic> _$$ServiceSalesRowImplToJson(
  _$ServiceSalesRowImpl instance,
) => <String, dynamic>{
  'service_id': instance.serviceId,
  'service_name': instance.serviceName,
  'service_type': instance.serviceType,
  'sold_count': instance.soldCount,
  'paid_count': instance.paidCount,
  'revenue': instance.revenue,
  'total_uses': instance.totalUses,
  'used_uses': instance.usedUses,
  'remaining_uses': instance.remainingUses,
  'utilization_percent': instance.utilizationPercent,
  'share_percent': instance.sharePercent,
};

_$ServiceSalesMetricsImpl _$$ServiceSalesMetricsImplFromJson(
  Map<String, dynamic> json,
) => _$ServiceSalesMetricsImpl(
  totalSold: (json['total_sold'] as num?)?.toInt() ?? 0,
  totalPaid: (json['total_paid'] as num?)?.toInt() ?? 0,
  totalRevenue: (json['total_revenue'] as num?)?.toDouble() ?? 0.0,
  averagePrice: (json['average_price'] as num?)?.toDouble() ?? 0.0,
  totalUses: (json['total_uses'] as num?)?.toInt() ?? 0,
  usedUses: (json['used_uses'] as num?)?.toInt() ?? 0,
  remainingUses: (json['remaining_uses'] as num?)?.toInt() ?? 0,
  utilizationPercent: (json['utilization_percent'] as num?)?.toDouble() ?? 0.0,
);

Map<String, dynamic> _$$ServiceSalesMetricsImplToJson(
  _$ServiceSalesMetricsImpl instance,
) => <String, dynamic>{
  'total_sold': instance.totalSold,
  'total_paid': instance.totalPaid,
  'total_revenue': instance.totalRevenue,
  'average_price': instance.averagePrice,
  'total_uses': instance.totalUses,
  'used_uses': instance.usedUses,
  'remaining_uses': instance.remainingUses,
  'utilization_percent': instance.utilizationPercent,
};

_$ServiceSalesReportImpl _$$ServiceSalesReportImplFromJson(
  Map<String, dynamic> json,
) => _$ServiceSalesReportImpl(
  periodStart: json['period_start'] as String,
  periodEnd: json['period_end'] as String,
  timezone: json['timezone'] as String,
  generatedAt: DateTime.parse(json['generated_at'] as String),
  isProvisional: json['is_provisional'] as bool? ?? false,
  canRebuild: json['can_rebuild'] as bool? ?? false,
  metrics: ServiceSalesMetrics.fromJson(
    json['metrics'] as Map<String, dynamic>,
  ),
  services:
      (json['services'] as List<dynamic>?)
          ?.map((e) => ServiceSalesRow.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <ServiceSalesRow>[],
);

Map<String, dynamic> _$$ServiceSalesReportImplToJson(
  _$ServiceSalesReportImpl instance,
) => <String, dynamic>{
  'period_start': instance.periodStart,
  'period_end': instance.periodEnd,
  'timezone': instance.timezone,
  'generated_at': instance.generatedAt.toIso8601String(),
  'is_provisional': instance.isProvisional,
  'can_rebuild': instance.canRebuild,
  'metrics': instance.metrics,
  'services': instance.services,
};
