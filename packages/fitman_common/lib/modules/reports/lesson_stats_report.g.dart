// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'lesson_stats_report.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$LessonStatsBreakdownImpl _$$LessonStatsBreakdownImplFromJson(
  Map<String, dynamic> json,
) => _$LessonStatsBreakdownImpl(
  key: json['key'] as String,
  label: json['label'] as String,
  count: (json['count'] as num?)?.toInt() ?? 0,
  sharePercent: (json['share_percent'] as num?)?.toDouble() ?? 0.0,
);

Map<String, dynamic> _$$LessonStatsBreakdownImplToJson(
  _$LessonStatsBreakdownImpl instance,
) => <String, dynamic>{
  'key': instance.key,
  'label': instance.label,
  'count': instance.count,
  'share_percent': instance.sharePercent,
};

_$LessonStatsHeatCellImpl _$$LessonStatsHeatCellImplFromJson(
  Map<String, dynamic> json,
) => _$LessonStatsHeatCellImpl(
  weekday: (json['weekday'] as num).toInt(),
  timeSlot: (json['time_slot'] as num).toInt(),
  lessons: (json['lessons'] as num?)?.toInt() ?? 0,
);

Map<String, dynamic> _$$LessonStatsHeatCellImplToJson(
  _$LessonStatsHeatCellImpl instance,
) => <String, dynamic>{
  'weekday': instance.weekday,
  'time_slot': instance.timeSlot,
  'lessons': instance.lessons,
};

_$LessonStatsMetricsImpl _$$LessonStatsMetricsImplFromJson(
  Map<String, dynamic> json,
) => _$LessonStatsMetricsImpl(
  totalLessons: (json['total_lessons'] as num?)?.toInt() ?? 0,
  canceledLessons: (json['canceled_lessons'] as num?)?.toInt() ?? 0,
  rescheduledLessons: (json['rescheduled_lessons'] as num?)?.toInt() ?? 0,
  canceledOrRescheduledLessons:
      (json['canceled_or_rescheduled_lessons'] as num?)?.toInt() ?? 0,
  canceledOrRescheduledPercent:
      (json['canceled_or_rescheduled_percent'] as num?)?.toDouble() ?? 0.0,
  completedGroupLessons:
      (json['completed_group_lessons'] as num?)?.toInt() ?? 0,
  groupParticipants: (json['group_participants'] as num?)?.toInt() ?? 0,
  averageGroupParticipants:
      (json['average_group_participants'] as num?)?.toDouble() ?? 0.0,
);

Map<String, dynamic> _$$LessonStatsMetricsImplToJson(
  _$LessonStatsMetricsImpl instance,
) => <String, dynamic>{
  'total_lessons': instance.totalLessons,
  'canceled_lessons': instance.canceledLessons,
  'rescheduled_lessons': instance.rescheduledLessons,
  'canceled_or_rescheduled_lessons': instance.canceledOrRescheduledLessons,
  'canceled_or_rescheduled_percent': instance.canceledOrRescheduledPercent,
  'completed_group_lessons': instance.completedGroupLessons,
  'group_participants': instance.groupParticipants,
  'average_group_participants': instance.averageGroupParticipants,
};

_$LessonStatsReportImpl _$$LessonStatsReportImplFromJson(
  Map<String, dynamic> json,
) => _$LessonStatsReportImpl(
  periodStart: json['period_start'] as String,
  periodEnd: json['period_end'] as String,
  timezone: json['timezone'] as String,
  generatedAt: DateTime.parse(json['generated_at'] as String),
  isProvisional: json['is_provisional'] as bool? ?? false,
  canRebuild: json['can_rebuild'] as bool? ?? false,
  metrics: LessonStatsMetrics.fromJson(json['metrics'] as Map<String, dynamic>),
  formatDistribution:
      (json['format_distribution'] as List<dynamic>?)
          ?.map((e) => LessonStatsBreakdown.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <LessonStatsBreakdown>[],
  goalDistribution:
      (json['goal_distribution'] as List<dynamic>?)
          ?.map((e) => LessonStatsBreakdown.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <LessonStatsBreakdown>[],
  heatmap:
      (json['heatmap'] as List<dynamic>?)
          ?.map((e) => LessonStatsHeatCell.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <LessonStatsHeatCell>[],
);

Map<String, dynamic> _$$LessonStatsReportImplToJson(
  _$LessonStatsReportImpl instance,
) => <String, dynamic>{
  'period_start': instance.periodStart,
  'period_end': instance.periodEnd,
  'timezone': instance.timezone,
  'generated_at': instance.generatedAt.toIso8601String(),
  'is_provisional': instance.isProvisional,
  'can_rebuild': instance.canRebuild,
  'metrics': instance.metrics,
  'format_distribution': instance.formatDistribution,
  'goal_distribution': instance.goalDistribution,
  'heatmap': instance.heatmap,
};
