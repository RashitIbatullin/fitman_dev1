import 'package:equatable/equatable.dart';
import 'package:fitman_common/custom/custom_date_time_converter.dart';
import 'package:json_annotation/json_annotation.dart';

part 'public_direction.model.g.dart';

/// Активное направление (группа) для страницы входа.
@JsonSerializable()
class PublicDirection extends Equatable {
  final String id;
  final String name;
  final String description;
  final String? photoUrl;

  @NullableCustomDateTimeConverter()
  final DateTime? nextLessonAt;

  const PublicDirection({
    required this.id,
    required this.name,
    this.description = '',
    this.photoUrl,
    this.nextLessonAt,
  });

  factory PublicDirection.fromJson(Map<String, dynamic> json) =>
      _$PublicDirectionFromJson(json);

  Map<String, dynamic> toJson() => _$PublicDirectionToJson(this);

  @override
  List<Object?> get props => [
    id,
    name,
    description,
    photoUrl,
    nextLessonAt,
  ];
}
