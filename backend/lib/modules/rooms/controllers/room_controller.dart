import 'dart:async';
import 'dart:convert';

import 'package:fitman_backend/modules/rooms/room_providers.dart';
import 'package:fitman_backend/modules/rooms/services/room_service.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:shelf/shelf.dart' as shelf;
import 'package:shelf_router/shelf_router.dart';
import 'package:shelf_multipart/shelf_multipart.dart';
import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/errors/app_exception.dart';

class RoomController {
  RoomController() : _roomService = RoomProviders().roomService;

  final RoomService _roomService;

  Router get router {
    final router = Router()
      ..get('/', _getRooms)
      ..post('/', _createRoom)
      ..get('/timeline/center', _getCenterTimeline)
      ..get('/<id>', _getRoomById)
      ..get('/<id>/timeline', _getTimeline)
      ..put('/<id>', _updateRoom)
      ..delete('/<id>', _archiveRoom)
      ..get('/<id>/zones', _getZones)
      ..post('/<id>/zones', _createZone)
      ..put('/<id>/zones/<zoneId>', _updateZone)
      ..delete('/<id>/zones/<zoneId>', _archiveZone)
      ..get('/<id>/zones/<zoneId>/inventory', _getZoneInventory)
      ..post('/<id>/zones/<zoneId>/inventory', _saveZoneInventory)
      ..delete(
        '/<id>/zones/<zoneId>/inventory/<inventoryId>',
        _deleteZoneInventory,
      )
      ..get('/<id>/zones/<zoneId>/inventory/checks', _getInventoryChecks)
      ..post('/<id>/zones/<zoneId>/inventory/checks', _checkInventory)
      ..get('/<id>/inventory', _getRoomInventory)
      ..post('/<id>/inventory', _saveRoomInventory)
      ..delete('/<id>/inventory/<inventoryId>', _deleteRoomInventory)
      ..get('/<id>/inventory/checks', _getRoomInventoryChecks)
      ..post('/<id>/inventory/checks', _checkRoomInventory)
      ..post('/<id>/photos', _uploadPhoto)
      ..delete('/<id>/photos', _deletePhoto); // ADDED ROUTE
    return router;
  }

