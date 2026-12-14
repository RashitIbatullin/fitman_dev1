import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'public_staff_member.model.g.dart';

/// Сотрудник центра для публичной страницы «О центре».
///
/// Отдаются только безопасные для публикации поля: имя, роль, специализация,
/// стаж и фото. Телефон, email и служебные идентификаторы не передаются.
@JsonSerializable()
class PublicStaffMember extends Equatable {
  final String id;
  final String name;

  /// Код роли: `trainer`, `instructor` или `manager`.
  final String role;
  final String specialization;
  final int? workExperience;
  final String? photoUrl;

  const PublicStaffMember({
    required this.id,
    required this.name,
    required this.role,
    this.specialization = '',
    this.workExperience,
    this.photoUrl,
  });

  factory PublicStaffMember.fromJson(Map<String, dynamic> json) =>
      _$PublicStaffMemberFromJson(json);

  Map<String, dynamic> toJson() => _$PublicStaffMemberToJson(this);

  @override
  List<Object?> get props => [
    id,
    name,
    role,
    specialization,
    workExperience,
    photoUrl,
  ];
}
