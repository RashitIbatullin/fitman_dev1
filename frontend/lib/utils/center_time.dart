import 'package:intl/intl.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Время центра.
///
/// Все времена в API — это UTC-моменты. Показывать их нужно в часовом поясе
/// центра, а не устройства: клиент может быть в другом городе, а расписание
/// принадлежит залу.
abstract final class CenterTime {
  static const String fallbackTimezone = 'Asia/Yekaterinburg';

  static String _timezone = fallbackTimezone;
  static tz.Location? _location;
  static bool _dataInitialized = false;

  static String get timezone => _timezone;

  static void _ensureData() {
    if (_dataInitialized) return;
    tzdata.initializeTimeZones();
    _dataInitialized = true;
  }

  /// Переключает пояс центра. Неизвестное имя игнорируется.
  static void configure(String timezone) {
    final value = timezone.trim();
    if (value.isEmpty) return;
    _ensureData();
    try {
      _location = tz.getLocation(value);
      _timezone = value;
    } catch (_) {
      // Оставляем прежний пояс: лучше показать время в известной зоне,
      // чем уронить экран из-за опечатки в настройке.
    }
  }

  static tz.Location get location {
    _ensureData();
    return _location ??= tz.getLocation(_timezone);
  }

  /// Список зон IANA для выбора в настройках.
  static List<String> get availableTimezones {
    _ensureData();
    final zones = tz.timeZoneDatabase.locations.keys.toList()..sort();
    return zones;
  }

  static tz.TZDateTime from(DateTime instant) {
    return tz.TZDateTime.from(instant.toUtc(), location);
  }

  static tz.TZDateTime now() => tz.TZDateTime.now(location);

  static String format(DateTime instant, String pattern, {String? locale}) {
    return DateFormat(pattern, locale).format(from(instant));
  }

  static String formatTime(DateTime instant) {
    return format(instant, 'HH:mm');
  }

  static String formatDate(DateTime instant) {
    return format(instant, 'dd.MM.yyyy');
  }
}

/// Замена `DateTime.toLocal()`: переводит момент в пояс центра.
///
/// Нужна, чтобы существующие `DateFormat.format(date.toLocal())`
/// отображали время зала, а не устройства.
extension CenterDateTimeExtension on DateTime {
  DateTime toCenter() => CenterTime.from(this);
}
