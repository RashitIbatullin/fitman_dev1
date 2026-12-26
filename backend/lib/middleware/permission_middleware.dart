import 'dart:convert';

import 'package:fitman_backend/modules/permissions/services/permission_service.dart';
import 'package:fitman_backend/security/access_policy.dart';
import 'package:fitman_backend/security/resource_route_policy.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:shelf/shelf.dart';

/// Пропускает запрос только при наличии права у текущего пользователя.
///
/// Используется после `requireAuth()`: пользователь уже лежит в
/// `request.context['user']`. Право берётся из БД-матрицы; при её
/// недоступности [PermissionService] откатывается на `AccessPolicy`.
Middleware requirePermission(
  String permission,
  PermissionService permissionService,
) {
  return (Handler innerHandler) {
    return (Request request) async {
      final user = request.context['user'] as User?;
      if (user == null) {
        return _unauthorized();
      }
      if (!await permissionService.allows(user, permission)) {
        return _forbidden();
      }
      return innerHandler(request);
    };
  };
}

/// Пропускает только администратора и менеджера.
///
/// Используется для сводки менеджера: она не привязана к одной сущности
/// матрицы прав, поэтому роль проверяется явно.
Middleware requireManagerOrAdmin() {
  return (Handler innerHandler) {
    return (Request request) async {
      final user = request.context['user'] as User?;
      if (user == null) {
        return _unauthorized();
      }
      if (!AccessPolicy.isManagerOrAdmin(user)) {
        return _forbidden();
      }
      return innerHandler(request);
    };
  };
}

/// Сводка тренера доступна тренеру, инструктору, менеджеру и администратору.
/// Инструктор получает ту же сводку по своим данным.
Middleware requireTrainerDashboardAccess() {
  return (Handler innerHandler) {
    return (Request request) async {
      final user = request.context['user'] as User?;
      if (user == null) {
        return _unauthorized();
      }
      final roles = user.roles.map((role) => role.name).toSet();
      if (!roles.any(
        const {'admin', 'manager', 'trainer', 'instructor'}.contains,
      )) {
        return _forbidden();
      }
      return innerHandler(request);
    };
  };
}

/// Проверяет право по маршруту: сущность определяется путём, действие —
/// методом ([resolveRequest]). Неизвестный маршрут доступен только
/// администратору.
Middleware requireResourcePath(PermissionService permissionService) {
  return (Handler innerHandler) {
    return (Request request) async {
      final user = request.context['user'] as User?;
      if (user == null) {
        return _unauthorized();
      }

      final resolved = resolveRequest(request);
      if (resolved == null) {
        if (!AccessPolicy.isAdmin(user)) {
          return _forbidden();
        }
        return innerHandler(request);
      }

      final permission = '${resolved.resource}.${resolved.action.name}';
      if (!await permissionService.allows(user, permission)) {
        return _forbidden();
      }
      return innerHandler(request);
    };
  };
}

Response _unauthorized() => Response(
  401,
  body: jsonEncode({'error': 'Требуется авторизация'}),
  headers: {'Content-Type': 'application/json'},
);

Response _forbidden() => Response.forbidden(
  jsonEncode({'error': 'Недостаточно прав'}),
  headers: {'Content-Type': 'application/json'},
);
