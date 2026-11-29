import 'dart:convert';

import 'package:fitman_backend/modules/permissions/services/permission_service.dart';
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
        return Response(
          401,
          body: jsonEncode({'error': 'Требуется авторизация'}),
          headers: {'Content-Type': 'application/json'},
        );
      }
      if (!await permissionService.allows(user, permission)) {
        return Response.forbidden(
          jsonEncode({'error': 'Недостаточно прав'}),
          headers: {'Content-Type': 'application/json'},
        );
      }
      return innerHandler(request);
    };
  };
}
