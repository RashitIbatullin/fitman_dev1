// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'revenue_report.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$RevenueBreakdownImpl _$$RevenueBreakdownImplFromJson(
  Map<String, dynamic> json,
) => _$RevenueBreakdownImpl(
  key: json['key'] as String,
  label: json['label'] as String,
  amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
  count: (json['count'] as num?)?.toInt() ?? 0,
  sharePercent: (json['share_percent'] as num?)?.toDouble() ?? 0.0,
);

Map<String, dynamic> _$$RevenueBreakdownImplToJson(
  _$RevenueBreakdownImpl instance,
) => <String, dynamic>{
  'key': instance.key,
  'label': instance.label,
  'amount': instance.amount,
  'count': instance.count,
  'share_percent': instance.sharePercent,
};

_$RevenueMonthPointImpl _$$RevenueMonthPointImplFromJson(
  Map<String, dynamic> json,
) => _$RevenueMonthPointImpl(
  month: json['month'] as String,
  serviceRevenue: (json['service_revenue'] as num?)?.toDouble() ?? 0.0,
  clubCardRevenue: (json['club_card_revenue'] as num?)?.toDouble() ?? 0.0,
  totalRevenue: (json['total_revenue'] as num?)?.toDouble() ?? 0.0,
  paidSalesCount: (json['paid_sales_count'] as num?)?.toInt() ?? 0,
);

Map<String, dynamic> _$$RevenueMonthPointImplToJson(
  _$RevenueMonthPointImpl instance,
) => <String, dynamic>{
  'month': instance.month,
  'service_revenue': instance.serviceRevenue,
  'club_card_revenue': instance.clubCardRevenue,
  'total_revenue': instance.totalRevenue,
  'paid_sales_count': instance.paidSalesCount,
};

_$RevenueMetricsImpl _$$RevenueMetricsImplFromJson(Map<String, dynamic> json) =>
    _$RevenueMetricsImpl(
      totalRevenue: (json['total_revenue'] as num?)?.toDouble() ?? 0.0,
      serviceRevenue: (json['service_revenue'] as num?)?.toDouble() ?? 0.0,
      clubCardRevenue: (json['club_card_revenue'] as num?)?.toDouble() ?? 0.0,
      paidSalesCount: (json['paid_sales_count'] as num?)?.toInt() ?? 0,
      serviceSalesCount: (json['service_sales_count'] as num?)?.toInt() ?? 0,
      clubCardSalesCount: (json['club_card_sales_count'] as num?)?.toInt() ?? 0,
      averageCheck: (json['average_check'] as num?)?.toDouble() ?? 0.0,
      previousPeriodRevenue:
          (json['previous_period_revenue'] as num?)?.toDouble() ?? 0.0,
      revenueGrowthPercent: (json['revenue_growth_percent'] as num?)
          ?.toDouble(),
    );

Map<String, dynamic> _$$RevenueMetricsImplToJson(
  _$RevenueMetricsImpl instance,
) => <String, dynamic>{
  'total_revenue': instance.totalRevenue,
  'service_revenue': instance.serviceRevenue,
  'club_card_revenue': instance.clubCardRevenue,
  'paid_sales_count': instance.paidSalesCount,
  'service_sales_count': instance.serviceSalesCount,
  'club_card_sales_count': instance.clubCardSalesCount,
  'average_check': instance.averageCheck,
  'previous_period_revenue': instance.previousPeriodRevenue,
  'revenue_growth_percent': instance.revenueGrowthPercent,
};

_$RevenueReportImpl _$$RevenueReportImplFromJson(Map<String, dynamic> json) =>
    _$RevenueReportImpl(
      periodStart: json['period_start'] as String,
      periodEnd: json['period_end'] as String,
      timezone: json['timezone'] as String,
      generatedAt: DateTime.parse(json['generated_at'] as String),
      isProvisional: json['is_provisional'] as bool? ?? false,
      canRebuild: json['can_rebuild'] as bool? ?? false,
      metrics: RevenueMetrics.fromJson(json['metrics'] as Map<String, dynamic>),
      breakdown:
          (json['breakdown'] as List<dynamic>?)
              ?.map((e) => RevenueBreakdown.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const <RevenueBreakdown>[],
      monthly:
          (json['monthly'] as List<dynamic>?)
              ?.map(
                (e) => RevenueMonthPoint.fromJson(e as Map<String, dynamic>),
              )
              .toList() ??
          const <RevenueMonthPoint>[],
    );

Map<String, dynamic> _$$RevenueReportImplToJson(_$RevenueReportImpl instance) =>
    <String, dynamic>{
      'period_start': instance.periodStart,
      'period_end': instance.periodEnd,
      'timezone': instance.timezone,
      'generated_at': instance.generatedAt.toIso8601String(),
      'is_provisional': instance.isProvisional,
      'can_rebuild': instance.canRebuild,
      'metrics': instance.metrics,
      'breakdown': instance.breakdown,
      'monthly': instance.monthly,
    };
