import 'package:freezed_annotation/freezed_annotation.dart';

part 'schedule_item.model.freezed.dart';
part 'schedule_item.model.g.dart';

@freezed
class ScheduleItem with _$ScheduleItem {
  const factory ScheduleItem({
    required String id,
    required String trainingPlanName,
    @Default(0) int caloriesOut,
    required DateTime startTime,
    required DateTime endTime,
    required String status,
    required String trainerName,
    @Default(1) int format,
    @Default('Индивидуальное') String formatTitle,
    @Default('Запланировано') String statusTitle,
    String? roomName,
    String? zoneName,
    String? groupName,
    String? instructorName,
    String? clientName,
    @Default([]) List<String> participantNames,
    @Default(0) int participantsCount,
    @Default(false) bool isDraft,
    String? cancelReasonTitle,
    DateTime? rescheduledFrom,
    String? rescheduleReason,
    String? rescheduleReasonTitle,
  }) = _ScheduleItem;

  factory ScheduleItem.fromJson(Map<String, dynamic> json) =>
      _$ScheduleItemFromJson(json);
}
