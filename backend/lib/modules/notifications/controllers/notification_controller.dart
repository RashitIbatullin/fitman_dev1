import 'dart:convert';

import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/notifications/controllers/notification_admin_controller.dart';
import 'package:fitman_backend/modules/notifications/services/notification_admin_service.dart';
import 'package:fitman_backend/modules/notifications/services/notification_service.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

/// Личные уведомления: только свои записи, без права по матрице.
class NotificationController {
  NotificationController(
    this._service,
    this._adminService, {
    NotificationAdminController? adminController,
  }) : _adminController = adminController;

  final NotificationService _service;
  final NotificationAdminService _adminService;
  final NotificationAdminController? _adminController;

  Router get router {
    final router = Router()
      ..get('/', _list)
      ..get('/unread-count', _unreadCount)
      ..post('/read-all', _markAllRead)
      ..get('/preferences', _getPreferences)
      ..put('/preferences', _updatePreferences)
      ..get('/devices', _listDevices)
      ..post('/devices', _registerDevice)
      ..delete('/devices/<id>', _deleteDevice)
      ..post('/chat/<chatId>/read', _markChatRead)
      ..post('/<id>/read', _markRead);
    final adminController = _adminController;
    if (adminController != null) {
      // Административные маршруты дополнительно проверяют роль внутри
      // контроллера: личные настройки остаются доступны всем пользователям.
      router.mount('/', adminController.router.call);
    }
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

  Future<Response> _getPreferences(Request request) async {
    try {
      final user = _user(request);
      final data = await _adminService.getPreferences(user.id);
      return Response.ok(
        jsonEncode(data),
        headers: {'Content-Type': 'application/json; charset=utf-8'},
      );
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> _updatePreferences(Request request) async {
    try {
      final user = _user(request);
      final data = await _readJson(request);
      final saved = await _adminService.updatePreferences(
        user.id,
        data,
        actorId: user.id,
        audit: AuditContext.fromRequest(request, user: user),
      );
      return Response.ok(
        jsonEncode(saved),
        headers: {'Content-Type': 'application/json; charset=utf-8'},
      );
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> _listDevices(Request request) async {
    try {
      final user = _user(request);
      return Response.ok(
        jsonEncode(await _adminService.listDevices(user.id)),
        headers: {'Content-Type': 'application/json; charset=utf-8'},
      );
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> _registerDevice(Request request) async {
    try {
      final user = _user(request);
      final data = await _readJson(request);
      final device = await _adminService.registerDevice(
        userId: user.id,
        platform: (data['platform'] ?? '').toString(),
        token: (data['token'] ?? '').toString(),
        appVersion: data['app_version']?.toString(),
        audit: AuditContext.fromRequest(request, user: user),
      );
      return Response.ok(
        jsonEncode(device),
        headers: {'Content-Type': 'application/json; charset=utf-8'},
      );
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> _deleteDevice(Request request, String id) async {
    try {
      final user = _user(request);
      await _adminService.deleteDevice(
        userId: user.id,
        deviceId: id,
        audit: AuditContext.fromRequest(request, user: user),
      );
      return Response.ok(jsonEncode({'ok': true}));
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Map<String, dynamic>> _readJson(Request request) async {
    final raw = await request.readAsString();
    if (raw.trim().isEmpty) return <String, dynamic>{};
    final decoded = jsonDecode(raw);
    if (decoded is! Map) {
      throw const ValidationException('Ожидается JSON-объект');
    }
    return Map<String, dynamic>.from(decoded);
  }
}
