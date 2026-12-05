import 'dart:convert';

import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/schedule/models/center_closure_input.dart';
import 'package:fitman_backend/modules/schedule/services/center_closure_service.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:shelf/shelf.dart';

/// HTTP-слой разовых закрытий центра.
class CenterClosureController {
  const CenterClosureController(this._service);

  final CenterClosureService _service;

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
      final startsAt = DateTime.tryParse(query['start_at'] ?? '');
      if (startsAt == null) {
        throw const ValidationException('Передайте начало start_at');
      }
      final endsAt = query['end_at'] == null || query['end_at']!.isEmpty
          ? null
          : DateTime.tryParse(query['end_at']!);
      if (query['end_at'] != null &&
          query['end_at']!.isNotEmpty &&
          endsAt == null) {
        throw const ValidationException('Неверный формат end_at');
      }
      return _json({
        'lessons': await _service.preview(startsAt, endsAt),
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
      final input = _input(data);
      final result = await _service.create(
        input,
        AuditContext.fromRequest(request, user: user),
      );
      if (result.blocked) {
        return _json({
          'error': 'В интервал закрытия попадают занятия',
          'affected_lessons': result.affectedLessons,
        }, status: 409);
      }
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

  CenterClosureInput _input(Map<String, dynamic> data) {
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
    return CenterClosureInput(
      kind: kind,
      title: _stringOrNull(data['title']) ?? CenterClosureKind.title(kind),
      reason: data['reason']?.toString() ?? '',
      startsAt: startsAt,
      endsAt: endsAt,
      cancelLessons: data['cancel_lessons'] != false,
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

  static Response _json(Map<String, dynamic> body, {int status = 200}) {
    return Response(
      status,
      body: jsonEncode(body),
      headers: {'Content-Type': 'application/json'},
    );
  }
}
