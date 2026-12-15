import 'package:fitman_backend/modules/notifications/services/lesson_reminder_service.dart';
import 'package:test/test.dart';

void main() {
  group('Напоминания о занятии', () {
    test('клиент получает 24 часа, 2 часа и 15 минут', () {
      expect(
        lessonReminderMinutesBefore(
          isClient: true,
          isStaff: false,
          timeUntilStart: const Duration(hours: 24),
        ),
        24 * 60,
      );
      expect(
        lessonReminderMinutesBefore(
          isClient: true,
          isStaff: false,
          timeUntilStart: const Duration(hours: 2),
        ),
        2 * 60,
      );
      expect(
        lessonReminderMinutesBefore(
          isClient: true,
          isStaff: false,
          timeUntilStart: const Duration(minutes: 15),
        ),
        15,
      );
    });

    test('клиент не получает напоминание между порогами', () {
      expect(
        lessonReminderMinutesBefore(
          isClient: true,
          isStaff: false,
          timeUntilStart: const Duration(hours: 12),
        ),
        isNull,
      );
      expect(
        lessonReminderMinutesBefore(
          isClient: true,
          isStaff: false,
          timeUntilStart: const Duration(hours: 1),
        ),
        isNull,
      );
    });

    test('сотрудник получает только напоминание за 15 минут', () {
      expect(
        lessonReminderMinutesBefore(
          isClient: false,
          isStaff: true,
          timeUntilStart: const Duration(minutes: 15),
        ),
        15,
      );
      expect(
        lessonReminderMinutesBefore(
          isClient: false,
          isStaff: true,
          timeUntilStart: const Duration(hours: 2),
        ),
        isNull,
      );
      expect(
        lessonReminderMinutesBefore(
          isClient: false,
          isStaff: true,
          timeUntilStart: const Duration(hours: 24),
        ),
        isNull,
      );
    });

    test('клиент-сотрудник получает клиентский набор напоминаний', () {
      expect(
        lessonReminderMinutesBefore(
          isClient: true,
          isStaff: true,
          timeUntilStart: const Duration(hours: 24),
        ),
        24 * 60,
      );
      expect(
        lessonReminderMinutesBefore(
          isClient: true,
          isStaff: true,
          timeUntilStart: const Duration(hours: 2),
        ),
        2 * 60,
      );
      expect(
        lessonReminderMinutesBefore(
          isClient: true,
          isStaff: true,
          timeUntilStart: const Duration(minutes: 15),
        ),
        15,
      );
    });

    test('уже начавшееся занятие не напоминается', () {
      expect(
        lessonReminderMinutesBefore(
          isClient: true,
          isStaff: true,
          timeUntilStart: const Duration(minutes: -1),
        ),
        isNull,
      );
    });
  });
}
