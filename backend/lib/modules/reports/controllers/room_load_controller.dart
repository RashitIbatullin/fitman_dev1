import 'dart:convert';

import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/permissions/services/permission_service.dart';
import 'package:fitman_backend/modules/reports/services/room_load_service.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:shelf/shelf.dart';

/// API отчёта «Загрузка залов».
class RoomLoadController {
  RoomLoadController(this._service, this._permissionService);

  final RoomLoadService _service;
  final PermissionService _permissionService;

  Future<Response> getReport(Request request) async {
    try {
      final user = _requireUser(request);
      final query = request.requestedUri.queryParameters;
      final report = await _service.getReport(
        user: user,
        audit: AuditContext.fromRequest(request, user: user),
        canRebuild: await _permissionService.allows(user, 'reports.create'),
        startDate: query['start_date'] ?? '',
        endDate: query['end_date'] ?? '',
        roomId: query['room_id'],
      );
      return _json(report.toJson());
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> rebuildReport(Request request) async {
    try {
      final user = _requireUser(request);
      final body = await _readBody(request);
      final report = await _service.rebuildReport(
        user: user,
        audit: AuditContext.fromRequest(request, user: user),
        canRebuild: await _permissionService.allows(user, 'reports.create'),
        startDate: body['start_date']?.toString() ?? '',
        endDate: body['end_date']?.toString() ?? '',
        roomId: body['room_id']?.toString(),
      );
      return _json(report.toJson());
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

  Future<Map<String, dynamic>> _readBody(Request request) async {
    final raw = await request.readAsString();
    if (raw.trim().isEmpty) return const <String, dynamic>{};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) {
        throw const ValidationException('Ожидается JSON-объект.');
      }
      return Map<String, dynamic>.from(decoded);
    } on AppException {
      rethrow;
    } on FormatException {
      throw const ValidationException('Некорректный JSON.');
    }
  }

  Response _json(Map<String, dynamic> body) => Response.ok(
    jsonEncode(body),
    headers: const {'Content-Type': 'application/json'},
  );
}
