// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'club_card.model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$ClientClubCardServiceBalanceImpl _$$ClientClubCardServiceBalanceImplFromJson(
  Map<String, dynamic> json,
) => _$ClientClubCardServiceBalanceImpl(
  serviceId: json['service_id'] as String,
  serviceName: json['service_name'] as String,
  serviceTypeCode: json['service_type_code'] as String?,
  serviceTypeTitle: json['service_type_title'] as String?,
  usageLimitMode: (json['usage_limit_mode'] as num).toInt(),
  visitLimit: (json['visit_limit'] as num?)?.toInt(),
  usedCount: (json['used_count'] as num).toInt(),
  remainingVisits: (json['remaining_visits'] as num?)?.toInt(),
);

Map<String, dynamic> _$$ClientClubCardServiceBalanceImplToJson(
  _$ClientClubCardServiceBalanceImpl instance,
) => <String, dynamic>{
  'service_id': instance.serviceId,
  'service_name': instance.serviceName,
  'service_type_code': instance.serviceTypeCode,
  'service_type_title': instance.serviceTypeTitle,
  'usage_limit_mode': instance.usageLimitMode,
  'visit_limit': instance.visitLimit,
  'used_count': instance.usedCount,
  'remaining_visits': instance.remainingVisits,
};

_$ClientClubCardFreezeImpl _$$ClientClubCardFreezeImplFromJson(
  Map<String, dynamic> json,
) => _$ClientClubCardFreezeImpl(
  id: json['id'] as String,
  startsAt: DateTime.parse(json['starts_at'] as String),
  endsAt: DateTime.parse(json['ends_at'] as String),
  actualEndsAt: json['actual_ends_at'] == null
      ? null
      : DateTime.parse(json['actual_ends_at'] as String),
  days: (json['days'] as num).toInt(),
  reason: json['reason'] as String?,
  status: (json['status'] as num).toInt(),
);

Map<String, dynamic> _$$ClientClubCardFreezeImplToJson(
  _$ClientClubCardFreezeImpl instance,
) => <String, dynamic>{
  'id': instance.id,
  'starts_at': instance.startsAt.toIso8601String(),
  'ends_at': instance.endsAt.toIso8601String(),
  'actual_ends_at': instance.actualEndsAt?.toIso8601String(),
  'days': instance.days,
  'reason': instance.reason,
  'status': instance.status,
};

_$ClientClubCardOperationImpl _$$ClientClubCardOperationImplFromJson(
  Map<String, dynamic> json,
) => _$ClientClubCardOperationImpl(
  id: json['id'] as String,
  kind: (json['kind'] as num).toInt(),
  serviceId: json['service_id'] as String?,
  serviceName: json['service_name'] as String?,
  quantity: (json['quantity'] as num).toInt(),
  days: (json['days'] as num?)?.toInt(),
  amount: (json['amount'] as num?)?.toDouble(),
  paymentSource: (json['payment_source'] as num?)?.toInt(),
  reason: json['reason'] as String?,
  occurredAt: DateTime.parse(json['occurred_at'] as String),
  createdBy: json['created_by'] as String?,
  createdByName: json['created_by_name'] as String?,
);

Map<String, dynamic> _$$ClientClubCardOperationImplToJson(
  _$ClientClubCardOperationImpl instance,
) => <String, dynamic>{
  'id': instance.id,
  'kind': instance.kind,
  'service_id': instance.serviceId,
  'service_name': instance.serviceName,
  'quantity': instance.quantity,
  'days': instance.days,
  'amount': instance.amount,
  'payment_source': instance.paymentSource,
  'reason': instance.reason,
  'occurred_at': instance.occurredAt.toIso8601String(),
  'created_by': instance.createdBy,
  'created_by_name': instance.createdByName,
};

