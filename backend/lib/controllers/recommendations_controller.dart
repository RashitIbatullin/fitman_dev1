import 'dart:convert';

import 'package:fitman_common/fitman_common.dart';
import 'package:shelf/shelf.dart';

import '../services/recommendations/recommendation_service.dart';
import '../errors/app_exception.dart';
import '../modules/permissions/services/permission_service.dart';
import '../security/access_policy.dart';

class RecommendationsController {
  static Future<Response> getRecommendation(
    Request request,
    String id,
    PermissionService permissionService,
  ) async {
    try {
      // Basic authentication check from the context set by middleware
      final user = request.context['user'] as User?;
      if (user == null) {
        return Response.unauthorized(jsonEncode({'error': 'Not authenticated'}));
      }

      final userId = id;
      final measurementId = request.url.queryParameters['measurement_id'];

      if (!await _canViewClient(user, userId, permissionService)) {
        return Response.forbidden(
          jsonEncode({
            'error': 'Недостаточно прав для просмотра рекомендаций этого клиента.',
          }),
        );
      }

      final service = RecommendationService();
      final recommendation =
          await service.generateRecommendation(userId, measurementId: measurementId);

      if (recommendation['trainer_recommendation']!
          .contains('Недостаточно данных')) {
        return Response.notFound(
            jsonEncode({'error': recommendation['trainer_recommendation']}));
      }

      return Response.ok(jsonEncode(recommendation));
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  static Future<Response> getMetabolicRate(
    Request request,
    String userId,
    String measurementId,
    PermissionService permissionService,
  ) async {
    try {
      final user = request.context['user'] as User?;
      if (user == null) {
        return Response.unauthorized(jsonEncode({'error': 'Not authenticated'}));
      }
      if (!await _canViewClient(user, userId, permissionService)) {
        return Response.forbidden(
          jsonEncode({
            'error': 'Недостаточно прав для просмотра данных этого клиента.',
          }),
        );
      }

      final service = RecommendationService();
      final result = await service.calculateMetabolicRate(userId, measurementId);

      if (result == null) {
        return Response.notFound(
            jsonEncode({'error': 'Недостаточно данных для расчета.'}));
      }
      return Response.ok(jsonEncode(result.toJson()));
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  /// Свои рекомендации доступны клиенту; сотруднику — при праве
  /// просмотра клиентов или антропометрии по матрице прав.
  static Future<bool> _canViewClient(
    User user,
    String clientId,
    PermissionService permissionService,
  ) async {
    if (user.id == clientId) return true;
    if (AccessPolicy.isAdmin(user)) return true;
    if (await permissionService.allows(user, 'clients.view')) return true;
    return permissionService.allows(user, 'anthropometry.view');
  }
}
