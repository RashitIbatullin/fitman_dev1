import 'package:fitman_common/fitman_common.dart';
import 'package:test/test.dart';

void main() {
  group('ClubCardRules: временные окна', () {
    const windows = [
      ClubCardAccessWindow(
        weekday: 1,
        timeFrom: '09:00',
        timeTo: '16:00',
        isActive: true,
      ),
      ClubCardAccessWindow(
        weekday: 2,
        timeFrom: '09:00',
        timeTo: '16:00',
        isActive: false,
      ),
    ];

    test('доступ внутри окна и на границе начала', () {
      expect(
        ClubCardRules.matchesAccessWindows(
          weekday: 1,
          minuteOfDay: 9 * 60,
          windows: windows,
        ),
        isTrue,
      );
      expect(
        ClubCardRules.matchesAccessWindows(
          weekday: 1,
          minuteOfDay: 15 * 60 + 59,
          windows: windows,
        ),
        isTrue,
      );
    });

    test('окончание окна не включается, выключенное окно не действует', () {
      expect(
        ClubCardRules.matchesAccessWindows(
          weekday: 1,
          minuteOfDay: 16 * 60,
          windows: windows,
        ),
        isFalse,
      );
      expect(
        ClubCardRules.matchesAccessWindows(
          weekday: 2,
          minuteOfDay: 10 * 60,
          windows: windows,
        ),
        isFalse,
      );
    });

    test('пустой список не даёт доступа по окнам', () {
      expect(ClubCardRules.hasActiveAccessWindows(const []), isFalse);
      expect(
        ClubCardRules.matchesAccessWindows(
          weekday: 1,
          minuteOfDay: 10 * 60,
          windows: const [],
        ),
        isFalse,
      );
    });

    test('разбор и вывод времени', () {
      expect(ClubCardRules.parseTimeToMinutes('09:05'), 545);
      expect(ClubCardRules.parseTimeToMinutes('24:00'), isNull);
      expect(ClubCardRules.parseTimeToMinutes('abc'), isNull);
      expect(ClubCardRules.minutesToTime(545), '09:05');
    });
  });

  group('ClubCardRules: заморозка и срок', () {
    test('правила заморозки тарифа', () {
      expect(
        ClubCardRules.validateFreeze(
          allowed: false,
          minDays: 0,
          maxDays: 0,
          days: 7,
        ),
        ClubCardFreezeError.notAllowed,
      );
      expect(
        ClubCardRules.validateFreeze(
          allowed: true,
          minDays: 7,
          maxDays: 30,
          days: 0,
        ),
        ClubCardFreezeError.invalidDays,
      );
      expect(
        ClubCardRules.validateFreeze(
          allowed: true,
          minDays: 7,
          maxDays: 30,
          days: 6,
        ),
        ClubCardFreezeError.tooShort,
      );
      expect(
        ClubCardRules.validateFreeze(
          allowed: true,
          minDays: 7,
          maxDays: 30,
          days: 31,
        ),
        ClubCardFreezeError.tooLong,
      );
      expect(
        ClubCardRules.validateFreeze(
          allowed: true,
          minDays: 7,
          maxDays: 30,
          days: 14,
        ),
        isNull,
      );
    });

    test('продление от будущего срока и от текущего момента', () {
      final now = DateTime.utc(2026, 1, 10);
      expect(
        ClubCardRules.extendExpiry(
          currentExpiry: DateTime.utc(2026, 1, 20),
          now: now,
          days: 14,
        ),
        DateTime.utc(2026, 2, 3),
      );
      expect(
        ClubCardRules.extendExpiry(
          currentExpiry: DateTime.utc(2026, 1, 1),
          now: now,
          days: 14,
        ),
        DateTime.utc(2026, 1, 24),
      );
    });

    test('фактически замороженные дни округляются вверх', () {
      final start = DateTime.utc(2026, 1, 10, 12);
      expect(
        ClubCardRules.actualFreezeDays(
          startsAt: start,
          endsAt: start.add(const Duration(hours: 1)),
        ),
        1,
      );
      expect(
        ClubCardRules.actualFreezeDays(
          startsAt: start,
          endsAt: start.add(const Duration(days: 2)),
        ),
        2,
      );
      expect(
        ClubCardRules.actualFreezeDays(
          startsAt: start,
          endsAt: start.add(const Duration(hours: 25)),
        ),
        2,
      );
    });

    test('срок после активации', () {
      final activation = DateTime.utc(2026, 3, 1, 10);
      expect(
        ClubCardRules.expiresAfterActivation(activation, 30),
        DateTime.utc(2026, 3, 31, 10),
      );
    });
  });
}
