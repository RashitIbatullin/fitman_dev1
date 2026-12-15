// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'public_staff_member.model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PublicStaffMember _$PublicStaffMemberFromJson(Map<String, dynamic> json) =>
    PublicStaffMember(
      id: json['id'] as String,
      name: json['name'] as String,
      role: json['role'] as String,
      specialization: json['specialization'] as String? ?? '',
      workExperience: (json['work_experience'] as num?)?.toInt(),
      photoUrl: json['photo_url'] as String?,
    );

Map<String, dynamic> _$PublicStaffMemberToJson(PublicStaffMember instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'role': instance.role,
      'specialization': instance.specialization,
      'work_experience': instance.workExperience,
      'photo_url': instance.photoUrl,
    };
