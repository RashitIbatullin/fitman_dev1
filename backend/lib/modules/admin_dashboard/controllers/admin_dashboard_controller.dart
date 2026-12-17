import 'dart:convert';

import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/admin_dashboard/services/admin_dashboard_service.dart';
import 'package:fitman_backend/security/access_policy.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:shelf/shelf.dart';

/// HTTP-слой сводки администратора.
class AdminDashboardController {
  AdminDashboardController(
    this._service, {
    this.includeAudit = true,
    this.managerScoped = false,
    this.trainerScoped = false,
  });

  final AdminDashboardService _service;
  final bool includeAudit;
  final bool managerScoped;
  final bool trainerScoped;

  Future<Response> getSummary(Request request) async {
    try {
      String? managerId;
      String? trainerId;
      if (managerScoped) {
        final user = request.context['user'] as User?;
        if (user == null) {
          return Response.unauthorized(
            jsonEncode({'error': 'Not authenticated'}),
          );
        }
        final requested = request.url.queryParameters['manager_id'];
        managerId =
            AccessPolicy.isAdmin(user) &&
                requested != null &&
                requested.isNotEmpty
            ? requested
            : user.id;
      }
      if (trainerScoped) {
        final user = request.context['user'] as User?;
        if (user == null) {
          return Response.unauthorized(
            jsonEncode({'error': 'Not authenticated'}),
          );
        }
        final requested = request.url.queryParameters['trainer_id'];
        final canChooseTrainer =
            AccessPolicy.isAdmin(user) ||
            user.roles.any((role) => role.name == 'manager');
        trainerId =
            canChooseTrainer && requested != null && requested.isNotEmpty
            ? requested
            : user.id;
      }
      final summary = await _service.getSummary(
        includeAudit: includeAudit,
        managerId: managerId,
        trainerId: trainerId,
      );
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
