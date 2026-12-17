// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'club_card_tariff.model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$ClubCardIncludedServiceImpl _$$ClubCardIncludedServiceImplFromJson(
  Map<String, dynamic> json,
) => _$ClubCardIncludedServiceImpl(
  serviceId: json['service_id'] as String,
  serviceName: json['service_name'] as String,
  serviceTypeCode: json['service_type_code'] as String?,
  serviceTypeTitle: json['service_type_title'] as String?,
  usageLimitMode: (json['usage_limit_mode'] as num).toInt(),
  visitLimit: (json['visit_limit'] as num?)?.toInt(),
);

Map<String, dynamic> _$$ClubCardIncludedServiceImplToJson(
  _$ClubCardIncludedServiceImpl instance,
) => <String, dynamic>{
  'service_id': instance.serviceId,
  'service_name': instance.serviceName,
  'service_type_code': instance.serviceTypeCode,
  'service_type_title': instance.serviceTypeTitle,
  'usage_limit_mode': instance.usageLimitMode,
  'visit_limit': instance.visitLimit,
};

_$ClubCardAccessWindowImpl _$$ClubCardAccessWindowImplFromJson(
  Map<String, dynamic> json,
) => _$ClubCardAccessWindowImpl(
  id: json['id'] as String?,
  weekday: (json['weekday'] as num).toInt(),
  timeFrom: json['time_from'] as String,
  timeTo: json['time_to'] as String,
  isActive: json['is_active'] as bool? ?? true,
);

Map<String, dynamic> _$$ClubCardAccessWindowImplToJson(
  _$ClubCardAccessWindowImpl instance,
) => <String, dynamic>{
  'id': instance.id,
  'weekday': instance.weekday,
  'time_from': instance.timeFrom,
  'time_to': instance.timeTo,
  'is_active': instance.isActive,
};

_$ClubCardTariffImpl _$$ClubCardTariffImplFromJson(Map<String, dynamic> json) =>
    _$ClubCardTariffImpl(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String?,
      price: (json['price'] as num).toDouble(),
      validityDays: (json['validity_days'] as num).toInt(),
      visitLimitMode: (json['visit_limit_mode'] as num).toInt(),
      visitLimit: (json['visit_limit'] as num?)?.toInt(),
      freezeAllowed: json['freeze_allowed'] as bool,
      freezeMinDays: (json['freeze_min_days'] as num).toInt(),
      freezeMaxDays: (json['freeze_max_days'] as num).toInt(),
      isActive: json['is_active'] as bool,
      archivedAt: json['archived_at'] == null
          ? null
          : DateTime.parse(json['archived_at'] as String),
      archivedBy: json['archived_by'] as String?,
      archivedReason: json['archived_reason'] as String?,
      services:
          (json['services'] as List<dynamic>?)
              ?.map(
                (e) =>
                    ClubCardIncludedService.fromJson(e as Map<String, dynamic>),
              )
              .toList() ??
          const <ClubCardIncludedService>[],
      schedules:
          (json['schedules'] as List<dynamic>?)
              ?.map(
                (e) => ClubCardAccessWindow.fromJson(e as Map<String, dynamic>),
              )
              .toList() ??
          const <ClubCardAccessWindow>[],
      createdAt: json['created_at'] == null
          ? null
          : DateTime.parse(json['created_at'] as String),
      updatedAt: json['updated_at'] == null
          ? null
          : DateTime.parse(json['updated_at'] as String),
    );

Map<String, dynamic> _$$ClubCardTariffImplToJson(
  _$ClubCardTariffImpl instance,
) => <String, dynamic>{
  'id': instance.id,
  'name': instance.name,
  'description': instance.description,
  'price': instance.price,
  'validity_days': instance.validityDays,
  'visit_limit_mode': instance.visitLimitMode,
  'visit_limit': instance.visitLimit,
  'freeze_allowed': instance.freezeAllowed,
  'freeze_min_days': instance.freezeMinDays,
  'freeze_max_days': instance.freezeMaxDays,
  'is_active': instance.isActive,
  'archived_at': instance.archivedAt?.toIso8601String(),
  'archived_by': instance.archivedBy,
  'archived_reason': instance.archivedReason,
  'services': instance.services,
  'schedules': instance.schedules,
  'created_at': instance.createdAt?.toIso8601String(),
  'updated_at': instance.updatedAt?.toIso8601String(),
};
