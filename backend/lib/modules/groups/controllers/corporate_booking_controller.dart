import 'dart:convert';

import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/groups/services/corporate_booking_service.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

/// API корпоративных броней слотов.
class CorporateBookingController {
  CorporateBookingController(this._service);

  final CorporateBookingService _service;

  Router get router {
    return Router()
      ..get('/', _list)
      ..post('/', _create)
      ..put('/<id>', _update)
      ..post('/<id>/cancel', _cancel)
      ..delete('/<id>', _cancel);
  }

  User _requireUser(Request request) {
    final user = request.context['user'] as User?;
    if (user == null) {
      throw const UnauthorizedException('Требуется авторизация');
    }
    return user;
  }

  Map<String, dynamic> _payload(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } catch (_) {
      // Ниже вернём единое сообщение.
    }
    throw const ValidationException('Некорректные данные корпоративной брони');
  }

  CorporateSlotBooking _parse(Map<String, dynamic> payload, {String? id}) {
    try {
      final json = Map<String, dynamic>.from(payload);
      if (id != null) json['id'] = id;
      return CorporateSlotBooking.fromJson(json);
    } catch (_) {
      throw const ValidationException(
        'Проверьте обязательные поля корпоративной брони',
      );
    }
  }

  Future<Response> _list(Request request) async {
    final companyId = request.url.queryParameters['company_id']?.trim() ?? '';
    if (companyId.isEmpty) {
      throw const ValidationException('Укажите компанию-партнёра');
    }
    final items = await _service.list(partnerCompanyId: companyId);
    return _json([for (final item in items) item.toJson()]);
  }

  Future<Response> _create(Request request) async {
    final user = _requireUser(request);
    final payload = _payload(await request.readAsString());
    final booking = _parse(payload);
    final created = await _service.create(
      booking,
      AuditContext.fromRequest(request, user: user),
    );
    return _json(created.toJson());
  }

  Future<Response> _update(Request request, String id) async {
    final user = _requireUser(request);
    final payload = _payload(await request.readAsString());
    final booking = _parse(payload, id: id);
    final updated = await _service.update(
      id,
      booking,
      AuditContext.fromRequest(request, user: user),
    );
    return _json(updated.toJson());
  }

  Future<Response> _cancel(Request request, String id) async {
    final user = _requireUser(request);
    final updated = await _service.cancel(
      id,
      AuditContext.fromRequest(request, user: user),
    );
    return _json(updated.toJson());
  }

  Response _json(Object body) => Response.ok(
    jsonEncode(body),
    headers: const {'Content-Type': 'application/json'},
  );
}
