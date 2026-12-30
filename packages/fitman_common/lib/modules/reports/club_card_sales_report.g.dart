// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'club_card_sales_report.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$ClubCardSalesTariffRowImpl _$$ClubCardSalesTariffRowImplFromJson(
  Map<String, dynamic> json,
) => _$ClubCardSalesTariffRowImpl(
  tariffId: json['tariff_id'] as String,
  tariffName: json['tariff_name'] as String,
  soldCount: (json['sold_count'] as num?)?.toInt() ?? 0,
  paidCount: (json['paid_count'] as num?)?.toInt() ?? 0,
  revenue: (json['revenue'] as num?)?.toDouble() ?? 0.0,
  sharePercent: (json['share_percent'] as num?)?.toDouble() ?? 0.0,
);

Map<String, dynamic> _$$ClubCardSalesTariffRowImplToJson(
  _$ClubCardSalesTariffRowImpl instance,
) => <String, dynamic>{
  'tariff_id': instance.tariffId,
  'tariff_name': instance.tariffName,
  'sold_count': instance.soldCount,
  'paid_count': instance.paidCount,
  'revenue': instance.revenue,
  'share_percent': instance.sharePercent,
};

_$ClubCardSalesMonthPointImpl _$$ClubCardSalesMonthPointImplFromJson(
  Map<String, dynamic> json,
) => _$ClubCardSalesMonthPointImpl(
  month: json['month'] as String,
  soldCount: (json['sold_count'] as num?)?.toInt() ?? 0,
  paidCount: (json['paid_count'] as num?)?.toInt() ?? 0,
  revenue: (json['revenue'] as num?)?.toDouble() ?? 0.0,
);

Map<String, dynamic> _$$ClubCardSalesMonthPointImplToJson(
  _$ClubCardSalesMonthPointImpl instance,
) => <String, dynamic>{
  'month': instance.month,
  'sold_count': instance.soldCount,
  'paid_count': instance.paidCount,
  'revenue': instance.revenue,
};

_$ClubCardSalesMetricsImpl _$$ClubCardSalesMetricsImplFromJson(
  Map<String, dynamic> json,
) => _$ClubCardSalesMetricsImpl(
  totalSold: (json['total_sold'] as num?)?.toInt() ?? 0,
  totalPaid: (json['total_paid'] as num?)?.toInt() ?? 0,
  totalRevenue: (json['total_revenue'] as num?)?.toDouble() ?? 0.0,
  averagePrice: (json['average_price'] as num?)?.toDouble() ?? 0.0,
);

Map<String, dynamic> _$$ClubCardSalesMetricsImplToJson(
  _$ClubCardSalesMetricsImpl instance,
) => <String, dynamic>{
  'total_sold': instance.totalSold,
  'total_paid': instance.totalPaid,
  'total_revenue': instance.totalRevenue,
  'average_price': instance.averagePrice,
};

_$ClubCardSalesReportImpl _$$ClubCardSalesReportImplFromJson(
  Map<String, dynamic> json,
) => _$ClubCardSalesReportImpl(
  periodStart: json['period_start'] as String,
  periodEnd: json['period_end'] as String,
  timezone: json['timezone'] as String,
  generatedAt: DateTime.parse(json['generated_at'] as String),
  isProvisional: json['is_provisional'] as bool? ?? false,
  canRebuild: json['can_rebuild'] as bool? ?? false,
  metrics: ClubCardSalesMetrics.fromJson(
    json['metrics'] as Map<String, dynamic>,
  ),
  tariffs:
      (json['tariffs'] as List<dynamic>?)
          ?.map(
            (e) => ClubCardSalesTariffRow.fromJson(e as Map<String, dynamic>),
          )
          .toList() ??
      const <ClubCardSalesTariffRow>[],
  monthly:
      (json['monthly'] as List<dynamic>?)
          ?.map(
            (e) => ClubCardSalesMonthPoint.fromJson(e as Map<String, dynamic>),
          )
          .toList() ??
      const <ClubCardSalesMonthPoint>[],
);

Map<String, dynamic> _$$ClubCardSalesReportImplToJson(
  _$ClubCardSalesReportImpl instance,
) => <String, dynamic>{
  'period_start': instance.periodStart,
  'period_end': instance.periodEnd,
  'timezone': instance.timezone,
  'generated_at': instance.generatedAt.toIso8601String(),
  'is_provisional': instance.isProvisional,
  'can_rebuild': instance.canRebuild,
  'metrics': instance.metrics,
  'tariffs': instance.tariffs,
  'monthly': instance.monthly,
};
