// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'client_progress_report.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$ClientProgressClientImpl _$$ClientProgressClientImplFromJson(
  Map<String, dynamic> json,
) => _$ClientProgressClientImpl(
  clientId: json['client_id'] as String,
  clientName: json['client_name'] as String,
  plannedLessons: (json['planned_lessons'] as num?)?.toInt() ?? 0,
  attendedLessons: (json['attended_lessons'] as num?)?.toInt() ?? 0,
  missedLessons: (json['missed_lessons'] as num?)?.toInt() ?? 0,
  attendancePercent: (json['attendance_percent'] as num?)?.toDouble() ?? 0.0,
  weightStart: (json['weight_start'] as num?)?.toDouble(),
  weightEnd: (json['weight_end'] as num?)?.toDouble(),
  weightChange: (json['weight_change'] as num?)?.toDouble(),
  waistStart: (json['waist_start'] as num?)?.toInt(),
  waistEnd: (json['waist_end'] as num?)?.toInt(),
  waistChange: (json['waist_change'] as num?)?.toInt(),
  chestStart: (json['chest_start'] as num?)?.toInt(),
  chestEnd: (json['chest_end'] as num?)?.toInt(),
  chestChange: (json['chest_change'] as num?)?.toInt(),
  hipsStart: (json['hips_start'] as num?)?.toInt(),
  hipsEnd: (json['hips_end'] as num?)?.toInt(),
  hipsChange: (json['hips_change'] as num?)?.toInt(),
  shouldersStart: (json['shoulders_start'] as num?)?.toInt(),
  shouldersEnd: (json['shoulders_end'] as num?)?.toInt(),
  shouldersChange: (json['shoulders_change'] as num?)?.toInt(),
  caloriesConsumed: (json['calories_consumed'] as num?)?.toInt() ?? 0,
  caloriesBurned: (json['calories_burned'] as num?)?.toInt() ?? 0,
  calorieBalance: (json['calorie_balance'] as num?)?.toInt() ?? 0,
);

Map<String, dynamic> _$$ClientProgressClientImplToJson(
  _$ClientProgressClientImpl instance,
) => <String, dynamic>{
  'client_id': instance.clientId,
  'client_name': instance.clientName,
  'planned_lessons': instance.plannedLessons,
  'attended_lessons': instance.attendedLessons,
  'missed_lessons': instance.missedLessons,
  'attendance_percent': instance.attendancePercent,
  'weight_start': instance.weightStart,
  'weight_end': instance.weightEnd,
  'weight_change': instance.weightChange,
  'waist_start': instance.waistStart,
  'waist_end': instance.waistEnd,
  'waist_change': instance.waistChange,
  'chest_start': instance.chestStart,
  'chest_end': instance.chestEnd,
  'chest_change': instance.chestChange,
  'hips_start': instance.hipsStart,
  'hips_end': instance.hipsEnd,
  'hips_change': instance.hipsChange,
  'shoulders_start': instance.shouldersStart,
  'shoulders_end': instance.shouldersEnd,
  'shoulders_change': instance.shouldersChange,
  'calories_consumed': instance.caloriesConsumed,
  'calories_burned': instance.caloriesBurned,
  'calorie_balance': instance.calorieBalance,
};

_$ClientProgressChartPointImpl _$$ClientProgressChartPointImplFromJson(
  Map<String, dynamic> json,
) => _$ClientProgressChartPointImpl(
  month: json['month'] as String,
  activeClients: (json['active_clients'] as num?)?.toInt() ?? 0,
  plannedLessons: (json['planned_lessons'] as num?)?.toInt() ?? 0,
  attendedLessons: (json['attended_lessons'] as num?)?.toInt() ?? 0,
  attendancePercent: (json['attendance_percent'] as num?)?.toDouble() ?? 0.0,
  caloriesConsumed: (json['calories_consumed'] as num?)?.toInt() ?? 0,
  caloriesBurned: (json['calories_burned'] as num?)?.toInt() ?? 0,
  calorieBalance: (json['calorie_balance'] as num?)?.toInt() ?? 0,
);

