import 'dart:convert';

import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/permissions/services/permission_service.dart';
import 'package:fitman_backend/modules/reports/services/report_service.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:shelf/shelf.dart';

/// API отчётности. Первый отчёт — «Загрузка тренеров по месяцам».
class ReportController {
  ReportController(this._service, this._permissionService);

  final ReportService _service;
  final PermissionService _permissionService;

  /// `GET /api/reports/trainer-load?month=YYYY-MM&trainer_id=<uuid>`.
  Future<Response> getTrainerLoad(Request request) async {
    try {
      final user = _requireUser(request);
      final query = request.requestedUri.queryParameters;
      final report = await _service.getTrainerLoad(
        user: user,
        audit: AuditContext.fromRequest(request, user: user),
        canRebuild: await _permissionService.allows(
          user,
          'reports.create',
        ),
        month: query['month'],
        trainerId: query['trainer_id'],
      );
      return _json(report.toJson());
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  /// `POST /api/reports/trainer-load` с телом `{ "month": "YYYY-MM" }`.
  Future<Response> rebuildTrainerLoad(Request request) async {
    try {
      final user = _requireUser(request);
      final body = await _readBody(request);
      final report = await _service.rebuildTrainerLoad(
        user: user,
        audit: AuditContext.fromRequest(request, user: user),
        canRebuild: await _permissionService.allows(
          user,
          'reports.create',
        ),
        month: body['month']?.toString(),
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
