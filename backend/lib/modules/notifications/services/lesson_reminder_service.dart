import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/logging/app_logger.dart';
import 'package:fitman_backend/modules/notifications/repositories/lesson_reminder_repository.dart';
import 'package:fitman_backend/modules/notifications/repositories/notification_repository.dart';
import 'package:fitman_common/fitman_common.dart';

/// Допустимое опоздание планировщика при срабатывании напоминания.
const _reminderGrace = Duration(minutes: 5);

/// Минуты до занятия, за которые нужно отправить напоминание.
///
/// Клиенты получают три напоминания: за 24 часа, за 2 часа и за 15 минут.
/// Сотрудникам, проводящим занятие, отправляется только напоминание за
/// 15 минут. Если пользователь одновременно клиент и сотрудник, действует
/// клиентский набор напоминаний.
int? lessonReminderMinutesBefore({
  required bool isClient,
  required bool isStaff,
  required Duration timeUntilStart,
}) {
  if (timeUntilStart <= Duration.zero) return null;

  bool isDue(Duration threshold) =>
      timeUntilStart <= threshold &&
      timeUntilStart > threshold - _reminderGrace;

  if (isClient) {
    if (isDue(const Duration(hours: 24))) return 24 * 60;
    if (isDue(const Duration(hours: 2))) return 2 * 60;
    if (isDue(const Duration(minutes: 15))) return 15;
    return null;
  }
  if (isStaff && isDue(const Duration(minutes: 15))) return 15;
  return null;
}

/// Периодическая рассылка напоминаний о предстоящих занятиях.
///
/// Запускается из `bin/server.dart`; повторные напоминания защищены
/// журналом `lesson_reminders`.
class LessonReminderService {
  LessonReminderService(
    this._db, {
    LessonReminderRepository? reminders,
    NotificationRepository? notifications,
  }) : _reminders = reminders ?? const LessonReminderRepositoryImpl(),
       _notifications = notifications ?? NotificationRepositoryImpl(_db);

  final Database _db;
  final LessonReminderRepository _reminders;
  final NotificationRepository _notifications;

  Future<int> sendDueReminders({DateTime? now}) async {
    final current = (now ?? DateTime.now()).toUtc();
    final horizon = current.add(const Duration(hours: 24, minutes: 2));

    final sent = await _db.runTx((session) async {
      final lessons = await _reminders.getUpcomingLessons(
        session,
        from: current,
        to: horizon,
      );
      var count = 0;
      for (final lesson in lessons) {
        final untilStart = lesson.startAt.difference(current);
        if (untilStart <= Duration.zero) continue;

        final recipients = await _reminders.getRecipients(session, lesson.id);
        for (final recipient in recipients) {
          final minutes = lessonReminderMinutesBefore(
            isClient: recipient.isClient,
            isStaff: recipient.isStaff,
            timeUntilStart: untilStart,
          );
          if (minutes == null) continue;

          final claimed = await _reminders.claim(
            session,
            lessonId: lesson.id,
            userId: recipient.userId,
            lessonStartAt: lesson.startAt,
            minutesBefore: minutes,
          );
          if (!claimed) continue;

          await _notifications.insertMany(
            session,
            userIds: [recipient.userId],
            type: NotificationType.lessonReminder.code,
            title: 'Напоминание о занятии',
            body: _reminderBody(minutes),
            lessonId: lesson.id,
            lessonStartAt: lesson.startAt,
          );
          count++;
        }
      }
      return count;
    });

    if (sent > 0) {
      appLog.info('Отправлены напоминания о занятиях', fields: {'count': sent});
    }
    return sent;
  }

  String _reminderBody(int minutes) {
    if (minutes >= 24 * 60) {
      return 'Занятие начнётся через 24 часа.';
    }
    if (minutes >= 2 * 60) {
      return 'Занятие начнётся через 2 часа.';
    }
    return 'Занятие начнётся через 15 минут.';
  }
}
