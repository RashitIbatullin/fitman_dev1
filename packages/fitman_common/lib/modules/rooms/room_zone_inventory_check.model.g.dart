// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'room_zone_inventory_check.model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$RoomZoneInventoryCheckItemImpl _$$RoomZoneInventoryCheckItemImplFromJson(
  Map<String, dynamic> json,
) => _$RoomZoneInventoryCheckItemImpl(
  equipmentTypeId: json['equipment_type_id'] as String,
  equipmentTypeName: json['equipment_type_name'] as String?,
  expectedQuantity: (json['expected_quantity'] as num).toInt(),
  actualQuantity: (json['actual_quantity'] as num).toInt(),
  notes: json['notes'] as String?,
);

Map<String, dynamic> _$$RoomZoneInventoryCheckItemImplToJson(
  _$RoomZoneInventoryCheckItemImpl instance,
) => <String, dynamic>{
  'equipment_type_id': instance.equipmentTypeId,
  'equipment_type_name': instance.equipmentTypeName,
  'expected_quantity': instance.expectedQuantity,
  'actual_quantity': instance.actualQuantity,
  'notes': instance.notes,
};

_$RoomZoneInventoryCheckImpl _$$RoomZoneInventoryCheckImplFromJson(
  Map<String, dynamic> json,
) => _$RoomZoneInventoryCheckImpl(
  id: json['id'] as String,
  zoneId: json['zone_id'] as String?,
  roomId: json['room_id'] as String?,
  checkedBy: json['checked_by'] as String?,
  checkedByName: json['checked_by_name'] as String?,
  checkedAt: json['checked_at'] == null
      ? null
      : DateTime.parse(json['checked_at'] as String),
  notes: json['notes'] as String?,
  items:
      (json['items'] as List<dynamic>?)
          ?.map(
            (e) =>
                RoomZoneInventoryCheckItem.fromJson(e as Map<String, dynamic>),
          )
          .toList() ??
      const [],
);

Map<String, dynamic> _$$RoomZoneInventoryCheckImplToJson(
  _$RoomZoneInventoryCheckImpl instance,
) => <String, dynamic>{
  'id': instance.id,
  'zone_id': instance.zoneId,
  'room_id': instance.roomId,
  'checked_by': instance.checkedBy,
  'checked_by_name': instance.checkedByName,
  'checked_at': instance.checkedAt?.toIso8601String(),
  'notes': instance.notes,
  'items': instance.items,
};
