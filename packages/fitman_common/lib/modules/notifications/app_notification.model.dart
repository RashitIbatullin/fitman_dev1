// ignore_for_file: invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';

part 'app_notification.model.freezed.dart';
part 'app_notification.model.g.dart';

/// Тип уведомления. Код хранится в БД как текст.
enum NotificationType {
  lessonScheduled('lesson_scheduled'),
  lessonCancelled('lesson_cancelled'),
  lessonRescheduled('lesson_rescheduled'),
  lessonRoomChanged('lesson_room_changed'),
  lessonReminder('lesson_reminder'),
  closureCancelled('closure_cancelled'),
  groupAnnouncement('group_announcement'),
  slotBooking('slot_booking'),
  loginLead('login_lead'),
  chatMessage('chat_message'),
  integration1cError('integration_1c_error'),
  other('other');

  const NotificationType(this.code);

  final String code;

  static NotificationType fromCode(String code) {
    return NotificationType.values.firstWhere(
      (type) => type.code == code,
      orElse: () => NotificationType.other,
    );
  }
}

class NotificationTypeConverter
    implements JsonConverter<NotificationType, String> {
  const NotificationTypeConverter();

  @override
  NotificationType fromJson(String json) => NotificationType.fromCode(json);

  @override
  String toJson(NotificationType object) => object.code;
}

/// Уведомление пользователю в приложении.
@freezed
class AppNotification with _$AppNotification {
  const factory AppNotification({
    required String id,
    @NotificationTypeConverter() required NotificationType type,
    required String title,
    required String body,
    String? lessonId,
    DateTime? lessonStartAt,
    DateTime? oldStartAt,
    String? leadId,
    String? chatId,
    DateTime? readAt,
    required DateTime createdAt,
  }) = _AppNotification;

  factory AppNotification.fromJson(Map<String, dynamic> json) =>
      _$AppNotificationFromJson(json);
}
