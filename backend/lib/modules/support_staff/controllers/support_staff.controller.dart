import 'dart:convert';
import 'dart:io';
import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:shelf/shelf.dart'; // Changed import
import 'package:fitman_common/modules/support_staff/competency.model.dart';
import 'package:fitman_common/modules/support_staff/support_staff.model.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/support_staff/services/support_staff.service.dart';

class SupportStaffController {
  SupportStaffController(this._supportStaffService);

  final SupportStaffService _supportStaffService;

  Future<Response> getAll(Request request) async { // Changed Request and Response
    final includeArchived =
        request.url.queryParameters['includeArchived'] == 'true'; // Changed uri to url
    final staff = await _supportStaffService.getAll(
      includeArchived: includeArchived,
    );
    return Response.ok(jsonEncode(staff.map((s) => s.toJson()).toList()), headers: {'Content-Type': 'application/json'}); // Changed Response.json to Response.ok(jsonEncode) and added headers
  }

  Future<Response> getById(Request request, String id) async { // Changed Request and Response
    final staff = await _supportStaffService.getById(id);
    return Response.ok(jsonEncode(staff.toJson()), headers: {'Content-Type': 'application/json'}); // Changed Response.json to Response.ok(jsonEncode) and added headers
  }

  Future<Response> create(Request request) async { // Changed Request and Response
    try {
      final user = _requireUser(request);

      final body = await request.readAsString(); // Changed request.body() to request.readAsString()
      final data = jsonDecode(body) as Map<String, dynamic>;
      final supportStaff = SupportStaff.fromJson(data);
      final newStaff = await _supportStaffService.create(
        supportStaff,
        audit: AuditContext.fromRequest(request, user: user),
      );
      return Response(HttpStatus.created, body: jsonEncode(newStaff.toJson()), headers: {'Content-Type': 'application/json'}); // Corrected for created status
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> update(Request request, String id) async { // Changed Request and Response
    try {
      final user = _requireUser(request);

      final body = await request.readAsString(); // Changed request.body() to request.readAsString()
      final data = jsonDecode(body) as Map<String, dynamic>;
      final supportStaff = SupportStaff.fromJson(data);
      final updatedStaff = await _supportStaffService.update(
        id,
        supportStaff,
        audit: AuditContext.fromRequest(request, user: user),
      );
      return Response.ok(jsonEncode(updatedStaff.toJson()), headers: {'Content-Type': 'application/json'}); // Changed Response.json to Response.ok(jsonEncode) and added headers
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> archive(Request request, String id) async { // Changed Request and Response
    try {
      final user = _requireUser(request);

      final body = await request.readAsString();
      final data = jsonDecode(body) as Map<String, dynamic>;
      final reason = data['reason'] as String?;
      await _supportStaffService.archive(
        id,
        reason: reason,
        audit: AuditContext.fromRequest(request, user: user),
      );
      return Response(HttpStatus.noContent); // Corrected to just HttpStatus.noContent
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> unarchive(Request request, String id) async { // Changed Request and Response
    try {
      final user = _requireUser(request);
      await _supportStaffService.unarchive(
        id,
        audit: AuditContext.fromRequest(request, user: user),
      );
      return Response(HttpStatus.noContent); // Corrected to just HttpStatus.noContent
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> getCompetencies(Request request, String staffId) async { // Changed Request and Response
    final competencies = await _supportStaffService.getCompetencies(staffId);
    return Response.ok(jsonEncode(competencies.map((c) => c.toJson()).toList()), headers: {'Content-Type': 'application/json'}); // Changed Response.json to Response.ok(jsonEncode) and added headers
  }

  Future<Response> addCompetency(Request request, String staffId) async { // Changed Request and Response
    final body = await request.readAsString(); // Changed request.body() to request.readAsString()
    final data = jsonDecode(body) as Map<String, dynamic>;
    final competency = Competency.fromJson(data..['staff_id'] = staffId);
    final newCompetency = await _supportStaffService.addCompetency(competency);
    return Response(HttpStatus.created, body: jsonEncode(newCompetency.toJson()), headers: {'Content-Type': 'application/json'}); // Corrected for created status
  }

  Future<Response> deleteCompetency(
      Request request, String staffId, String competencyId) async { // Changed Request and Response
    await _supportStaffService.deleteCompetency(competencyId);
    return Response(HttpStatus.noContent); // Corrected to just HttpStatus.noContent
  }

  User _requireUser(Request request) {
    final user = request.context['user'] as User?;
    if (user == null) {
      throw const UnauthorizedException('Требуется авторизация');
    }
    return user;
  }
}
