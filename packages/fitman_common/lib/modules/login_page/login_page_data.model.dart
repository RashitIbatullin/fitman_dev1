import 'package:equatable/equatable.dart';
import 'package:fitman_common/custom/custom_date_time_converter.dart';
import 'package:fitman_common/modules/login_page/login_page_settings.model.dart';
import 'package:fitman_common/modules/login_page/login_page_slide.model.dart';
import 'package:json_annotation/json_annotation.dart';

part 'login_page_data.model.g.dart';

/// Активная группа с фотографиями для выбора в админке.
@JsonSerializable()
class LoginPageGroupOption extends Equatable {
  final String id;
  final String name;
  final String description;
  final List<String> photoUrls;

  @NullableCustomDateTimeConverter()
  final DateTime? nextLessonAt;

  const LoginPageGroupOption({
    required this.id,
    required this.name,
    this.description = '',
    this.photoUrls = const [],
    this.nextLessonAt,
  });

  factory LoginPageGroupOption.fromJson(Map<String, dynamic> json) =>
      _$LoginPageGroupOptionFromJson(json);

  Map<String, dynamic> toJson() => _$LoginPageGroupOptionToJson(this);

  @override
  List<Object?> get props => [id, name, description, photoUrls, nextLessonAt];
}

/// Слайд в публичном ответе: только безопасные поля и готовая ссылка.
@JsonSerializable()
class PublicLoginPageSlide extends Equatable {
  final String id;
  final String url;
  final String caption;
  final String groupName;
  final String groupDescription;

  @NullableCustomDateTimeConverter()
  final DateTime? nextLessonAt;

  const PublicLoginPageSlide({
    required this.id,
    required this.url,
    this.caption = '',
    this.groupName = '',
    this.groupDescription = '',
    this.nextLessonAt,
  });

  factory PublicLoginPageSlide.fromJson(Map<String, dynamic> json) =>
      _$PublicLoginPageSlideFromJson(json);

  Map<String, dynamic> toJson() => _$PublicLoginPageSlideToJson(this);

  @override
  List<Object?> get props => [
    id,
    url,
    caption,
    groupName,
    groupDescription,
    nextLessonAt,
  ];
}

/// Публичные настройки и активные слайды страницы входа.
@JsonSerializable()
class PublicLoginPageData extends Equatable {
  final LoginPageSettings settings;
  final List<PublicLoginPageSlide> slides;

  const PublicLoginPageData({
    required this.settings,
    this.slides = const [],
  });

  factory PublicLoginPageData.fromJson(Map<String, dynamic> json) =>
      _$PublicLoginPageDataFromJson(json);

  Map<String, dynamic> toJson() => _$PublicLoginPageDataToJson(this);

  @override
  List<Object?> get props => [settings, slides];
}

/// Полные данные для админского экрана.
@JsonSerializable()
class LoginPageAdminData extends Equatable {
  final LoginPageSettings settings;
  final List<LoginPageSlide> slides;
  final List<LoginPageGroupOption> groups;

  const LoginPageAdminData({
    required this.settings,
    this.slides = const [],
    this.groups = const [],
  });

  factory LoginPageAdminData.fromJson(Map<String, dynamic> json) =>
      _$LoginPageAdminDataFromJson(json);

  Map<String, dynamic> toJson() => _$LoginPageAdminDataToJson(this);

  @override
  List<Object?> get props => [settings, slides, groups];
}
