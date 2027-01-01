import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/audit/audit_service.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/notifications/services/notification_delivery_service.dart';
import 'package:fitman_backend/modules/notifications/repositories/notification_repository.dart';
import 'package:fitman_backend/modules/notifications/services/notification_service.dart';
import 'package:fitman_backend/services/group_sync_service.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:fitman_common/modules/groups/analytic_group.model.dart';
import 'package:postgres/postgres.dart';

/// Массовые рассылки по аналитическим группам через in-app и внешние каналы.
class NotificationCampaignService {
  NotificationCampaignService({
    Database? database,
    NotificationService? notifications,
    NotificationDeliveryService? deliveries,
  }) : _db = database ?? Database(),
       _notifications =
           notifications ??
           NotificationService(
             NotificationRepositoryImpl(database ?? Database()),
           ),
       _deliveries = deliveries ?? NotificationDeliveryService(),
       _groupSync = GroupSyncService(database ?? Database());

  final Database _db;
  final NotificationService _notifications;
  final NotificationDeliveryService _deliveries;
  final GroupSyncService _groupSync;
  static const AuditService _audit = AuditService();
  static const Set<String> allChannels = {'in_app', 'email', 'sms', 'push'};

  Future<Set<String>> _audience(AnalyticGroup group, String actorId) async {
    if (group.archivedAt != null) {
      throw const ValidationException(
        'Нельзя отправить рассылку в архивную группу',
      );
    }
    Iterable<String> ids = group.clientIds;
    if (group.isAutoUpdate) {
      ids = await _groupSync.resolveClients(
        group.conditions,
        logic: group.conditionLogic,
      );
    }
    return {for (final id in ids) id}..remove(actorId);
  }

  Future<AnalyticGroup> _group(String groupId) async {
    final group = await _db.groups.getAnalyticGroupById(groupId);
    if (group == null)
      throw const NotFoundException('Аналитическая группа не найдена');
    return group;
  }

  Future<Map<String, dynamic>> preview({
    required String groupId,
    required String actorId,
    Set<String> channels = allChannels,
  }) async {
    final group = await _group(groupId);
    final audience = await _audience(group, actorId);
    final conn = await _db.connection;
    final channelRows = await conn.execute(
      'SELECT channel, enabled FROM notification_channel_settings',
    );
    final channelEnabled = {
      for (final row in channelRows) row[0].toString(): row[1] == true,
    };
    final counts = {for (final channel in allChannels) channel: 0};
    final skipped = {
      for (final channel in allChannels) channel: <String, int>{},
    };
    for (final userId in audience) {
      NotificationRecipientProfile profile;
      try {
        profile = await _deliveries.loadProfile(
          await _db.connection,
          userId: userId,
          eventType: NotificationType.other.code,
        );
      } catch (_) {
        continue;
      }
      final inApp =
          profile.notificationsEnabled &&
          (profile.preferences['in_app']?[NotificationType.other.code] ?? true);
      if (inApp) {
        counts['in_app'] = counts['in_app']! + 1;
      } else {
        _skip(skipped['in_app']!, 'disabled');
      }
      for (final channel in const ['email', 'sms', 'push']) {
        if (!(channelEnabled[channel] ?? false)) {
          _skip(skipped[channel]!, 'channel_disabled');
          continue;
        }
        if (!profile.notificationsEnabled ||
            !(profile.preferences[channel]?[NotificationType.other.code] ??
                false)) {
          _skip(skipped[channel]!, 'disabled');
          continue;
        }
        final consent = channel == 'email'
            ? profile.marketingEmailConsent
            : channel == 'sms'
            ? profile.marketingSmsConsent
            : true;
        if (!consent) {
          _skip(skipped[channel]!, 'no_consent');
          continue;
        }
        final hasContact = channel == 'email'
            ? (profile.email ?? '').isNotEmpty
            : channel == 'sms'
            ? (profile.phone ?? '').isNotEmpty
            : await _hasActiveDevice(userId);
        if (!hasContact) {
          _skip(
            skipped[channel]!,
            channel == 'push' ? 'no_token' : 'no_contact',
          );
          continue;
        }
        counts[channel] = counts[channel]! + 1;
      }
    }
    final selected = {
      for (final channel in channels)
        if (allChannels.contains(channel)) channel,
    };
    final selectedRecipients = <String, int>{
      for (final channel in selected) channel: counts[channel]!,
    };
    return {
      'group_id': groupId,
      'audience_count': audience.length,
      'channels': {
        for (final channel in allChannels)
          channel: {
            'enabled':
                channel == 'in_app' || (channelEnabled[channel] ?? false),
            'selected': selected.contains(channel),
            'eligible': counts[channel],
            'skipped': skipped[channel],
          },
      },
      'selected_total': selected.length == 0
          ? 0
          : selected.fold<int>(
              0,
              (max, channel) => selectedRecipients[channel]! > max
                  ? selectedRecipients[channel]!
                  : max,
            ),
      'auto_update': group.isAutoUpdate,
      'archived': group.archivedAt != null,
    };
  }

