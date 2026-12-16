import 'package:freezed_annotation/freezed_annotation.dart';

import 'qualification_level.converter.dart';
import 'qualification_level.enum.dart';

part 'employee_profile.freezed.dart';
part 'employee_profile.g.dart';

@freezed
class EmployeeProfile with _$EmployeeProfile {
  const factory EmployeeProfile({
    required String userId,
    String? specialization,
    int? workExperience,
    @Default(false) bool canMaintainEquipment,
    @QualificationLevelConverter()
    @Default(QualificationLevel.experienced)
    QualificationLevel qualificationLevel,
  }) = _EmployeeProfile;

  factory EmployeeProfile.fromJson(Map<String, dynamic> json) =>
      _$EmployeeProfileFromJson(json);

  factory EmployeeProfile.fromMap(Map<String, dynamic> map) =>
      EmployeeProfile.fromJson(map);
}
