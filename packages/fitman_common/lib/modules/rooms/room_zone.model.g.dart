// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'room_zone.model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$RoomZoneImpl _$$RoomZoneImplFromJson(Map<String, dynamic> json) =>
    _$RoomZoneImpl(
      id: json['id'] as String,
      roomId: json['room_id'] as String,
      name: json['name'] as String,
      zoneType: json['zone_type'] == null
          ? RoomZoneType.other
          : const RoomZoneTypeConverter().fromJson(
              (json['zone_type'] as num).toInt(),
            ),
      capacity: (json['capacity'] as num?)?.toInt(),
      area: (json['area'] as num?)?.toDouble(),
      noiseLevel: (json['noise_level'] as num?)?.toInt() ?? 2,
      isActive: json['is_active'] as bool? ?? true,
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

Map<String, dynamic> _$$RoomZoneImplToJson(_$RoomZoneImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'room_id': instance.roomId,
      'name': instance.name,
      'zone_type': const RoomZoneTypeConverter().toJson(instance.zoneType),
      'capacity': instance.capacity,
      'area': instance.area,
      'noise_level': instance.noiseLevel,
      'is_active': instance.isActive,
      'archived_at': instance.archivedAt?.toIso8601String(),
      'created_at': instance.createdAt?.toIso8601String(),
      'updated_at': instance.updatedAt?.toIso8601String(),
    };
