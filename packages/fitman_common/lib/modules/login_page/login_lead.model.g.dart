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
  createdAt: const NullableCustomDateTimeConverter().fromJson(
    json['created_at'],
  ),
  processedAt: const NullableCustomDateTimeConverter().fromJson(
    json['processed_at'],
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
  'created_at': const NullableCustomDateTimeConverter().toJson(
    instance.createdAt,
  ),
  'processed_at': const NullableCustomDateTimeConverter().toJson(
    instance.processedAt,
  ),
};
