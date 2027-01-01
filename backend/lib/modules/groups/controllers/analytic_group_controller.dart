import 'dart:convert';
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';
import 'package:postgres/postgres.dart';
import '../../../config/database.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:fitman_common/modules/groups/analytic_group.model.dart';
import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/audit/audit_service.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/notifications/services/notification_campaign_service.dart';
import 'package:fitman_backend/modules/notifications/services/notification_service.dart';
import 'package:fitman_backend/security/access_policy.dart';
import 'package:fitman_backend/services/group_sync_service.dart';

class AnalyticGroupsController {
  final Database _db;
  final AuditService _auditService;
  final NotificationService? _notifications;
  final NotificationCampaignService? _campaigns;

  AnalyticGroupsController(
    this._db, {
    AuditService auditService = const AuditService(),
    NotificationService? notifications,
    NotificationCampaignService? campaigns,
  }) : _auditService = auditService,
       _notifications = notifications,
       _campaigns = campaigns;

  GroupSyncService get _sync => GroupSyncService(_db);

  Router get router {
    final router = Router();

    router.get('/', _getAllAnalyticGroups);
    router.get('/<id>', _getAnalyticGroupById);
    router.post('/', _createAnalyticGroup);
    router.put('/<id>', _updateAnalyticGroup);
    router.delete('/<id>', _deleteAnalyticGroup);
    router.get('/<id>/mailings', _getMailings);
    router.post('/<id>/mailings', _sendMailing);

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
    final normalizedDescription = description == null || description.isEmpty
        ? null
        : description;

    final archivedChanged =
        existing != null &&
        (existing.archivedAt == null) != (group.archivedAt == null);
    if (archivedChanged &&
        !AccessPolicy.allows(user, 'analytic_groups.archive')) {
      throw const ForbiddenException(
        'Нет права архивировать аналитические группы',
      );
    }

    if (group.isAutoUpdate) {
      _sync.validateConditions(group.conditions, logic: group.conditionLogic);
      final matched = await _sync.resolveClients(
        group.conditions,
        logic: group.conditionLogic,
      );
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

  /// Рассылка участникам: свежий состав автоматической группы и уведомления.
  Future<Response> _sendMailing(Request request, String id) async {
    final user = _requireUser(request);
    final group = await _db.groups.getAnalyticGroupById(id);
    if (group == null) {
      throw const NotFoundException('Аналитическая группа не найдена');
    }
    if (group.archivedAt != null) {
      throw const ValidationException(
        'Нельзя отправить рассылку в архивную группу',
      );
    }
    final notifications = _notifications;
    if (notifications == null) {
      throw InternalException(cause: 'Сервис уведомлений недоступен');
    }
    final payload = _readPayload(await request.readAsString());
    final title = (payload['title'] ?? '').toString().trim();
    final body = (payload['body'] ?? '').toString().trim();
    if (title.isEmpty) {
      throw const ValidationException('Укажите тему рассылки');
    }
    if (body.isEmpty) {
      throw const ValidationException('Укажите текст рассылки');
    }
    if (title.length > 255) {
      throw const ValidationException(
        'Тема рассылки не должна превышать 255 символов',
      );
    }
    if (body.length > 2000) {
      throw const ValidationException(
        'Текст рассылки не должен превышать 2000 символов',
      );
    }

    // Новый путь: если клиент явно передал каналы, создаём кампанию с
    // асинхронной очередью Email/SMS/Push и статистикой. Без channels
    // сохраняется прежнее поведение — только in-app уведомления.
    final requestedChannels = payload['channels'];
    if (requestedChannels is List) {
      final campaigns = _campaigns;
      if (campaigns == null) {
        throw InternalException(cause: 'Сервис кампаний недоступен');
      }
      final channels = {for (final item in requestedChannels) item.toString()};
      final scheduledAt = DateTime.tryParse(
        (payload['scheduled_at'] ?? '').toString(),
      );
      final campaign = await campaigns.createCampaign(
        groupId: id,
        title: title,
        body: body,
        channels: channels,
        scheduledAt: scheduledAt,
        user: user,
        audit: AuditContext.fromRequest(request, user: user),
      );
      return Response(
        201,
        headers: {'Content-Type': 'application/json; charset=utf-8'},
        body: jsonEncode(campaign),
      );
    }

    var recipients = group.clientIds;
    if (group.isAutoUpdate) {
      recipients = await _sync.resolveClients(
        group.conditions,
        logic: group.conditionLogic,
      );
      if (recipients.isEmpty) {
        throw const ValidationException(
          'В группе нет подходящих клиентов для рассылки',
        );
      }
      await _db.groups.updateAnalyticGroup(
        group.copyWith(clientIds: recipients, lastUpdatedAt: DateTime.now()),
        user.id,
      );
    }
    final audience = {for (final recipientId in recipients) recipientId}
      ..remove(user.id);
    if (audience.isEmpty) {
      throw const ValidationException('В группе нет получателей рассылки');
    }

    final auditContext = AuditContext.fromRequest(request, user: user);
    final mailing = await _db.runTx<AnalyticGroupMailing>((session) async {
      final inserted = await session.execute(
        Sql.named('''
          INSERT INTO analytic_group_mailings (
            group_id, title, body, recipients_count, sent_by
          ) VALUES (
            CAST(@groupId AS uuid), @title, @body, @recipients, @sentBy
          )
          RETURNING id, created_at
        '''),
        parameters: {
          'groupId': id,
          'title': title,
          'body': body,
          'recipients': audience.length,
          'sentBy': user.id,
        },
      );
      final row = inserted.first.toColumnMap();
      final mailingId = row['id'].toString();
      await notifications.notifyUsers(
        session,
        userIds: audience,
        type: NotificationType.other,
        title: title,
        body: body,
        excludeUserId: user.id,
        marketing: true,
        externalChannels: const {},
      );
      final result = AnalyticGroupMailing(
        id: mailingId,
        groupId: id,
        title: title,
        body: body,
        recipientsCount: audience.length,
        authorName: user.fullName,
        createdAt: row['created_at'] as DateTime?,
      );
      await _auditService.record(
        session: session,
        tableName: 'analytic_group_mailings',
        rowPk: mailingId,
        action: 'INSERT',
        context: auditContext,
        newValues: result.toJson(),
      );
      return result;
    });
    return Response(
      201,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(mailing.toJson()),
    );
  }

  Future<Response> _getMailings(Request request, String id) async {
    final group = await _db.groups.getAnalyticGroupById(id);
    if (group == null) {
      throw const NotFoundException('Аналитическая группа не найдена');
    }
    final conn = await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        SELECT m.id, m.group_id, m.title, m.body, m.recipients_count,
               m.created_at,
               CONCAT_WS(' ', u.first_name, u.last_name) AS author_name
        FROM analytic_group_mailings m
        LEFT JOIN users u ON u.id = m.sent_by
        WHERE m.group_id = CAST(@groupId AS uuid)
        ORDER BY m.created_at DESC
        LIMIT 50
      '''),
      parameters: {'groupId': id},
    );
    final items = [
      for (final row in result)
        AnalyticGroupMailing(
          id: row[0].toString(),
          groupId: row[1].toString(),
          title: row[2].toString(),
          body: row[3].toString(),
          recipientsCount: (row[4] as num).toInt(),
          createdAt: row[5] as DateTime?,
          authorName: row[6]?.toString(),
        ),
    ];
    return Response.ok(
      jsonEncode([for (final item in items) item.toJson()]),
      headers: {'Content-Type': 'application/json'},
    );
  }
}
