// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'login_page_settings.model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

LoginPageSettings _$LoginPageSettingsFromJson(Map<String, dynamic> json) =>
    LoginPageSettings(
      id: (json['id'] as num?)?.toInt() ?? 1,
      isEnabled: json['is_enabled'] as bool? ?? true,
      carouselMode:
          $enumDecodeNullable(
            _$LoginPageCarouselModeEnumMap,
            json['carousel_mode'],
          ) ??
          LoginPageCarouselMode.manual,
      headline: json['headline'] as String? ?? 'Фитнес-центр',
      contactPhone: json['contact_phone'] as String? ?? '',
      contactAddress: json['contact_address'] as String? ?? '',
      contactHours: json['contact_hours'] as String? ?? '',
      updatedAt: const NullableCustomDateTimeConverter().fromJson(
        json['updated_at'],
      ),
    );

Map<String, dynamic> _$LoginPageSettingsToJson(LoginPageSettings instance) =>
    <String, dynamic>{
      'id': instance.id,
      'is_enabled': instance.isEnabled,
      'carousel_mode': _$LoginPageCarouselModeEnumMap[instance.carouselMode]!,
      'headline': instance.headline,
      'contact_phone': instance.contactPhone,
      'contact_address': instance.contactAddress,
      'contact_hours': instance.contactHours,
      'updated_at': const NullableCustomDateTimeConverter().toJson(
        instance.updatedAt,
      ),
    };

const _$LoginPageCarouselModeEnumMap = {
  LoginPageCarouselMode.manual: 'manual',
  LoginPageCarouselMode.auto: 'auto',
};
