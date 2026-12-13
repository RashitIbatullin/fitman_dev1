import 'dart:convert';

import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/leads/services/login_lead_service.dart';
import 'package:fitman_backend/security/access_policy.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:shelf/shelf.dart';

class LoginLeadController {
  LoginLeadController(this._service);

  final LoginLeadService _service;

  Future<Response> createPublic(Request request) async {
    try {
      final data = await _readJson(request);
      final lead = await _service.create(
        name: data['name']?.toString() ?? '',
        phone: data['phone']?.toString() ?? '',
        direction: data['direction']?.toString() ?? '',
        comment: data['comment']?.toString() ?? '',
        consent: data['consent'] == true,
      );
      return _json({'id': lead.id, 'message': 'Заявка принята'}, status: 201);
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> getAll(Request request) async {
    try {
      _requireManagerOrAdmin(request);
      final leads = await _service.getAll();
      return _json([for (final lead in leads) lead.toJson()]);
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> setProcessed(Request request, String id) async {
    try {
      final user = _requireManagerOrAdmin(request);
      final data = await _readJson(request);
      final lead = await _service.setProcessed(
        id,
        processed: data['processed'] == true,
        actorId: user.id,
      );
      return _json(lead.toJson());
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Map<String, dynamic>> _readJson(Request request) async {
    final raw = jsonDecode(await request.readAsString());
    if (raw is! Map<String, dynamic>) {
      throw const ValidationException('Ожидается JSON-объект');
    }
    return raw;
  }

  User _requireManagerOrAdmin(Request request) {
    final user = request.context['user'] as User?;
    if (user == null) {
      throw const UnauthorizedException('Требуется авторизация');
    }
    if (!AccessPolicy.isManagerOrAdmin(user)) {
      throw const ForbiddenException('Доступно администратору и менеджеру');
    }
    return user;
  }

  Response _json(Object body, {int status = 200}) {
    return Response(
      status,
      body: jsonEncode(body),
      headers: {'Content-Type': 'application/json'},
    );
  }
}
