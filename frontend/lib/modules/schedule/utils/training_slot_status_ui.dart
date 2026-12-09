import 'package:fitman_common/modules/schedule/training_slot_status.dart';
import 'package:flutter/material.dart';

/// Подписи и цвета статусов слота.
extension TrainingSlotStatusUi on TrainingSlotStatus {
  String get displayName => switch (this) {
        TrainingSlotStatus.draft => 'Оформление',
        TrainingSlotStatus.published => 'К исполнению',
      };

  Color get color => switch (this) {
        TrainingSlotStatus.draft => Colors.orange,
        TrainingSlotStatus.published => Colors.green,
      };

  IconData get icon => switch (this) {
        TrainingSlotStatus.draft => Icons.edit_note,
        TrainingSlotStatus.published => Icons.play_circle_outline,
      };
}
