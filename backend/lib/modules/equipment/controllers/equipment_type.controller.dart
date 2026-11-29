import 'dart:convert';
import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_common/modules/users/user.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';
import 'package:fitman_common/modules/equipment/equipment/equipment_type.model.dart';
import 'package:fitman_backend/modules/equipment/services/equipment.service.dart';
import 'package:fitman_backend/errors/app_exception.dart';

class EquipmentTypeController {
  EquipmentTypeController(this._db, this._equipmentService) {
    _router
      ..get('/', _getAllEquipmentTypes)
      ..post('/', _createEquipmentType)
      ..get('/<id>', _getById)
      ..put('/<id>', _updateEquipmentType)
      ..put('/<id>/archive', _archive)
      ..put('/<id>/unarchive', _unarchive);
  }

  final Database _db;
  final EquipmentService _equipmentService;
  final _router = Router();

  Handler get handler => _router.call;

  Future<Response> _getById(Request request, String id) async {
    try {
      final equipmentType = await _db.equipmentTypes.getById(id);
      return Response.ok(jsonEncode(equipmentType.toJson()));
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> _getAllEquipmentTypes(Request request) async {
    try {
      final queryParams = request.url.queryParameters;
      bool? includeArchived;
      if (queryParams.containsKey('includeArchived')) {
        includeArchived = queryParams['includeArchived'] == 'true';
      }

      final equipmentTypes =
          await _equipmentService.getAllTypes(includeArchived: includeArchived);
      final equipmentTypesJson =
          equipmentTypes.map((type) => type.toJson()).toList();
      return Response.ok(jsonEncode(equipmentTypesJson));
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> _createEquipmentType(Request request) async {
    try {
      final body = await request.readAsString();
      final Map<String, dynamic> jsonBody = jsonDecode(body) as Map<String, dynamic>;

      final user = _requireUser(request);

      final equipmentType = EquipmentType.fromJson(jsonBody);
      final createdEquipmentType = await _equipmentService.createType(
        equipmentType,
        audit: AuditContext.fromRequest(request, user: user),
      );

      return Response.ok(jsonEncode(createdEquipmentType.toJson()), headers: {'Content-Type': 'application/json'});
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> _updateEquipmentType(Request request, String id) async {
    try {
      final body = await request.readAsString();
      final Map<String, dynamic> jsonBody = jsonDecode(body) as Map<String, dynamic>;

      final user = _requireUser(request);

      final equipmentType = EquipmentType.fromJson(jsonBody);
      final updatedEquipmentType = await _equipmentService.updateType(
        id,
        equipmentType,
        audit: AuditContext.fromRequest(request, user: user),
      );

      return Response.ok(jsonEncode(updatedEquipmentType.toJson()), headers: {'Content-Type': 'application/json'});
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> _archive(Request request, String id) async {
    try {
      final body = await request.readAsString();
      final params = jsonDecode(body) as Map<String, dynamic>;
      final reason = params['reason'] as String?;
      final user = _requireUser(request);

      if (reason == null) {
        throw const ValidationException(
          'Причина архивации — не менее 5 символов',
        );
      }

      final archived = await _equipmentService.archiveType(
        id,
        reason,
        audit: AuditContext.fromRequest(request, user: user),
      );

      return Response.ok(jsonEncode(archived.toJson()));
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> _unarchive(Request request, String id) async {
    try {
      final user = _requireUser(request);
      final restored = await _equipmentService.unarchiveType(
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

  User _requireUser(Request request) {
    final user = request.context['user'] as User?;
    if (user == null) {
      throw const UnauthorizedException('Требуется авторизация');
    }
    return user;
  }
}
