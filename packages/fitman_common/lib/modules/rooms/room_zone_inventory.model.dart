import 'package:freezed_annotation/freezed_annotation.dart';

part 'room_zone_inventory.model.freezed.dart';
part 'room_zone_inventory.model.g.dart';

/// Количественный учёт инвентаря в зоне: коврики, степы, гантели и т. п.
@freezed
class RoomZoneInventory with _$RoomZoneInventory {
  const factory RoomZoneInventory({
    required String id,
    String? zoneId,
    String? roomId,
    required String equipmentTypeId,
    String? equipmentTypeName,
    required int quantity,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) = _RoomZoneInventory;

  factory RoomZoneInventory.fromJson(Map<String, dynamic> json) =>
      _$RoomZoneInventoryFromJson(json);
}
