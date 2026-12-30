import 'dart:convert';

import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/schedule/services/auto_schedule_service.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:shelf/shelf.dart';

/// API автоматического составления расписания.
class AutoScheduleController {
  AutoScheduleController(this._service);

  final AutoScheduleService _service;

  Future<Response> build(Request request) async {
    try {
      final user = request.context['user'] as User?;
      if (user == null) {
        throw const UnauthorizedException('Требуется авторизация');
      }
      final body = await request.readAsString();
      final data = body.isEmpty
          ? <String, dynamic>{}
          : Map<String, dynamic>.from(jsonDecode(body) as Map);
      final startDate = (data['start_date'] ?? '').toString();
      final endDate = (data['end_date'] ?? '').toString();
      final sessions = _asInt(data['sessions_per_week'] ?? 1);
      final duration = _asInt(data['duration_minutes'] ?? 60);
      final rawClientIds = data['client_ids'];
      final clientIds = rawClientIds is List
          ? rawClientIds.map((id) => id.toString()).toList()
          : null;
      final result = await _service.build(
        startDate: startDate,
        endDate: endDate,
        sessionsPerWeek: sessions,
        durationMinutes: duration,
        onlyUnscheduled: data['only_unscheduled'] != false,
        publish: data['publish'] == true,
        clientIds: clientIds,
        audit: AuditContext.fromRequest(request, user: user),
      );
      return Response.ok(
        jsonEncode(result.toJson()),
        headers: const {'Content-Type': 'application/json'},
      );
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  int _asInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    final parsed = int.tryParse(value?.toString() ?? '');
    if (parsed != null) return parsed;
    throw const ValidationException('Ожидается целое число');
  }
}
