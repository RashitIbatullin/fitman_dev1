// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'login_page_settings.model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

LoginPageSettings _$LoginPageSettingsFromJson(Map<String, dynamic> json) =>
    LoginPageSettings(
      id: (json['id'] as num?)?.toInt() ?? 1,
      isEnabled: json['is_enabled'] as bool? ?? true,
      headline: json['headline'] as String? ?? 'Твой фитнес начинается здесь',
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
      'headline': instance.headline,
      'contact_phone': instance.contactPhone,
      'contact_address': instance.contactAddress,
      'contact_hours': instance.contactHours,
      'updated_at': const NullableCustomDateTimeConverter().toJson(
        instance.updatedAt,
      ),
    };
