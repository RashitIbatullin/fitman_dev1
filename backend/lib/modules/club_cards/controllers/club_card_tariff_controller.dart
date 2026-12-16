import 'dart:convert';

import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/club_cards/club_card_inputs.dart';
import 'package:fitman_backend/modules/club_cards/services/club_card_tariff_service.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:shelf/shelf.dart';

/// HTTP-слой каталога «Виды клубных карт».
class ClubCardTariffController {
  ClubCardTariffController(this._service);

  final ClubCardTariffService _service;

  Future<Response> list(Request request) async {
    try {
      final archived = request.url.queryParameters['archived'] == 'true';
      final tariffs = await _service.getAll(archived: archived);
      return _json([for (final tariff in tariffs) tariff.toJson()]);
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> getById(Request request, String id) async {
    try {
      _currentUser(request);
      final tariff = await _service.getById(id);
      if (tariff == null) {
        throw const NotFoundException('Вид клубной карты не найден');
      }
      return _json(tariff.toJson());
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> create(Request request) async {
    try {
      final user = _currentUser(request);
      final input = ClubCardTariffInput.fromJson(await _readJson(request));
      final created = await _service.create(
        input,
        audit: AuditContext.fromRequest(request, user: user),
      );
      return _json(created.toJson(), status: 201);
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> update(Request request, String id) async {
    try {
      final user = _currentUser(request);
      final input = ClubCardTariffInput.fromJson(await _readJson(request));
      final updated = await _service.update(
        id,
        input,
        audit: AuditContext.fromRequest(request, user: user),
      );
      return _json(updated.toJson());
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> archive(Request request, String id) async {
    try {
      final user = _currentUser(request);
      final data = await _readJson(request);
      final updated = await _service.archive(
        id,
        reason: data['reason']?.toString() ?? '',
        audit: AuditContext.fromRequest(request, user: user),
      );
      return _json(updated.toJson());
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> unarchive(Request request, String id) async {
    try {
      final user = _currentUser(request);
      final updated = await _service.unarchive(
        id,
        audit: AuditContext.fromRequest(request, user: user),
      );
      return _json(updated.toJson());
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Map<String, dynamic>> _readJson(Request request) async {
    final raw = await request.readAsString();
    if (raw.trim().isEmpty) return const <String, dynamic>{};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        throw const ValidationException('Ожидается JSON-объект');
      }
      return decoded;
    } on FormatException {
      throw const ValidationException('Некорректный JSON');
    }
  }

  User _currentUser(Request request) {
    final user = request.context['user'] as User?;
    if (user == null) {
      throw const UnauthorizedException('Требуется авторизация');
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
