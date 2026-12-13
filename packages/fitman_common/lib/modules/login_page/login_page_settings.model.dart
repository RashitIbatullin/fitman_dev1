import 'package:equatable/equatable.dart';
import 'package:fitman_common/custom/custom_date_time_converter.dart';
import 'package:json_annotation/json_annotation.dart';

part 'login_page_settings.model.g.dart';

/// Единственная запись настроек публичной страницы входа.
@JsonSerializable()
class LoginPageSettings extends Equatable {
  final int id;
  final bool isEnabled;
  final String headline;
  final String subheadline;

  @NullableCustomDateTimeConverter()
  final DateTime? updatedAt;

  const LoginPageSettings({
    this.id = 1,
    this.isEnabled = true,
    this.headline = 'Твой фитнес начинается здесь',
    this.subheadline = 'Войдите, чтобы продолжить',
    this.updatedAt,
  });

  factory LoginPageSettings.fromJson(Map<String, dynamic> json) =>
      _$LoginPageSettingsFromJson(json);

  Map<String, dynamic> toJson() => _$LoginPageSettingsToJson(this);

  LoginPageSettings copyWith({
    int? id,
    bool? isEnabled,
    String? headline,
    String? subheadline,
    DateTime? updatedAt,
  }) {
    return LoginPageSettings(
      id: id ?? this.id,
      isEnabled: isEnabled ?? this.isEnabled,
      headline: headline ?? this.headline,
      subheadline: subheadline ?? this.subheadline,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [id, isEnabled, headline, subheadline, updatedAt];
}
