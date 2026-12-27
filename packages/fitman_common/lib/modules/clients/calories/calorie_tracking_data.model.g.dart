// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'calorie_tracking_data.model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$CalorieTrackingDataImpl _$$CalorieTrackingDataImplFromJson(
  Map<String, dynamic> json,
) => _$CalorieTrackingDataImpl(
  id: json['id'] as String,
  date: DateTime.parse(json['date'] as String),
  createdAt: json['created_at'] == null
      ? null
      : DateTime.parse(json['created_at'] as String),
  createdBy: json['created_by'] as String?,
  lessonId: json['lesson_id'] as String?,
  lessonFormat: (json['lesson_format'] as num?)?.toInt(),
  lessonFormatTitle: json['lesson_format_title'] as String?,
  trainingSlotId: json['training_slot_id'] as String?,
  trainingSlotTitle: json['training_slot_title'] as String?,
  training: json['training'] as String,
  consumed: (json['consumed'] as num).toInt(),
  burned: (json['burned'] as num).toInt(),
  balance: (json['balance'] as num).toInt(),
);

Map<String, dynamic> _$$CalorieTrackingDataImplToJson(
  _$CalorieTrackingDataImpl instance,
) => <String, dynamic>{
  'id': instance.id,
  'date': instance.date.toIso8601String(),
  'created_at': instance.createdAt?.toIso8601String(),
  'created_by': instance.createdBy,
  'lesson_id': instance.lessonId,
  'lesson_format': instance.lessonFormat,
  'lesson_format_title': instance.lessonFormatTitle,
  'training_slot_id': instance.trainingSlotId,
  'training_slot_title': instance.trainingSlotTitle,
  'training': instance.training,
  'consumed': instance.consumed,
  'burned': instance.burned,
  'balance': instance.balance,
};
