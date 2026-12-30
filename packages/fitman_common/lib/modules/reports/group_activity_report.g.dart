// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'group_activity_report.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$GroupActivityRowImpl _$$GroupActivityRowImplFromJson(
  Map<String, dynamic> json,
) => _$GroupActivityRowImpl(
  groupId: json['group_id'] as String,
  groupName: json['group_name'] as String,
  maxParticipants: (json['max_participants'] as num?)?.toInt() ?? 0,
  membersCount: (json['members_count'] as num?)?.toInt() ?? 0,
  joinedCount: (json['joined_count'] as num?)?.toInt() ?? 0,
  leftCount: (json['left_count'] as num?)?.toInt() ?? 0,
  lessonCount: (json['lesson_count'] as num?)?.toInt() ?? 0,
  completedLessons: (json['completed_lessons'] as num?)?.toInt() ?? 0,
  attendedCount: (json['attended_count'] as num?)?.toInt() ?? 0,
  fillPercent: (json['fill_percent'] as num?)?.toDouble() ?? 0.0,
  attendancePercent: (json['attendance_percent'] as num?)?.toDouble() ?? 0.0,
);

Map<String, dynamic> _$$GroupActivityRowImplToJson(
  _$GroupActivityRowImpl instance,
) => <String, dynamic>{
  'group_id': instance.groupId,
  'group_name': instance.groupName,
  'max_participants': instance.maxParticipants,
  'members_count': instance.membersCount,
  'joined_count': instance.joinedCount,
  'left_count': instance.leftCount,
  'lesson_count': instance.lessonCount,
  'completed_lessons': instance.completedLessons,
  'attended_count': instance.attendedCount,
  'fill_percent': instance.fillPercent,
  'attendance_percent': instance.attendancePercent,
};

_$GroupActivityMetricsImpl _$$GroupActivityMetricsImplFromJson(
  Map<String, dynamic> json,
) => _$GroupActivityMetricsImpl(
  totalGroups: (json['total_groups'] as num?)?.toInt() ?? 0,
  totalMembers: (json['total_members'] as num?)?.toInt() ?? 0,
  totalSeats: (json['total_seats'] as num?)?.toInt() ?? 0,
  averageFillPercent: (json['average_fill_percent'] as num?)?.toDouble() ?? 0.0,
  totalLessons: (json['total_lessons'] as num?)?.toInt() ?? 0,
  completedLessons: (json['completed_lessons'] as num?)?.toInt() ?? 0,
  attendedCount: (json['attended_count'] as num?)?.toInt() ?? 0,
  attendancePercent: (json['attendance_percent'] as num?)?.toDouble() ?? 0.0,
);

Map<String, dynamic> _$$GroupActivityMetricsImplToJson(
  _$GroupActivityMetricsImpl instance,
) => <String, dynamic>{
  'total_groups': instance.totalGroups,
  'total_members': instance.totalMembers,
  'total_seats': instance.totalSeats,
  'average_fill_percent': instance.averageFillPercent,
  'total_lessons': instance.totalLessons,
  'completed_lessons': instance.completedLessons,
  'attended_count': instance.attendedCount,
  'attendance_percent': instance.attendancePercent,
};

_$GroupActivityReportImpl _$$GroupActivityReportImplFromJson(
  Map<String, dynamic> json,
) => _$GroupActivityReportImpl(
  periodStart: json['period_start'] as String,
  periodEnd: json['period_end'] as String,
  timezone: json['timezone'] as String,
  generatedAt: DateTime.parse(json['generated_at'] as String),
  isProvisional: json['is_provisional'] as bool? ?? false,
  canRebuild: json['can_rebuild'] as bool? ?? false,
  metrics: GroupActivityMetrics.fromJson(
    json['metrics'] as Map<String, dynamic>,
  ),
  groups:
      (json['groups'] as List<dynamic>?)
          ?.map((e) => GroupActivityRow.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <GroupActivityRow>[],
);

Map<String, dynamic> _$$GroupActivityReportImplToJson(
  _$GroupActivityReportImpl instance,
) => <String, dynamic>{
  'period_start': instance.periodStart,
  'period_end': instance.periodEnd,
  'timezone': instance.timezone,
  'generated_at': instance.generatedAt.toIso8601String(),
  'is_provisional': instance.isProvisional,
  'can_rebuild': instance.canRebuild,
  'metrics': instance.metrics,
  'groups': instance.groups,
};