  void _skip(Map<String, int> target, String reason) {
    target[reason] = (target[reason] ?? 0) + 1;
  }

  Future<bool> _hasActiveDevice(String userId) async {
    final conn = await _db.connection;
    final rows = await conn.execute(
      Sql.named('''
        SELECT 1 FROM notification_devices
         WHERE user_id = CAST(@userId AS uuid) AND is_active LIMIT 1
      '''),
      parameters: {'userId': userId},
    );
    return rows.isNotEmpty;
  }

  Future<Map<String, dynamic>> createCampaign({
    required String groupId,
    required String title,
    required String body,
    required Set<String> channels,
    DateTime? scheduledAt,
    required User user,
    required AuditContext audit,
  }) async {
    final cleanTitle = title.trim();
    final cleanBody = body.trim();
    if (cleanTitle.isEmpty)
      throw const ValidationException('Укажите тему рассылки');
    if (cleanBody.isEmpty)
      throw const ValidationException('Укажите текст рассылки');
    if (cleanTitle.length > 255) {
      throw const ValidationException(
        'Тема рассылки не должна превышать 255 символов',
      );
    }
    if (cleanBody.length > 2000) {
      throw const ValidationException(
        'Текст рассылки не должен превышать 2000 символов',
      );
    }
    final selected = {
      for (final channel in channels)
        if (allChannels.contains(channel)) channel,
    };
    if (selected.isEmpty) {
      throw const ValidationException('Выберите хотя бы один канал рассылки');
    }
    final previewResult = await preview(
      groupId: groupId,
      actorId: user.id,
      channels: selected,
    );
    final channelStats = previewResult['channels'] as Map<String, dynamic>;
    for (final channel in selected.where((c) => c != 'in_app')) {
      final stats = channelStats[channel] as Map<String, dynamic>;
      if (stats['enabled'] != true) {
        throw ValidationException('Канал $channel не включён администратором');
      }
    }
    final eligible = selected.fold<int>(
      0,
      (sum, channel) =>
          sum +
          ((channelStats[channel] as Map<String, dynamic>)['eligible']
                  as int? ??
              0),
    );
    if (eligible == 0) {
      throw const ValidationException(
        'Для выбранных каналов нет получателей с согласием и контактом',
      );
    }
    final normalizedSchedule = scheduledAt?.toUtc();
    final future =
        normalizedSchedule != null &&
        normalizedSchedule.isAfter(DateTime.now().toUtc());
    final campaignId = await _db.runTx((session) async {
      final rows = await session.execute(
        Sql.named('''
          INSERT INTO notification_campaigns (
            group_id, title, body, channels, status, recipients_count,
            in_app_count, email_count, sms_count, push_count,
            scheduled_at, created_by
          ) VALUES (
            CAST(@groupId AS uuid), @title, @body, @channels, @status,
            @recipients, @inApp, @email, @sms, @push,
            CAST(@scheduledAt AS timestamptz), CAST(@userId AS uuid)
          )
          RETURNING id
        '''),
        parameters: {
          'groupId': groupId,
          'title': cleanTitle,
          'body': cleanBody,
          'channels': selected.toList(),
          'status': 'scheduled',
          'recipients': previewResult['audience_count'],
          'inApp': (channelStats['in_app'] as Map)['eligible'],
          'email': (channelStats['email'] as Map)['eligible'],
          'sms': (channelStats['sms'] as Map)['eligible'],
          'push': (channelStats['push'] as Map)['eligible'],
          'scheduledAt': normalizedSchedule ?? DateTime.now().toUtc(),
          'userId': user.id,
        },
      );
      final id = rows.first[0].toString();
      await _audit.record(
        session: session,
        tableName: 'notification_campaigns',
        rowPk: id,
        action: 'INSERT',
        context: audit,
        newValues: {
          'group_id': groupId,
          'title': cleanTitle,
          'channels': selected.toList(),
          'status': 'scheduled',
        },
        reason: 'Создание массовой рассылки',
      );
      return id;
    });
    if (!future) {
      await dispatchCampaign(campaignId, actorId: user.id, audit: audit);
    }
    return getCampaign(campaignId);
  }

