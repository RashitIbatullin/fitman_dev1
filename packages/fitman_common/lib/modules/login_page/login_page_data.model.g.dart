// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'login_page_data.model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

LoginPageGroupOption _$LoginPageGroupOptionFromJson(
  Map<String, dynamic> json,
) => LoginPageGroupOption(
  id: json['id'] as String,
  name: json['name'] as String,
  description: json['description'] as String? ?? '',
  photoUrls:
      (json['photo_urls'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList() ??
      const [],
  nextLessonAt: const NullableCustomDateTimeConverter().fromJson(
    json['next_lesson_at'],
  ),
);

Map<String, dynamic> _$LoginPageGroupOptionToJson(
  LoginPageGroupOption instance,
) => <String, dynamic>{
  'id': instance.id,
  'name': instance.name,
  'description': instance.description,
  'photo_urls': instance.photoUrls,
  'next_lesson_at': const NullableCustomDateTimeConverter().toJson(
    instance.nextLessonAt,
  ),
};

PublicLoginPageSlide _$PublicLoginPageSlideFromJson(
  Map<String, dynamic> json,
) => PublicLoginPageSlide(
  id: json['id'] as String,
  url: json['url'] as String,
  caption: json['caption'] as String? ?? '',
  groupName: json['group_name'] as String? ?? '',
  groupDescription: json['group_description'] as String? ?? '',
  nextLessonAt: const NullableCustomDateTimeConverter().fromJson(
    json['next_lesson_at'],
  ),
);

Map<String, dynamic> _$PublicLoginPageSlideToJson(
  PublicLoginPageSlide instance,
) => <String, dynamic>{
  'id': instance.id,
  'url': instance.url,
  'caption': instance.caption,
  'group_name': instance.groupName,
  'group_description': instance.groupDescription,
  'next_lesson_at': const NullableCustomDateTimeConverter().toJson(
    instance.nextLessonAt,
  ),
};

PublicLoginPageData _$PublicLoginPageDataFromJson(Map<String, dynamic> json) =>
    PublicLoginPageData(
      settings: LoginPageSettings.fromJson(
        json['settings'] as Map<String, dynamic>,
      ),
      slides:
          (json['slides'] as List<dynamic>?)
              ?.map(
                (e) => PublicLoginPageSlide.fromJson(e as Map<String, dynamic>),
              )
              .toList() ??
          const [],
    );

Map<String, dynamic> _$PublicLoginPageDataToJson(
  PublicLoginPageData instance,
) => <String, dynamic>{
  'settings': instance.settings,
  'slides': instance.slides,
};

LoginPageAdminData _$LoginPageAdminDataFromJson(Map<String, dynamic> json) =>
    LoginPageAdminData(
      settings: LoginPageSettings.fromJson(
        json['settings'] as Map<String, dynamic>,
      ),
      slides:
          (json['slides'] as List<dynamic>?)
              ?.map((e) => LoginPageSlide.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      groups:
          (json['groups'] as List<dynamic>?)
              ?.map(
                (e) => LoginPageGroupOption.fromJson(e as Map<String, dynamic>),
              )
              .toList() ??
          const [],
    );

Map<String, dynamic> _$LoginPageAdminDataToJson(LoginPageAdminData instance) =>
    <String, dynamic>{
      'settings': instance.settings,
      'slides': instance.slides,
      'groups': instance.groups,
    };
