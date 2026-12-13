import 'package:freezed_annotation/freezed_annotation.dart';

part 'room_zone_inventory_check.model.freezed.dart';
part 'room_zone_inventory_check.model.g.dart';

/// Строка проверки инвентаря: ожидалось / фактически.
@freezed
class RoomZoneInventoryCheckItem with _$RoomZoneInventoryCheckItem {
  const factory RoomZoneInventoryCheckItem({
    required String equipmentTypeId,
    String? equipmentTypeName,
    required int expectedQuantity,
    required int actualQuantity,
    String? notes,
  }) = _RoomZoneInventoryCheckItem;

  factory RoomZoneInventoryCheckItem.fromJson(Map<String, dynamic> json) =>
      _$RoomZoneInventoryCheckItemFromJson(json);
}

/// Проверка инвентаря зоны.
@freezed
class RoomZoneInventoryCheck with _$RoomZoneInventoryCheck {
  const factory RoomZoneInventoryCheck({
    required String id,
    String? zoneId,
    String? roomId,
    String? checkedBy,
    String? checkedByName,
    DateTime? checkedAt,
    String? notes,
    @Default([]) List<RoomZoneInventoryCheckItem> items,
  }) = _RoomZoneInventoryCheck;

  factory RoomZoneInventoryCheck.fromJson(Map<String, dynamic> json) =>
      _$RoomZoneInventoryCheckFromJson(json);
}
