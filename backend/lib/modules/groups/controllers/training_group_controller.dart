import 'dart:convert';
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';
import 'package:shelf_multipart/shelf_multipart.dart';
import '../../../audit/audit_context.dart';
import '../../../config/database.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:fitman_common/modules/groups/training_group.model.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/groups/services/group_service.dart';
import 'package:fitman_backend/modules/groups/services/group_announcement_service.dart';
import 'package:fitman_backend/security/access_policy.dart';

class TrainingGroupsController {
  final Database _db;
  final GroupService _groupService;
  final GroupAnnouncementService _announcementService;

  TrainingGroupsController(
    this._db,
    this._groupService,
    this._announcementService,
  );

  Router get router {
    final router = Router();

    router.get('/', _getAllTrainingGroups);
    router.post('/', _createTrainingGroup);
    router.get('/<id>', _getTrainingGroupById);
    router.put('/<id>', _updateTrainingGroup);
    router.delete('/<id>', _deleteTrainingGroup);

    // Member routes
    router.get('/<id>/members', _getTrainingGroupMembers);
    router.post('/<id>/members', _addTrainingGroupMember);
    // Удаление участника — изменение группы: POST даёт право edit,
    // тогда как DELETE маршрутизируется в archive (только администратор).
    router.post('/<id>/members/<userId>/remove', _removeTrainingGroupMember);
    router.delete('/<id>/members/<userId>', _removeTrainingGroupMember);

    // Movement routes
    router.post('/move-client', _moveClient);
    router.post('/replace-staff', _replaceStaff);
    router.post('/remove-staff', _removeStaff);
    router.get('/<id>/movements', _getGroupMovements);
    router.get('/<id>/replacements', _getReplacementsForGroup);
    router.get('/<id>/removals', _getRemovalsForGroup);
    router.get('/user/<userId>/movements', _getUserMovements);

    // Объявления группы.
    router.get('/<id>/announcements', _getAnnouncements);
    router.post('/<id>/announcements', _createAnnouncement);
    router.post('/<id>/announcements/<announcementId>/hide', _hideAnnouncement);
    router.post('/<id>/announcements/read', _markAnnouncementsRead);

    // Фотографии группы.
    router.post('/<id>/photos', _uploadPhoto);
    router.post('/<id>/photos/remove', _removePhoto);

    return router;
  }

