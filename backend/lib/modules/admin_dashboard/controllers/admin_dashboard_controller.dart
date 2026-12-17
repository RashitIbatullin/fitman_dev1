import 'dart:convert';

import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/admin_dashboard/services/admin_dashboard_service.dart';
import 'package:shelf/shelf.dart';

/// HTTP-слой сводки администратора.
class AdminDashboardController {
  AdminDashboardController(this._service, {this.includeAudit = true});

  final AdminDashboardService _service;
  final bool includeAudit;

  Future<Response> getSummary(Request request) async {
    try {
      final summary = await _service.getSummary(includeAudit: includeAudit);
      return Response.ok(
        jsonEncode(summary.toJson()),
        headers: {'Content-Type': 'application/json'},
      );
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }
}
