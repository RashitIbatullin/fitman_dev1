import 'package:equatable/equatable.dart';
import 'package:fitman_common/custom/custom_date_time_converter.dart';
import 'package:json_annotation/json_annotation.dart';

part 'login_page_settings.model.g.dart';

/// Режим выбора слайдов карусели на странице входа.
enum LoginPageCarouselMode {
  /// Слайды выбираются вручную в настройках.
  manual,

  /// Группа с ближайшим занятием по расписанию выбирается автоматически.
  auto,
}

/// Единственная запись настроек публичной страницы входа.
@JsonSerializable()
class LoginPageSettings extends Equatable {
  final int id;
  final bool isEnabled;
  final LoginPageCarouselMode carouselMode;
  final String headline;
  final String contactPhone;
  final String contactAddress;
  final String contactHours;

  @NullableCustomDateTimeConverter()
  final DateTime? updatedAt;

  const LoginPageSettings({
    this.id = 1,
    this.isEnabled = true,
    this.carouselMode = LoginPageCarouselMode.manual,
    this.headline = 'Фитнес-центр',
    this.contactPhone = '',
    this.contactAddress = '',
    this.contactHours = '',
    this.updatedAt,
  });

  factory LoginPageSettings.fromJson(Map<String, dynamic> json) =>
      _$LoginPageSettingsFromJson(json);

  Map<String, dynamic> toJson() => _$LoginPageSettingsToJson(this);

  LoginPageSettings copyWith({
    int? id,
    bool? isEnabled,
    LoginPageCarouselMode? carouselMode,
    String? headline,
    String? contactPhone,
    String? contactAddress,
    String? contactHours,
    DateTime? updatedAt,
  }) {
    return LoginPageSettings(
      id: id ?? this.id,
      isEnabled: isEnabled ?? this.isEnabled,
      carouselMode: carouselMode ?? this.carouselMode,
      headline: headline ?? this.headline,
      contactPhone: contactPhone ?? this.contactPhone,
      contactAddress: contactAddress ?? this.contactAddress,
      contactHours: contactHours ?? this.contactHours,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
    id,
    isEnabled,
    carouselMode,
    headline,
    contactPhone,
    contactAddress,
    contactHours,
    updatedAt,
  ];
}
