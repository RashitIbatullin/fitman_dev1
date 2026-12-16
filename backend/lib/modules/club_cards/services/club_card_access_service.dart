import 'package:fitman_backend/config/app_config.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/modules/club_cards/repositories/club_card_repository.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:postgres/postgres.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Проверка доступности прохода по карте в текущий момент.
///
/// Учитывает статус, архив, временные окна карты и (если окон нет) часы
/// работы центра. Время центра берётся из `center_settings`.
class ClubCardAccessService {
  ClubCardAccessService(this._database, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final Database _database;
  final DateTime Function() _clock;

  static bool _timeZonesInitialized = false;

  Future<({bool allowed, String reason})> evaluate(
    ClubCardRow row,
    List<ClubCardAccessWindow> schedules, {
    Session? session,
  }) async {
    if (row.archivedAt != null) {
      return (allowed: false, reason: 'Карта в архиве');
    }
    if (row.status != ClubCardStatus.active) {
      return (allowed: false, reason: _statusReason(row.status));
    }

    final now = _clock().toUtc();
    final timezone = await _centerTimezone(session: session);
    if (!_timeZonesInitialized) {
      tzdata.initializeTimeZones();
      _timeZonesInitialized = true;
    }
    final local = tz.TZDateTime.from(now, tz.getLocation(timezone));
    final weekday = local.weekday;
    final minute = local.hour * 60 + local.minute;

    if (ClubCardRules.hasActiveAccessWindows(schedules)) {
      final allowed = ClubCardRules.matchesAccessWindows(
        weekday: weekday,
        minuteOfDay: minute,
        windows: schedules,
      );
      return (
        allowed: allowed,
        reason: allowed
            ? 'Доступ разрешён'
            : 'Сейчас вне разрешённого времени доступа',
      );
    }

    // Окон нет — доступ в часы работы центра.
    final conn = session ?? await _database.connection;
    final rows = await conn.execute(
      Sql.named('''
        SELECT start_time, end_time, is_day_off
          FROM work_schedules
         WHERE day_of_week = @weekday AND archived_at IS NULL
         LIMIT 1
      '''),
      parameters: {'weekday': weekday},
    );
    if (rows.isEmpty) {
      return (
        allowed: false,
        reason: 'На сегодня нет расписания работы центра',
      );
    }
    final scheduleRow = rows.first;
    if (scheduleRow[2] as bool? ?? false) {
      return (allowed: false, reason: 'Сегодня центр не работает');
    }
    final from = ClubCardRules.parseTimeToMinutes(_timeText(scheduleRow[0]));
    final to = ClubCardRules.parseTimeToMinutes(_timeText(scheduleRow[1]));
    if (from == null || to == null) {
      return (allowed: false, reason: 'Не удалось определить часы работы');
    }
    final allowed = minute >= from && minute < to;
    return (
      allowed: allowed,
      reason: allowed ? 'Доступ разрешён' : 'Сейчас вне часов работы центра',
    );
  }

  Future<String> _centerTimezone({Session? session}) async {
    try {
      final conn = session ?? await _database.connection;
      final rows = await conn.execute(
        'SELECT timezone FROM center_settings LIMIT 1',
      );
      if (rows.isNotEmpty) {
        final value = rows.first[0]?.toString().trim() ?? '';
        if (value.isNotEmpty) return value;
      }
    } catch (_) {
      // Настройка недоступна — используем значение из конфигурации.
    }
    return AppConfig.instance.centerTimezone;
  }

  String _statusReason(int status) {
    return switch (status) {
      ClubCardStatus.sold => 'Карта не активирована',
      ClubCardStatus.frozen => 'Карта заморожена',
      ClubCardStatus.expired => 'Срок действия карты истёк',
      ClubCardStatus.exhausted => 'Лимит посещений исчерпан',
      ClubCardStatus.blocked => 'Карта заблокирована',
      ClubCardStatus.closed => 'Карта закрыта',
      _ => 'Карта недоступна',
    };
  }

  static String _timeText(Object? value) {
    if (value is Time) {
      return '${value.hour.toString().padLeft(2, '0')}:'
          '${value.minute.toString().padLeft(2, '0')}';
    }
    final text = value?.toString() ?? '';
    return text.length >= 5 ? text.substring(0, 5) : text;
  }
}
