import 'dart:convert';

import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/notifications/services/notification_service.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

/// Личные уведомления: только свои записи, без права по матрице.
class NotificationController {
  NotificationController(this._service);

  final NotificationService _service;

  Router get router {
    final router = Router()
      ..get('/', _list)
      ..get('/unread-count', _unreadCount)
      ..post('/read-all', _markAllRead)
      ..post('/chat/<chatId>/read', _markChatRead)
      ..post('/<id>/read', _markRead);
    return router;
  }

  User _user(Request request) {
    final user = request.context['user'] as User?;
    if (user == null) {
      throw const ForbiddenException('Требуется авторизация');
    }
    return user;
  }

  Future<Response> _list(Request request) async {
    try {
      final user = _user(request);
      final query = request.url.queryParameters;
      final unreadOnly = query['unread'] == 'true';
      final limit = (int.tryParse(query['limit'] ?? '') ?? 50).clamp(1, 200);
      final items = await _service.list(
        user.id,
        unreadOnly: unreadOnly,
        limit: limit,
      );
      return Response.ok(
        jsonEncode([for (final item in items) item.toJson()]),
        headers: {'Content-Type': 'application/json'},
      );
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> _unreadCount(Request request) async {
    try {
      final user = _user(request);
      final count = await _service.unreadCount(user.id);
      return Response.ok(jsonEncode({'count': count}));
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> _markRead(Request request, String id) async {
    try {
      final user = _user(request);
      final updated = await _service.markRead(id, user.id);
      return Response.ok(jsonEncode({'updated': updated}));
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> _markAllRead(Request request) async {
    try {
      final user = _user(request);
      final count = await _service.markAllRead(user.id);
      return Response.ok(jsonEncode({'updated': count}));
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> _markChatRead(Request request, String chatId) async {
    try {
      final user = _user(request);
      final count = await _service.markChatRead(user.id, chatId);
      return Response.ok(jsonEncode({'updated': count}));
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }
}
