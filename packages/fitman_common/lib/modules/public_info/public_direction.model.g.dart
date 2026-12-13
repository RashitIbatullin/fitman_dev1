// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'public_direction.model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PublicDirection _$PublicDirectionFromJson(Map<String, dynamic> json) =>
    PublicDirection(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String? ?? '',
      photoUrl: json['photo_url'] as String?,
      nextLessonAt: const NullableCustomDateTimeConverter().fromJson(
        json['next_lesson_at'],
      ),
    );

Map<String, dynamic> _$PublicDirectionToJson(PublicDirection instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'description': instance.description,
      'photo_url': instance.photoUrl,
      'next_lesson_at': const NullableCustomDateTimeConverter().toJson(
        instance.nextLessonAt,
      ),
    };
