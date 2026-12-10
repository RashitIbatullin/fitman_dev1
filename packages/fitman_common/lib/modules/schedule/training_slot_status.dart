/// Статус слота расписания.
///
/// Архив — отдельное состояние (`archived_at`), не статус.
enum TrainingSlotStatus {
  draft(1),
  published(2);

  const TrainingSlotStatus(this.value);

  final int value;

  static TrainingSlotStatus fromValue(int value) {
    return TrainingSlotStatus.values.firstWhere(
      (status) => status.value == value,
      orElse: () => TrainingSlotStatus.draft,
    );
  }
}
