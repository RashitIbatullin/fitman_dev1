import 'dart:io';

import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/modules/notifications/services/notification_channel_adapters.dart';
import 'package:fitman_backend/modules/notifications/services/notification_delivery_service.dart';
import 'package:fitman_backend/modules/notifications/services/notification_delivery_worker.dart';
import 'package:postgres/postgres.dart';
import 'package:test/test.dart';
import 'package:uuid/uuid.dart';

class _FakeEmailAdapter implements NotificationChannelAdapter {
  int sends = 0;

  @override
  Future<ChannelSendResult> send({
    required RenderedChannelMessage message,
    required Map<String, dynamic> config,
    required Map<String, dynamic> secrets,
    required int timeoutSeconds,
  }) async {
    sends++;
    return ChannelSendResult.success(externalId: 'fake-email-$sends');
  }

  @override
  Future<ChannelSendResult> test({
    required Map<String, dynamic> config,
    required Map<String, dynamic> secrets,
    required int timeoutSeconds,
    required String recipient,
    String? title,
    String? body,
  }) async {
    return ChannelSendResult.success();
  }
}

/// Интеграция PostgreSQL: transactional outbox, уникальность доставки и
/// воркер с SKIP LOCKED. Реальный SMTP не используется — адаптер подменён.
void main() {
  final enabled = Platform.environment['RUN_DB_TESTS'] == 'true';
  final skip = enabled
      ? null
      : 'Нужна тестовая БД: RUN_DB_TESTS=true dart test '
            'test/notifications/notification_queue_integration_test.dart';

  test('outbox дедуплицирует доставку, воркер отправляет один раз', () async {
    final database = Database();
    final conn = await database.connection;
    final suffix = DateTime.now().microsecondsSinceEpoch.toString();
    final userId = const Uuid().v4();
    final eventKey = 'notification-queue-test-$suffix';
    var oldEmailEnabled = false;
    var channelTouched = false;
    try {
      await conn.execute(
        Sql.named('''
          INSERT INTO users (id, password_hash, phone, email, first_name, last_name)
          VALUES (
            CAST(@id AS uuid), 'test', @phone, @email, 'Тест', 'Очередь'
          )
        '''),
        parameters: {
          'id': userId,
          'phone': '+7999${suffix.substring(suffix.length - 7)}',
          'email': 'notification-test-$suffix@example.test',
        },
      );
      await conn.execute(
        Sql.named('''
          INSERT INTO user_roles (user_id, role_id)
          SELECT CAST(@userId AS uuid), id FROM roles WHERE name = 'client'
          ON CONFLICT DO NOTHING
        '''),
        parameters: {'userId': userId},
      );
      await conn.execute(
        Sql.named('''
          INSERT INTO notification_preferences
            (user_id, notifications_enabled, marketing_email_consent)
          VALUES (CAST(@userId AS uuid), true, true)
          ON CONFLICT (user_id) DO UPDATE SET
            notifications_enabled = true, marketing_email_consent = true
        '''),
        parameters: {'userId': userId},
      );
      await conn.execute(
        Sql.named('''
          INSERT INTO notification_channel_preferences
            (user_id, event_type, channel, enabled)
          VALUES (CAST(@userId AS uuid), 'other', 'email', true)
          ON CONFLICT (user_id, event_type, channel)
          DO UPDATE SET enabled = true
        '''),
        parameters: {'userId': userId},
      );
      final oldRows = await conn.execute(
        "SELECT enabled FROM notification_channel_settings WHERE channel = 'email'",
      );
      oldEmailEnabled = oldRows.first[0] == true;
      await conn.execute(
        "UPDATE notification_channel_settings SET enabled = true WHERE channel = 'email'",
      );
      channelTouched = true;
      final others = await conn.execute(
        Sql.named('''
          SELECT COUNT(*)::int FROM notification_deliveries
           WHERE channel = 'email' AND status IN ('pending', 'failed')
             AND (recipient_user_id IS NULL OR recipient_user_id <> CAST(@userId AS uuid))
        '''),
        parameters: {'userId': userId},
      );
      final hasOtherPending = (others.first[0] as num).toInt() > 0;

      final service = NotificationDeliveryService();
      for (var i = 0; i < 2; i++) {
        await database.runTx((session) async {
          await service.enqueueForRecipients(
            session,
            userIds: [userId],
            eventType: 'other',
            title: 'Тест очереди $suffix',
            body: 'Текст тестового уведомления',
            eventKey: eventKey,
            marketing: true,
            channels: {'email'},
          );
        });
      }
      final rows = await conn.execute(
        Sql.named('''
          SELECT id, status, event_type, channel, template_code
            FROM notification_deliveries WHERE event_key = @eventKey
        '''),
        parameters: {'eventKey': eventKey},
      );
      // Первый вызов создаёт доставку; второй (повтор того же события)
      // не создаёт дубль благодаря dedupe_key.
      expect(rows.length, 1);
      expect(
        (rows.first.toColumnMap()['status']?.toString()),
        isNot('suppressed'),
      );

      if (!hasOtherPending) {
        final adapter = _FakeEmailAdapter();
        final worker = NotificationDeliveryWorker(
          database: database,
          adapters: {'email': adapter},
        );
        await worker.runOnce(onlyChannel: 'email');
        final after = await conn.execute(
          Sql.named('''
            SELECT status, attempt_count, external_id
              FROM notification_deliveries WHERE event_key = @eventKey
          '''),
          parameters: {'eventKey': eventKey},
        );
        final delivered = after.first.toColumnMap();
        expect(delivered['status'], 'sent');
        expect((delivered['attempt_count'] as num).toInt(), 1);
        expect(delivered['external_id'], startsWith('fake-email-'));
        expect(adapter.sends, 1);

        // Повторный проход воркера не отправляет уже доставленное.
        await worker.runOnce(onlyChannel: 'email');
        expect(adapter.sends, 1);
      }
    } finally {
      if (channelTouched) {
        await conn.execute(
          Sql.named(
            "UPDATE notification_channel_settings SET enabled = @enabled WHERE channel = 'email'",
          ),
          parameters: {'enabled': oldEmailEnabled},
        );
      }
      await conn.execute(
        Sql.named('''
          DELETE FROM notification_deliveries
           WHERE event_key = @eventKey
              OR recipient_user_id = CAST(@userId AS uuid)
        '''),
        parameters: {'eventKey': eventKey, 'userId': userId},
      );
      await conn.execute(
        Sql.named('DELETE FROM users WHERE id = CAST(@id AS uuid)'),
        parameters: {'id': userId},
      );
      await database.disconnect();
    }
  }, skip: skip);
}
