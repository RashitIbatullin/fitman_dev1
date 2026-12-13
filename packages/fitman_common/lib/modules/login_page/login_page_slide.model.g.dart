// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'login_page_slide.model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

LoginPageSlide _$LoginPageSlideFromJson(Map<String, dynamic> json) =>
    LoginPageSlide(
      id: json['id'] as String?,
      groupId: json['group_id'] as String,
      groupName: json['group_name'] as String? ?? '',
      photoUrl: json['photo_url'] as String,
      caption: json['caption'] as String? ?? '',
      sortOrder: (json['sort_order'] as num?)?.toInt() ?? 0,
      isActive: json['is_active'] as bool? ?? true,
    );

Map<String, dynamic> _$LoginPageSlideToJson(LoginPageSlide instance) =>
    <String, dynamic>{
      'id': instance.id,
      'group_id': instance.groupId,
      'group_name': instance.groupName,
      'photo_url': instance.photoUrl,
      'caption': instance.caption,
      'sort_order': instance.sortOrder,
      'is_active': instance.isActive,
    };
