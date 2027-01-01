import 'dart:convert';

import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/notifications/services/notification_admin_service.dart';
import 'package:fitman_backend/modules/notifications/services/notification_campaign_service.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

/// Административный API внешних каналов уведомлений.
///
/// Дополнительно к проверке ResourceRoutePolicy контроллер сам требует роль
/// администратора: право матрицы не должно открывать доступ к секретам и
/// массовым рассылкам другим ролям.
class NotificationAdminController {
  NotificationAdminController({
    required NotificationAdminService service,
    required NotificationCampaignService campaigns,
  }) : _service = service,
       _campaigns = campaigns;

  final NotificationAdminService _service;
  final NotificationCampaignService _campaigns;

  Router get router => Router()
    ..get('/channels/settings', _listChannels)
    ..put('/channels/settings', _saveChannel)
    ..put('/channels/<channel>/settings', _saveChannelByPath)
    ..post('/channels/<channel>/test', _testChannel)
    ..get('/templates', _listTemplates)
    ..post('/templates', _saveTemplate)
    ..put('/templates', _saveTemplate)
    ..post('/templates/<id>/test', _testTemplate)
    ..get('/deliveries', _listDeliveries)
    ..get('/deliveries/export', _exportDeliveries)
    ..post('/deliveries/<id>/retry', _retryDelivery)
    ..post('/deliveries/<id>/cancel', _cancelDelivery)
    ..get('/campaigns', _listCampaigns)
    ..post('/campaigns/preview', _previewCampaign)
    ..post('/campaigns', _createCampaign)
    ..get('/campaigns/<id>', _getCampaign)
    ..post('/campaigns/<id>/cancel', _cancelCampaign)
    ..post('/campaigns/<id>/retry', _retryCampaign)
    ..post('/campaigns/process-due', _processDueCampaigns)
    ..get('/role-defaults', _roleDefaults)
    ..put('/role-defaults', _saveRoleDefault);

  User _admin(Request request) {
    final user = request.context['user'] as User?;
    if (user == null) throw const ForbiddenException('Требуется авторизация');
    if (!user.roles.any((role) => role.name == 'admin')) {
      throw const ForbiddenException(
        'Управление внешними каналами доступно только администратору',
      );
    }
    return user;
  }

  Future<Map<String, dynamic>> _body(Request request) async {
    final raw = await request.readAsString();
    if (raw.trim().isEmpty) return <String, dynamic>{};
    final decoded = jsonDecode(raw);
    if (decoded is! Map) {
      throw const ValidationException('Ожидается JSON-объект');
    }
    return Map<String, dynamic>.from(decoded);
  }

  Response _json(Object? data, {int status = 200}) => Response(
    status,
    body: jsonEncode(data),
    headers: {'Content-Type': 'application/json; charset=utf-8'},
  );

  Future<Response> _listChannels(Request request) async {
    _admin(request);
    return _json(await _service.listSettings());
  }

  Future<Response> _saveChannel(Request request) async {
    final user = _admin(request);
    final data = await _body(request);
    final channel = (data['channel'] ?? '').toString();
    return _json(
      await _service.saveSettings(
        channel,
        data,
        user: user,
        audit: AuditContext.fromRequest(request, user: user),
      ),
    );
  }

  Future<Response> _saveChannelByPath(Request request, String channel) async {
    final user = _admin(request);
    return _json(
      await _service.saveSettings(
        channel,
        await _body(request),
        user: user,
        audit: AuditContext.fromRequest(request, user: user),
      ),
    );
  }

  Future<Response> _testChannel(Request request, String channel) async {
    final user = _admin(request);
    final data = await _body(request);
    return _json(
      await _service.testChannel(
        channel,
        recipient: (data['recipient'] ?? '').toString(),
        title: data['title']?.toString(),
        body: data['body']?.toString(),
        user: user,
        audit: AuditContext.fromRequest(request, user: user),
      ),
    );
  }

  Future<Response> _listTemplates(Request request) async {
    _admin(request);
    final query = request.url.queryParameters;
    return _json(
      await _service.listTemplates(
        eventType: query['event_type'],
        channel: query['channel'],
      ),
    );
  }

  Future<Response> _saveTemplate(Request request) async {
    final user = _admin(request);
    return _json(
      await _service.saveTemplate(
        await _body(request),
        user: user,
        audit: AuditContext.fromRequest(request, user: user),
      ),
    );
  }

  Future<Response> _testTemplate(Request request, String id) async {
    final user = _admin(request);
    final data = await _body(request);
    return _json(
      await _service.testTemplate(
        id,
        recipient: (data['recipient'] ?? '').toString(),
        user: user,
        audit: AuditContext.fromRequest(request, user: user),
      ),
    );
  }

