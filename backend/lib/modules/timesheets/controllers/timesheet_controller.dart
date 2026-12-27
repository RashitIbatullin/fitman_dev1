import 'dart:convert';

import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/timesheets/services/timesheet_service.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:shelf/shelf.dart';

/// API дашборда «Табели».
class TimesheetController {
  TimesheetController(this._service);

  final TimesheetService _service;

  Future<Response> getTimesheet(Request request) async {
    try {
      final user = request.context['user'] as User?;
      if (user == null) {
        throw const UnauthorizedException('Требуется авторизация');
      }
      final query = request.requestedUri.queryParameters;
      final data = await _service.getTimesheet(
        user: user,
        fromDate: query['from'] ?? '',
        toDate: query['to'] ?? '',
        grid: query['grid'] ?? 'day',
        group: query['group'] ?? 'all',
        employeeId: query['employee_id'],
        includeArchived: query['include_archived'] == 'true',
      );
      return Response.ok(
        jsonEncode(data.toJson()),
        headers: const {'Content-Type': 'application/json'},
      );
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }
}
