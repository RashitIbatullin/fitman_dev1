// ignore_for_file: invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';

part 'room_zone.model.freezed.dart';
part 'room_zone.model.g.dart';

/// Тип зоны внутри зала.
enum RoomZoneType {
  cardio(1),
  strength(2),
  freeWeights(3),
  functional(4),
  stretching(5),
  groupHall(6),
  cycle(7),
  pool(8),
  martialArts(9),
  other(10);

  const RoomZoneType(this.value);

  final int value;
}

class RoomZoneTypeConverter implements JsonConverter<RoomZoneType, int> {
  const RoomZoneTypeConverter();

  @override
  RoomZoneType fromJson(int json) {
    return RoomZoneType.values.firstWhere(
      (type) => type.value == json,
      orElse: () => RoomZoneType.other,
    );
  }

  @override
  int toJson(RoomZoneType object) => object.value;
}

/// Зона зала — единица бронирования внутри большого помещения.
@freezed
class RoomZone with _$RoomZone {
  const factory RoomZone({
    required String id,
    required String roomId,
    required String name,
    @RoomZoneTypeConverter() @Default(RoomZoneType.other) RoomZoneType zoneType,
    int? capacity,
    double? area,
    @Default(2) int noiseLevel,
    @Default(true) bool isActive,
    DateTime? archivedAt,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) = _RoomZone;

  factory RoomZone.fromJson(Map<String, dynamic> json) =>
      _$RoomZoneFromJson(json);
}
