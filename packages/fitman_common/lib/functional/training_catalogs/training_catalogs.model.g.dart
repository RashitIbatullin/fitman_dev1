// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'training_catalogs.model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$GoalTrainingImpl _$$GoalTrainingImplFromJson(Map<String, dynamic> json) =>
    _$GoalTrainingImpl(
      id: json['id'] as String,
      name: json['name'] as String,
      note: json['note'] as String?,
      archivedAt: json['archived_at'] as String?,
      createdBy: json['created_by'] as String?,
      createdAt: json['created_at'] as String?,
      updatedAt: json['updated_at'] as String?,
    );

Map<String, dynamic> _$$GoalTrainingImplToJson(_$GoalTrainingImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'note': instance.note,
      'archived_at': instance.archivedAt,
      'created_by': instance.createdBy,
      'created_at': instance.createdAt,
      'updated_at': instance.updatedAt,
    };

_$LevelTrainingImpl _$$LevelTrainingImplFromJson(Map<String, dynamic> json) =>
    _$LevelTrainingImpl(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String?,
      calorieMultiplier:
          (json['calorie_multiplier'] as num?)?.toDouble() ?? 1.0,
      note: json['note'] as String?,
      archivedAt: json['archived_at'] as String?,
      createdBy: json['created_by'] as String?,
      createdAt: json['created_at'] as String?,
      updatedAt: json['updated_at'] as String?,
    );

Map<String, dynamic> _$$LevelTrainingImplToJson(_$LevelTrainingImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'description': instance.description,
      'calorie_multiplier': instance.calorieMultiplier,
      'note': instance.note,
      'archived_at': instance.archivedAt,
      'created_by': instance.createdBy,
      'created_at': instance.createdAt,
      'updated_at': instance.updatedAt,
    };