_$ClientClubCardImpl _$$ClientClubCardImplFromJson(Map<String, dynamic> json) =>
    _$ClientClubCardImpl(
      id: json['id'] as String,
      clientId: json['client_id'] as String,
      clientName: json['client_name'] as String,
      tariffId: json['tariff_id'] as String,
      tariffName: json['tariff_name'] as String,
      cardNumber: json['card_number'] as String,
      status: (json['status'] as num).toInt(),
      purchaseDate: DateTime.parse(json['purchase_date'] as String),
      activationDate: json['activation_date'] == null
          ? null
          : DateTime.parse(json['activation_date'] as String),
      expiresAt: json['expires_at'] == null
          ? null
          : DateTime.parse(json['expires_at'] as String),
      price: (json['price'] as num).toDouble(),
      paymentStatus: (json['payment_status'] as num).toInt(),
      paymentSource: (json['payment_source'] as num?)?.toInt(),
      visitLimitMode: (json['visit_limit_mode'] as num).toInt(),
      visitLimit: (json['visit_limit'] as num?)?.toInt(),
      remainingVisits: (json['remaining_visits'] as num?)?.toInt(),
      freezeAllowed: json['freeze_allowed'] as bool,
      freezeMinDays: (json['freeze_min_days'] as num).toInt(),
      freezeMaxDays: (json['freeze_max_days'] as num).toInt(),
      validityDays: (json['validity_days'] as num).toInt(),
      blockedReason: json['blocked_reason'] as String?,
      blockedAt: json['blocked_at'] == null
          ? null
          : DateTime.parse(json['blocked_at'] as String),
      closedReason: json['closed_reason'] as String?,
      closedAt: json['closed_at'] == null
          ? null
          : DateTime.parse(json['closed_at'] as String),
      archivedAt: json['archived_at'] == null
          ? null
          : DateTime.parse(json['archived_at'] as String),
      archivedBy: json['archived_by'] as String?,
      archivedReason: json['archived_reason'] as String?,
      services:
          (json['services'] as List<dynamic>?)
              ?.map(
                (e) => ClientClubCardServiceBalance.fromJson(
                  e as Map<String, dynamic>,
                ),
              )
              .toList() ??
          const <ClientClubCardServiceBalance>[],
      schedules:
          (json['schedules'] as List<dynamic>?)
              ?.map(
                (e) => ClubCardAccessWindow.fromJson(e as Map<String, dynamic>),
              )
              .toList() ??
          const <ClubCardAccessWindow>[],
      activeFreeze: json['active_freeze'] == null
          ? null
          : ClientClubCardFreeze.fromJson(
              json['active_freeze'] as Map<String, dynamic>,
            ),
      operations:
          (json['operations'] as List<dynamic>?)
              ?.map(
                (e) =>
                    ClientClubCardOperation.fromJson(e as Map<String, dynamic>),
              )
              .toList() ??
          const <ClientClubCardOperation>[],
      accessAllowed: json['access_allowed'] as bool? ?? false,
      accessReason: json['access_reason'] as String? ?? '',
      createdAt: json['created_at'] == null
          ? null
          : DateTime.parse(json['created_at'] as String),
      updatedAt: json['updated_at'] == null
          ? null
          : DateTime.parse(json['updated_at'] as String),
    );

Map<String, dynamic> _$$ClientClubCardImplToJson(
  _$ClientClubCardImpl instance,
) => <String, dynamic>{
  'id': instance.id,
  'client_id': instance.clientId,
  'client_name': instance.clientName,
  'tariff_id': instance.tariffId,
  'tariff_name': instance.tariffName,
  'card_number': instance.cardNumber,
  'status': instance.status,
  'purchase_date': instance.purchaseDate.toIso8601String(),
  'activation_date': instance.activationDate?.toIso8601String(),
  'expires_at': instance.expiresAt?.toIso8601String(),
  'price': instance.price,
  'payment_status': instance.paymentStatus,
  'payment_source': instance.paymentSource,
  'visit_limit_mode': instance.visitLimitMode,
  'visit_limit': instance.visitLimit,
  'remaining_visits': instance.remainingVisits,
  'freeze_allowed': instance.freezeAllowed,
  'freeze_min_days': instance.freezeMinDays,
  'freeze_max_days': instance.freezeMaxDays,
  'validity_days': instance.validityDays,
  'blocked_reason': instance.blockedReason,
  'blocked_at': instance.blockedAt?.toIso8601String(),
  'closed_reason': instance.closedReason,
  'closed_at': instance.closedAt?.toIso8601String(),
  'archived_at': instance.archivedAt?.toIso8601String(),
  'archived_by': instance.archivedBy,
  'archived_reason': instance.archivedReason,
  'services': instance.services,
  'schedules': instance.schedules,
  'active_freeze': instance.activeFreeze,
  'operations': instance.operations,
  'access_allowed': instance.accessAllowed,
  'access_reason': instance.accessReason,
  'created_at': instance.createdAt?.toIso8601String(),
  'updated_at': instance.updatedAt?.toIso8601String(),
};
