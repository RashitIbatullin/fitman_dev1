import 'dart:convert';

import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/audit/audit_service.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:postgres/postgres.dart';
import 'package:shelf/shelf.dart';

/// Работа с предпочтениями клиента по времени занятий.
///
/// Клиент видит только свои предпочтения; изменять их могут администратор
/// и менеджер (право `clients.edit`). Тренер и инструктор видят предпочтения
/// клиента, но не редактируют (право `clients.view`).
class ClientPreferenceController {
  const ClientPreferenceController._();

  static const AuditService _auditService = AuditService();
  static final RegExp _timePattern = RegExp(r'^([01]\d|2[0-3]):([0-5]\d)$');

  /// Свои предпочтения — просмотр для любого авторизованного пользователя.
  static Future<Response> getMyPreferences(Request request) async {
    try {
      final user = request.context['user'] as User?;
      final clientId = user?.id;
      if (clientId == null) {
        throw const UnauthorizedException('Требуется авторизация');
      }

      final db = Database();
      final connection = await db.connection;
      final preferences = await _loadPreferences(connection, clientId);
      return _ok(preferences);
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  /// Предпочтения выбранного клиента — просмотр для сотрудников с правом.
  static Future<Response> getClientPreferences(
    Request request,
    String clientId,
  ) async {
    try {
      await _requireClient(clientId);
      final db = Database();
      final connection = await db.connection;
      final preferences = await _loadPreferences(connection, clientId);
      return _ok(preferences);
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  /// Полная замена набора предпочтений клиента.
  ///
  /// Доступно только администратору и менеджеру: маршрут закрыт правом
  /// `clients.edit`. Изменение и аудит пишутся в одной транзакции.
  static Future<Response> updateClientPreferences(
    Request request,
    String clientId,
  ) async {
    try {
      final user = request.context['user'] as User?;
      if (user == null) {
        throw const UnauthorizedException('Требуется авторизация');
      }

      final body = await request.readAsString();
      final decoded = body.isEmpty ? null : jsonDecode(body);
      if (decoded is! Map<String, dynamic>) {
        throw const ValidationException('Ожидается объект с полем preferences');
      }

      final rawPreferences = decoded['preferences'];
      if (rawPreferences is! List) {
        throw const ValidationException('Поле preferences должно быть списком');
      }

      await _requireClient(clientId);

      final db = Database();
      final connection = await db.connection;
      final windows = await _loadWorkWindows(connection);
      final validated = _validatePreferences(rawPreferences, windows);

      await db.runTx((session) async {
        await _replacePreferences(
          session,
          clientId: clientId,
          preferences: validated,
          audit: AuditContext.fromRequest(request, user: user),
        );
      });

      final updated = await _loadPreferences(connection, clientId);
      return _ok(updated);
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  /// Проверяет, что пользователь существует и является клиентом.
  static Future<void> _requireClient(String clientId) async {
    final connection = await Database().connection;
    final result = await connection.execute(
      Sql.named(
        'SELECT 1 FROM client_profiles WHERE user_id = CAST(@clientId AS uuid)',
      ),
      parameters: {'clientId': clientId},
    );
    if (result.isEmpty) {
      throw const NotFoundException('Клиент не найден');
    }
  }

  static Future<List<_StoredPreference>> _loadPreferences(
    Session session,
    String clientId,
  ) async {
    final result = await session.execute(
      Sql.named('''
        SELECT id, client_id, day_of_week, preferred_start_time, preferred_end_time
        FROM client_schedule_preferences
        WHERE client_id = CAST(@clientId AS uuid) AND archived_at IS NULL
        ORDER BY day_of_week
      '''),
      parameters: {'clientId': clientId},
    );

    return result
        .map(
          (row) => _StoredPreference(
            id: row[0].toString(),
            clientId: row[1].toString(),
            dayOfWeek: (row[2] as num).toInt(),
            startTime: _formatTime(row[3]),
            endTime: _formatTime(row[4]),
          ),
        )
        .toList();
  }

  /// Рабочие окна центра по дням недели.
  static Future<Map<int, _WorkWindow>> _loadWorkWindows(Session session) async {
    final result = await session.execute(
      'SELECT day_of_week, start_time, end_time, is_day_off '
      'FROM work_schedules ORDER BY day_of_week',
    );
    final windows = <int, _WorkWindow>{};
    for (final row in result) {
      final day = (row[0] as num).toInt();
      windows[day] = _WorkWindow(
        startTime: _formatTime(row[1]),
        endTime: _formatTime(row[2]),
        isDayOff: row[3] as bool,
      );
    }
    return windows;
  }

  static List<_ValidatedPreference> _validatePreferences(
    List<dynamic> rawPreferences,
    Map<int, _WorkWindow> windows,
  ) {
    if (windows.isEmpty) {
      throw const ValidationException('Расписание работы центра не задано');
    }

    final result = <_ValidatedPreference>[];
    final days = <int>{};

    for (final raw in rawPreferences) {
      if (raw is! Map) {
        throw const ValidationException(
          'Каждое предпочтение должно быть объектом',
        );
      }
      final map = raw.cast<String, dynamic>();
      final day = _asInt(map['day_of_week'], 'day_of_week');
      if (day < 1 || day > 7) {
        throw const ValidationException(
          'Поле day_of_week должно быть от 1 до 7',
        );
      }
      if (!days.add(day)) {
        throw const ValidationException(
          'На один день недели допустимо только одно окно',
        );
      }

      final start = map['preferred_start_time'];
      final end = map['preferred_end_time'];
      if (start is! String || !_timePattern.hasMatch(start)) {
        throw const ValidationException(
          'Время начала должно быть в формате ЧЧ:ММ',
        );
      }
      if (end is! String || !_timePattern.hasMatch(end)) {
        throw const ValidationException(
          'Время окончания должно быть в формате ЧЧ:ММ',
        );
      }
      if (_toMinutes(start) >= _toMinutes(end)) {
        throw const ValidationException(
          'Время начала должно быть раньше времени окончания',
        );
      }

      final window = windows[day];
      if (window == null || window.isDayOff) {
        throw const ValidationException('Центр не работает в этот день');
      }
      if (_toMinutes(start) < _toMinutes(window.startTime) ||
          _toMinutes(end) > _toMinutes(window.endTime)) {
        throw const ValidationException('Время вне расписания работы центра');
      }

      result.add(
        _ValidatedPreference(dayOfWeek: day, startTime: start, endTime: end),
      );
    }

    result.sort((a, b) => a.dayOfWeek.compareTo(b.dayOfWeek));
    return result;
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

  /// Заменяет набор предпочтений, сохраняя историю в аудите.
  static Future<void> _replacePreferences(
    Session session, {
    required String clientId,
    required List<_ValidatedPreference> preferences,
    required AuditContext audit,
  }) async {
    final existing = await _loadPreferences(session, clientId);
    final existingByDay = {for (final p in existing) p.dayOfWeek: p};
    final nextByDay = {for (final p in preferences) p.dayOfWeek: p};

    for (final old in existing) {
      if (nextByDay.containsKey(old.dayOfWeek)) continue;
      await session.execute(
        Sql.named(
          'DELETE FROM client_schedule_preferences WHERE id = CAST(@id AS uuid)',
        ),
        parameters: {'id': old.id},
      );
      await _auditService.record(
        session: session,
        tableName: 'client_schedule_preferences',
        rowPk: old.id,
        action: 'DELETE',
        context: audit,
        oldValues: old.toAuditMap(),
      );
    }

    for (final next in preferences) {
      final old = existingByDay[next.dayOfWeek];
      if (old != null &&
          old.startTime == next.startTime &&
          old.endTime == next.endTime) {
        continue;
      }

      if (old == null) {
        final inserted = await session.execute(
          Sql.named('''
            INSERT INTO client_schedule_preferences (
              client_id, day_of_week, preferred_start_time, preferred_end_time,
              created_by, updated_by
            ) VALUES (
              CAST(@clientId AS uuid), @dayOfWeek,
              CAST(@startTime AS time), CAST(@endTime AS time),
              CAST(@actorId AS uuid), CAST(@actorId AS uuid)
            )
            RETURNING id
          '''),
          parameters: {
            'clientId': clientId,
            'dayOfWeek': next.dayOfWeek,
            'startTime': next.startTime,
            'endTime': next.endTime,
            'actorId': audit.actorId,
          },
        );
        final newId = inserted.first[0].toString();
        await _auditService.record(
          session: session,
          tableName: 'client_schedule_preferences',
          rowPk: newId,
          action: 'INSERT',
          context: audit,
          newValues: next.toAuditMap(id: newId, clientId: clientId),
        );
        continue;
      }

      await session.execute(
        Sql.named('''
          UPDATE client_schedule_preferences
          SET preferred_start_time = CAST(@startTime AS time),
              preferred_end_time = CAST(@endTime AS time),
              updated_at = NOW(),
              updated_by = CAST(@actorId AS uuid)
          WHERE id = CAST(@id AS uuid)
        '''),
        parameters: {
          'id': old.id,
          'startTime': next.startTime,
          'endTime': next.endTime,
          'actorId': audit.actorId,
        },
      );
      await _auditService.record(
        session: session,
        tableName: 'client_schedule_preferences',
        rowPk: old.id,
        action: 'UPDATE',
        context: audit,
        oldValues: old.toAuditMap(),
        newValues: next.toAuditMap(id: old.id, clientId: clientId),
      );
    }
  }

  static Response _ok(List<_StoredPreference> preferences) {
    return Response.ok(
      jsonEncode({'preferences': preferences.map((p) => p.toJson()).toList()}),
      headers: {'Content-Type': 'application/json'},
    );
  }

  static String _formatTime(Object? value) {
    if (value is Time) {
      final hour = value.hour.toString().padLeft(2, '0');
      final minute = value.minute.toString().padLeft(2, '0');
      return '$hour:$minute';
    }
    if (value is DateTime) {
      final hour = value.hour.toString().padLeft(2, '0');
      final minute = value.minute.toString().padLeft(2, '0');
      return '$hour:$minute';
    }
    // Уже строка вида 18:00:00.
    final text = value.toString();
    return text.length >= 5 ? text.substring(0, 5) : text;
  }

  static int _toMinutes(String time) {
    final parts = time.split(':');
    return int.parse(parts[0]) * 60 + int.parse(parts[1]);
  }
}

class _WorkWindow {
  const _WorkWindow({
    required this.startTime,
    required this.endTime,
    required this.isDayOff,
  });

  final String startTime;
  final String endTime;
  final bool isDayOff;
}

class _ValidatedPreference {
  const _ValidatedPreference({
    required this.dayOfWeek,
    required this.startTime,
    required this.endTime,
  });

  final int dayOfWeek;
  final String startTime;
  final String endTime;

  Map<String, Object?> toAuditMap({String? id, String? clientId}) {
    return {
      if (id != null) 'id': id,
      if (clientId != null) 'client_id': clientId,
      'day_of_week': dayOfWeek,
      'preferred_start_time': startTime,
      'preferred_end_time': endTime,
    };
  }
}

class _StoredPreference {
  const _StoredPreference({
    required this.id,
    required this.clientId,
    required this.dayOfWeek,
    required this.startTime,
    required this.endTime,
  });

  final String id;
  final String clientId;
  final int dayOfWeek;
  final String startTime;
  final String endTime;

  Map<String, dynamic> toJson() => {
    'id': id,
    'client_id': clientId,
    'day_of_week': dayOfWeek,
    'preferred_start_time': startTime,
    'preferred_end_time': endTime,
  };

  Map<String, Object?> toAuditMap() => {
    'id': id,
    'client_id': clientId,
    'day_of_week': dayOfWeek,
    'preferred_start_time': startTime,
    'preferred_end_time': endTime,
  };
}
