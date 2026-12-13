import 'dart:convert';

import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/schedule/models/schedule_inputs.dart';
import 'package:fitman_backend/modules/schedule/services/training_slot_service.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:shelf/shelf.dart';

/// HTTP-слой расписания: слоты, серия занятий, отмена и перенос.
///
/// Контроллер только разбирает запрос и формирует ответ. Бизнес-правила,
/// транзакция и аудит — в [TrainingSlotService].
class TrainingSlotController {
  const TrainingSlotController(this._service);

  final TrainingSlotService _service;

  Future<Response> reschedules(Request request) async {
    try {
      final query = request.url.queryParameters;
      final from = DateTime.tryParse(query['from'] ?? '');
      final to = DateTime.tryParse(query['to'] ?? '');
      final items = await _service.reschedules(from: from, to: to);
      return _json({'items': items});
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> list(Request request) async {
    try {
      final includeArchived =
          request.url.queryParameters['include_archived'] == 'true';
      return _json({
        'slots': await _service.list(includeArchived: includeArchived),
      });
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> rooms(Request request) async {
    try {
      return _json({'rooms': await _service.rooms()});
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> equipmentTypes(Request request) async {
    try {
      return _json({'equipment_types': await _service.equipmentTypes()});
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> getSlot(Request request, String id) async {
    try {
      return _json({'slot': await _service.getSlot(id)});
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> create(Request request) async {
    try {
      final user = _user(request);
      final input = _slotInput(await _readJson(request));
      final slot = await _service.create(
        input,
        AuditContext.fromRequest(request, user: user),
      );
      return _json({'slot': slot}, status: 201);
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> update(Request request, String id) async {
    try {
      final user = _user(request);
      final input = _slotInput(await _readJson(request));
      final slot = await _service.update(
        id,
        input,
        AuditContext.fromRequest(request, user: user),
      );
      return _json({'slot': slot});
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> publish(Request request, String id) async {
    try {
      final user = _user(request);
      final slot = await _service.publish(
        id,
        AuditContext.fromRequest(request, user: user),
      );
      return _json({'slot': slot});
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> unpublish(Request request, String id) async {
    try {
      final user = _user(request);
      final slot = await _service.unpublish(
        id,
        AuditContext.fromRequest(request, user: user),
      );
      return _json({'slot': slot});
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> archive(Request request, String id) async {
    try {
      final user = _user(request);
      final body = await _readJsonOptional(request);
      final slot = await _service.archive(
        id,
        body['reason']?.toString(),
        AuditContext.fromRequest(request, user: user),
      );
      return _json({'slot': slot});
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> restore(Request request, String id) async {
    try {
      final user = _user(request);
      final slot = await _service.restore(
        id,
        AuditContext.fromRequest(request, user: user),
      );
      return _json({'slot': slot});
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> createLessons(Request request, String slotId) async {
    try {
      final user = _user(request);
      final data = await _readJson(request);
      final result = await _service.createLessons(
        slotId,
        dates: _parseDates(data['dates']),
        participants: _parseParticipants(data['participants']),
        durationMinutes: data['duration_minutes'] == null
            ? null
            : _asInt(data['duration_minutes'], 'duration_minutes'),
        schedule: data['schedule'] == null
            ? null
            : _parseSchedule(data['schedule']),
        audit: AuditContext.fromRequest(request, user: user),
      );
      if (result.hasConflicts) {
        return _json({
          'error': 'Есть конфликты расписания',
          'conflicts': result.conflicts,
          'warnings': result.warnings,
        }, status: 409);
      }
      return _json({
        'lessons': result.lessons,
        'warnings': result.warnings,
      }, status: 201);
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> lessons(Request request, String slotId) async {
    try {
      final query = request.url.queryParameters;
      return _json({
        'lessons': await _service.lessons(
          slotId,
          from: _parseDateOrNull(query['from']),
          to: _parseDateOrNull(query['to']),
        ),
      });
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> lesson(Request request, String id) async {
    try {
      return _json({'lesson': await _service.lesson(id)});
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> cancelLesson(Request request, String id) async {
    try {
      final user = _user(request);
      final data = await _readJsonOptional(request);
      final reasonCode = (data['reason_code'] ?? data['reasonCode'])
          ?.toString();
      if (reasonCode == null || reasonCode.isEmpty) {
        throw const ValidationException('Выберите причину отмены');
      }
      final lesson = await _service.cancelLesson(
        id,
        reasonCode: reasonCode,
        comment: (data['comment'] ?? data['reason'])?.toString(),
        audit: AuditContext.fromRequest(request, user: user),
      );
      return _json({'lesson': lesson});
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> markAttendance(Request request, String id) async {
    try {
      final user = _user(request);
      final data = await _readJson(request);
      final attendance = _attendance(
        data['attendance'] ?? data['participants'],
      );
      final lesson = await _service.markAttendance(
        id,
        attendance,
        audit: AuditContext.fromRequest(request, user: user),
      );
      return _json({'lesson': lesson});
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> completeLesson(Request request, String id) async {
    try {
      final user = _user(request);
      final data = await _readJsonOptional(request);
      final rawAttendance = data['attendance'] ?? data['participants'];
      final lesson = await _service.completeLesson(
        id,
        attendance: rawAttendance == null ? null : _attendance(rawAttendance),
        note: data['note']?.toString(),
        audit: AuditContext.fromRequest(request, user: user),
      );
      return _json({'lesson': lesson});
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> applySchedule(Request request, String id) async {
    try {
      final user = _user(request);
      final result = await _service.applySchedule(
        id,
        audit: AuditContext.fromRequest(request, user: user),
      );
      return _json({'moved': result.moved, 'conflicts': result.conflicts});
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> cancelAllLessons(Request request, String id) async {
    try {
      final user = _user(request);
      final data = await _readJson(request);
      final count = await _service.cancelAllLessons(
        id,
        comment: data['comment']?.toString() ?? '',
        audit: AuditContext.fromRequest(request, user: user),
      );
      return _json({'cancelled': count});
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> rescheduleLesson(Request request, String id) async {
    try {
      final user = _user(request);
      final data = await _readJson(request);
      final startAt = DateTime.tryParse(data['start_at']?.toString() ?? '');
      if (startAt == null) {
        throw const ValidationException('Передайте новое время start_at');
      }
      final result = await _service.rescheduleLesson(
        id,
        startAt: startAt,
        durationMinutes: data['duration_minutes'] == null
            ? null
            : _asInt(data['duration_minutes'], 'duration_minutes'),
        roomId: data['room_id']?.toString(),
        reasonCode:
            (data['reason_code'] ?? data['reasonCode'])?.toString() ??
            LessonRescheduleReasons.admin,
        comment: (data['comment'] ?? data['reason'])?.toString(),
        audit: AuditContext.fromRequest(request, user: user),
      );
      if (result.conflicts.isNotEmpty) {
        return _json({
          'error': 'Есть конфликты расписания',
          'conflicts': result.conflicts,
        }, status: 409);
      }
      return _json({'lesson': result.lesson});
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  // ---------------------------------------------------------------------------
  // Разбор запроса
  // ---------------------------------------------------------------------------

  TrainingSlotInput _slotInput(Map<String, dynamic> data) {
    final format = _asInt(data['format'], 'format');
    if (![1, 2, 3].contains(format)) {
      throw const ValidationException('Формат должен быть 1, 2 или 3');
    }
    final venueType = _asInt(data['venue_type'] ?? 1, 'venue_type');
    final capacityMin = _asInt(data['capacity_min'] ?? 1, 'capacity_min');
    final capacityMax = _asInt(
      data['capacity_max'] ?? capacityMin,
      'capacity_max',
    );
    final duration = _asInt(data['duration_minutes'] ?? 60, 'duration_minutes');

    return TrainingSlotInput(
      format: format,
      trainerId: data['trainer_id']?.toString() ?? '',
      instructorId: _stringOrNull(data['instructor_id']),
      venueType: venueType,
      roomId: _stringOrNull(data['room_id']),
      roomZoneId: _stringOrNull(data['room_zone_id']),
      meetingPoint: _stringOrNull(data['meeting_point']),
      locationNote: _stringOrNull(data['location_note']),
      capacityMin: capacityMin,
      capacityMax: capacityMax,
      durationMinutes: duration,
      groupId: _stringOrNull(data['group_id']),
      planId: _stringOrNull(data['plan_id']),
      programMode: _asInt(data['program_mode'] ?? 1, 'program_mode'),
      subgroupCount: _asInt(data['subgroup_count'] ?? 1, 'subgroup_count'),
      isTrial: data['is_trial'] == true,
      equipmentTypeIds: _parseStringList(data['equipment_type_ids']),
      equipmentIntervals: _parseEquipmentIntervals(data['equipment_intervals']),
      schedule: _parseSchedule(data['schedule']),
    );
  }

  List<EquipmentUsageInterval> _parseEquipmentIntervals(Object? value) {
    if (value == null) return const [];
    if (value is! List) {
      throw const ValidationException(
        'equipment_intervals должен быть списком',
      );
    }
    return [
      for (final item in value)
        if (item is Map)
          EquipmentUsageInterval(
            equipmentTypeId: item['equipment_type_id']?.toString() ?? '',
            offsetMinutes: _asInt(
              item['offset_minutes'] ?? 0,
              'offset_minutes',
            ),
            durationMinutes: _asInt(
              item['duration_minutes'],
              'duration_minutes',
            ),
          )
        else
          throw const ValidationException(
            'Элемент equipment_intervals должен быть объектом',
          ),
    ];
  }

  List<SlotScheduleInput> _parseSchedule(Object? value) {
    if (value == null) return const [];
    if (value is! List) {
      throw const ValidationException('schedule должен быть списком');
    }
    final result = <SlotScheduleInput>[];
    for (final item in value) {
      if (item is! Map) {
        throw const ValidationException('Неверный элемент schedule');
      }
      final map = item.cast<String, dynamic>();
      final day = _asInt(map['day_of_week'], 'day_of_week');
      final start = _time(map['start_time'], 'start_time');
      final end = _time(map['end_time'], 'end_time');
      if (day < 1 || day > 7) {
        throw const ValidationException('day_of_week от 1 до 7');
      }
      if (_minutes(start) >= _minutes(end)) {
        throw const ValidationException('Начало должно быть раньше окончания');
      }
      result.add(
        SlotScheduleInput(dayOfWeek: day, startTime: start, endTime: end),
      );
    }
    return result;
  }

  List<DateTime> _parseDates(Object? value) {
    if (value is! List || value.isEmpty) {
      throw const ValidationException('Передайте список дат занятий');
    }
    final result = <DateTime>[];
    for (final item in value) {
      final parsed = DateTime.tryParse(item.toString());
      if (parsed == null) {
        throw const ValidationException('Неверный формат даты занятия');
      }
      result.add(parsed);
    }
    result.sort();
    return result;
  }

  DateTime? _parseDateOrNull(String? value) {
    if (value == null || value.isEmpty) return null;
    final parsed = DateTime.tryParse(value);
    if (parsed == null) {
      throw const ValidationException('Неверный формат даты');
    }
    return parsed;
  }

  List<SlotParticipantInput> _parseParticipants(Object? value) {
    if (value == null) return const [];
    if (value is! List) {
      throw const ValidationException('participants должен быть списком');
    }
    final result = <SlotParticipantInput>[];
    final seen = <String>{};
    for (final item in value) {
      if (item is! Map) {
        throw const ValidationException('Неверный участник');
      }
      final map = item.cast<String, dynamic>();
      final clientId = map['client_id']?.toString();
      if (clientId == null || clientId.isEmpty) {
        throw const ValidationException('У участника не указан client_id');
      }
      if (!seen.add(clientId)) {
        throw const ValidationException('Участник указан дважды');
      }
      result.add(
        SlotParticipantInput(
          clientId: clientId,
          planId: _stringOrNull(map['client_training_plan_id']),
          serviceId: _stringOrNull(map['service_purchase_id']),
        ),
      );
    }
    return result;
  }

  static List<String> _parseStringList(Object? value) {
    if (value is! List) return const [];
    return [
      for (final item in value)
        if (item != null && item.toString().isNotEmpty) item.toString(),
    ];
  }

  static String? _stringOrNull(Object? value) {
    final text = value?.toString();
    if (text == null || text.isEmpty) return null;
    return text;
  }

  static Future<Map<String, dynamic>> _readJson(Request request) async {
    final body = await request.readAsString();
    if (body.isEmpty) {
      throw const ValidationException('Пустое тело запроса');
    }
    final decoded = jsonDecode(body);
    if (decoded is! Map<String, dynamic>) {
      throw const ValidationException('Ожидается JSON-объект');
    }
    return decoded;
  }

  static Future<Map<String, dynamic>> _readJsonOptional(Request request) async {
    final body = await request.readAsString();
    if (body.isEmpty) return const {};
    final decoded = jsonDecode(body);
    if (decoded is! Map<String, dynamic>) {
      throw const ValidationException('Ожидается JSON-объект');
    }
    return decoded;
  }

  static User _user(Request request) {
    final user = request.context['user'] as User?;
    if (user == null) {
      throw const UnauthorizedException('Требуется авторизация');
    }
    return user;
  }

  static Map<String, int> _attendance(Object? raw) {
    if (raw is Map) {
      final result = <String, int>{};
      for (final entry in raw.entries) {
        final value = entry.value;
        if (value is num) {
          result[entry.key.toString()] = value.toInt();
        } else {
          throw const ValidationException('Недопустимый статус посещаемости');
        }
      }
      return result;
    }
    if (raw is List) {
      final result = <String, int>{};
      for (final item in raw) {
        if (item is! Map) {
          throw const ValidationException('Недопустимый статус посещаемости');
        }
        final id = item['participant_id'] ?? item['id'];
        final status = item['status'];
        if (id == null || status is! num) {
          throw const ValidationException('Недопустимый статус посещаемости');
        }
        result[id.toString()] = status.toInt();
      }
      return result;
    }
    throw const ValidationException('Передайте посещаемость участников');
  }

  static int _asInt(Object? value, String field) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    final parsed = int.tryParse(value?.toString() ?? '');
    if (parsed == null) {
      throw ValidationException('Поле $field должно быть числом');
    }
    return parsed;
  }

  static String _time(Object? value, String field) {
    final text = value?.toString() ?? '';
    if (!RegExp(r'^([01]\d|2[0-3]):([0-5]\d)(:[0-5]\d)?$').hasMatch(text)) {
      throw ValidationException('Поле $field должно быть в формате ЧЧ:ММ');
    }
    return text;
  }

  static int _minutes(String time) {
    final parts = time.split(':');
    return int.parse(parts[0]) * 60 + int.parse(parts[1]);
  }

  static Response _json(Map<String, dynamic> body, {int status = 200}) {
    return Response(
      status,
      body: jsonEncode(body),
      headers: {'Content-Type': 'application/json'},
    );
  }
}
