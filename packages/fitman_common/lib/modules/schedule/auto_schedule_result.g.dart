// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'auto_schedule_result.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AutoScheduleIssue _$AutoScheduleIssueFromJson(Map<String, dynamic> json) =>
    AutoScheduleIssue(
      clientId: json['client_id'] as String,
      clientName: json['client_name'] as String,
      message: json['message'] as String,
    );

Map<String, dynamic> _$AutoScheduleIssueToJson(AutoScheduleIssue instance) =>
    <String, dynamic>{
      'client_id': instance.clientId,
      'client_name': instance.clientName,
      'message': instance.message,
    };

AutoScheduleResult _$AutoScheduleResultFromJson(Map<String, dynamic> json) =>
    AutoScheduleResult(
      periodStart: json['period_start'] as String,
      periodEnd: json['period_end'] as String,
      sessionsPerWeek: (json['sessions_per_week'] as num).toInt(),
      durationMinutes: (json['duration_minutes'] as num).toInt(),
      onlyUnscheduled: json['only_unscheduled'] as bool,
      publish: json['publish'] as bool,
      clientsConsidered: (json['clients_considered'] as num?)?.toInt() ?? 0,
      clientsScheduled: (json['clients_scheduled'] as num?)?.toInt() ?? 0,
      clientsSkipped: (json['clients_skipped'] as num?)?.toInt() ?? 0,
      slotsCreated: (json['slots_created'] as num?)?.toInt() ?? 0,
      lessonsCreated: (json['lessons_created'] as num?)?.toInt() ?? 0,
      issues:
          (json['issues'] as List<dynamic>?)
              ?.map(
                (e) => AutoScheduleIssue.fromJson(e as Map<String, dynamic>),
              )
              .toList() ??
          const [],
    );

Map<String, dynamic> _$AutoScheduleResultToJson(AutoScheduleResult instance) =>
    <String, dynamic>{
      'period_start': instance.periodStart,
      'period_end': instance.periodEnd,
      'sessions_per_week': instance.sessionsPerWeek,
      'duration_minutes': instance.durationMinutes,
      'only_unscheduled': instance.onlyUnscheduled,
      'publish': instance.publish,
      'clients_considered': instance.clientsConsidered,
      'clients_scheduled': instance.clientsScheduled,
      'clients_skipped': instance.clientsSkipped,
      'slots_created': instance.slotsCreated,
      'lessons_created': instance.lessonsCreated,
      'issues': instance.issues,
    };
