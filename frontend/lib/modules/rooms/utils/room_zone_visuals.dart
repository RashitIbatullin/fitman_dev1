import 'package:fitman_common/modules/rooms/room_zone.model.dart';
import 'package:flutter/material.dart';

/// Подписи и иконки зон зала — только во frontend.
extension RoomZoneTypeUi on RoomZoneType {
  String get displayName => switch (this) {
        RoomZoneType.cardio => 'Кардио',
        RoomZoneType.strength => 'Силовая',
        RoomZoneType.freeWeights => 'Свободные веса',
        RoomZoneType.functional => 'Функциональная',
        RoomZoneType.stretching => 'Растяжка',
        RoomZoneType.groupHall => 'Групповой зал',
        RoomZoneType.cycle => 'Сайкл',
        RoomZoneType.pool => 'Бассейн',
        RoomZoneType.martialArts => 'Единоборства',
        RoomZoneType.other => 'Прочее',
      };

  IconData get icon => switch (this) {
        RoomZoneType.cardio => Icons.directions_run,
        RoomZoneType.strength => Icons.fitness_center,
        RoomZoneType.freeWeights => Icons.sports_gymnastics,
        RoomZoneType.functional => Icons.sports_martial_arts,
        RoomZoneType.stretching => Icons.self_improvement,
        RoomZoneType.groupHall => Icons.groups,
        RoomZoneType.cycle => Icons.pedal_bike,
        RoomZoneType.pool => Icons.pool,
        RoomZoneType.martialArts => Icons.sports_kabaddi,
        RoomZoneType.other => Icons.place_outlined,
      };
}

extension NoiseLevelUi on int {
  String get noiseLabel => switch (this) {
        1 => 'Тихо',
        3 => 'Громко',
        _ => 'Обычно',
      };
}
