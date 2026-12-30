// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'equipment_booking.model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

EquipmentBookingAvailability _$EquipmentBookingAvailabilityFromJson(
  Map<String, dynamic> json,
) => EquipmentBookingAvailability(
  available: json['available'] as bool,
  canQueue: json['can_queue'] as bool,
  reasons:
      (json['reasons'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      const [],
  conflicts:
      (json['conflicts'] as List<dynamic>?)
          ?.map((e) => EquipmentBooking.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
);

Map<String, dynamic> _$EquipmentBookingAvailabilityToJson(
  EquipmentBookingAvailability instance,
) => <String, dynamic>{
  'available': instance.available,
  'can_queue': instance.canQueue,
  'reasons': instance.reasons,
  'conflicts': instance.conflicts,
};

_$EquipmentBookingImpl _$$EquipmentBookingImplFromJson(
  Map<String, dynamic> json,
) => _$EquipmentBookingImpl(
  id: json['id'] as String? ?? '',
  equipmentItemId: json['equipment_item_id'] as String,
  bookedById: json['booked_by_id'] as String? ?? '',
  startTime: DateTime.parse(json['start_time'] as String),
  endTime: DateTime.parse(json['end_time'] as String),
  lessonId: json['lesson_id'] as String?,
  trainingGroupId: json['training_group_id'] as String?,
  purpose: json['purpose'] as String,
  status:
      $enumDecodeNullable(_$BookingStatusEnumMap, json['status']) ??
      BookingStatus.confirmed,
  notes: json['notes'] as String?,
  createdAt: json['created_at'] == null
      ? null
      : DateTime.parse(json['created_at'] as String),
  updatedAt: json['updated_at'] == null
      ? null
      : DateTime.parse(json['updated_at'] as String),
);

Map<String, dynamic> _$$EquipmentBookingImplToJson(
  _$EquipmentBookingImpl instance,
) => <String, dynamic>{
  'id': instance.id,
  'equipment_item_id': instance.equipmentItemId,
  'booked_by_id': instance.bookedById,
  'start_time': instance.startTime.toIso8601String(),
  'end_time': instance.endTime.toIso8601String(),
  'lesson_id': instance.lessonId,
  'training_group_id': instance.trainingGroupId,
  'purpose': instance.purpose,
  'status': _$BookingStatusEnumMap[instance.status]!,
  'notes': instance.notes,
  'created_at': instance.createdAt?.toIso8601String(),
  'updated_at': instance.updatedAt?.toIso8601String(),
};

const _$BookingStatusEnumMap = {
  BookingStatus.confirmed: 'confirmed',
  BookingStatus.active: 'active',
  BookingStatus.completed: 'completed',
  BookingStatus.cancelled: 'cancelled',
  BookingStatus.queued: 'queued',
};