  Future<List<Map<String, dynamic>>> listCampaigns(String groupId) async {
    final conn = await _db.connection;
    final rows = await conn.execute(
      Sql.named('''
        SELECT c.*,
               (SELECT COUNT(*)::int FROM notification_deliveries d
                 WHERE d.campaign_id = c.id AND d.status IN ('sent', 'delivered')) AS live_sent,
               (SELECT COUNT(*)::int FROM notification_deliveries d
                 WHERE d.campaign_id = c.id AND d.status = 'delivered') AS live_delivered,
               (SELECT COUNT(*)::int FROM notification_deliveries d
                 WHERE d.campaign_id = c.id AND d.status IN ('dead_letter', 'failed')) AS live_failed,
               (SELECT COUNT(*)::int FROM notification_deliveries d
                 WHERE d.campaign_id = c.id AND d.status = 'suppressed') AS live_suppressed,
               (SELECT COUNT(*)::int FROM notification_deliveries d
                 WHERE d.campaign_id = c.id AND d.status IN ('pending', 'processing')) AS live_pending
          FROM notification_campaigns c
         WHERE c.group_id = CAST(@groupId AS uuid)
         ORDER BY c.created_at DESC
         LIMIT 100
      '''),
      parameters: {'groupId': groupId},
    );
    return [for (final row in rows) _campaignJson(row.toColumnMap())];
  }

  Future<Map<String, dynamic>> getCampaign(String id) async {
    final conn = await _db.connection;
    final rows = await conn.execute(
      Sql.named('''
        SELECT c.*,
               (SELECT COUNT(*)::int FROM notification_deliveries d
                 WHERE d.campaign_id = c.id AND d.status IN ('sent', 'delivered')) AS live_sent,
               (SELECT COUNT(*)::int FROM notification_deliveries d
                 WHERE d.campaign_id = c.id AND d.status = 'delivered') AS live_delivered,
               (SELECT COUNT(*)::int FROM notification_deliveries d
                 WHERE d.campaign_id = c.id AND d.status IN ('dead_letter', 'failed')) AS live_failed,
               (SELECT COUNT(*)::int FROM notification_deliveries d
                 WHERE d.campaign_id = c.id AND d.status = 'suppressed') AS live_suppressed,
               (SELECT COUNT(*)::int FROM notification_deliveries d
                 WHERE d.campaign_id = c.id AND d.status IN ('pending', 'processing')) AS live_pending
          FROM notification_campaigns c
         WHERE c.id = CAST(@id AS uuid)
      '''),
      parameters: {'id': id},
    );
    if (rows.isEmpty) throw const NotFoundException('Рассылка не найдена');
    return _campaignJson(rows.first.toColumnMap());
  }

  Map<String, dynamic> _campaignJson(Map<String, dynamic> row) {
    return {
      'id': row['id'].toString(),
      'group_id': row['group_id'].toString(),
      'analytic_mailing_id': row['analytic_mailing_id']?.toString(),
      'title': row['title'],
      'body': row['body'],
      'channels': row['channels'],
      'status': row['status'],
      'filters': row['filters'],
      'recipients_count': row['recipients_count'],
      'in_app_count': row['in_app_count'],
      'email_count': row['email_count'],
      'sms_count': row['sms_count'],
      'push_count': row['push_count'],
      'sent_count': row['sent_count'],
      'delivered_count': row['delivered_count'],
      'failed_count': row['failed_count'],
      'suppressed_count': row['suppressed_count'],
      'live_sent': row['live_sent'] ?? 0,
      'live_delivered': row['live_delivered'] ?? 0,
      'live_failed': row['live_failed'] ?? 0,
      'live_suppressed': row['live_suppressed'] ?? 0,
      'live_pending': row['live_pending'] ?? 0,
      'scheduled_at': row['scheduled_at']?.toString(),
      'started_at': row['started_at']?.toString(),
      'completed_at': row['completed_at']?.toString(),
      'cancelled_at': row['cancelled_at']?.toString(),
      'created_at': row['created_at']?.toString(),
    };
  }

