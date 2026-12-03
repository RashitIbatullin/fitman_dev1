import 'dart:math';

import 'package:postgres/postgres.dart';

import 'package:fitman_backend/logging/app_logger.dart';

/// Заполняет предпочтения клиентов по времени занятий.
///
/// Набор сценариев повторяет реальные графики клиентов фитнес-центра:
/// пятидневка, сменная работа «2 через 2», только вечер, только утро,
/// только день и свободный весь день. Окна берутся из `work_schedules`,
/// чтобы сид не расходился с расписанием центра.
class ClientPreferenceSeeder {
  ClientPreferenceSeeder(this._connection);

  final Connection _connection;

  /// Доли сценариев в процентах; сумма — 100.
  static const List<int> _weights = [30, 30, 10, 10, 10, 10];

  /// Свободные дни для двух фаз графика «2 через 2».
  static const List<int> _phaseA = [1, 2, 5, 6];
  static const List<int> _phaseB = [2, 3, 6, 7];

  Future<void> seed(
    List<String> clientIds, {
    required String createdBy,
    int randomSeed = 42,
  }) async {
    if (clientIds.isEmpty) {
      return;
    }

    final windows = await _loadWindows();
    if (windows.isEmpty) {
      appLog.warning(
        '⚠️ Нет рабочих дней в work_schedules — предпочтения не заполнены.',
      );
      return;
    }

    final groups = _distribute(clientIds.length);
    final shuffled = [...clientIds]..shuffle(Random(randomSeed));

    var offset = 0;
    var totalRows = 0;
    for (var scenario = 0; scenario < _weights.length; scenario++) {
      final count = groups[scenario];
      for (var i = 0; i < count; i++) {
        final clientId = shuffled[offset + i];
        final windowsForClient = _windowsFor(
          scenario: scenario,
          // Чётность индекса даёт две фазы «2 через 2».
          variant: i.isEven ? 0 : 1,
          centerWindows: windows,
        );
        totalRows += await _saveClient(
          clientId: clientId,
          windows: windowsForClient,
          createdBy: createdBy,
        );
      }
      offset += count;
    }

    appLog.info(
      '🗓️ Предпочтения по времени: ${clientIds.length} клиентов, '
      '$totalRows окон.',
    );
  }

  /// Количество клиентов на сценарий; остаток округления уходит в первый.
  ///
  /// Доли берутся целочисленно, чтобы на малом числе клиентов (демо-режим)
  /// не появлялись отрицательные и лишние значения.
  List<int> _distribute(int total) {
    final counts = _weights.map((weight) => total * weight ~/ 100).toList();
    final diff = total - counts.fold<int>(0, (sum, value) => sum + value);
    counts[0] += diff;
    return counts;
  }

  Future<Map<int, _CenterWindow>> _loadWindows() async {
    final result = await _connection.execute(
      'SELECT day_of_week, start_time, end_time, is_day_off '
      'FROM work_schedules ORDER BY day_of_week',
    );
    final windows = <int, _CenterWindow>{};
    for (final row in result) {
      final isDayOff = row[3] as bool;
      if (isDayOff) continue;
      windows[(row[0] as num).toInt()] = _CenterWindow(
        start: _formatTime(row[1]),
        end: _formatTime(row[2]),
      );
    }
    return windows;
  }

  /// Набор окон клиента по сценарию; `variant` — фаза графика 2/2.
  List<_ClientWindow> _windowsFor({
    required int scenario,
    required int variant,
    required Map<int, _CenterWindow> centerWindows,
  }) {
    final result = <_ClientWindow>[];
    for (final entry in centerWindows.entries) {
      final day = entry.key;
      final window = entry.value;
      switch (scenario) {
        case 0:
          // Пятидневка: вечером по будням, весь день в выходные.
          if (day <= 5) {
            result.add(
              _ClientWindow(
                dayOfWeek: day,
                start: _later(window.start, '18:00'),
                end: window.end,
              ),
            );
          } else {
            result.add(
              _ClientWindow(
                dayOfWeek: day,
                start: window.start,
                end: window.end,
              ),
            );
          }
          break;
        case 1:
          // «2 через 2»: свободные дни целиком.
          final freeDays = variant == 0 ? _phaseA : _phaseB;
          if (freeDays.contains(day)) {
            result.add(
              _ClientWindow(
                dayOfWeek: day,
                start: window.start,
                end: window.end,
              ),
            );
          }
          break;
        case 2:
          // Только вечер.
          result.add(
            _ClientWindow(
              dayOfWeek: day,
              start: _later(window.start, '18:00'),
              end: window.end,
            ),
          );
          break;
        case 3:
          // Только утро.
          result.add(
            _ClientWindow(
              dayOfWeek: day,
              start: window.start,
              end: _earlier(window.end, '12:00'),
            ),
          );
          break;
        case 4:
          // Только день.
          result.add(
            _ClientWindow(
              dayOfWeek: day,
              start: _later(window.start, '12:00'),
              end: _earlier(window.end, '18:00'),
            ),
          );
          break;
        default:
          // Весь день.
          result.add(
            _ClientWindow(dayOfWeek: day, start: window.start, end: window.end),
          );
          break;
      }
    }
    return result
        .where((w) => _toMinutes(w.start) < _toMinutes(w.end))
        .toList();
  }

  Future<int> _saveClient({
    required String clientId,
    required List<_ClientWindow> windows,
    required String createdBy,
  }) async {
    await _connection.execute(
      Sql.named(
        'DELETE FROM client_schedule_preferences '
        'WHERE client_id = CAST(@clientId AS uuid)',
      ),
      parameters: {'clientId': clientId},
    );

    for (final window in windows) {
      await _connection.execute(
        Sql.named('''
          INSERT INTO client_schedule_preferences (
            client_id, day_of_week, preferred_start_time, preferred_end_time,
            created_by, updated_by
          ) VALUES (
            CAST(@clientId AS uuid), @dayOfWeek,
            CAST(@startTime AS time), CAST(@endTime AS time),
            CAST(@createdBy AS uuid), CAST(@createdBy AS uuid)
          )
        '''),
        parameters: {
          'clientId': clientId,
          'dayOfWeek': window.dayOfWeek,
          'startTime': window.start,
          'endTime': window.end,
          'createdBy': createdBy,
        },
      );
    }
    return windows.length;
  }

  static String _formatTime(Object? value) {
    if (value is Time) {
      return '${value.hour.toString().padLeft(2, '0')}:'
          '${value.minute.toString().padLeft(2, '0')}';
    }
    final text = value.toString();
    return text.length >= 5 ? text.substring(0, 5) : text;
  }

  static String _later(String first, String second) {
    return _toMinutes(first) >= _toMinutes(second) ? first : second;
  }

  static String _earlier(String first, String second) {
    return _toMinutes(first) <= _toMinutes(second) ? first : second;
  }

  static int _toMinutes(String time) {
    final parts = time.split(':');
    return int.parse(parts[0]) * 60 + int.parse(parts[1]);
  }
}

class _CenterWindow {
  const _CenterWindow({required this.start, required this.end});

  final String start;
  final String end;
}

class _ClientWindow {
  const _ClientWindow({
    required this.dayOfWeek,
    required this.start,
    required this.end,
  });

  final int dayOfWeek;
  final String start;
  final String end;
}
