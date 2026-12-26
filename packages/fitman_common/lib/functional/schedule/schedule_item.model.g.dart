// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'schedule_item.model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$ScheduleItemImpl _$$ScheduleItemImplFromJson(Map<String, dynamic> json) =>
    _$ScheduleItemImpl(
      id: json['id'] as String,
      trainingPlanName: json['training_plan_name'] as String,
      caloriesOut: (json['calories_out'] as num?)?.toInt() ?? 0,
      startTime: DateTime.parse(json['start_time'] as String),
      endTime: DateTime.parse(json['end_time'] as String),
      status: json['status'] as String,
      trainerName: json['trainer_name'] as String,
      format: (json['format'] as num?)?.toInt() ?? 1,
      formatTitle: json['format_title'] as String? ?? 'Индивидуальное',
      statusTitle: json['status_title'] as String? ?? 'Запланировано',
      roomName: json['room_name'] as String?,
      zoneName: json['zone_name'] as String?,
      groupName: json['group_name'] as String?,
      instructorName: json['instructor_name'] as String?,
      clientName: json['client_name'] as String?,
      participantNames:
          (json['participant_names'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          const [],
      participantsCount: (json['participants_count'] as num?)?.toInt() ?? 0,
      isDraft: json['is_draft'] as bool? ?? false,
      cancelReasonTitle: json['cancel_reason_title'] as String?,
      rescheduledFrom: json['rescheduled_from'] == null
          ? null
          : DateTime.parse(json['rescheduled_from'] as String),
      rescheduleReason: json['reschedule_reason'] as String?,
      rescheduleReasonTitle: json['reschedule_reason_title'] as String?,
    );

Map<String, dynamic> _$$ScheduleItemImplToJson(_$ScheduleItemImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'training_plan_name': instance.trainingPlanName,
      'calories_out': instance.caloriesOut,
      'start_time': instance.startTime.toIso8601String(),
      'end_time': instance.endTime.toIso8601String(),
      'status': instance.status,
      'trainer_name': instance.trainerName,
      'format': instance.format,
      'format_title': instance.formatTitle,
      'status_title': instance.statusTitle,
      'room_name': instance.roomName,
      'zone_name': instance.zoneName,
      'group_name': instance.groupName,
      'instructor_name': instance.instructorName,
      'client_name': instance.clientName,
      'participant_names': instance.participantNames,
      'participants_count': instance.participantsCount,
      'is_draft': instance.isDraft,
      'cancel_reason_title': instance.cancelReasonTitle,
      'rescheduled_from': instance.rescheduledFrom?.toIso8601String(),
      'reschedule_reason': instance.rescheduleReason,
      'reschedule_reason_title': instance.rescheduleReasonTitle,
    };
