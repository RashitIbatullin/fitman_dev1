import 'dart:convert';

import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/offline/services/offline_sync_service.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

/// API офлайн-синхронизации. Доступно только текущему пользователю;
/// администратор/менеджер дополнительно видит конфликты общих данных.
class OfflineSyncController {
  OfflineSyncController(this._service);

  final OfflineSyncService _service;

  Router get router => Router()
    ..post('/push', _push)
    ..get('/pull', _pull)
    ..get('/status', _status)
    ..get('/conflicts', _conflicts)
    ..post('/conflicts/<id>/resolve', _resolve);

  User _user(Request request) {
    final user = request.context['user'] as User?;
    if (user == null) throw const ForbiddenException('Требуется авторизация');
    return user;
  }

  Response _json(Object? data) => Response.ok(
    jsonEncode(data),
    headers: {'Content-Type': 'application/json; charset=utf-8'},
  );

  Future<Map<String, dynamic>> _body(Request request) async {
    final raw = await request.readAsString();
    if (raw.trim().isEmpty) return <String, dynamic>{};
    final decoded = jsonDecode(raw);
    if (decoded is! Map) {
      throw const ValidationException('Ожидается JSON-объект');
    }
    return Map<String, dynamic>.from(decoded);
  }

  Future<Response> _push(Request request) async {
    try {
      final user = _user(request);
      final data = await _body(request);
      final rawOperations = data['operations'];
      if (rawOperations is! List) {
        throw const ValidationException('operations должен быть массивом');
      }
      final operations = <Map<String, dynamic>>[
        for (final item in rawOperations)
          if (item is Map) Map<String, dynamic>.from(item),
      ];
      if (operations.length != rawOperations.length) {
        throw const ValidationException(
          'Каждый элемент operations должен быть объектом',
        );
      }
      return _json(await _service.push(user, operations));
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> _pull(Request request) async {
    try {
      final user = _user(request);
      final rawSince = request.url.queryParameters['since'];
      final since = rawSince == null || rawSince.isEmpty
          ? null
          : DateTime.tryParse(rawSince);
      if (rawSince != null && rawSince.isNotEmpty && since == null) {
        throw const ValidationException('Некорректный параметр since');
      }
      return _json(await _service.pull(user, since: since));
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> _status(Request request) async {
    try {
      return _json(await _service.status(_user(request)));
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> _conflicts(Request request) async {
    try {
      return _json(await _service.listConflicts(_user(request)));
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> _resolve(Request request, String id) async {
    try {
      final user = _user(request);
      final data = await _body(request);
      return _json(
        await _service.resolveConflict(
          user,
          conflictId: id,
          action: (data['action'] ?? '').toString(),
          audit: AuditContext.fromRequest(request, user: user),
        ),
      );
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }
}
