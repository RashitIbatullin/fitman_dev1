// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'partner_company.model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PartnerCompany _$PartnerCompanyFromJson(Map<String, dynamic> json) =>
    PartnerCompany(
      id: json['id'] as String?,
      name: json['name'] as String,
      description: json['description'] as String?,
      inn: json['inn'] as String?,
      contactName: json['contact_name'] as String?,
      contactPhone: json['contact_phone'] as String?,
      contactEmail: json['contact_email'] as String?,
      contractNumber: json['contract_number'] as String?,
      contractStartsOn: json['contract_starts_on'] == null
          ? null
          : DateTime.parse(json['contract_starts_on'] as String),
      contractEndsOn: json['contract_ends_on'] == null
          ? null
          : DateTime.parse(json['contract_ends_on'] as String),
      isActive: json['is_active'] as bool? ?? true,
      clientIds:
          (json['client_ids'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          const [],
      clientCount: (json['client_count'] as num?)?.toInt() ?? 0,
      archivedAt: json['archived_at'] == null
          ? null
          : DateTime.parse(json['archived_at'] as String),
      createdAt: json['created_at'] == null
          ? null
          : DateTime.parse(json['created_at'] as String),
      updatedAt: json['updated_at'] == null
          ? null
          : DateTime.parse(json['updated_at'] as String),
    );

Map<String, dynamic> _$PartnerCompanyToJson(PartnerCompany instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'description': instance.description,
      'inn': instance.inn,
      'contact_name': instance.contactName,
      'contact_phone': instance.contactPhone,
      'contact_email': instance.contactEmail,
      'contract_number': instance.contractNumber,
      'contract_starts_on': instance.contractStartsOn?.toIso8601String(),
      'contract_ends_on': instance.contractEndsOn?.toIso8601String(),
      'is_active': instance.isActive,
      'client_ids': instance.clientIds,
      'client_count': instance.clientCount,
      'archived_at': instance.archivedAt?.toIso8601String(),
      'created_at': instance.createdAt?.toIso8601String(),
      'updated_at': instance.updatedAt?.toIso8601String(),
    };

CorporateSlotBooking _$CorporateSlotBookingFromJson(
  Map<String, dynamic> json,
) => CorporateSlotBooking(
  id: json['id'] as String?,
  partnerCompanyId: json['partner_company_id'] as String,
  partnerCompanyName: json['partner_company_name'] as String?,
  roomId: json['room_id'] as String?,
  roomName: json['room_name'] as String?,
  roomZoneId: json['room_zone_id'] as String?,
  roomZoneName: json['room_zone_name'] as String?,
  trainerId: json['trainer_id'] as String?,
  trainerName: json['trainer_name'] as String?,
  instructorId: json['instructor_id'] as String?,
  instructorName: json['instructor_name'] as String?,
  title: json['title'] as String,
  purpose: json['purpose'] as String?,
  periodStart: DateTime.parse(json['period_start'] as String),
  periodEnd: DateTime.parse(json['period_end'] as String),
  weekdays: (json['weekdays'] as List<dynamic>)
      .map((e) => (e as num).toInt())
      .toList(),
  startHour: (json['start_hour'] as num?)?.toInt() ?? 9,
  startMinute: (json['start_minute'] as num?)?.toInt() ?? 0,
  durationMinutes: (json['duration_minutes'] as num?)?.toInt() ?? 60,
  capacity: (json['capacity'] as num?)?.toInt() ?? 1,
  pricePerSession: (json['price_per_session'] as num?)?.toDouble() ?? 0,
  paymentStatus:
      (json['payment_status'] as num?)?.toInt() ??
      CorporateBookingPaymentStatus.notRequired,
  status: (json['status'] as num?)?.toInt() ?? CorporateBookingStatus.active,
  notes: json['notes'] as String?,
  createdAt: json['created_at'] == null
      ? null
      : DateTime.parse(json['created_at'] as String),
  updatedAt: json['updated_at'] == null
      ? null
      : DateTime.parse(json['updated_at'] as String),
);

Map<String, dynamic> _$CorporateSlotBookingToJson(
  CorporateSlotBooking instance,
) => <String, dynamic>{
  'id': instance.id,
  'partner_company_id': instance.partnerCompanyId,
  'partner_company_name': instance.partnerCompanyName,
  'room_id': instance.roomId,
  'room_name': instance.roomName,
  'room_zone_id': instance.roomZoneId,
  'room_zone_name': instance.roomZoneName,
  'trainer_id': instance.trainerId,
  'trainer_name': instance.trainerName,
  'instructor_id': instance.instructorId,
  'instructor_name': instance.instructorName,
  'title': instance.title,
  'purpose': instance.purpose,
  'period_start': instance.periodStart.toIso8601String(),
  'period_end': instance.periodEnd.toIso8601String(),
  'weekdays': instance.weekdays,
  'start_hour': instance.startHour,
  'start_minute': instance.startMinute,
  'duration_minutes': instance.durationMinutes,
  'capacity': instance.capacity,
  'price_per_session': instance.pricePerSession,
  'payment_status': instance.paymentStatus,
  'status': instance.status,
  'notes': instance.notes,
  'created_at': instance.createdAt?.toIso8601String(),
  'updated_at': instance.updatedAt?.toIso8601String(),
};

AnalyticGroupMailing _$AnalyticGroupMailingFromJson(
  Map<String, dynamic> json,
) => AnalyticGroupMailing(
  id: json['id'] as String,
  groupId: json['group_id'] as String,
  title: json['title'] as String,
  body: json['body'] as String,
  recipientsCount: (json['recipients_count'] as num?)?.toInt() ?? 0,
  authorName: json['author_name'] as String?,
  createdAt: json['created_at'] == null
      ? null
      : DateTime.parse(json['created_at'] as String),
);

Map<String, dynamic> _$AnalyticGroupMailingToJson(
  AnalyticGroupMailing instance,
) => <String, dynamic>{
  'id': instance.id,
  'group_id': instance.groupId,
  'title': instance.title,
  'body': instance.body,
  'recipients_count': instance.recipientsCount,
  'author_name': instance.authorName,
  'created_at': instance.createdAt?.toIso8601String(),
};
