// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'login_lead_detail.model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

LoginLeadDetail _$LoginLeadDetailFromJson(Map<String, dynamic> json) =>
    LoginLeadDetail(
      lead: LoginLead.fromJson(json['lead'] as Map<String, dynamic>),
      events:
          (json['events'] as List<dynamic>?)
              ?.map((e) => LoginLeadEvent.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
    );

Map<String, dynamic> _$LoginLeadDetailToJson(LoginLeadDetail instance) =>
    <String, dynamic>{'lead': instance.lead, 'events': instance.events};
