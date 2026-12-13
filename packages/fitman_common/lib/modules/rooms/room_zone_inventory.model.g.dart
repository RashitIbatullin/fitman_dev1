// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'room_zone_inventory.model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$RoomZoneInventoryImpl _$$RoomZoneInventoryImplFromJson(
  Map<String, dynamic> json,
) => _$RoomZoneInventoryImpl(
  id: json['id'] as String,
  zoneId: json['zone_id'] as String?,
  roomId: json['room_id'] as String?,
  equipmentTypeId: json['equipment_type_id'] as String,
  equipmentTypeName: json['equipment_type_name'] as String?,
  quantity: (json['quantity'] as num).toInt(),
  notes: json['notes'] as String?,
  createdAt: json['created_at'] == null
      ? null
      : DateTime.parse(json['created_at'] as String),
  updatedAt: json['updated_at'] == null
      ? null
      : DateTime.parse(json['updated_at'] as String),
);

Map<String, dynamic> _$$RoomZoneInventoryImplToJson(
  _$RoomZoneInventoryImpl instance,
) => <String, dynamic>{
  'id': instance.id,
  'zone_id': instance.zoneId,
  'room_id': instance.roomId,
  'equipment_type_id': instance.equipmentTypeId,
  'equipment_type_name': instance.equipmentTypeName,
  'quantity': instance.quantity,
  'notes': instance.notes,
  'created_at': instance.createdAt?.toIso8601String(),
  'updated_at': instance.updatedAt?.toIso8601String(),
};
