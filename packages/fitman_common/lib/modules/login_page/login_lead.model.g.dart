// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'login_lead.model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

LoginLead _$LoginLeadFromJson(Map<String, dynamic> json) => LoginLead(
  id: json['id'] as String?,
  name: json['name'] as String,
  phone: json['phone'] as String,
  direction: json['direction'] as String? ?? '',
  comment: json['comment'] as String? ?? '',
  consent: json['consent'] as bool? ?? false,
  status: (json['status'] as num?)?.toInt() ?? 0,
  assigneeId: json['assignee_id'] as String?,
  assigneeName: json['assignee_name'] as String?,
  clientId: json['client_id'] as String?,
  clientName: json['client_name'] as String?,
  trialSlotId: json['trial_slot_id'] as String?,
  trialLessonId: json['trial_lesson_id'] as String?,
  trialStartAt: const NullableCustomDateTimeConverter().fromJson(
    json['trial_start_at'],
  ),
  nextContactAt: const NullableCustomDateTimeConverter().fromJson(
    json['next_contact_at'],
  ),
  createdAt: const NullableCustomDateTimeConverter().fromJson(
    json['created_at'],
  ),
  processedAt: const NullableCustomDateTimeConverter().fromJson(
    json['processed_at'],
  ),
  statusChangedAt: const NullableCustomDateTimeConverter().fromJson(
    json['status_changed_at'],
  ),
  updatedAt: const NullableCustomDateTimeConverter().fromJson(
    json['updated_at'],
  ),
);

Map<String, dynamic> _$LoginLeadToJson(LoginLead instance) => <String, dynamic>{
  'id': instance.id,
  'name': instance.name,
  'phone': instance.phone,
  'direction': instance.direction,
  'comment': instance.comment,
  'consent': instance.consent,
  'status': instance.status,
  'assignee_id': instance.assigneeId,
  'assignee_name': instance.assigneeName,
  'client_id': instance.clientId,
  'client_name': instance.clientName,
  'trial_slot_id': instance.trialSlotId,
  'trial_lesson_id': instance.trialLessonId,
  'trial_start_at': const NullableCustomDateTimeConverter().toJson(
    instance.trialStartAt,
  ),
  'next_contact_at': const NullableCustomDateTimeConverter().toJson(
    instance.nextContactAt,
  ),
  'created_at': const NullableCustomDateTimeConverter().toJson(
    instance.createdAt,
  ),
  'processed_at': const NullableCustomDateTimeConverter().toJson(
    instance.processedAt,
  ),
  'status_changed_at': const NullableCustomDateTimeConverter().toJson(
    instance.statusChangedAt,
  ),
  'updated_at': const NullableCustomDateTimeConverter().toJson(
    instance.updatedAt,
  ),
};
