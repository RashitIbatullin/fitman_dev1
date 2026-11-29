import 'dart:convert';
import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/audit/audit_service.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';
import 'package:shelf_multipart/shelf_multipart.dart';
import '../../../services/photo_service.dart';
import 'package:fitman_backend/errors/app_exception.dart';

class EquipmentItemController {
  EquipmentItemController(this._db) {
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
  final _router = Router();
  final _photoService = PhotoService();


  Handler get handler => _router.call;

  Future<Response> _getById(Request request, String id) async {
    try {
      final equipmentItem = await _db.equipmentItems.getById(id);
      return Response.ok(jsonEncode(equipmentItem.toJson()));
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
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> _createEquipmentItem(Request request) async {
    try {
      final body = await request.readAsString();
      final Map<String, dynamic> jsonBody = jsonDecode(body) as Map<String, dynamic>;

      final user = request.context['user'] as User?;
      if (user == null) {
        return Response.unauthorized('{"error": "Authentication required"}');
      }

      final equipmentItem = EquipmentItem.fromJson(jsonBody);
      final createdEquipmentItem =
          await _db.equipmentItems.create(equipmentItem, user.id);

      return Response.ok(jsonEncode(createdEquipmentItem.toJson()),
          headers: {'Content-Type': 'application/json'});
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> _updateEquipmentItem(Request request, String id) async {
    try {
      final body = await request.readAsString();
      final Map<String, dynamic> jsonBody = jsonDecode(body) as Map<String, dynamic>;

      final user = request.context['user'] as User?;
      if (user == null) {
        return Response.unauthorized('{"error": "Authentication required"}');
      }

      final equipmentItem = EquipmentItem.fromJson(jsonBody);
      final updatedEquipmentItem =
          await _db.equipmentItems.update(id, equipmentItem, user.id);

      return Response.ok(jsonEncode(updatedEquipmentItem.toJson()),
          headers: {'Content-Type': 'application/json'});
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> _archive(Request request, String id) async {
    try {
      final body = await request.readAsString();
      final params = jsonDecode(body) as Map<String, dynamic>;
      final reason = params['reason'] as String?;
      final user = request.context['user'] as User?;
      if (user == null) {
        return Response.unauthorized('{"error": "Authentication required"}');
      }

      if (reason == null || reason.length < 5) {
        return Response.badRequest(
          body:
              '{"error": "Archival reason must be at least 5 characters long."}',
        );
      }

      await _db.runTx((session) async {
        final old = await _db.equipmentItems.getById(id, session: session);

        await _db.equipmentItems.archive(
          id,
          reason,
          user.id,
          session: session,
        );
        final updated = await _db.equipmentItems.getById(id, session: session);

        await const AuditService().record(
          session: session,
          tableName: 'equipment_items',
          rowPk: id,
          action: 'ARCHIVE',
          context: AuditContext.fromRequest(request, user: user),
          oldValues: old.toJson(),
          newValues: updated.toJson(),
          reason: reason,
        );
      });

      return Response.ok('{"status": "success"}');
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> _unarchive(Request request, String id) async {
    try {
      final user = request.context['user'] as User?;
      if (user == null) {
        return Response.unauthorized('{"error": "Authentication required"}');
      }

      await _db.runTx((session) async {
        final old = await _db.equipmentItems.getById(id, session: session);

        await _db.equipmentItems.unarchive(id, session: session);
        final updated = await _db.equipmentItems.getById(id, session: session);

        await const AuditService().record(
          session: session,
          tableName: 'equipment_items',
          rowPk: id,
          action: 'RESTORE',
          context: AuditContext.fromRequest(request, user: user),
          oldValues: old.toJson(),
          newValues: updated.toJson(),
        );
      });

      return Response.ok('{"status": "success"}');
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> _uploadPhoto(Request request, String id) async {
    try {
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
        return Response(400,
            body: jsonEncode({'error': 'Not a multipart/form-data request'}));
      }

      if (fileName == null || fileBytes == null) {
        return Response(400,
            body: jsonEncode(const <String, String>{'error': 'Missing "photo" part in multipart request.'}));
      }
      
      final publicUrl = await _photoService.savePhoto(
        subDirectory: 'equipment_photos',
        fileName: fileName,
        fileBytes: fileBytes,
      );

      await _db.equipmentItems.addPhotoUrl(id, publicUrl);

      return Response.ok(jsonEncode({'url': publicUrl}));
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> _deletePhoto(Request request, String id) async {
    try {
      final body = await request.readAsString();
      final jsonBody = jsonDecode(body);
      final photoUrl = jsonBody['photoUrl'] as String?;

      if (photoUrl == null) {
        return Response.badRequest(body: '{"error": "photoUrl is required."}');
      }

      await _db.equipmentItems.removePhotoUrl(id, photoUrl);
      await _photoService.deletePhotoFile(photoUrl);

      return Response.ok('{"status": "success"}');
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }
}
