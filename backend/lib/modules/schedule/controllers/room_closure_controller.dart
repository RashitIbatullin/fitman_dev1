import 'dart:convert';

import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/schedule/models/room_closure_input.dart';
import 'package:fitman_backend/modules/schedule/services/room_closure_service.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:shelf/shelf.dart';

/// HTTP-слой разовых закрытий помещений.
class RoomClosureController {
  const RoomClosureController(this._service);

  final RoomClosureService _service;

  Future<Response> list(Request request) async {
    try {
      return _json({'closures': await _service.list()});
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> preview(Request request) async {
    try {
      final query = request.url.queryParameters;
      final roomId = query['room_id'];
      if (roomId == null || roomId.isEmpty) {
        throw const ValidationException('Передайте room_id');
      }
      final startsAt = DateTime.tryParse(query['start_at'] ?? '');
      if (startsAt == null) {
        throw const ValidationException('Передайте начало start_at');
      }
      final rawEnd = query['end_at'];
      final endsAt = rawEnd == null || rawEnd.isEmpty
          ? null
          : DateTime.tryParse(rawEnd);
      if (rawEnd != null && rawEnd.isNotEmpty && endsAt == null) {
        throw const ValidationException('Неверный формат end_at');
      }
      return _json({
        'lessons': await _service.preview(roomId, startsAt, endsAt),
      });
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> create(Request request) async {
    try {
      final user = _user(request);
      final data = await _readJson(request);
      final result = await _service.create(
        _input(data),
        AuditContext.fromRequest(request, user: user),
      );
      return _json({
        'closure': result.closure,
        'cancelled_lessons': result.cancelledLessons,
      }, status: 201);
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> cancel(Request request, String id) async {
    try {
      final user = _user(request);
      final data = await _readJsonOptional(request);
      final closure = await _service.cancel(
        id,
        data['reason']?.toString(),
        AuditContext.fromRequest(request, user: user),
      );
      return _json({'closure': closure});
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  /// Отменённые закрытием занятия: что можно восстановить после снятия.
  Future<Response> restorePreview(Request request, String id) async {
    try {
      return _json({'lessons': await _service.previewRestore(id)});
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> restore(Request request, String id) async {
    try {
      final user = _user(request);
      final data = await _readJsonOptional(request);
      final result = await _service.restore(
        id,
        lessonIds: _idList(data['lesson_ids']),
        comment: data['comment']?.toString(),
        audit: AuditContext.fromRequest(request, user: user),
      );
      return _json(result);
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  RoomClosureInput _input(Map<String, dynamic> data) {
    final roomId = data['room_id']?.toString();
    if (roomId == null || roomId.isEmpty) {
      throw const ValidationException('Укажите помещение');
    }
    final startsAt = DateTime.tryParse(data['starts_at']?.toString() ?? '');
    if (startsAt == null) {
      throw const ValidationException('Передайте начало starts_at');
    }
    DateTime? endsAt;
    final rawEnd = data['ends_at']?.toString();
    if (rawEnd != null && rawEnd.isNotEmpty) {
      endsAt = DateTime.tryParse(rawEnd);
      if (endsAt == null) {
        throw const ValidationException('Неверный формат ends_at');
      }
    }
    final kind = _asInt(data['kind'], 'kind');
    return RoomClosureInput(
      roomId: roomId,
      kind: kind,
      title: _stringOrNull(data['title']),
      reason: data['reason']?.toString() ?? '',
      startsAt: startsAt,
      endsAt: endsAt,
    );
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

  static int _asInt(Object? value, String field) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    final parsed = int.tryParse(value?.toString() ?? '');
    if (parsed == null) {
      throw ValidationException('Поле $field должно быть числом');
    }
    return parsed;
  }

  static String? _stringOrNull(Object? value) {
    final text = value?.toString().trim();
    if (text == null || text.isEmpty) return null;
    return text;
  }

  /// Список идентификаторов занятий; пусто — восстановить все подходящие.
  static List<String>? _idList(Object? value) {
    if (value is! List || value.isEmpty) return null;
    return [
      for (final item in value)
        if (item != null && item.toString().trim().isNotEmpty)
          item.toString().trim(),
    ];
  }

  static Response _json(Map<String, dynamic> body, {int status = 200}) {
    return Response(
      status,
      body: jsonEncode(body),
      headers: {'Content-Type': 'application/json'},
    );
  }
}