  Future<Response> _removeStaff(Request request) async {
    try {
      final user = request.context['user'] as User;
      // Authorization
      if (!AccessPolicy.isManagerOrAdmin(user)) {
        return Response.forbidden(
          jsonEncode({'error': 'Insufficient permissions.'}),
        );
      }

      final payload = jsonDecode(await request.readAsString());
      final String groupId = payload['groupId'] as String;
      final String staffId = payload['staffId'] as String;
      final String role = payload['role'] as String;
      final String reason = payload['reason'] as String;

      await _groupService.removeStaff(
        groupId: groupId,
        staffId: staffId,
        role: role,
        reason: reason,
        audit: AuditContext.fromRequest(request, user: user),
      );

      return Response.ok(
        jsonEncode({'message': 'Staff removed successfully.'}),
      );
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> _getReplacementsForGroup(Request request, String id) async {
    try {
      final replacements = await _db.groups.getReplacementsForGroup(id);
      return Response.ok(
        jsonEncode(replacements.map((e) => e.toJson()).toList()),
      );
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> _getRemovalsForGroup(Request request, String id) async {
    try {
      final removals = await _db.groups.getRemovalsForGroup(id);
      return Response.ok(jsonEncode(removals.map((e) => e.toJson()).toList()));
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  /// Кого смотреть: себя или клиента (сотруднику с правом просмотра).
  String _targetClientId(Request request, User user) {
    final requested = request.requestedUri.queryParameters['clientId']?.trim();
    if (requested == null || requested.isEmpty) return user.id;
    if (requested == user.id) return user.id;
    if (!AccessPolicy.isManagerOrAdmin(user)) {
      throw const ForbiddenException('Нет права смотреть группы клиента');
    }
    return requested;
  }

  /// Группы текущего клиента.
  Future<Response> getClientGroups(Request request) async {
    try {
      final user = _user(request);
      final clientId = _targetClientId(request, user);
      final groups = await _db.groups.getClientGroups(clientId);
      return Response.ok(
        jsonEncode([for (final group in groups) group.toJson()]),
        headers: {'Content-Type': 'application/json'},
      );
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> getClientGroupAnnouncements(
    Request request,
    String groupId,
  ) async {
    try {
      final user = _user(request);
      final clientId = _targetClientId(request, user);
      if (!await _db.groups.isGroupMember(groupId, clientId)) {
        throw const ForbiddenException('Клиент не состоит в этой группе');
      }
      final announcements = await _announcementService.list(groupId);
      return Response.ok(
        jsonEncode([for (final item in announcements) item.toJson()]),
        headers: {'Content-Type': 'application/json'},
      );
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> markClientAnnouncementsRead(
    Request request,
    String groupId,
  ) async {
    try {
      final user = _user(request);
      if (!await _db.groups.isGroupMember(groupId, user.id)) {
        throw const ForbiddenException('Вы не состоите в этой группе');
      }
      final marked = await _announcementService.markRead(groupId, user: user);
      return Response.ok(
        jsonEncode({'marked': marked}),
        headers: {'Content-Type': 'application/json'},
      );
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> _getAllTrainingGroups(Request request) async {
    try {
      final queryParams = request.url.queryParameters;
      final user =
          request.context['user'] as User; // Get the authenticated user

      // Parse all filter parameters
      final String? searchQuery = queryParams['q'];
      final String? groupTypeId = queryParams['groupTypeId'];
      final bool? isActive = queryParams['isActive'] != null
          ? bool.parse(queryParams['isActive']!)
          : null;
      final bool? isArchived = queryParams['isArchived'] != null
          ? bool.parse(queryParams['isArchived']!)
          : null;

      String? trainerId = queryParams['trainerId'];
      String? instructorId = queryParams['instructorId'];
      String? managerId = queryParams['managerId'];

      // If no specific role-based filter is provided by the frontend,
      // filter by the current user's ID if they are a manager, trainer, or instructor.
      if (trainerId == null && instructorId == null && managerId == null) {
        if (user.roles.any((r) => r.name == 'trainer')) {
          trainerId = user.id;
        }
        if (user.roles.any((r) => r.name == 'instructor')) {
          instructorId = user.id;
        }
        if (user.roles.any((r) => r.name == 'manager')) {
          managerId = user.id;
        }
        // Admins see all groups by default, so no modification to filters needed for them here.
      }

      final groups = await _db.groups.getAllTrainingGroups(
        searchQuery: searchQuery,
        groupTypeId: groupTypeId,
        isActive: isActive,
        isArchived: isArchived,
        trainerId: trainerId,
        instructorId: instructorId,
        managerId: managerId,
        userId: user.id,
      );
      return Response.ok(jsonEncode(groups.map((g) => g.toJson()).toList()));
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> _getTrainingGroupById(Request request, String id) async {
    try {
      final groupId = id;
      final group = await _db.groups.getTrainingGroupById(groupId);
      if (group == null) {
        return Response.notFound(
          jsonEncode({'error': 'TrainingGroup not found'}),
        );
      }
      return Response.ok(jsonEncode(group.toJson()));
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> _createTrainingGroup(Request request) async {
    try {
      final user = request.context['user'] as User;
      final payload = jsonDecode(await request.readAsString());
      final newGroup = TrainingGroup.fromJson(payload);
      final createdGroup = await _groupService.createGroup(
        newGroup,
        audit: AuditContext.fromRequest(request, user: user),
      );
      return Response(
        201,
        headers: {
          'Content-Type': 'application/json',
          'Location': '/training_groups/${createdGroup.id}',
        },
        body: jsonEncode(createdGroup.toJson()),
      );
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> _updateTrainingGroup(Request request, String id) async {
    try {
      final payload = jsonDecode(await request.readAsString());
      final user = request.context['user'] as User;
      final updatedGroup = TrainingGroup.fromJson({...payload, 'id': id});
      final resultGroup = await _groupService.updateGroup(
        id,
        updatedGroup,
        audit: AuditContext.fromRequest(request, user: user),
      );
      return Response.ok(jsonEncode(resultGroup.toJson()));
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> _deleteTrainingGroup(Request request, String id) async {
    try {
      final user = request.context['user'] as User;
      await _groupService.archiveGroup(
        id,
        audit: AuditContext.fromRequest(request, user: user),
      );
      return Response(204);
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  // --- Member Methods ---

  Future<Response> _getTrainingGroupMembers(Request request, String id) async {
    try {
      final groupId = id;
      final members = await _db.groups.getTrainingGroupMembers(groupId);
      return Response.ok(jsonEncode(members));
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> _addTrainingGroupMember(Request request, String id) async {
    try {
      final groupId = id;
      final payload = jsonDecode(await request.readAsString());
      final String userId = payload['userId'] as String;
      final user = request.context['user'] as User;

      final added = await _groupService.addMember(
        groupId,
        userId,
        audit: AuditContext.fromRequest(request, user: user),
      );
      return Response.ok(
        jsonEncode({
          'message': added
              ? 'Участник добавлен'
              : 'Участник уже состоит в группе',
          'added': added,
        }),
      );
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> _removeTrainingGroupMember(
    Request request,
    String id,
    String userId,
  ) async {
    try {
      final user = request.context['user'] as User;
      await _groupService.removeMember(
        id,
        userId,
        audit: AuditContext.fromRequest(request, user: user),
      );
      return Response(204);
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> _replaceStaff(Request request) async {
    try {
      final user = request.context['user'] as User;
      // Authorization
      if (!AccessPolicy.isManagerOrAdmin(user)) {
        return Response.forbidden(
          jsonEncode({'error': 'Insufficient permissions.'}),
        );
      }

      final payload = jsonDecode(await request.readAsString());
      final String groupId = payload['groupId'] as String;
      final String oldStaffId = payload['oldStaffId'] as String;
      final String newStaffId = payload['newStaffId'] as String;
      final String role = payload['role'] as String;
      final String reason = payload['reason'] as String;

      await _groupService.replaceStaff(
        groupId: groupId,
        oldStaffId: oldStaffId,
        newStaffId: newStaffId,
        role: role,
        reason: reason,
        audit: AuditContext.fromRequest(request, user: user),
      );

      return Response.ok(
        jsonEncode({'message': 'Staff replaced successfully.'}),
      );
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> _moveClient(Request request) async {
    try {
      final user = request.context['user'] as User;
      // Authorization
      if (!AccessPolicy.isManagerOrAdmin(user)) {
        return Response.forbidden(
          jsonEncode({'error': 'Insufficient permissions.'}),
        );
      }

      final payload = jsonDecode(await request.readAsString());
      final String clientId = payload['clientId'] as String;
      final String? fromGroupId = payload['fromGroupId'] as String?;
      final String? toGroupId = payload['toGroupId'] as String?;
      final String reason = payload['reason'] as String;

      // Basic validation
      if (fromGroupId == null && toGroupId == null) {
        return Response.badRequest(
          body: jsonEncode({
            'error': 'Either fromGroupId or toGroupId must be provided.',
          }),
        );
      }

      await _groupService.moveClient(
        clientId: clientId,
        fromGroupId: fromGroupId,
        toGroupId: toGroupId,
        reason: reason,
        audit: AuditContext.fromRequest(request, user: user),
      );

      return Response.ok(jsonEncode({'message': 'Client moved successfully.'}));
    } on AppException {
      rethrow;
    } on ArgumentError catch (e) {
      return Response.notFound(jsonEncode({'error': e.message}));
    } on StateError catch (e) {
      return Response(
        409,
        body: jsonEncode({'error': e.message}),
      ); // 409 Conflict
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> _getGroupMovements(Request request, String id) async {
    try {
      // Authorization can be enhanced here later
      final movements = await _db.groups.getMovementsForGroup(id);
      return Response.ok(jsonEncode(movements.map((e) => e.toJson()).toList()));
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> _getUserMovements(Request request, String userId) async {
    try {
      final user = request.context['user'] as User;
      // Authorization: Allow user to see their own movements, or admin/manager to see anyone's
      if (user.id != userId && !AccessPolicy.isManagerOrAdmin(user)) {
        return Response.forbidden(
          jsonEncode({'error': 'You can only view your own movement history.'}),
        );
      }

      final movements = await _db.groups.getMovementsForUser(userId);
      return Response.ok(jsonEncode(movements.map((e) => e.toJson()).toList()));
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> _markAnnouncementsRead(Request request, String id) async {
    try {
      final user = _user(request);
      final marked = await _announcementService.markRead(id, user: user);
      return Response.ok(
        jsonEncode({'marked': marked}),
        headers: {'Content-Type': 'application/json'},
      );
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> _uploadPhoto(Request request, String id) async {
    try {
      final user = _user(request);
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
        throw const ValidationException('Ожидается multipart/form-data');
      }
      if (fileName == null || fileBytes == null) {
        throw const ValidationException('В запросе нет части "photo"');
      }
      final url = await _groupService.uploadPhoto(
        groupId: id,
        fileName: fileName,
        fileBytes: fileBytes,
        audit: AuditContext.fromRequest(request, user: user),
      );
      return Response.ok(
        jsonEncode({'url': url}),
        headers: {'Content-Type': 'application/json'},
      );
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> _removePhoto(Request request, String id) async {
    try {
      final user = _user(request);
      final data = jsonDecode(await request.readAsString());
      if (data is! Map<String, dynamic>) {
        throw const ValidationException('Ожидается JSON-объект');
      }
      final photoUrl = data['photoUrl']?.toString();
      if (photoUrl == null || photoUrl.isEmpty) {
        throw const ValidationException('Укажите photoUrl');
      }
      await _groupService.removePhoto(
        id,
        photoUrl,
        audit: AuditContext.fromRequest(request, user: user),
      );
      return Response.ok(
        jsonEncode({'message': 'Фото удалено'}),
        headers: {'Content-Type': 'application/json'},
      );
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  static User _user(Request request) {
    final user = request.context['user'] as User?;
    if (user == null) {
      throw const UnauthorizedException('Требуется авторизация');
    }
    return user;
  }

  Future<Response> _getAnnouncements(Request request, String id) async {
    try {
      final includeArchived =
          request.url.queryParameters['includeArchived'] == 'true';
      final announcements = await _announcementService.list(
        id,
        includeArchived: includeArchived,
      );
      return Response.ok(
        jsonEncode([for (final item in announcements) item.toJson()]),
      );
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> _createAnnouncement(Request request, String id) async {
    try {
      final user = request.context['user'] as User;
      final data = jsonDecode(await request.readAsString());
      if (data is! Map<String, dynamic>) {
        throw const ValidationException('Ожидается JSON-объект');
      }
      final announcement = await _announcementService.create(
        id,
        user: user,
        title: data['title']?.toString(),
        body: data['body']?.toString() ?? '',
        isPinned: data['is_pinned'] == true,
        audit: AuditContext.fromRequest(request, user: user),
      );
      return Response(
        201,
        body: jsonEncode(announcement.toJson()),
        headers: {'Content-Type': 'application/json'},
      );
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> _hideAnnouncement(
    Request request,
    String id,
    String announcementId,
  ) async {
    try {
      final user = request.context['user'] as User;
      final announcement = await _announcementService.hide(
        announcementId,
        groupId: id,
        user: user,
        audit: AuditContext.fromRequest(request, user: user),
      );
      return Response.ok(
        jsonEncode(announcement.toJson()),
        headers: {'Content-Type': 'application/json'},
      );
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }
}
