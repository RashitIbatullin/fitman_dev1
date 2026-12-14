import 'dart:convert';

import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/leads/services/login_lead_service.dart';
import 'package:fitman_backend/security/access_policy.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:shelf/shelf.dart';

/// HTTP-слой заявок на пробное занятие.
///
/// Публичный маршрут только создаёт заявку; чтение и изменения доступны
/// администратору и менеджеру (плюс проверка владения в сервисе).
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
      final query = request.requestedUri.queryParameters;
      final rawStatus = query['status'];
      int? status;
      if (rawStatus != null && rawStatus.isNotEmpty) {
        status = int.tryParse(rawStatus);
        if (status == null) {
          throw const ValidationException('Некорректный статус заявки');
        }
      }
      final leads = await _service.getAll(
        status: status,
        search: query['search'],
        assigneeId: query['assigneeId'],
      );
      return _json([for (final lead in leads) lead.toJson()]);
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> getById(Request request, String id) async {
    try {
      _requireManagerOrAdmin(request);
      final detail = await _service.getDetail(id);
      return _json(detail.toJson());
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> update(Request request, String id) async {
    try {
      final user = _requireManagerOrAdmin(request);
      final data = await _readJson(request);
      final status = data.containsKey('status') && data['status'] != null
          ? _asInt(data['status'], 'Некорректный статус заявки')
          : null;

      DateTime? nextContactAt;
      if (data.containsKey('nextContactAt')) {
        final raw = data['nextContactAt'];
        if (raw != null && raw.toString().isNotEmpty) {
          nextContactAt = DateTime.tryParse(raw.toString());
          if (nextContactAt == null) {
            throw const ValidationException('Некорректная дата контакта');
          }
        }
      }

      final lead = await _service.update(
        id,
        actor: user,
        status: status,
        assigneeProvided: data.containsKey('assigneeId'),
        assigneeId: data['assigneeId']?.toString(),
        nextContactProvided: data.containsKey('nextContactAt'),
        nextContactAt: nextContactAt,
      );
      return _json(lead.toJson());
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> addComment(Request request, String id) async {
    try {
      final user = _requireManagerOrAdmin(request);
      final data = await _readJson(request);
      final detail = await _service.addComment(
        id,
        actor: user,
        body: data['body']?.toString() ?? '',
      );
      return _json(detail.toJson());
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> trialOptions(Request request, String id) async {
    try {
      _requireManagerOrAdmin(request);
      await _service.getDetail(id);
      final options = await _service.listTrialOptions();
      return _json([for (final option in options) option.toJson()]);
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> clientCandidate(Request request, String id) async {
    try {
      _requireManagerOrAdmin(request);
      final user = await _service.findClientCandidate(id);
      return _json({'user': user?.toJson()});
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> bookTrial(Request request, String id) async {
    try {
      final user = _requireManagerOrAdmin(request);
      final data = await _readJson(request);
      final detail = await _service.bookTrial(
        id,
        actor: user,
        lessonId: data['lessonId']?.toString() ?? '',
      );
      return _json(detail.toJson());
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> convert(Request request, String id) async {
    try {
      final user = _requireManagerOrAdmin(request);
      final data = await _readJson(request);
      final detail = await _service.convert(
        id,
        actor: user,
        audit: AuditContext.fromRequest(request, user: user),
        userId: data['userId']?.toString(),
        password: data['password']?.toString(),
        email: data['email']?.toString(),
        firstName: data['firstName']?.toString(),
        lastName: data['lastName']?.toString(),
      );
      return _json(detail.toJson());
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> managers(Request request) async {
    try {
      _requireManagerOrAdmin(request);
      final managers = await _service.listManagers();
      return _json({
        'managers': [for (final manager in managers) manager.toJson()],
      });
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  /// Совместимость с прежним экраном и старым API.
  Future<Response> setProcessed(Request request, String id) async {
    try {
      final user = _requireManagerOrAdmin(request);
      final data = await _readJson(request);
      final lead = await _service.setProcessed(
        id,
        processed: data['processed'] == true,
        actor: user,
      );
      return _json(lead.toJson());
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  int _asInt(Object? value, String message) {
    final parsed = int.tryParse(value?.toString() ?? '');
    if (parsed == null) {
      throw ValidationException(message);
    }
    return parsed;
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