  Future<shelf.Response> _getCenterTimeline(shelf.Request request) async {
    try {
      final query = request.url.queryParameters;
      final from = DateTime.tryParse(query['from'] ?? '') ?? DateTime.now();
      final days = (int.tryParse(query['days'] ?? '') ?? 7).clamp(1, 31);
      final timeline = await _roomService.getCenterTimeline(from, days);
      return shelf.Response.ok(jsonEncode(timeline));
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<shelf.Response> _getTimeline(shelf.Request request, String id) async {
    try {
      final rawDate = request.url.queryParameters['date'];
      final date = DateTime.tryParse(rawDate ?? '') ?? DateTime.now();
      final timeline = await _roomService.getTimeline(id, date);
      return shelf.Response.ok(jsonEncode(timeline));
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<shelf.Response> _uploadPhoto(shelf.Request request, String id) async {
    try {
      final user = request.context['user'] as User?;
      if (user == null) {
        throw const ForbiddenException('Требуется авторизация');
      }

      String? fileName;
      List<int>? fileBytes;

      if (request.formData() case final form?) {
        await for (final formData in form.formData) {
          if (formData.name == 'photo' && fileBytes == null) {
            fileName = formData.filename;
            fileBytes = await formData.part.readBytes();
          }
        }
      } else {
        return shelf.Response(
          400,
          body: jsonEncode({'error': 'Not a multipart/form-data request'}),
        );
      }

      if (fileName == null || fileBytes == null) {
        return shelf.Response(
          400,
          body: jsonEncode(const <String, String>{
            'error': 'Missing "photo" part in multipart request.',
          }),
        );
      }

      final newPhotoUrl = await _roomService.uploadPhoto(
        roomId: id,
        fileName: fileName,
        fileBytes: fileBytes,
        audit: AuditContext.fromRequest(request, user: user),
      );

      return shelf.Response.ok(jsonEncode({'url': newPhotoUrl}));
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<shelf.Response> _getRooms(shelf.Request request) async {
    final queryParams = request.url.queryParameters;
    final isArchived = queryParams['isArchived'] == null
        ? null
        : queryParams['isArchived'] == 'true';
    final isActive = queryParams['isActive'] == null
        ? null
        : queryParams['isActive'] == 'true';

    final rooms = await _roomService.getRooms(
      isArchived: isArchived,
      isActive: isActive,
    );
    final roomsJson = rooms.map((r) => r.toJson()).toList();
    return shelf.Response.ok(jsonEncode(roomsJson));
  }

  Future<shelf.Response> _getRoomById(shelf.Request request, String id) async {
    try {
      final room = await _roomService.getById(id);
      if (room == null) {
        return shelf.Response.notFound(jsonEncode({'error': 'Room not found'}));
      }
      return shelf.Response.ok(jsonEncode(room.toJson()));
    } on Exception catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<shelf.Response> _createRoom(shelf.Request request) async {
    try {
      final user = request.context['user'] as User?;
      if (user == null) {
        throw const ForbiddenException('Требуется авторизация');
      }

      final body = await request.readAsString();
      final room = Room.fromJson(jsonDecode(body));
      final newRoom = await _roomService.createRoom(
        room,
        audit: AuditContext.fromRequest(request, user: user),
      );
      return shelf.Response(
        201,
        body: jsonEncode(newRoom.toJson()),
        headers: {'Content-Type': 'application/json'},
      );
    } on AppException {
      rethrow;
    } on Exception catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<shelf.Response> _updateRoom(shelf.Request request, String id) async {
    try {
      // 1. Get user ID from context
      final user = request.context['user'] as User?;
      if (user == null) {
        return shelf.Response.forbidden(
          jsonEncode({
            'error': 'Authorization required. User payload missing.',
          }),
        );
      }
      final userId = user.id;

      // 2. Decode the incoming room data
      final body = await request.readAsString();
      final incomingRoom = Room.fromJson(jsonDecode(body));

      // 3. Use copyWith to add server-side data (e.g., who updated it)
      final roomToUpdate = incomingRoom.copyWith(updatedBy: userId);

      // 4. Call the service with the robustly created object
      final updatedRoom = await _roomService.updateRoom(
        id,
        roomToUpdate,
        audit: AuditContext.fromRequest(request, user: user),
      );

      return shelf.Response.ok(
        jsonEncode(updatedRoom.toJson()),
        headers: {'Content-Type': 'application/json'},
      );
    } on AppException {
      rethrow;
    } on Exception catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<shelf.Response> _archiveRoom(shelf.Request request, String id) async {
    try {
      final user = request.context['user'] as User?;
      if (user == null) {
        return shelf.Response.forbidden(
          jsonEncode({'error': 'Authorization required. User ID missing.'}),
        );
      }
      final userId = user.id;

      await _roomService.archiveRoom(
        id,
        userId,
        audit: AuditContext.fromRequest(request, user: user),
      );
      return shelf.Response(204);
    } on AppException {
      rethrow;
    } on Exception catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<shelf.Response> _getZones(shelf.Request request, String id) async {
    try {
      final includeArchived =
          request.url.queryParameters['includeArchived'] == 'true';
      final zones = await _roomService.getZones(
        id,
        includeArchived: includeArchived,
      );
      return shelf.Response.ok(
        jsonEncode(zones.map((z) => z.toJson()).toList()),
      );
    } on AppException {
      rethrow;
    } on Exception catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<shelf.Response> _createZone(shelf.Request request, String id) async {
    try {
      final user = request.context['user'] as User?;
      if (user == null) {
        throw const ForbiddenException('Требуется авторизация');
      }
      final body = await request.readAsString();
      final data = jsonDecode(body) as Map<String, dynamic>;
      final zone = await _roomService.createZone(
        id,
        _zoneInput(data, id),
        audit: AuditContext.fromRequest(request, user: user),
      );
      return shelf.Response(
        201,
        body: jsonEncode(zone.toJson()),
        headers: {'Content-Type': 'application/json'},
      );
    } on AppException {
      rethrow;
    } on Exception catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<shelf.Response> _updateZone(
    shelf.Request request,
    String id,
    String zoneId,
  ) async {
    try {
      final user = request.context['user'] as User?;
      if (user == null) {
        throw const ForbiddenException('Требуется авторизация');
      }
      final body = await request.readAsString();
      final data = jsonDecode(body) as Map<String, dynamic>;
      final zone = await _roomService.updateZone(
        id,
        zoneId,
        _zoneInput(data, id),
        audit: AuditContext.fromRequest(request, user: user),
      );
      return shelf.Response.ok(
        jsonEncode(zone.toJson()),
        headers: {'Content-Type': 'application/json'},
      );
    } on AppException {
      rethrow;
    } on Exception catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<shelf.Response> _archiveZone(
    shelf.Request request,
    String id,
    String zoneId,
  ) async {
    try {
      final user = request.context['user'] as User?;
      if (user == null) {
        throw const ForbiddenException('Требуется авторизация');
      }
      await _roomService.archiveZone(
        id,
        zoneId,
        audit: AuditContext.fromRequest(request, user: user),
      );
      return shelf.Response(204);
    } on AppException {
      rethrow;
    } on Exception catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<shelf.Response> _getZoneInventory(
    shelf.Request request,
    String id,
    String zoneId,
  ) async {
    try {
      final items = await _roomService.getZoneInventory(id, zoneId);
      return shelf.Response.ok(
        jsonEncode(items.map((item) => item.toJson()).toList()),
        headers: {'Content-Type': 'application/json'},
      );
    } on AppException {
      rethrow;
    } on Exception catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<shelf.Response> _saveZoneInventory(
    shelf.Request request,
    String id,
    String zoneId,
  ) async {
    try {
      final user = request.context['user'] as User?;
      if (user == null) {
        throw const ForbiddenException('Требуется авторизация');
      }
      final data = jsonDecode(await request.readAsString());
      if (data is! Map<String, dynamic>) {
        throw const ValidationException('Ожидается JSON-объект');
      }
      final equipmentTypeId = data['equipment_type_id']?.toString();
      if (equipmentTypeId == null || equipmentTypeId.isEmpty) {
        throw const ValidationException('Укажите equipment_type_id');
      }
      final quantity = data['quantity'] is num
          ? (data['quantity'] as num).toInt()
          : int.tryParse(data['quantity']?.toString() ?? '');
      if (quantity == null) {
        throw const ValidationException('Укажите количество');
      }
      final saved = await _roomService.saveZoneInventory(
        id,
        zoneId,
        equipmentTypeId,
        quantity,
        data['notes']?.toString(),
        audit: AuditContext.fromRequest(request, user: user),
      );
      return shelf.Response.ok(
        jsonEncode(saved.toJson()),
        headers: {'Content-Type': 'application/json'},
      );
    } on AppException {
      rethrow;
    } on Exception catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<shelf.Response> _deleteZoneInventory(
    shelf.Request request,
    String id,
    String zoneId,
    String inventoryId,
  ) async {
    try {
      final user = request.context['user'] as User?;
      if (user == null) {
        throw const ForbiddenException('Требуется авторизация');
      }
      await _roomService.deleteZoneInventory(
        id,
        zoneId,
        inventoryId,
        audit: AuditContext.fromRequest(request, user: user),
      );
      return shelf.Response(204);
    } on AppException {
      rethrow;
    } on Exception catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<shelf.Response> _getInventoryChecks(
    shelf.Request request,
    String id,
    String zoneId,
  ) async {
    try {
      final checks = await _roomService.getZoneInventoryChecks(id, zoneId);
      return shelf.Response.ok(
        jsonEncode(checks.map((check) => check.toJson()).toList()),
        headers: {'Content-Type': 'application/json'},
      );
    } on AppException {
      rethrow;
    } on Exception catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<shelf.Response> _checkInventory(
    shelf.Request request,
    String id,
    String zoneId,
  ) async {
    try {
      final user = request.context['user'] as User?;
      if (user == null) {
        throw const ForbiddenException('Требуется авторизация');
      }
      final data = jsonDecode(await request.readAsString());
      if (data is! Map<String, dynamic>) {
        throw const ValidationException('Ожидается JSON-объект');
      }
      final rawItems = data['items'];
      if (rawItems is! List || rawItems.isEmpty) {
        throw const ValidationException('Передайте items для проверки');
      }
      final items = <RoomZoneInventoryCheckItem>[];
      for (final raw in rawItems) {
        if (raw is! Map) {
          throw const ValidationException('Некорректная строка проверки');
        }
        final typeId = raw['equipment_type_id']?.toString();
        final actual = raw['actual_quantity'] is num
            ? (raw['actual_quantity'] as num).toInt()
            : int.tryParse(raw['actual_quantity']?.toString() ?? '');
        if (typeId == null || typeId.isEmpty || actual == null) {
          throw const ValidationException(
            'В строке проверки нужны equipment_type_id и actual_quantity',
          );
        }
        items.add(
          RoomZoneInventoryCheckItem(
            equipmentTypeId: typeId,
            expectedQuantity: 0,
            actualQuantity: actual,
            notes: raw['notes']?.toString(),
          ),
        );
      }
      final check = await _roomService.checkZoneInventory(
        id,
        zoneId,
        items: items,
        notes: data['notes']?.toString(),
        audit: AuditContext.fromRequest(request, user: user),
      );
      return shelf.Response.ok(
        jsonEncode(check.toJson()),
        headers: {'Content-Type': 'application/json'},
      );
    } on AppException {
      rethrow;
    } on Exception catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<shelf.Response> _getRoomInventory(
    shelf.Request request,
    String id,
  ) async {
    try {
      final items = await _roomService.getRoomInventory(id);
      return shelf.Response.ok(
        jsonEncode(items.map((item) => item.toJson()).toList()),
        headers: {'Content-Type': 'application/json'},
      );
    } on AppException {
      rethrow;
    } on Exception catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<shelf.Response> _saveRoomInventory(
    shelf.Request request,
    String id,
  ) async {
    try {
      final user = request.context['user'] as User?;
      if (user == null) {
        throw const ForbiddenException('Требуется авторизация');
      }
      final data = jsonDecode(await request.readAsString());
      if (data is! Map<String, dynamic>) {
        throw const ValidationException('Ожидается JSON-объект');
      }
      final equipmentTypeId = data['equipment_type_id']?.toString();
      if (equipmentTypeId == null || equipmentTypeId.isEmpty) {
        throw const ValidationException('Укажите equipment_type_id');
      }
      final quantity = data['quantity'] is num
          ? (data['quantity'] as num).toInt()
          : int.tryParse(data['quantity']?.toString() ?? '');
      if (quantity == null) {
        throw const ValidationException('Укажите количество');
      }
      final saved = await _roomService.saveRoomInventory(
        id,
        equipmentTypeId,
        quantity,
        data['notes']?.toString(),
        audit: AuditContext.fromRequest(request, user: user),
      );
      return shelf.Response.ok(
        jsonEncode(saved.toJson()),
        headers: {'Content-Type': 'application/json'},
      );
    } on AppException {
      rethrow;
    } on Exception catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<shelf.Response> _deleteRoomInventory(
    shelf.Request request,
    String id,
    String inventoryId,
  ) async {
    try {
      final user = request.context['user'] as User?;
      if (user == null) {
        throw const ForbiddenException('Требуется авторизация');
      }
      await _roomService.deleteRoomInventory(
        id,
        inventoryId,
        audit: AuditContext.fromRequest(request, user: user),
      );
      return shelf.Response(204);
    } on AppException {
      rethrow;
    } on Exception catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<shelf.Response> _getRoomInventoryChecks(
    shelf.Request request,
    String id,
  ) async {
    try {
      final checks = await _roomService.getRoomInventoryChecks(id);
      return shelf.Response.ok(
        jsonEncode(checks.map((check) => check.toJson()).toList()),
        headers: {'Content-Type': 'application/json'},
      );
    } on AppException {
      rethrow;
    } on Exception catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<shelf.Response> _checkRoomInventory(
    shelf.Request request,
    String id,
  ) async {
    try {
      final user = request.context['user'] as User?;
      if (user == null) {
        throw const ForbiddenException('Требуется авторизация');
      }
      final data = jsonDecode(await request.readAsString());
      if (data is! Map<String, dynamic>) {
        throw const ValidationException('Ожидается JSON-объект');
      }
      final rawItems = data['items'];
      if (rawItems is! List || rawItems.isEmpty) {
        throw const ValidationException('Передайте items для проверки');
      }
      final items = <RoomZoneInventoryCheckItem>[];
      for (final raw in rawItems) {
        if (raw is! Map) {
          throw const ValidationException('Некорректная строка проверки');
        }
        final typeId = raw['equipment_type_id']?.toString();
        final actual = raw['actual_quantity'] is num
            ? (raw['actual_quantity'] as num).toInt()
            : int.tryParse(raw['actual_quantity']?.toString() ?? '');
        if (typeId == null || typeId.isEmpty || actual == null) {
          throw const ValidationException(
            'В строке проверки нужны equipment_type_id и actual_quantity',
          );
        }
        items.add(
          RoomZoneInventoryCheckItem(
            equipmentTypeId: typeId,
            expectedQuantity: 0,
            actualQuantity: actual,
            notes: raw['notes']?.toString(),
          ),
        );
      }
      final check = await _roomService.checkRoomInventory(
        id,
        items: items,
        notes: data['notes']?.toString(),
        audit: AuditContext.fromRequest(request, user: user),
      );
      return shelf.Response.ok(
        jsonEncode(check.toJson()),
        headers: {'Content-Type': 'application/json'},
      );
    } on AppException {
      rethrow;
    } on Exception catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  RoomZone _zoneInput(Map<String, dynamic> data, String roomId) {
    final zoneTypeValue = data['zone_type'] is num
        ? (data['zone_type'] as num).toInt()
        : 10;
    return RoomZone(
      id: data['id']?.toString() ?? '',
      roomId: roomId,
      name: data['name']?.toString().trim() ?? '',
      zoneType: RoomZoneType.values.firstWhere(
        (type) => type.value == zoneTypeValue,
        orElse: () => RoomZoneType.other,
      ),
      capacity: data['capacity'] == null
          ? null
          : (data['capacity'] as num).toInt(),
      area: data['area'] == null ? null : (data['area'] as num).toDouble(),
      noiseLevel: data['noise_level'] == null
          ? 2
          : (data['noise_level'] as num).toInt(),
    );
  }

  // ADDED METHOD
  Future<shelf.Response> _deletePhoto(shelf.Request request, String id) async {
    try {
      final user = request.context['user'] as User?;
      if (user == null) {
        throw const ForbiddenException('Требуется авторизация');
      }

      final body = await request.readAsString();
      final jsonData = jsonDecode(body) as Map<String, dynamic>;
      final photoUrl = jsonData['photoUrl'] as String?;

      if (photoUrl == null || photoUrl.isEmpty) {
        return shelf.Response.badRequest(
          body: jsonEncode(const <String, String>{
            'error': 'photoUrl is required in the request body.',
          }),
        );
      }

      await _roomService.removeRoomPhoto(
        id,
        photoUrl,
        audit: AuditContext.fromRequest(request, user: user),
      );

      return shelf.Response.ok(
        jsonEncode({'message': 'Photo deleted successfully.'}),
      );
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }
}
