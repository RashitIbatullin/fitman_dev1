import 'dart:convert';
import 'package:fitman_backend/security/access_policy.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:shelf/shelf.dart';
import '../config/database.dart';
import '../errors/app_exception.dart';

class ScheduleController {
  static Future<Response> getSchedule(Request request) async {
    try {
      final user = request.context['user'] as User?;
      if (user == null) {
        return Response.unauthorized('{"error": "Not authenticated"}');
      }

      final query = request.url.queryParameters;
      final now = DateTime.now().toUtc();
      final from =
          DateTime.tryParse(query['from'] ?? '') ??
          now.subtract(const Duration(days: 7));
      final to =
          DateTime.tryParse(query['to'] ?? '') ??
          now.add(const Duration(days: 90));
      final roles = user.roles.map((role) => role.name).toSet();
      final isStaff = roles.any(
        (role) =>
            const {'trainer', 'instructor', 'admin', 'manager'}.contains(role),
      );
      final db = Database();
      final requestedManagerId = query['manager_id'];
      if (requestedManagerId != null && requestedManagerId.isNotEmpty) {
        if (!roles.contains('admin') && !roles.contains('manager')) {
          throw const ForbiddenException(
            'Занятия менеджера доступны только администратору и менеджеру',
          );
        }
        if (!roles.contains('admin') && requestedManagerId != user.id) {
          throw const ForbiddenException(
            'Просмотр занятий другого менеджера доступен только администратору',
          );
        }
        final schedule = await db.schedules.getScheduleForManager(
          requestedManagerId,
          onlyPublished: !isStaff,
          from: from,
          to: to,
        );
        return Response.ok(jsonEncode({'schedule': schedule}));
      }

      final requestedUserId = query['user_id'];
      if (roles.contains('admin') &&
          (requestedUserId == null || requestedUserId.isEmpty)) {
        final schedule = await db.schedules.getAllSchedule(
          onlyPublished: false,
          from: from,
          to: to,
        );
        return Response.ok(jsonEncode({'schedule': schedule}));
      }
      var targetUserId = user.id;
      if (requestedUserId != null &&
          requestedUserId.isNotEmpty &&
          requestedUserId != user.id) {
        if (!roles.contains('admin') && !roles.contains('manager')) {
          throw const ForbiddenException(
            'Просмотр чужого расписания доступен администратору и менеджеру',
          );
        }
        targetUserId = requestedUserId;
      }

      final schedule = await db.schedules.getScheduleForUser(
        targetUserId,
        onlyPublished: !isStaff,
        from: from,
        to: to,
      );

      return Response.ok(jsonEncode({'schedule': schedule}));
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  static Future<Response> createSchedule(Request request) async {
    try {
      final user = request.context['user'] as User?;
      if (user == null) {
        return Response(401, body: jsonEncode({'error': 'Not authenticated'}));
      }

      // Проверяем права (только тренер и админ могут создавать расписание)
      if (!AccessPolicy.allows(user, 'schedule.create')) {
        return Response(
          403,
          body: jsonEncode({'error': 'Insufficient permissions'}),
        );
      }

      // В MVP1 просто возвращаем успех
      return Response(
        201,
        body: jsonEncode({
          'message': 'Schedule created successfully',
          'schedule_id': DateTime.now().millisecondsSinceEpoch,
        }),
      );
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }
}