  Future<void> cancelCampaign({
    required String id,
    required User user,
    required AuditContext audit,
  }) async {
    await _db.runTx((session) async {
      final rows = await session.execute(
        Sql.named('''
          UPDATE notification_campaigns
             SET status = 'cancelled', cancelled_at = NOW(), updated_at = NOW()
           WHERE id = CAST(@id AS uuid) AND status IN ('draft', 'scheduled')
          RETURNING id
        '''),
        parameters: {'id': id},
      );
      if (rows.isEmpty) {
        throw const ConflictException(
          'Отменить можно только запланированную рассылку до начала отправки',
        );
      }
      await _audit.record(
        session: session,
        tableName: 'notification_campaigns',
        rowPk: id,
        action: 'UPDATE',
        context: audit,
        newValues: {'status': 'cancelled'},
        reason: 'Отмена запланированной рассылки',
      );
    });
  }

  Future<int> retryCampaign({
    required String id,
    required User user,
    required AuditContext audit,
  }) async {
    return _db.runTx((session) async {
      final rows = await session.execute(
        Sql.named('''
          UPDATE notification_deliveries
             SET status = 'pending', attempt_count = 0, next_retry_at = NOW(),
                 lease_until = NULL, last_error = NULL, error_code = NULL,
                 updated_at = NOW()
           WHERE campaign_id = CAST(@id AS uuid)
             AND status IN ('dead_letter', 'failed')
          RETURNING id
        '''),
        parameters: {'id': id},
      );
      if (rows.isEmpty) return 0;
      await _audit.record(
        session: session,
        tableName: 'notification_campaigns',
        rowPk: id,
        action: 'UPDATE',
        context: audit,
        newValues: {'retried_deliveries': rows.length},
        reason: 'Повтор неудачных доставок рассылки',
      );
      return rows.length;
    });
  }

