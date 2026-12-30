import 'dart:convert';

import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/equipment/services/booking.service.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

/// API бронирования оборудования.
class BookingController {
  BookingController(this._bookingService);

  final BookingService _bookingService;

  Router get router {
    return Router()
      ..get('/equipment', _list)
      ..get('/equipment/availability', _availability)
      ..get('/equipment/<id>', _getById)
      ..post('/equipment', _create)
      ..put('/equipment/<id>', _update)
      ..post('/equipment/<id>/cancel', _cancel)
      ..post('/equipment/<id>/complete', _complete);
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
    throw const ValidationException('Некорректные данные брони оборудования');
  }

  EquipmentBooking _parse(
    Map<String, dynamic> payload, {
    required String userId,
    String? id,
  }) {
    try {
      final json = Map<String, dynamic>.from(payload);
      json['id'] = id ?? '';
      json['booked_by_id'] = userId;
      json['status'] = 'confirmed';
      return EquipmentBooking.fromJson(json);
    } catch (_) {
      throw const ValidationException(
        'Проверьте обязательные поля брони оборудования',
      );
    }
  }

  Future<Response> _list(Request request) async {
    try {
      final itemId = request.url.queryParameters['equipment_item_id']?.trim();
      final items = await _bookingService.getAll(
        equipmentItemId: itemId == null || itemId.isEmpty ? null : itemId,
      );
      return _json([for (final item in items) item.toJson()]);
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> _availability(Request request) async {
    try {
      final query = request.url.queryParameters;
      final itemId = (query['equipment_item_id'] ?? '').trim();
      final start = DateTime.tryParse(query['start'] ?? '');
      final end = DateTime.tryParse(query['end'] ?? '');
      if (itemId.isEmpty || start == null || end == null) {
        throw const ValidationException(
          'Укажите оборудование, начало и окончание периода',
        );
      }
      final availability = await _bookingService.checkAvailability(
        equipmentItemId: itemId,
        startTime: start,
        endTime: end,
        excludeBookingId: query['exclude_booking_id'],
      );
      return _json(availability.toJson());
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> _getById(Request request, String id) async {
    try {
      final booking = await _bookingService.getById(id);
      return _json(booking.toJson());
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> _create(Request request) async {
    try {
      final user = _requireUser(request);
      final payload = _payload(await request.readAsString());
      final booking = _parse(payload, userId: user.id);
      final created = await _bookingService.create(
        booking,
        allowQueue: payload['allow_queue'] == true,
        audit: AuditContext.fromRequest(request, user: user),
      );
      return _json(created.toJson());
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> _update(Request request, String id) async {
    try {
      final user = _requireUser(request);
      final payload = _payload(await request.readAsString());
      final booking = _parse(payload, userId: user.id, id: id);
      final updated = await _bookingService.update(
        booking,
        allowQueue: payload['allow_queue'] == true,
        audit: AuditContext.fromRequest(request, user: user),
      );
      return _json(updated.toJson());
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> _cancel(Request request, String id) async {
    try {
      final user = _requireUser(request);
      final booking = await _bookingService.cancel(
        id,
        audit: AuditContext.fromRequest(request, user: user),
      );
      return _json(booking.toJson());
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> _complete(Request request, String id) async {
    try {
      final user = _requireUser(request);
      final booking = await _bookingService.complete(
        id,
        audit: AuditContext.fromRequest(request, user: user),
      );
      return _json(booking.toJson());
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Response _json(Object body) => Response.ok(
    jsonEncode(body),
    headers: const {'Content-Type': 'application/json'},
  );
}
