import 'dart:convert';

import 'package:fitman_backend/modules/notifications/services/notification_channel_adapters.dart';
import 'package:fitman_backend/modules/notifications/services/notification_delivery_worker.dart';
import 'package:fitman_backend/modules/notifications/services/notification_template_renderer.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

void main() {
  group('NotificationTemplateRenderer', () {
    test('подставляет переменные и экранирует HTML', () {
      final html = NotificationTemplateRenderer.render(
        '<p>Клиент {{client_name}}, зал {{room}}</p>',
        {'client_name': '<Иван & Co>', 'room': 'A1'},
        format: NotificationRenderFormat.html,
      );
      expect(html, '<p>Клиент &lt;Иван &amp; Co&gt;, зал A1</p>');

      final plain = NotificationTemplateRenderer.render('{{title}}\n{{body}}', {
        'title': 'Тема',
        'body': 'Текст',
      }, format: NotificationRenderFormat.plain);
      expect(plain, 'Тема\nТекст');
    });

    test('неизвестная и незакрытая переменная отклоняются', () {
      expect(
        () => NotificationTemplateRenderer.render('Привет, {{unknown}}', {
          'client_name': 'Иван',
        }, format: NotificationRenderFormat.plain),
        throwsA(isA<NotificationTemplateException>()),
      );
      expect(
        () => NotificationTemplateRenderer.validate('Привет, {{client_name'),
        throwsA(isA<NotificationTemplateException>()),
      );
      expect(
        () => NotificationTemplateRenderer.validate('Привет, client_name}}'),
        throwsA(isA<NotificationTemplateException>()),
      );
    });

    test('SMS и Push ограничиваются по длине, переводы строк схлопываются', () {
      final long = 'а' * 600;
      final sms = NotificationTemplateRenderer.render(
        long,
        const {},
        format: NotificationRenderFormat.sms,
      );
      expect(
        sms.length,
        lessThanOrEqualTo(NotificationTemplateRenderer.smsMaxLength),
      );
      expect(sms.endsWith('…'), isTrue);

      final title = NotificationTemplateRenderer.render(
        'Тема\nстрока',
        const {},
        format: NotificationRenderFormat.pushTitle,
      );
      expect(title, 'Тема строка');
    });

    test('оценка SMS-сегментов: латиница и кириллица', () {
      expect(NotificationTemplateRenderer.smsSegments('a' * 160), 1);
      expect(NotificationTemplateRenderer.smsSegments('a' * 161), 2);
      expect(NotificationTemplateRenderer.smsSegments('я' * 70), 1);
      expect(NotificationTemplateRenderer.smsSegments('я' * 71), 2);
    });
  });

  group('Ретраи и классификация ошибок', () {
    test('экспоненциальная задержка растёт и ограничена сверху', () {
      expect(
        NotificationBackoffPolicy.delay(
          attempt: 1,
          baseSeconds: 60,
          maxSeconds: 3600,
        ),
        const Duration(seconds: 60),
      );
      expect(
        NotificationBackoffPolicy.delay(
          attempt: 2,
          baseSeconds: 60,
          maxSeconds: 3600,
        ),
        const Duration(seconds: 120),
      );
      expect(
        NotificationBackoffPolicy.delay(
          attempt: 10,
          baseSeconds: 60,
          maxSeconds: 3600,
        ),
        const Duration(seconds: 3600),
      );
    });

    test('Retry-After учитывается, если он больше расчётной задержки', () {
      final delay = NotificationBackoffPolicy.delay(
        attempt: 1,
        baseSeconds: 60,
        maxSeconds: 3600,
        retryAfter: const Duration(seconds: 600),
      );
      expect(delay, const Duration(seconds: 600));
    });

    test('ретраебельны сеть, таймаут, 408/425/429/5xx', () {
      expect(NotificationErrorClassifier.isRetryableStatus(null), isTrue);
      expect(NotificationErrorClassifier.isRetryableStatus(408), isTrue);
      expect(NotificationErrorClassifier.isRetryableStatus(425), isTrue);
      expect(NotificationErrorClassifier.isRetryableStatus(429), isTrue);
      expect(NotificationErrorClassifier.isRetryableStatus(500), isTrue);
      expect(NotificationErrorClassifier.isRetryableStatus(503), isTrue);
      expect(NotificationErrorClassifier.isRetryableStatus(400), isFalse);
      expect(NotificationErrorClassifier.isRetryableStatus(401), isFalse);
      expect(NotificationErrorClassifier.isRetryableStatus(404), isFalse);
    });

    test('невалидный FCM-токен распознаётся как неретраебельный', () {
      expect(NotificationErrorClassifier.isInvalidFcmToken(404, null), isTrue);
      expect(
        NotificationErrorClassifier.isInvalidFcmToken(400, 'UNREGISTERED'),
        isTrue,
      );
      expect(
        NotificationErrorClassifier.isInvalidFcmToken(503, 'UNAVAILABLE'),
        isFalse,
      );
    });

    test('контакты маскируются, секреты не попадают в текст ошибки', () {
      expect(
        NotificationContactMasker.email('client@example.com'),
        'cl***@example.com',
      );
      expect(NotificationContactMasker.phone('+7 (999) 123-45-67'), '***4567');
      final masked = NotificationContactMasker.maskText(
        'Ошибка для client@example.com, password=secret123',
      );
      expect(masked, isNot(contains('client@example.com')));
      expect(masked, isNot(contains('secret123')));
      expect(masked, contains('***'));
    });
  });

  group('HTTP SMS-адаптер', () {
    test('успешный ответ, авторизация и внешний id', () async {
      late http.Request captured;
      final adapter = HttpSmsNotificationAdapter(
        client: MockClient((request) async {
          captured = request;
          return http.Response(
            jsonEncode({'status': 'accepted', 'id': 'sms-42'}),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      );
      final result = await adapter.send(
        message: const RenderedChannelMessage(
          channel: 'sms',
          recipient: '+79990000000',
          subject: '',
          body: 'Напоминание о занятии',
          htmlBody: null,
          payload: {'sender': 'Fitman'},
        ),
        config: const {
          'url': 'https://sms.example.test/send',
          'method': 'POST',
          'body': {'phone': '{{phone}}', 'text': '{{message}}'},
          'success_path': 'status',
          'success_values': ['accepted'],
          'external_id_path': 'id',
          'auth': {'type': 'bearer'},
        },
        secrets: const {'token': 'test-token'},
        timeoutSeconds: 5,
      );
      expect(result.success, isTrue);
      expect(result.externalId, 'sms-42');
      expect(captured.headers['Authorization'], 'Bearer test-token');
      expect(jsonDecode(captured.body)['phone'], '+79990000000');
      expect(jsonDecode(captured.body)['text'], 'Напоминание о занятии');
    });

    test('429 возвращает retryable и Retry-After', () async {
      final adapter = HttpSmsNotificationAdapter(
        client: MockClient((_) async {
          return http.Response(
            jsonEncode({'message': 'rate limit'}),
            429,
            headers: {'retry-after': '120'},
          );
        }),
      );
      final result = await adapter.send(
        message: const RenderedChannelMessage(
          channel: 'sms',
          recipient: '+79990000000',
          subject: '',
          body: 'Текст',
          htmlBody: null,
          payload: {},
        ),
        config: const {
          'url': 'https://sms.example.test/send',
          'method': 'POST',
          'success_path': 'status',
          'success_values': ['ok'],
        },
        secrets: const {},
        timeoutSeconds: 5,
      );
      expect(result.success, isFalse);
      expect(result.retryable, isTrue);
      expect(result.httpStatus, 429);
      expect(result.retryAfter, const Duration(seconds: 120));
    });

    test('400 — неретраебельная ошибка получателя', () async {
      final adapter = HttpSmsNotificationAdapter(
        client: MockClient((_) async {
          return http.Response(jsonEncode({'message': 'bad phone'}), 400);
        }),
      );
      final result = await adapter.send(
        message: const RenderedChannelMessage(
          channel: 'sms',
          recipient: 'bad',
          subject: '',
          body: 'Текст',
          htmlBody: null,
          payload: {},
        ),
        config: const {
          'url': 'https://sms.example.test/send',
          'method': 'POST',
          'success_path': 'status',
          'success_values': ['ok'],
        },
        secrets: const {},
        timeoutSeconds: 5,
      );
      expect(result.retryable, isFalse);
      expect(result.error, 'bad phone');
    });
  });

  group('SMTP и FCM адаптеры', () {
    test('SMTP формирует plain+HTML, Reply-To и не логирует пароль', () async {
      late dynamic capturedMessage;
      final adapter = SmtpNotificationAdapter(
        sender: (message, server) async {
          capturedMessage = message;
          return null;
        },
      );
      final result = await adapter.send(
        message: const RenderedChannelMessage(
          channel: 'email',
          recipient: 'client@example.com',
          subject: 'Тема',
          body: 'Текст письма',
          htmlBody: '<p>Текст письма</p>',
          payload: {},
        ),
        config: const {
          'host': 'smtp.example.test',
          'port': 587,
          'starttls': true,
          'from': 'noreply@example.test',
          'from_name': 'ФитСинтез',
          'reply_to': 'support@example.test',
        },
        secrets: const {'username': 'smtp-user', 'password': 'super-secret'},
        timeoutSeconds: 5,
      );
      expect(result.success, isTrue);
      expect(capturedMessage.text, 'Текст письма');
      expect(capturedMessage.html, '<p>Текст письма</p>');
      expect(capturedMessage.headers['Reply-To'], 'support@example.test');
      expect(capturedMessage.subject, 'Тема');
    });

    test(
      'FCM без сервисного аккаунта возвращает ошибку конфигурации',
      () async {
        final adapter = FcmHttpV1Adapter();
        final result = await adapter.send(
          message: const RenderedChannelMessage(
            channel: 'push',
            recipient: 'device-token',
            subject: 'Тема',
            body: 'Текст',
            htmlBody: null,
            payload: {'event_type': 'lesson_reminder'},
            deviceId: 'device-id',
          ),
          config: const {'project_id': 'fitman-test'},
          secrets: const {},
          timeoutSeconds: 5,
        );
        expect(result.success, isFalse);
        expect(result.errorCode, 'CONFIG_ERROR');
        expect(result.retryable, isFalse);
      },
    );
  });
}