  Future<Response> _listDeliveries(Request request) async {
    _admin(request);
    final query = request.url.queryParameters;
    return _json(
      await _service.listDeliveries(
        channel: query['channel'],
        status: query['status'],
        eventType: query['event_type'],
        campaignId: query['campaign_id'],
        from: DateTime.tryParse(query['from'] ?? ''),
        to: DateTime.tryParse(query['to'] ?? ''),
        limit: int.tryParse(query['limit'] ?? '') ?? 100,
        offset: int.tryParse(query['offset'] ?? '') ?? 0,
      ),
    );
  }

  Future<Response> _exportDeliveries(Request request) async {
    _admin(request);
    final query = request.url.queryParameters;
    final csv = await _service.exportDeliveriesCsv(
      channel: query['channel'],
      status: query['status'],
      eventType: query['event_type'],
      campaignId: query['campaign_id'],
      from: DateTime.tryParse(query['from'] ?? ''),
      to: DateTime.tryParse(query['to'] ?? ''),
    );
    return Response.ok(
      csv,
      headers: {
        'Content-Type': 'text/csv; charset=utf-8',
        'Content-Disposition':
            'attachment; filename="notification-deliveries.csv"',
      },
    );
  }

  Future<Response> _retryDelivery(Request request, String id) async {
    final user = _admin(request);
    await _service.retryDelivery(
      id: id,
      user: user,
      audit: AuditContext.fromRequest(request, user: user),
    );
    return _json({'ok': true});
  }

  Future<Response> _cancelDelivery(Request request, String id) async {
    final user = _admin(request);
    await _service.cancelDelivery(
      id: id,
      user: user,
      audit: AuditContext.fromRequest(request, user: user),
    );
    return _json({'ok': true});
  }

  Future<Response> _listCampaigns(Request request) async {
    _admin(request);
    final groupId = request.url.queryParameters['group_id'];
    if (groupId == null || groupId.isEmpty) {
      throw const ValidationException('Укажите group_id');
    }
    return _json(await _campaigns.listCampaigns(groupId));
  }

  Future<Response> _previewCampaign(Request request) async {
    final user = _admin(request);
    final data = await _body(request);
    final groupId = (data['group_id'] ?? '').toString();
    if (groupId.isEmpty) throw const ValidationException('Укажите группу');
    final channels = _channels(data['channels']);
    return _json(
      await _campaigns.preview(
        groupId: groupId,
        actorId: user.id,
        channels: channels,
      ),
    );
  }

  Set<String> _channels(Object? raw) {
    if (raw is! List || raw.isEmpty) {
      return {'in_app'};
    }
    return {for (final item in raw) item.toString()};
  }

  Future<Response> _createCampaign(Request request) async {
    final user = _admin(request);
    final data = await _body(request);
    final scheduledAt = DateTime.tryParse(
      (data['scheduled_at'] ?? '').toString(),
    );
    final campaign = await _campaigns.createCampaign(
      groupId: (data['group_id'] ?? '').toString(),
      title: (data['title'] ?? '').toString(),
      body: (data['body'] ?? '').toString(),
      channels: _channels(data['channels']),
      scheduledAt: scheduledAt,
      user: user,
      audit: AuditContext.fromRequest(request, user: user),
    );
    return _json(campaign, status: 201);
  }

  Future<Response> _getCampaign(Request request, String id) async {
    _admin(request);
    return _json(await _campaigns.getCampaign(id));
  }

  Future<Response> _cancelCampaign(Request request, String id) async {
    final user = _admin(request);
    await _campaigns.cancelCampaign(
      id: id,
      user: user,
      audit: AuditContext.fromRequest(request, user: user),
    );
    return _json({'ok': true});
  }

  Future<Response> _retryCampaign(Request request, String id) async {
    final user = _admin(request);
    final count = await _campaigns.retryCampaign(
      id: id,
      user: user,
      audit: AuditContext.fromRequest(request, user: user),
    );
    return _json({'retried': count});
  }

  Future<Response> _processDueCampaigns(Request request) async {
    _admin(request);
    return _json({'processed': await _campaigns.processDueCampaigns()});
  }

  Future<Response> _roleDefaults(Request request) async {
    _admin(request);
    return _json(await _service.listRoleDefaults());
  }

  Future<Response> _saveRoleDefault(Request request) async {
    final user = _admin(request);
    final data = await _body(request);
    await _service.setRoleDefault(
      roleName: (data['role_name'] ?? '').toString(),
      eventType: (data['event_type'] ?? '').toString(),
      channel: (data['channel'] ?? '').toString(),
      enabled: data['enabled'] == true,
      actorId: user.id,
      audit: AuditContext.fromRequest(request, user: user),
    );
    return _json({'ok': true});
  }
}
