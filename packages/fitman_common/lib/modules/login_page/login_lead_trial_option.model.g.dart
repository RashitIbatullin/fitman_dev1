// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'login_lead_trial_option.model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

LoginLeadTrialOption _$LoginLeadTrialOptionFromJson(
  Map<String, dynamic> json,
) => LoginLeadTrialOption(
  lessonId: json['lesson_id'] as String,
  slotId: json['slot_id'] as String,
  trainerName: json['trainer_name'] as String? ?? '',
  roomName: json['room_name'] as String? ?? '',
  isTrial: json['is_trial'] as bool? ?? false,
  startAt: const NullableCustomDateTimeConverter().fromJson(json['start_at']),
  endAt: const NullableCustomDateTimeConverter().fromJson(json['end_at']),
  capacity: (json['capacity'] as num?)?.toInt() ?? 1,
  bookedCount: (json['booked_count'] as num?)?.toInt() ?? 0,
);

Map<String, dynamic> _$LoginLeadTrialOptionToJson(
  LoginLeadTrialOption instance,
) => <String, dynamic>{
  'lesson_id': instance.lessonId,
  'slot_id': instance.slotId,
  'trainer_name': instance.trainerName,
  'room_name': instance.roomName,
  'is_trial': instance.isTrial,
  'start_at': const NullableCustomDateTimeConverter().toJson(instance.startAt),
  'end_at': const NullableCustomDateTimeConverter().toJson(instance.endAt),
  'capacity': instance.capacity,
  'booked_count': instance.bookedCount,
};
