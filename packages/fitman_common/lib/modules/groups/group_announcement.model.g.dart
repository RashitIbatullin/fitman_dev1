// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'group_announcement.model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

GroupAnnouncement _$GroupAnnouncementFromJson(Map<String, dynamic> json) =>
    GroupAnnouncement(
      id: json['id'] as String,
      groupId: json['group_id'] as String,
      groupName: json['group_name'] as String?,
      authorId: json['author_id'] as String,
      authorName: json['author_name'] as String?,
      title: json['title'] as String?,
      body: json['body'] as String,
      isPinned: json['is_pinned'] as bool? ?? false,
      publishedAt: const CustomDateTimeConverter().fromJson(
        json['published_at'] as Object,
      ),
      createdAt: const NullableCustomDateTimeConverter().fromJson(
        json['created_at'],
      ),
      updatedAt: const NullableCustomDateTimeConverter().fromJson(
        json['updated_at'],
      ),
      archivedAt: const NullableCustomDateTimeConverter().fromJson(
        json['archived_at'],
      ),
    );

Map<String, dynamic> _$GroupAnnouncementToJson(
  GroupAnnouncement instance,
) => <String, dynamic>{
  'id': instance.id,
  'group_id': instance.groupId,
  'group_name': instance.groupName,
  'author_id': instance.authorId,
  'author_name': instance.authorName,
  'title': instance.title,
  'body': instance.body,
  'is_pinned': instance.isPinned,
  'published_at': const CustomDateTimeConverter().toJson(instance.publishedAt),
  'created_at': const NullableCustomDateTimeConverter().toJson(
    instance.createdAt,
  ),
  'updated_at': const NullableCustomDateTimeConverter().toJson(
    instance.updatedAt,
  ),
  'archived_at': const NullableCustomDateTimeConverter().toJson(
    instance.archivedAt,
  ),
};
