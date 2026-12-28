// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'trainer_load_report.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$TrainerLoadRowImpl _$$TrainerLoadRowImplFromJson(Map<String, dynamic> json) =>
    _$TrainerLoadRowImpl(
      trainerId: json['trainer_id'] as String,
      trainerName: json['trainer_name'] as String,
      archived: json['archived'] as bool? ?? false,
      completedLessons: (json['completed_lessons'] as num?)?.toInt() ?? 0,
      completedMinutes: (json['completed_minutes'] as num?)?.toInt() ?? 0,
      plannedLessons: (json['planned_lessons'] as num?)?.toInt() ?? 0,
      cancelledLessons: (json['cancelled_lessons'] as num?)?.toInt() ?? 0,
      individualLessons: (json['individual_lessons'] as num?)?.toInt() ?? 0,
      groupLessons: (json['group_lessons'] as num?)?.toInt() ?? 0,
      clientsStart: (json['clients_start'] as num?)?.toInt() ?? 0,
      clientsEnd: (json['clients_end'] as num?)?.toInt() ?? 0,
      activeClients: (json['active_clients'] as num?)?.toInt() ?? 0,
      serviceRevenue: (json['service_revenue'] as num?)?.toDouble() ?? 0.0,
      clubCardRevenue: (json['club_card_revenue'] as num?)?.toDouble() ?? 0.0,
      totalRevenue: (json['total_revenue'] as num?)?.toDouble() ?? 0.0,
      avgRevenuePerClient:
          (json['avg_revenue_per_client'] as num?)?.toDouble() ?? 0.0,
    );

Map<String, dynamic> _$$TrainerLoadRowImplToJson(
  _$TrainerLoadRowImpl instance,
) => <String, dynamic>{
  'trainer_id': instance.trainerId,
  'trainer_name': instance.trainerName,
  'archived': instance.archived,
  'completed_lessons': instance.completedLessons,
  'completed_minutes': instance.completedMinutes,
  'planned_lessons': instance.plannedLessons,
  'cancelled_lessons': instance.cancelledLessons,
  'individual_lessons': instance.individualLessons,
  'group_lessons': instance.groupLessons,
  'clients_start': instance.clientsStart,
  'clients_end': instance.clientsEnd,
  'active_clients': instance.activeClients,
  'service_revenue': instance.serviceRevenue,
  'club_card_revenue': instance.clubCardRevenue,
  'total_revenue': instance.totalRevenue,
  'avg_revenue_per_client': instance.avgRevenuePerClient,
};

_$TrainerLoadTotalsImpl _$$TrainerLoadTotalsImplFromJson(
  Map<String, dynamic> json,
) => _$TrainerLoadTotalsImpl(
  trainers: (json['trainers'] as num?)?.toInt() ?? 0,
  completedLessons: (json['completed_lessons'] as num?)?.toInt() ?? 0,
  completedMinutes: (json['completed_minutes'] as num?)?.toInt() ?? 0,
  plannedLessons: (json['planned_lessons'] as num?)?.toInt() ?? 0,
  cancelledLessons: (json['cancelled_lessons'] as num?)?.toInt() ?? 0,
  individualLessons: (json['individual_lessons'] as num?)?.toInt() ?? 0,
  groupLessons: (json['group_lessons'] as num?)?.toInt() ?? 0,
  clientsStart: (json['clients_start'] as num?)?.toInt() ?? 0,
  clientsEnd: (json['clients_end'] as num?)?.toInt() ?? 0,
  activeClients: (json['active_clients'] as num?)?.toInt() ?? 0,
  serviceRevenue: (json['service_revenue'] as num?)?.toDouble() ?? 0.0,
  clubCardRevenue: (json['club_card_revenue'] as num?)?.toDouble() ?? 0.0,
  totalRevenue: (json['total_revenue'] as num?)?.toDouble() ?? 0.0,
  avgRevenuePerClient:
      (json['avg_revenue_per_client'] as num?)?.toDouble() ?? 0.0,
);

Map<String, dynamic> _$$TrainerLoadTotalsImplToJson(
  _$TrainerLoadTotalsImpl instance,
) => <String, dynamic>{
  'trainers': instance.trainers,
  'completed_lessons': instance.completedLessons,
  'completed_minutes': instance.completedMinutes,
  'planned_lessons': instance.plannedLessons,
  'cancelled_lessons': instance.cancelledLessons,
  'individual_lessons': instance.individualLessons,
  'group_lessons': instance.groupLessons,
  'clients_start': instance.clientsStart,
  'clients_end': instance.clientsEnd,
  'active_clients': instance.activeClients,
  'service_revenue': instance.serviceRevenue,
  'club_card_revenue': instance.clubCardRevenue,
  'total_revenue': instance.totalRevenue,
  'avg_revenue_per_client': instance.avgRevenuePerClient,
};

_$TrainerLoadReportImpl _$$TrainerLoadReportImplFromJson(
  Map<String, dynamic> json,
) => _$TrainerLoadReportImpl(
  month: json['month'] as String,
  periodStart: json['period_start'] as String,
  periodEnd: json['period_end'] as String,
  timezone: json['timezone'] as String,
  generatedAt: DateTime.parse(json['generated_at'] as String),
  generatedBy: json['generated_by'] as String?,
  isProvisional: json['is_provisional'] as bool? ?? false,
  canRebuild: json['can_rebuild'] as bool? ?? false,
  rows:
      (json['rows'] as List<dynamic>?)
          ?.map((e) => TrainerLoadRow.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <TrainerLoadRow>[],
  totals: TrainerLoadTotals.fromJson(json['totals'] as Map<String, dynamic>),
);

Map<String, dynamic> _$$TrainerLoadReportImplToJson(
  _$TrainerLoadReportImpl instance,
) => <String, dynamic>{
  'month': instance.month,
  'period_start': instance.periodStart,
  'period_end': instance.periodEnd,
  'timezone': instance.timezone,
  'generated_at': instance.generatedAt.toIso8601String(),
  'generated_by': instance.generatedBy,
  'is_provisional': instance.isProvisional,
  'can_rebuild': instance.canRebuild,
  'rows': instance.rows,
  'totals': instance.totals,
};
