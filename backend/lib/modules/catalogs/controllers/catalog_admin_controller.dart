import 'dart:convert';

import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/catalogs/catalog_kind.dart';
import 'package:fitman_backend/modules/catalogs/services/catalog_admin_service.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:shelf/shelf.dart';

/// HTTP-слой каталогов `/api/catalog/<path>`.
class CatalogAdminController {
  CatalogAdminController(this._service);

  final CatalogAdminService _service;

  static final RegExp _uuidPattern = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-'
    r'[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  Future<Response> list(Request request, CatalogKind kind) async {
    final user = _currentUser(request);
    final archived =
        _parseBool(request.url.queryParameters['archived'], 'archived') ??
        false;
    final items = await _service.list(kind, archived: archived, user: user);
    return _json(items);
  }

  Future<Response> getById(Request request, CatalogKind kind, String id) async {
    final user = _currentUser(request);
    _validateId(id);
    return _json(await _service.getById(kind, id, user: user));
  }

  Future<Response> create(Request request, CatalogKind kind) async {
    final user = _currentUser(request);
    final data = await _readBody(request);
    final created = await _service.create(
      kind,
      data,
      user: user,
      audit: AuditContext.fromRequest(request, user: user),
    );
    return _json(created, statusCode: 201);
  }

  Future<Response> update(Request request, CatalogKind kind, String id) async {
    final user = _currentUser(request);
    _validateId(id);
    final data = await _readBody(request);
    final updated = await _service.update(
      kind,
      id,
      data,
      user: user,
      audit: AuditContext.fromRequest(request, user: user),
    );
    return _json(updated);
  }

  Future<Response> archive(Request request, CatalogKind kind, String id) async {
    final user = _currentUser(request);
    _validateId(id);
    final data = await _readBody(request, allowEmpty: true);
    final reason = data['reason']?.toString() ?? '';
    final archived = await _service.archive(
      kind,
      id,
      reason: reason,
      user: user,
      audit: AuditContext.fromRequest(request, user: user),
    );
    return _json(archived);
  }

  Future<Response> unarchive(
    Request request,
    CatalogKind kind,
    String id,
  ) async {
    final user = _currentUser(request);
    _validateId(id);
    final restored = await _service.unarchive(
      kind,
      id,
      user: user,
      audit: AuditContext.fromRequest(request, user: user),
    );
    return _json(restored);
  }

  /// Создание копии набора упражнений или плана тренировок.
  Future<Response> clone(Request request, CatalogKind kind, String id) async {
    final user = _currentUser(request);
    _validateId(id);
    final created = await _service.clone(
      kind,
      id,
      user: user,
      audit: AuditContext.fromRequest(request, user: user),
    );
    return _json(created, statusCode: 201);
  }

  Future<Map<String, dynamic>> _readBody(
    Request request, {
    bool allowEmpty = false,
  }) async {
    final body = await request.readAsString();
    if (body.trim().isEmpty) {
      if (allowEmpty) return const {};
      throw const ValidationException('Тело запроса пустое');
    }
    final decoded = jsonDecode(body);
    if (decoded is! Map<String, dynamic>) {
      throw const ValidationException('Ожидается JSON-объект');
    }
    return decoded;
  }

  User _currentUser(Request request) {
    final user = request.context['user'] as User?;
    if (user == null) {
      throw const UnauthorizedException('Требуется авторизация');
    }
    return user;
  }

  bool? _parseBool(String? value, String field) {
    if (value == null || value.isEmpty) return null;
    if (value == 'true' || value == '1') return true;
    if (value == 'false' || value == '0') return false;
    throw ValidationException('Параметр $field должен быть true или false');
  }

  void _validateId(String id) {
    if (!_uuidPattern.hasMatch(id)) {
      throw const ValidationException('Некорректный идентификатор записи');
    }
  }

  Response _json(Object data, {int statusCode = 200}) {
    return Response(
      statusCode,
      body: jsonEncode(data),
      headers: {'Content-Type': 'application/json'},
    );
  }
}
