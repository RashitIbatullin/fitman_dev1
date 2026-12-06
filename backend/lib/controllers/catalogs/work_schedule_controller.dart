import 'dart:convert';

import 'package:postgres/postgres.dart';
import 'package:shelf/shelf.dart';

import '../../config/database.dart';
import '../../errors/app_exception.dart';

/// Расписание работы центра и проверка коллизий с помещениями и группами.
class WorkScheduleController {
  const WorkScheduleController._();

  static final RegExp _timePattern = RegExp(r'^([01]\d|2[0-3]):([0-5]\d)$');

  static Future<Response> getWorkSchedules(Request request) async {
    try {
      final db = Database();
      final connection = await db.connection;
      final result = await connection.execute(
        'SELECT * FROM work_schedules ORDER BY day_of_week',
      );
      final schedules = result.map(_rowToJson).toList();
      return Response.ok(jsonEncode(schedules));
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  /// Коллизии предлагаемого расписания с расписаниями помещений и групп.
  ///
  /// Вызывается до сохранения, чтобы UI мог показать список помещений
  /// и групп, из-за которых изменение невозможно.
  static Future<Response> getConflicts(Request request, String id) async {
    try {
      final db = Database();
      final connection = await db.connection;
      final existing = await _loadSchedule(connection, id);
      if (existing == null) {
        throw const NotFoundException('Расписание не найдено');
      }

      final query = request.url.queryParameters;
      final proposed = _WorkScheduleInput(
        id: id,
        dayOfWeek: existing.dayOfWeek,
        startTime: query['start_time'] ?? existing.startTime,
        endTime: query['end_time'] ?? existing.endTime,
        isDayOff: _parseBool(query['is_day_off']) ?? existing.isDayOff,
      );
      _validate(proposed);

      final conflicts = await _findConflicts(connection, proposed);
      return Response.ok(
        jsonEncode({'conflicts': conflicts}),
        headers: {'Content-Type': 'application/json'},
      );
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  static Future<Response> createWorkSchedule(Request request) async {
    try {
      final data =
          jsonDecode(await request.readAsString()) as Map<String, dynamic>;
      final input = _parseInput(data, requireId: false);
      _validate(input);

      final db = Database();
      final connection = await db.connection;
      final conflicts = await _findConflicts(connection, input);
      if (_hasConflicts(conflicts)) {
        return _conflictResponse(conflicts);
      }

      await connection.execute(
        Sql.named('''
          INSERT INTO work_schedules (
            day_of_week, start_time, end_time, is_day_off
          ) VALUES (
            @dayOfWeek, CAST(@startTime AS time), CAST(@endTime AS time), @isDayOff
          )
        '''),
        parameters: {
          'dayOfWeek': input.dayOfWeek,
          'startTime': input.startTime,
          'endTime': input.endTime,
          'isDayOff': input.isDayOff,
        },
      );
      return Response.ok(
        jsonEncode({'message': 'Work schedule created successfully'}),
      );
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  static Future<Response> updateWorkSchedule(Request request) async {
    try {
      final data =
          jsonDecode(await request.readAsString()) as Map<String, dynamic>;
      final input = _parseInput(data);
      _validate(input);

      final db = Database();
      final connection = await db.connection;
      final existing = await _loadSchedule(connection, input.id);
      if (existing == null) {
        throw const NotFoundException('Расписание не найдено');
      }

      final proposed = _WorkScheduleInput(
        id: input.id,
        dayOfWeek: existing.dayOfWeek,
        startTime: input.startTime,
        endTime: input.endTime,
        isDayOff: input.isDayOff,
      );

      final conflicts = await _findConflicts(connection, proposed);
      if (_hasConflicts(conflicts)) {
        return _conflictResponse(conflicts);
      }

      await connection.execute(
        Sql.named('''
          UPDATE work_schedules
          SET start_time = CAST(@startTime AS time),
              end_time = CAST(@endTime AS time),
              is_day_off = @isDayOff,
              updated_at = NOW()
          WHERE id = CAST(@id AS uuid)
        '''),
        parameters: {
          'id': proposed.id,
          'startTime': proposed.startTime,
          'endTime': proposed.endTime,
          'isDayOff': proposed.isDayOff,
        },
      );

      return Response.ok(
        jsonEncode({'message': 'Work schedule updated successfully'}),
      );
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  static Future<Response> deleteWorkSchedule(Request request) async {
    try {
      final data =
          jsonDecode(await request.readAsString()) as Map<String, dynamic>;
      final id = data['id']?.toString();
      if (id == null || id.isEmpty) {
        throw const ValidationException('Не указан идентификатор расписания');
      }

      final db = Database();
      final connection = await db.connection;
      await connection.execute(
        Sql.named(
          'UPDATE work_schedules SET archived_at = NOW() '
          'WHERE id = CAST(@id AS uuid)',
        ),
        parameters: {'id': id},
      );
      return Response.ok(
        jsonEncode({'message': 'Work schedule deleted successfully'}),
      );
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  /// Помещения и группы, чьё расписание не помещается в новые часы
  /// или попадает на новый выходной день.
  static Future<Map<String, Object?>> _findConflicts(
    Session session,
    _WorkScheduleInput schedule,
  ) async {
    final rooms = <Map<String, Object?>>[];
    final roomRows = await session.execute(
      Sql.named('''
        SELECT r.id, r.name, rs.open_time, rs.close_time
        FROM room_schedules rs
        JOIN rooms r ON r.id = rs.room_id
        WHERE rs.day_of_week = @dayOfWeek
          AND rs.is_working_day = true
          AND COALESCE(r.is_active, true) = true
          AND r.archived_at IS NULL
        ORDER BY r.name
      '''),
      parameters: {'dayOfWeek': schedule.dayOfWeek},
    );

    for (final row in roomRows) {
      final openTime = _formatTime(row[2]);
      final closeTime = _formatTime(row[3]);
      final conflicts =
          schedule.isDayOff ||
          openTime == null ||
          closeTime == null ||
          _toMinutes(openTime) < _toMinutes(schedule.startTime) ||
          _toMinutes(closeTime) > _toMinutes(schedule.endTime);
      if (!conflicts) continue;
      rooms.add({
        'id': row[0].toString(),
        'name': row[1] as String,
        'open_time': openTime,
        'close_time': closeTime,
      });
    }

    final groups = <Map<String, Object?>>[];
    final groupRows = await session.execute(
      Sql.named('''
        SELECT g.id, g.name, s.start_time, s.end_time
        FROM training_slots ts
        JOIN training_groups g ON g.id = ts.group_id
        JOIN schedule_slots s ON s.training_slot_id = ts.id
        WHERE ts.format = 3
          AND ts.archived_at IS NULL
          AND COALESCE(ts.is_active, true) = true
          AND s.day_of_week = @dayOfWeek
          AND COALESCE(s.is_active, true) = true
          AND COALESCE(g.is_active, true) = true
          AND (g.end_date IS NULL OR g.end_date >= NOW())
        ORDER BY g.name, s.start_time
      '''),
      parameters: {'dayOfWeek': schedule.dayOfWeek},
    );

    for (final row in groupRows) {
      final startTime = _formatTime(row[2]);
      final endTime = _formatTime(row[3]);
      final conflicts =
          schedule.isDayOff ||
          startTime == null ||
          endTime == null ||
          _toMinutes(startTime) < _toMinutes(schedule.startTime) ||
          _toMinutes(endTime) > _toMinutes(schedule.endTime);
      if (!conflicts) continue;
      groups.add({
        'id': row[0].toString(),
        'name': row[1] as String,
        'start_time': startTime,
        'end_time': endTime,
      });
    }

    // Серии групп: проверяем время правила, даже если его окно ещё не
    // материализовано в training_slots.
    final ruleRows = await session.execute(
      Sql.named('''
        SELECT g.id, g.name, r.start_time,
               (r.start_time
                 + make_interval(mins => r.duration_minutes))::time AS end_time
        FROM group_schedule_rules r
        JOIN training_groups g ON g.id = r.group_id
        WHERE r.is_active
          AND COALESCE(g.is_active, true) = true
          AND (g.end_date IS NULL OR g.end_date >= NOW())
          AND (
            r.step IN (1, 2, 6)
            OR @dayOfWeek = ANY(r.weekdays)
          )
        ORDER BY g.name, r.start_time
      '''),
    );
    final seen = <String>{
      for (final group in groups)
        '${group['id']}|${group['start_time']}|${group['end_time']}',
    };
    for (final row in ruleRows) {
      final startTime = _formatTime(row[2]);
      final endTime = _formatTime(row[3]);
      if (startTime == null || endTime == null) continue;
      final conflicts = schedule.isDayOff ||
          _toMinutes(startTime) < _toMinutes(schedule.startTime) ||
          _toMinutes(endTime) > _toMinutes(schedule.endTime);
      if (!conflicts) continue;
      final key = '${row[0]}|$startTime|$endTime';
      if (!seen.add(key)) continue;
      groups.add({
        'id': row[0].toString(),
        'name': row[1] as String,
        'start_time': startTime,
        'end_time': endTime,
      });
    }

    return {'rooms': rooms, 'groups': groups};
  }

  static bool _hasConflicts(Map<String, Object?> conflicts) {
    final rooms = conflicts['rooms'] as List? ?? const [];
    final groups = conflicts['groups'] as List? ?? const [];
    return rooms.isNotEmpty || groups.isNotEmpty;
  }

  static Response _conflictResponse(Map<String, Object?> conflicts) {
    return Response(
      409,
      body: jsonEncode({
        'error':
            'Невозможно изменить расписание: есть коллизии с помещениями '
            'или группами',
        'conflicts': conflicts,
      }),
      headers: {'Content-Type': 'application/json'},
    );
  }

  static Future<_WorkScheduleInput?> _loadSchedule(
    Session session,
    String id,
  ) async {
    final result = await session.execute(
      Sql.named('SELECT * FROM work_schedules WHERE id = CAST(@id AS uuid)'),
      parameters: {'id': id},
    );
    if (result.isEmpty) return null;
    final map = result.first.toColumnMap();
    return _WorkScheduleInput(
      id: map['id'].toString(),
      dayOfWeek: (map['day_of_week'] as num).toInt(),
      startTime: _formatTime(map['start_time'])!,
      endTime: _formatTime(map['end_time'])!,
      isDayOff: map['is_day_off'] as bool,
    );
  }

  static Map<String, dynamic> _rowToJson(ResultRow row) {
    final map = row.toColumnMap();
    map['id'] = map['id'].toString();
    map['start_time'] = _formatTime(map['start_time']);
    map['end_time'] = _formatTime(map['end_time']);
    for (final field in ['created_at', 'updated_at', 'archived_at']) {
      if (map[field] is DateTime) {
        map[field] = (map[field] as DateTime).toIso8601String();
      }
    }
    return map;
  }

  static _WorkScheduleInput _parseInput(
    Map<String, dynamic> data, {
    bool requireId = true,
  }) {
    final id = data['id']?.toString();
    if (requireId && (id == null || id.isEmpty)) {
      throw const ValidationException('Не указан идентификатор расписания');
    }

    final dayOfWeek = _asInt(data['day_of_week'], 'day_of_week');
    final startTime = _asTime(data['start_time'], 'start_time');
    final endTime = _asTime(data['end_time'], 'end_time');
    final isDayOff = data['is_day_off'] == true;

    return _WorkScheduleInput(
      id: id ?? '',
      dayOfWeek: dayOfWeek,
      startTime: startTime,
      endTime: endTime,
      isDayOff: isDayOff,
    );
  }

  static void _validate(_WorkScheduleInput input) {
    if (input.dayOfWeek < 1 || input.dayOfWeek > 7) {
      throw const ValidationException('День недели должен быть от 1 до 7');
    }
    if (_toMinutes(input.startTime) >= _toMinutes(input.endTime)) {
      throw const ValidationException(
        'Время начала должно быть раньше времени окончания',
      );
    }
  }

  static int _asInt(Object? value, String field) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) {
      final parsed = int.tryParse(value);
      if (parsed != null) return parsed;
    }
    throw ValidationException('Поле $field должно быть числом');
  }

  static String _asTime(Object? value, String field) {
    if (value is String && _timePattern.hasMatch(value)) {
      return value;
    }
    throw ValidationException('Поле $field должно быть в формате ЧЧ:ММ');
  }

  static bool? _parseBool(String? value) {
    if (value == null || value.isEmpty) return null;
    return value == 'true' || value == '1';
  }

  static String? _formatTime(Object? value) {
    if (value is Time) {
      return '${value.hour.toString().padLeft(2, '0')}:'
          '${value.minute.toString().padLeft(2, '0')}';
    }
    if (value is DateTime) {
      return '${value.hour.toString().padLeft(2, '0')}:'
          '${value.minute.toString().padLeft(2, '0')}';
    }
    if (value is String && value.isNotEmpty) {
      return value.length >= 5 ? value.substring(0, 5) : value;
    }
    return null;
  }

  static int _toMinutes(String time) {
    final parts = time.split(':');
    return int.parse(parts[0]) * 60 + int.parse(parts[1]);
  }
}

class _WorkScheduleInput {
  const _WorkScheduleInput({
    required this.id,
    required this.dayOfWeek,
    required this.startTime,
    required this.endTime,
    required this.isDayOff,
  });

  final String id;
  final int dayOfWeek;
  final String startTime;
  final String endTime;
  final bool isDayOff;
}
