// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'login_lead_event.model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

LoginLeadEvent _$LoginLeadEventFromJson(Map<String, dynamic> json) =>
    LoginLeadEvent(
      id: json['id'] as String?,
      leadId: json['lead_id'] as String,
      type: const LoginLeadEventTypeConverter().fromJson(
        json['type'] as String,
      ),
      body: json['body'] as String? ?? '',
      oldStatus: (json['old_status'] as num?)?.toInt(),
      newStatus: (json['new_status'] as num?)?.toInt(),
      actorId: json['actor_id'] as String?,
      actorName: json['actor_name'] as String?,
      createdAt: const NullableCustomDateTimeConverter().fromJson(
        json['created_at'],
      ),
    );

Map<String, dynamic> _$LoginLeadEventToJson(LoginLeadEvent instance) =>
    <String, dynamic>{
      'id': instance.id,
      'lead_id': instance.leadId,
      'type': const LoginLeadEventTypeConverter().toJson(instance.type),
      'body': instance.body,
      'old_status': instance.oldStatus,
      'new_status': instance.newStatus,
      'actor_id': instance.actorId,
      'actor_name': instance.actorName,
      'created_at': const NullableCustomDateTimeConverter().toJson(
        instance.createdAt,
      ),
    };
