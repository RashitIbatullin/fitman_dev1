import 'dart:convert';
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';
import '../../../config/database.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:fitman_common/modules/groups/analytic_group.model.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/security/access_policy.dart';
import 'package:fitman_backend/services/group_sync_service.dart';

class AnalyticGroupsController {
  final Database _db;

  AnalyticGroupsController(this._db);

  GroupSyncService get _sync => GroupSyncService(_db);

  Router get router {
    final router = Router();

    router.get('/', _getAllAnalyticGroups);
    router.get('/<id>', _getAnalyticGroupById);
    router.post('/', _createAnalyticGroup);
    router.put('/<id>', _updateAnalyticGroup);
    router.delete('/<id>', _deleteAnalyticGroup);

    return router;
  }

  User _requireUser(Request request) {
    final user = request.context['user'] as User?;
    if (user == null) {
      throw const UnauthorizedException('Требуется авторизация');
    }
    return user;
  }

  Map<String, dynamic> _readPayload(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) return decoded;
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } catch (_) {
      // Ниже вернём единое понятное сообщение.
    }
    throw const ValidationException('Некорректные данные группы');
  }

  AnalyticGroup _parseGroup(
    Map<String, dynamic> payload, {
    String? id,
    bool creating = false,
  }) {
    try {
      final json = Map<String, dynamic>.from(payload);
      if (id != null) json['id'] = id;
      if (creating) {
        json['id'] = null;
        json['archived_at'] = null;
        json['archived_by'] = null;
      }
      return AnalyticGroup.fromJson(json);
    } catch (_) {
      throw const ValidationException('Некорректные данные группы');
    }
  }

  Future<AnalyticGroup> _prepareGroup(
    AnalyticGroup group,
    User user, {
    AnalyticGroup? existing,
  }) async {
    final name = group.name.trim();
    if (name.isEmpty) {
      throw const ValidationException('Укажите название группы');
    }
    if (name.length > 255) {
      throw const ValidationException(
        'Название группы не должно превышать 255 символов',
      );
    }
    final description = group.description?.trim();
    final normalizedDescription =
        description == null || description.isEmpty ? null : description;

    final archivedChanged = existing != null &&
        (existing.archivedAt == null) != (group.archivedAt == null);
    if (archivedChanged &&
        !AccessPolicy.allows(user, 'analytic_groups.archive')) {
      throw const ForbiddenException(
        'Нет права архивировать аналитические группы',
      );
    }

    if (group.isAutoUpdate) {
      _sync.validateConditions(group.conditions);
      final matched = await _sync.resolveClients(group.conditions);
      if (matched.isEmpty) {
        throw const ValidationException(
          'Автоматическая группа не нашла ни одного клиента. '
          'Измените условия или отключите автообновление.',
        );
      }
      return group.copyWith(
        name: name,
        description: normalizedDescription,
        clientIds: matched,
        lastUpdatedAt: DateTime.now(),
      );
    }

    final clientIds = group.clientIds
        .map((id) => id.trim())
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList();
    return group.copyWith(
      name: name,
      description: normalizedDescription,
      conditions: const [],
      clientIds: clientIds,
      lastUpdatedAt: DateTime.now(),
    );
  }

  Future<Response> _getAllAnalyticGroups(Request request) async {
    final rawArchived = request.url.queryParameters['isArchived'];
    bool? isArchived;
    if (rawArchived != null) {
      if (rawArchived != 'true' && rawArchived != 'false') {
        throw const ValidationException(
          'Параметр isArchived должен быть true или false',
        );
      }
      isArchived = rawArchived == 'true';
    }
    final groups = await _db.groups.getAllAnalyticGroups(
      isArchived: isArchived,
    );
    return Response.ok(
      jsonEncode(groups.map((g) => g.toJson()).toList()),
      headers: {'Content-Type': 'application/json'},
    );
  }

  Future<Response> _getAnalyticGroupById(Request request, String id) async {
    final group = await _db.groups.getAnalyticGroupById(id);
    if (group == null) {
      throw const NotFoundException('Аналитическая группа не найдена');
    }
    return Response.ok(
      jsonEncode(group.toJson()),
      headers: {'Content-Type': 'application/json'},
    );
  }

  Future<Response> _createAnalyticGroup(Request request) async {
    final user = _requireUser(request);
    final payload = _readPayload(await request.readAsString());
    final parsed = _parseGroup(payload, creating: true);
    final group = await _prepareGroup(parsed, user);
    final createdGroup = await _db.groups.createAnalyticGroup(group, user.id);
    return Response(
      201,
      headers: {
        'Content-Type': 'application/json',
        'Location': '/api/analytic_groups/${createdGroup.id}',
      },
      body: jsonEncode(createdGroup.toJson()),
    );
  }

  Future<Response> _updateAnalyticGroup(Request request, String id) async {
    final user = _requireUser(request);
    final existing = await _db.groups.getAnalyticGroupById(id);
    if (existing == null) {
      throw const NotFoundException('Аналитическая группа не найдена');
    }
    final payload = _readPayload(await request.readAsString());
    final parsed = _parseGroup(payload, id: id);
    final group = await _prepareGroup(parsed, user, existing: existing);
    final updated = await _db.groups.updateAnalyticGroup(group, user.id);
    return Response.ok(
      jsonEncode(updated.toJson()),
      headers: {'Content-Type': 'application/json'},
    );
  }

  Future<Response> _deleteAnalyticGroup(Request request, String id) async {
    final user = _requireUser(request);
    await _db.groups.deleteAnalyticGroup(id, user.id);
    return Response(204);
  }
}
