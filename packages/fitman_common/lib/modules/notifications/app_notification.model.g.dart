// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_notification.model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$AppNotificationImpl _$$AppNotificationImplFromJson(
  Map<String, dynamic> json,
) => _$AppNotificationImpl(
  id: json['id'] as String,
  type: const NotificationTypeConverter().fromJson(json['type'] as String),
  title: json['title'] as String,
  body: json['body'] as String,
  lessonId: json['lesson_id'] as String?,
  lessonStartAt: json['lesson_start_at'] == null
      ? null
      : DateTime.parse(json['lesson_start_at'] as String),
  oldStartAt: json['old_start_at'] == null
      ? null
      : DateTime.parse(json['old_start_at'] as String),
  leadId: json['lead_id'] as String?,
  chatId: json['chat_id'] as String?,
  readAt: json['read_at'] == null
      ? null
      : DateTime.parse(json['read_at'] as String),
  createdAt: DateTime.parse(json['created_at'] as String),
);

Map<String, dynamic> _$$AppNotificationImplToJson(
  _$AppNotificationImpl instance,
) => <String, dynamic>{
  'id': instance.id,
  'type': const NotificationTypeConverter().toJson(instance.type),
  'title': instance.title,
  'body': instance.body,
  'lesson_id': instance.lessonId,
  'lesson_start_at': instance.lessonStartAt?.toIso8601String(),
  'old_start_at': instance.oldStartAt?.toIso8601String(),
  'lead_id': instance.leadId,
  'chat_id': instance.chatId,
  'read_at': instance.readAt?.toIso8601String(),
  'created_at': instance.createdAt.toIso8601String(),
};
