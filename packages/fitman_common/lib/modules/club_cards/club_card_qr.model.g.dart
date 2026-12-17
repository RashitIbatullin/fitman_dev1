// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'club_card_qr.model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$ClubCardQrTokenImpl _$$ClubCardQrTokenImplFromJson(
  Map<String, dynamic> json,
) => _$ClubCardQrTokenImpl(
  cardId: json['card_id'] as String,
  token: json['token'] as String,
  issuedAt: DateTime.parse(json['issued_at'] as String),
  expiresAt: DateTime.parse(json['expires_at'] as String),
  accessAllowed: json['access_allowed'] as bool,
  accessReason: json['access_reason'] as String,
);

Map<String, dynamic> _$$ClubCardQrTokenImplToJson(
  _$ClubCardQrTokenImpl instance,
) => <String, dynamic>{
  'card_id': instance.cardId,
  'token': instance.token,
  'issued_at': instance.issuedAt.toIso8601String(),
  'expires_at': instance.expiresAt.toIso8601String(),
  'access_allowed': instance.accessAllowed,
  'access_reason': instance.accessReason,
};

_$ClubCardQrValidationImpl _$$ClubCardQrValidationImplFromJson(
  Map<String, dynamic> json,
) => _$ClubCardQrValidationImpl(
  valid: json['valid'] as bool,
  reason: json['reason'] as String,
  cardId: json['card_id'] as String?,
  cardNumber: json['card_number'] as String?,
  clientId: json['client_id'] as String?,
  clientName: json['client_name'] as String?,
  status: (json['status'] as num?)?.toInt(),
  expiresAt: json['expires_at'] == null
      ? null
      : DateTime.parse(json['expires_at'] as String),
);

Map<String, dynamic> _$$ClubCardQrValidationImplToJson(
  _$ClubCardQrValidationImpl instance,
) => <String, dynamic>{
  'valid': instance.valid,
  'reason': instance.reason,
  'card_id': instance.cardId,
  'card_number': instance.cardNumber,
  'client_id': instance.clientId,
  'client_name': instance.clientName,
  'status': instance.status,
  'expires_at': instance.expiresAt?.toIso8601String(),
};
