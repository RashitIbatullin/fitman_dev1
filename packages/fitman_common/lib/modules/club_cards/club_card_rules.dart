import 'club_card_tariff.model.dart';

/// Статусы выпущенной клубной карты.
abstract final class ClubCardStatus {
  static const int sold = 0;
  static const int active = 1;
  static const int frozen = 2;
  static const int expired = 3;
  static const int exhausted = 4;
  static const int blocked = 5;
  static const int closed = 6;
}

/// Режим общего лимита посещений по карте.
abstract final class ClubCardLimitMode {
  static const int unlimited = 0;
  static const int total = 1;
  static const int perService = 2;
}

/// Режим лимита включённой услуги.
abstract final class ClubCardServiceLimitMode {
  static const int unlimited = 0;
  static const int limited = 1;
}

/// Виды операций журнала карты.
abstract final class ClubCardOperationKind {
  static const int sale = 1;
  static const int activation = 2;
  static const int freeze = 3;
  static const int unfreeze = 4;
  static const int extension = 5;
  static const int block = 6;
  static const int unblock = 7;
  static const int close = 8;
  static const int consume = 9;
  static const int restore = 10;
  static const int payment = 11;
  static const int archive = 12;
  static const int unarchive = 13;
}

/// Статус заморозки.
abstract final class ClubCardFreezeStatus {
  static const int active = 1;
  static const int finished = 2;
}

/// Ошибка проверки срока заморозки.
enum ClubCardFreezeError { notAllowed, invalidDays, tooShort, tooLong }

/// Общие правила клубных карт без Flutter и без БД.
///
/// Backend и frontend используют один результат проверки окон, заморозки
/// и расчёта нового срока действия карты.
abstract final class ClubCardRules {
  static const int minutesInDay = 24 * 60;

  /// Разбирает время `ЧЧ:ММ` в минуты от начала суток.
  static int? parseTimeToMinutes(String value) {
    final parts = value.trim().split(':');
    if (parts.length < 2) return null;
    final hours = int.tryParse(parts[0]);
    final minutes = int.tryParse(parts[1]);
    if (hours == null || minutes == null) return null;
    if (hours < 0 || hours > 23 || minutes < 0 || minutes > 59) return null;
    return hours * 60 + minutes;
  }

  /// Текущая минута суток в формате `ЧЧ:ММ`; нужна для отображения.
  static String minutesToTime(int minutes) {
    final normalized = minutes.clamp(0, minutesInDay - 1);
    final hours = normalized ~/ 60;
    final mins = normalized % 60;
    return '${hours.toString().padLeft(2, '0')}:'
        '${mins.toString().padLeft(2, '0')}';
  }

  /// Попадает ли момент (день недели и минута суток) в одно из активных окон.
  ///
  /// День недели — ISO: 1 — понедельник, 7 — воскресенье.
  static bool matchesAccessWindows({
    required int weekday,
    required int minuteOfDay,
    required Iterable<ClubCardAccessWindow> windows,
  }) {
    for (final window in windows) {
      if (!window.isActive || window.weekday != weekday) continue;
      final from = parseTimeToMinutes(window.timeFrom);
      final to = parseTimeToMinutes(window.timeTo);
      if (from == null || to == null || to <= from) continue;
      if (minuteOfDay >= from && minuteOfDay < to) return true;
    }
    return false;
  }

  /// Есть ли у карты настроенные активные окна.
  static bool hasActiveAccessWindows(Iterable<ClubCardAccessWindow> windows) {
    return windows.any((window) => window.isActive);
  }

  /// Проверяет срок заморозки по правилам тарифа.
  static ClubCardFreezeError? validateFreeze({
    required bool allowed,
    required int minDays,
    required int maxDays,
    required int days,
  }) {
    if (!allowed) return ClubCardFreezeError.notAllowed;
    if (days <= 0) return ClubCardFreezeError.invalidDays;
    if (days < minDays) return ClubCardFreezeError.tooShort;
    if (days > maxDays) return ClubCardFreezeError.tooLong;
    return null;
  }

  /// Срок действия после активации.
  static DateTime expiresAfterActivation(
    DateTime activation,
    int validityDays,
  ) {
    return activation.toUtc().add(Duration(days: validityDays));
  }

  /// Новый срок действия после продления: от текущего срока, если он ещё
  /// не истёк, иначе от текущего момента.
  static DateTime extendExpiry({
    required DateTime? currentExpiry,
    required DateTime now,
    required int days,
  }) {
    final base = currentExpiry != null && currentExpiry.isAfter(now)
        ? currentExpiry
        : now;
    return base.toUtc().add(Duration(days: days));
  }

  /// Фактически замороженные сутки: неполные сутки считаются полными,
  /// минимально — одни сутки.
  static int actualFreezeDays({
    required DateTime startsAt,
    required DateTime endsAt,
  }) {
    final diff = endsAt.toUtc().difference(startsAt.toUtc());
    if (diff.isNegative || diff == Duration.zero) return 0;
    final days = diff.inSeconds / Duration.secondsPerDay;
    return days.ceil().clamp(1, 100000);
  }

  /// Доступен ли проход по карте с учётом только статуса.
  static bool statusAllowsEntry(int status) => status == ClubCardStatus.active;
}
