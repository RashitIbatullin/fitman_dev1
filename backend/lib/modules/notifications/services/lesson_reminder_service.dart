import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/logging/app_logger.dart';
import 'package:fitman_backend/modules/notifications/repositories/lesson_reminder_repository.dart';
import 'package:fitman_backend/modules/notifications/repositories/notification_repository.dart';
import 'package:fitman_backend/modules/notifications/services/notification_service.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:postgres/postgres.dart';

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
       _notifications = NotificationService(
         notifications ?? NotificationRepositoryImpl(_db),
       );

  final Database _db;
  final LessonReminderRepository _reminders;
  final NotificationService _notifications;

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
          final preferenceRows = await session.execute(
            Sql.named('''
              SELECT lesson_reminder_minutes
                FROM notification_preferences
               WHERE user_id = CAST(@userId AS uuid)
            '''),
            parameters: {'userId': recipient.userId},
          );
          final customMinutes = preferenceRows.isEmpty
              ? null
              : (preferenceRows.first[0] as num?)?.toInt();
          final int? minutes;
          if (customMinutes != null) {
            // Пользователь переопределил время напоминания: вместо набора
            // 24 ч / 2 ч / 15 мин действует одно выбранное значение.
            final threshold = Duration(minutes: customMinutes);
            minutes =
                untilStart <= threshold &&
                    untilStart > threshold - _reminderGrace
                ? customMinutes
                : null;
          } else {
            minutes = lessonReminderMinutesBefore(
              isClient: recipient.isClient,
              isStaff: recipient.isStaff,
              timeUntilStart: untilStart,
            );
          }
          if (minutes == null) continue;

          final claimed = await _reminders.claim(
            session,
            lessonId: lesson.id,
            userId: recipient.userId,
            lessonStartAt: lesson.startAt,
            minutesBefore: minutes,
          );
          if (!claimed) continue;

          await _notifications.notifyUsers(
            session,
            userIds: [recipient.userId],
            type: NotificationType.lessonReminder,
            title: 'Напоминание о занятии',
            body: _reminderBody(minutes),
            eventKey:
                'lesson_reminder:${lesson.id}:${recipient.userId}:'
                '${lesson.startAt.toUtc().toIso8601String()}:$minutes',
            lessonId: lesson.id,
            lessonStartAt: lesson.startAt,
            metadata: {
              'lesson_title': 'Тренировка',
              'training_time': lesson.startAt.toUtc().toIso8601String(),
              'deep_link': 'fitman://lessons/${lesson.id}',
              'reminder_minutes': minutes,
            },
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
    if (minutes >= 60) {
      final hours = minutes / 60;
      return 'Занятие начнётся через ${hours == hours.roundToDouble() ? hours.round() : minutes} '
          '${hours == hours.roundToDouble() ? (hours.round() == 1 ? 'час' : 'ч.') : 'мин.'}.';
    }
    return minutes == 15
        ? 'Занятие начнётся через 15 минут.'
        : 'Занятие начнётся через $minutes минут.';
  }
}
