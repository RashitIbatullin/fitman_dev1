// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'login_news.model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

LoginNews _$LoginNewsFromJson(Map<String, dynamic> json) => LoginNews(
  id: json['id'] as String?,
  title: json['title'] as String,
  body: json['body'] as String,
  isPublished: json['is_published'] as bool? ?? false,
  publishedAt: const NullableCustomDateTimeConverter().fromJson(
    json['published_at'],
  ),
  createdAt: const NullableCustomDateTimeConverter().fromJson(
    json['created_at'],
  ),
  updatedAt: const NullableCustomDateTimeConverter().fromJson(
    json['updated_at'],
  ),
);

Map<String, dynamic> _$LoginNewsToJson(LoginNews instance) => <String, dynamic>{
  'id': instance.id,
  'title': instance.title,
  'body': instance.body,
  'is_published': instance.isPublished,
  'published_at': const NullableCustomDateTimeConverter().toJson(
    instance.publishedAt,
  ),
  'created_at': const NullableCustomDateTimeConverter().toJson(
    instance.createdAt,
  ),
  'updated_at': const NullableCustomDateTimeConverter().toJson(
    instance.updatedAt,
  ),
};
