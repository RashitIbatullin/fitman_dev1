import 'dart:convert';

import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/permissions/services/permission_service.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:shelf/shelf.dart';

/// HTTP-слой матрицы прав. Доступ — только администратор.
class PermissionController {
  PermissionController(this._service);

  final PermissionService _service;

  /// Матрица «роль × право» целиком.
  Future<Response> getMatrix(Request request) async {
    try {
      final matrix = await _service.getMatrix();
      return _json(matrix.toJson());
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  /// Переключает право роли.
  Future<Response> updateMatrix(Request request) async {
    try {
      final user = _requireUser(request);
      final body = jsonDecode(await request.readAsString());
      if (body is! Map<String, dynamic>) {
        throw const ValidationException('Ожидается JSON-объект');
      }

      final roleName = body['role'] as String?;
      final permission = body['permission'] as String?;
      final allowed = body['allowed'];
      if (roleName == null || roleName.isEmpty) {
        throw const ValidationException('Не указана роль');
      }
      if (permission == null || permission.isEmpty) {
        throw const ValidationException('Не указано право');
      }
      if (allowed is! bool) {
        throw const ValidationException('Поле allowed должно быть true или false');
      }

      final saved = await _service.setRolePermission(
        roleName: roleName,
        permission: permission,
        allowed: allowed,
        audit: AuditContext.fromRequest(request, user: user),
      );

      return _json({
        'role': saved.roleName,
        'permission': saved.permission,
        'allowed': saved.allowed,
      });
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  /// Права выбранного пользователя с расшифровкой источников.
  Future<Response> getUserPermissions(
    Request request,
    String userId,
  ) async {
    try {
      final view = await _service.getUserPermissions(userId);
      return _json(view.toJson());
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  /// Выдаёт или отзывает персональное право.
  Future<Response> setUserOverride(
    Request request,
    String userId,
    String permission,
  ) async {
    try {
      final user = _requireUser(request);
      final body = jsonDecode(await request.readAsString());
      if (body is! Map<String, dynamic>) {
        throw const ValidationException('Ожидается JSON-объект');
      }
      final allowed = body['allowed'];
      if (allowed is! bool) {
        throw const ValidationException('Поле allowed должно быть true или false');
      }
      final reason = body['reason'] as String?;

      final saved = await _service.setUserOverride(
        userId: userId,
        permission: permission,
        allowed: allowed,
        reason: reason,
        audit: AuditContext.fromRequest(request, user: user),
      );

      return _json({
        'permission': saved.permission,
        'allowed': saved.allowed,
        'reason': saved.reason,
      });
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  /// Удаляет персональное исключение — снова действует право роли.
  Future<Response> removeUserOverride(
    Request request,
    String userId,
    String permission,
  ) async {
    try {
      final user = _requireUser(request);
      final removed = await _service.removeUserOverride(
        userId: userId,
        permission: permission,
        audit: AuditContext.fromRequest(request, user: user),
      );

      return _json({
        'removed': removed != null,
        'permission': permission,
      });
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  /// Полный сброс матрицы к стартовым правам из кода.
  Future<Response> resetMatrix(Request request) async {
    try {
      final user = _requireUser(request);
      final result = await _service.resetToDefaults(
        audit: AuditContext.fromRequest(request, user: user),
      );
      return _json(result.toJson());
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  /// Снимает все личные права пользователя — остаются права ролей.
  Future<Response> resetUserPermissions(
    Request request,
    String userId,
  ) async {
    try {
      final user = _requireUser(request);
      final removed = await _service.resetUserOverrides(
        userId: userId,
        audit: AuditContext.fromRequest(request, user: user),
      );
      return _json({'removed': removed});
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  /// Права текущего пользователя — для скрытия недоступных действий в UI.
  Future<Response> getMyPermissions(Request request) async {
    try {
      final user = _requireUser(request);
      final permissions = await _service.effectivePermissions(user);
      final sorted = permissions.toList()..sort();
      return _json({'permissions': sorted});
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  User _requireUser(Request request) {
    final user = request.context['user'] as User?;
    if (user == null) {
      throw const UnauthorizedException('Требуется авторизация');
    }
    return user;
  }

  Response _json(Map<String, Object?> body) {
    return Response.ok(
      jsonEncode(body),
      headers: {'Content-Type': 'application/json'},
    );
  }
}
