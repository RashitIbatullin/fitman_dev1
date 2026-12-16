// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'employee_profile.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$EmployeeProfileImpl _$$EmployeeProfileImplFromJson(
  Map<String, dynamic> json,
) => _$EmployeeProfileImpl(
  userId: json['user_id'] as String,
  specialization: json['specialization'] as String?,
  workExperience: (json['work_experience'] as num?)?.toInt(),
  canMaintainEquipment: json['can_maintain_equipment'] as bool? ?? false,
  qualificationLevel: json['qualification_level'] == null
      ? QualificationLevel.experienced
      : const QualificationLevelConverter().fromJson(
          (json['qualification_level'] as num?)?.toInt(),
        ),
);

Map<String, dynamic> _$$EmployeeProfileImplToJson(
  _$EmployeeProfileImpl instance,
) => <String, dynamic>{
  'user_id': instance.userId,
  'specialization': instance.specialization,
  'work_experience': instance.workExperience,
  'can_maintain_equipment': instance.canMaintainEquipment,
  'qualification_level': const QualificationLevelConverter().toJson(
    instance.qualificationLevel,
  ),
};