  /// Пересчитывает состав и ставит доставки в очередь. Для запланированной
  /// рассылки вызывается планировщиком в момент scheduled_at.
  Future<bool> dispatchCampaign(
    String id, {
    String? actorId,
    AuditContext? audit,
  }) async {
    // Атомарно захватываем рассылку: параллельные воркеры не отправят её дважды.
    final claimed = await _db.runTx((session) async {
      final rows = await session.execute(
        Sql.named('''
          UPDATE notification_campaigns
             SET status = 'sending', started_at = COALESCE(started_at, NOW()),
                 updated_at = NOW()
           WHERE id = CAST(@id AS uuid)
             AND status = 'scheduled'
             AND scheduled_at <= NOW()
          RETURNING *
        '''),
        parameters: {'id': id},
      );
      return rows.isEmpty ? null : rows.first.toColumnMap();
    });
    if (claimed == null) return false;
    final campaignId = claimed['id'].toString();
    final groupId = claimed['group_id'].toString();
    try {
      final group = await _group(groupId);
      final creatorId = actorId ?? claimed['created_by']?.toString() ?? '';
      final audience = await _audience(group, creatorId);
      final channels = {
        for (final item in (claimed['channels'] as List? ?? const []))
          item.toString(),
      };
      final previewResult = await preview(
        groupId: groupId,
        actorId: creatorId,
        channels: channels,
      );
      final channelStats = previewResult['channels'] as Map<String, dynamic>;
      final eligible = channels.fold<int>(
        0,
        (sum, channel) =>
            sum +
            ((channelStats[channel] as Map<String, dynamic>)['eligible']
                    as int? ??
                0),
      );
      if (audience.isEmpty) {
        throw const ValidationException('В группе нет получателей рассылки');
      }
      if (eligible == 0) {
        throw const ValidationException(
          'Для выбранных каналов нет получателей с согласием и контактом',
        );
      }
      final external = channels.difference({'in_app'});
      final context = audit ?? AuditContext.system();
      String? mailingId;
      if (channels.contains('in_app')) {
        mailingId = await _db.runTx((session) async {
          final mailingRows = await session.execute(
            Sql.named('''
              INSERT INTO analytic_group_mailings
                (group_id, title, body, recipients_count, sent_by)
              VALUES (
                CAST(@groupId AS uuid), @title, @body, @recipients,
                CAST(@userId AS uuid)
              )
              RETURNING id
            '''),
            parameters: {
              'groupId': groupId,
              'title': claimed['title'],
              'body': claimed['body'],
              'recipients': audience.length,
              'userId': claimed['created_by'],
            },
          );
          final id = mailingRows.first[0].toString();
          await _audit.record(
            session: session,
            tableName: 'analytic_group_mailings',
            rowPk: id,
            action: 'INSERT',
            context: context,
            newValues: {
              'group_id': groupId,
              'title': claimed['title'],
              'recipients_count': audience.length,
              'campaign_id': campaignId,
            },
            reason: 'Рассылка по аналитической группе',
          );
          return id;
        });
      }
      if (channels.contains('in_app')) {
        await _db.runTx((session) async {
          await _notifications.notifyUsers(
            session,
            userIds: audience,
            type: NotificationType.other,
            title: claimed['title'].toString(),
            body: claimed['body'].toString(),
            excludeUserId: creatorId.isEmpty ? null : creatorId,
            groupId: groupId,
            eventKey: 'campaign:$campaignId',
            marketing: true,
            externalChannels: external,
            campaignId: campaignId,
            metadata: {'group_name': group.name, 'campaign_id': campaignId},
          );
        });
      } else if (external.isNotEmpty) {
        await _db.runTx((session) async {
          await _deliveries.enqueueForRecipients(
            session,
            userIds: audience.where((id) => id != creatorId),
            eventType: NotificationType.other.code,
            title: claimed['title'].toString(),
            body: claimed['body'].toString(),
            marketing: true,
            channels: external,
            eventKey: 'campaign:$campaignId',
            campaignId: campaignId,
            metadata: {'group_name': group.name, 'campaign_id': campaignId},
          );
        });
      }
      await _db.runTx((session) async {
        await session.execute(
          Sql.named(
            'DELETE FROM notification_campaign_recipients WHERE campaign_id = CAST(@id AS uuid)',
          ),
          parameters: {'id': campaignId},
        );
        for (final userId in audience) {
          await session.execute(
            Sql.named('''
              INSERT INTO notification_campaign_recipients
                (campaign_id, user_id, channels)
              VALUES (CAST(@campaignId AS uuid), CAST(@userId AS uuid), @channels)
              ON CONFLICT (campaign_id, user_id) DO NOTHING
            '''),
            parameters: {
              'campaignId': campaignId,
              'userId': userId,
              'channels': channels.toList(),
            },
          );
        }
        await session.execute(
          Sql.named('''
            UPDATE notification_campaigns
               SET status = 'completed', completed_at = NOW(),
                   analytic_mailing_id = COALESCE(CAST(@mailingId AS uuid), analytic_mailing_id),
                   recipients_count = @recipients,
                   in_app_count = @inApp, email_count = @email,
                   sms_count = @sms, push_count = @push,
                   updated_at = NOW()
             WHERE id = CAST(@id AS uuid)
          '''),
          parameters: {
            'id': campaignId,
            'mailingId': mailingId,
            'recipients': audience.length,
            'inApp': (channelStats['in_app'] as Map)['eligible'],
            'email': (channelStats['email'] as Map)['eligible'],
            'sms': (channelStats['sms'] as Map)['eligible'],
            'push': (channelStats['push'] as Map)['eligible'],
          },
        );
      });
      return true;
    } catch (error) {
      final conn = await _db.connection;
      await conn.execute(
        Sql.named('''
          UPDATE notification_campaigns
             SET status = 'failed', updated_at = NOW()
           WHERE id = CAST(@id AS uuid)
        '''),
        parameters: {'id': campaignId},
      );
      rethrow;
    }
  }

  /// Запускается периодически: отправляет наступившие запланированные рассылки.
  Future<int> processDueCampaigns() async {
    final conn = await _db.connection;
    final rows = await conn.execute('''
      SELECT id FROM notification_campaigns
       WHERE status = 'scheduled' AND scheduled_at <= NOW()
       ORDER BY scheduled_at
       LIMIT 20
    ''');
    var processed = 0;
    for (final row in rows) {
      try {
        if (await dispatchCampaign(row[0].toString())) processed++;
      } catch (_) {
        // Статус failed выставлен в dispatchCampaign; повторный цикл его не
        // подхватит, администратор увидит ошибку и повторит доставки вручную.
      }
    }
    return processed;
  }
}