Map<String, dynamic> _$$ClientProgressChartPointImplToJson(
  _$ClientProgressChartPointImpl instance,
) => <String, dynamic>{
  'month': instance.month,
  'active_clients': instance.activeClients,
  'planned_lessons': instance.plannedLessons,
  'attended_lessons': instance.attendedLessons,
  'attendance_percent': instance.attendancePercent,
  'calories_consumed': instance.caloriesConsumed,
  'calories_burned': instance.caloriesBurned,
  'calorie_balance': instance.calorieBalance,
};

_$ClientProgressMetricsImpl _$$ClientProgressMetricsImplFromJson(
  Map<String, dynamic> json,
) => _$ClientProgressMetricsImpl(
  plannedLessons: (json['planned_lessons'] as num?)?.toInt() ?? 0,
  attendedLessons: (json['attended_lessons'] as num?)?.toInt() ?? 0,
  missedLessons: (json['missed_lessons'] as num?)?.toInt() ?? 0,
  attendancePercent: (json['attendance_percent'] as num?)?.toDouble() ?? 0.0,
  activeClients: (json['active_clients'] as num?)?.toInt() ?? 0,
  avgLessonsPerWeekPerClient:
      (json['avg_lessons_per_week_per_client'] as num?)?.toDouble() ?? 0.0,
  clientsWithMeasurements:
      (json['clients_with_measurements'] as num?)?.toInt() ?? 0,
  avgWeightChange: (json['avg_weight_change'] as num?)?.toDouble(),
  avgWaistChange: (json['avg_waist_change'] as num?)?.toDouble(),
  caloriesConsumed: (json['calories_consumed'] as num?)?.toInt() ?? 0,
  caloriesBurned: (json['calories_burned'] as num?)?.toInt() ?? 0,
  calorieBalance: (json['calorie_balance'] as num?)?.toInt() ?? 0,
);

Map<String, dynamic> _$$ClientProgressMetricsImplToJson(
  _$ClientProgressMetricsImpl instance,
) => <String, dynamic>{
  'planned_lessons': instance.plannedLessons,
  'attended_lessons': instance.attendedLessons,
  'missed_lessons': instance.missedLessons,
  'attendance_percent': instance.attendancePercent,
  'active_clients': instance.activeClients,
  'avg_lessons_per_week_per_client': instance.avgLessonsPerWeekPerClient,
  'clients_with_measurements': instance.clientsWithMeasurements,
  'avg_weight_change': instance.avgWeightChange,
  'avg_waist_change': instance.avgWaistChange,
  'calories_consumed': instance.caloriesConsumed,
  'calories_burned': instance.caloriesBurned,
  'calorie_balance': instance.calorieBalance,
};

_$ClientProgressReportImpl _$$ClientProgressReportImplFromJson(
  Map<String, dynamic> json,
) => _$ClientProgressReportImpl(
  periodStart: json['period_start'] as String,
  periodEnd: json['period_end'] as String,
  timezone: json['timezone'] as String,
  generatedAt: DateTime.parse(json['generated_at'] as String),
  isProvisional: json['is_provisional'] as bool? ?? false,
  canRebuild: json['can_rebuild'] as bool? ?? false,
  metrics: ClientProgressMetrics.fromJson(
    json['metrics'] as Map<String, dynamic>,
  ),
  chartData:
      (json['chart_data'] as List<dynamic>?)
          ?.map(
            (e) => ClientProgressChartPoint.fromJson(e as Map<String, dynamic>),
          )
          .toList() ??
      const <ClientProgressChartPoint>[],
  clients:
      (json['clients'] as List<dynamic>?)
          ?.map((e) => ClientProgressClient.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <ClientProgressClient>[],
);

Map<String, dynamic> _$$ClientProgressReportImplToJson(
  _$ClientProgressReportImpl instance,
) => <String, dynamic>{
  'period_start': instance.periodStart,
  'period_end': instance.periodEnd,
  'timezone': instance.timezone,
  'generated_at': instance.generatedAt.toIso8601String(),
  'is_provisional': instance.isProvisional,
  'can_rebuild': instance.canRebuild,
  'metrics': instance.metrics,
  'chart_data': instance.chartData,
  'clients': instance.clients,
};
