import 'dart:convert';
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';
import '../../../config/database.dart';
import 'package:fitman_common/modules/groups/group_schedule.model.dart';
import 'package:fitman_backend/errors/app_exception.dart';

class GroupScheduleController {
  final Database _db;

  GroupScheduleController(this._db);

  Router get router {
    final router = Router();

    // Для GET/POST id — группа, для PUT/DELETE — слот training_slots.
    router.get('/<groupId>', _getGroupSchedules);
    router.post('/<groupId>', _createGroupSchedule);
    router.put('/<groupId>', _updateGroupSchedule);
    router.delete('/<groupId>', _deleteGroupSchedule);

    return router;
  }

  Future<Response> _getGroupSchedules(Request request) async {
    try {
      final groupId = request.params['groupId']!;
      final slots = await _db.groups.getGroupSchedules(groupId);
      return Response.ok(jsonEncode(slots.map((s) => s.toJson()).toList()));
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> _createGroupSchedule(Request request) async {
    try {
      final groupId = request.params['groupId']!;
      final payload = jsonDecode(await request.readAsString());
      final newSlot = GroupSchedule.fromJson({...payload, 'group_id': groupId});
      final createdSlot = await _db.groups.createGroupSchedule(newSlot);
      return Response(
        201,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(createdSlot.toJson()),
      );
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> _updateGroupSchedule(Request request) async {
    try {
      final id = request.params['groupId']!;
      final payload = jsonDecode(await request.readAsString());
      final updatedSlot = GroupSchedule.fromJson({...payload, 'id': id});
      final resultSlot = await _db.groups.updateGroupSchedule(updatedSlot);
      return Response.ok(jsonEncode(resultSlot.toJson()));
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> _deleteGroupSchedule(Request request) async {
    try {
      final id = request.params['groupId']!;
      await _db.groups.deleteGroupSchedule(id);
      return Response(204);
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }
}
