import 'dart:convert';
import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/modules/equipment/services/equipment.service.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';
import 'package:shelf_multipart/shelf_multipart.dart';
import 'package:fitman_backend/errors/app_exception.dart';

/// HTTP-слой оборудования: разбор запроса и вызов сервиса.
///
/// Транзакция и аудит живут в сервисе, контроллер только передаёт
/// [AuditContext] из запроса.
class EquipmentItemController {
  EquipmentItemController(this._db, this._equipmentService) {
    _router
      ..get('/', _getAllEquipmentItems)
      ..post('/', _createEquipmentItem)
      ..get('/<id>', _getById)
      ..put('/<id>', _updateEquipmentItem)
      ..put('/<id>/archive', _archive)
      ..put('/<id>/unarchive', _unarchive)
      ..post('/<id>/photos', _uploadPhoto)
      ..delete('/<id>/photos', _deletePhoto);
  }

  final Database _db;
  final EquipmentService _equipmentService;
  final _router = Router();

  Handler get handler => _router.call;

  Future<Response> _getById(Request request, String id) async {
    try {
      final equipmentItem = await _db.equipmentItems.getById(id);
      return Response.ok(jsonEncode(equipmentItem.toJson()));
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> _getAllEquipmentItems(Request request) async {
    try {
      final queryParams = request.url.queryParameters;
      final roomId = queryParams['roomId'];
      bool? includeArchived;
      if (queryParams.containsKey('includeArchived')) {
        includeArchived = queryParams['includeArchived'] == 'true';
      }

      late final List<EquipmentItem> equipmentItems;

      if (roomId != null && roomId.isNotEmpty) {
        equipmentItems = await _db.equipmentItems
            .getByRoomId(roomId, includeArchived: includeArchived);
      } else {
        equipmentItems =
            await _db.equipmentItems.getAll(includeArchived: includeArchived);
      }

      final equipmentItemsJson =
          equipmentItems.map((item) => item.toJson()).toList();
      return Response.ok(jsonEncode(equipmentItemsJson));
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> _createEquipmentItem(Request request) async {
    try {
      final user = _requireUser(request);
      final body = await request.readAsString();
      final jsonBody = jsonDecode(body) as Map<String, dynamic>;

      final equipmentItem = EquipmentItem.fromJson(jsonBody);
      final createdEquipmentItem = await _equipmentService.createItem(
        equipmentItem,
        audit: AuditContext.fromRequest(request, user: user),
      );

      return Response.ok(
        jsonEncode(createdEquipmentItem.toJson()),
        headers: {'Content-Type': 'application/json'},
      );
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> _updateEquipmentItem(Request request, String id) async {
    try {
      final user = _requireUser(request);
      final body = await request.readAsString();
      final jsonBody = jsonDecode(body) as Map<String, dynamic>;

      final equipmentItem = EquipmentItem.fromJson(jsonBody);
      final updatedEquipmentItem = await _equipmentService.updateItem(
        id,
        equipmentItem,
        audit: AuditContext.fromRequest(request, user: user),
      );

      return Response.ok(
        jsonEncode(updatedEquipmentItem.toJson()),
        headers: {'Content-Type': 'application/json'},
      );
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> _archive(Request request, String id) async {
    try {
      final user = _requireUser(request);
      final body = await request.readAsString();
      final params = jsonDecode(body) as Map<String, dynamic>;
      final reason = params['reason'] as String?;
      if (reason == null) {
        throw const ValidationException(
          'Причина архивации — не менее 5 символов',
        );
      }

      final archived = await _equipmentService.archiveItem(
        id,
        reason,
        audit: AuditContext.fromRequest(request, user: user),
      );

      return Response.ok(jsonEncode(archived.toJson()));    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> _unarchive(Request request, String id) async {
    try {
      final user = _requireUser(request);
      final restored = await _equipmentService.unarchiveItem(
        id,
        audit: AuditContext.fromRequest(request, user: user),
      );

      return Response.ok(jsonEncode(restored.toJson()));
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> _uploadPhoto(Request request, String id) async {
    try {
      final user = _requireUser(request);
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
        throw const ValidationException(
          'Ожидается multipart/form-data с частью "photo"',
        );
      }

      if (fileName == null || fileBytes == null) {
        throw const ValidationException('Не передана часть "photo"');
      }

      final publicUrl = await _equipmentService.uploadPhoto(
        itemId: id,
        fileName: fileName,
        fileBytes: fileBytes,
        audit: AuditContext.fromRequest(request, user: user),
      );

      return Response.ok(jsonEncode({'url': publicUrl}));
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> _deletePhoto(Request request, String id) async {
    try {
      final user = _requireUser(request);
      final body = await request.readAsString();
      final jsonBody = jsonDecode(body);
      final photoUrl = jsonBody['photoUrl'] as String?;

      if (photoUrl == null) {
        throw const ValidationException('Не передан photoUrl');
      }

      await _equipmentService.removePhoto(
        id,
        photoUrl,
        audit: AuditContext.fromRequest(request, user: user),
      );

      return Response.ok('{"status": "success"}');
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  User _requireUser(Request request) {
    final user = request.context['user'] as User?;
    if (user == null) {
      throw const UnauthorizedException('Требуется авторизация');
    }
    return user;
  }
}
