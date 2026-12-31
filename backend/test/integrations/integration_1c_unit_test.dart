import 'dart:convert';

import 'package:fitman_backend/modules/integrations/security/integration_1c_secret_store.dart';
import 'package:fitman_backend/modules/integrations/services/integration_1c_support.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:test/test.dart';

void main() {
  group('Integration1CBackoffPolicy', () {
    test('экспоненциальная задержка растёт и ограничивается сверху', () {
      expect(
        Integration1CBackoffPolicy.delay(
          attempt: 1,
          baseSeconds: 60,
          maxSeconds: 3600,
        ),
        const Duration(seconds: 60),
      );
      expect(
        Integration1CBackoffPolicy.delay(
          attempt: 2,
          baseSeconds: 60,
          maxSeconds: 3600,
        ),
        const Duration(seconds: 120),
      );
      expect(
        Integration1CBackoffPolicy.delay(
          attempt: 7,
          baseSeconds: 60,
          maxSeconds: 3600,
        ),
        const Duration(seconds: 3600),
      );
      expect(
        Integration1CBackoffPolicy.delay(
          attempt: 100,
          baseSeconds: 60,
          maxSeconds: 3600,
        ),
        const Duration(seconds: 3600),
      );
    });

    test('сетевые, 5xx, 429 и 408 повторяются; валидационные 4xx — нет', () {
      expect(Integration1CBackoffPolicy.retryableStatus(0), isFalse);
      expect(Integration1CBackoffPolicy.retryableStatus(408), isTrue);
      expect(Integration1CBackoffPolicy.retryableStatus(429), isTrue);
      expect(Integration1CBackoffPolicy.retryableStatus(500), isTrue);
      expect(Integration1CBackoffPolicy.retryableStatus(503), isTrue);
      expect(Integration1CBackoffPolicy.retryableStatus(400), isFalse);
      expect(Integration1CBackoffPolicy.retryableStatus(401), isFalse);
      expect(Integration1CBackoffPolicy.retryableStatus(404), isFalse);
      expect(Integration1CBackoffPolicy.retryableStatus(422), isFalse);
    });
  });

  group('Integration1CDocumentTypes', () {
    const settings = Integration1CSettings(
      id: 'profile',
      name: '1С',
      baseUrl: 'https://1c.example.test',
      authType: Integration1CAuthType.apiKey,
    );

    test('типовые документы БП 3.0 выбираются по способу оплаты', () {
      expect(
        Integration1CDocumentTypes.resolve(
          settings,
          Integration1CEntityType.payment,
          {'paymentSource': 'cash'},
        ),
        'ПоступлениеНаличных',
      );
      for (final source in ['terminal', 'sbp', 'transfer']) {
        expect(
          Integration1CDocumentTypes.resolve(
            settings,
            Integration1CEntityType.payment,
            {'paymentSource': source},
          ),
          'ПоступлениеНаРасчетныйСчет',
          reason: source,
        );
      }
      expect(
        Integration1CDocumentTypes.resolve(
          settings,
          Integration1CEntityType.subscription,
          const {},
        ),
        'РеализацияТоваровУслуг',
      );
      expect(
        Integration1CDocumentTypes.resolve(
          settings,
          Integration1CEntityType.serviceRendered,
          const {},
        ),
        'РеализацияТоваровУслуг',
      );
    });

    test('сопоставление документов по способу оплаты настраивается', () {
      const custom = Integration1CSettings(
        id: 'profile',
        name: '1С',
        baseUrl: 'https://1c.example.test',
        authType: Integration1CAuthType.apiKey,
        config: {
          'paymentDocumentTypes': {
            'cash': 'ПриходныйКассовыйОрдер',
            'terminal': 'ОплатаПлатежнойКартой',
            'refund': 'ВозвратИзКассы',
          },
        },
      );
      expect(
        Integration1CDocumentTypes.resolve(
          custom,
          Integration1CEntityType.payment,
          {'paymentSource': 'cash'},
        ),
        'ПриходныйКассовыйОрдер',
      );
      expect(
        Integration1CDocumentTypes.resolve(
          custom,
          Integration1CEntityType.payment,
          {'paymentSource': 'terminal'},
        ),
        'ОплатаПлатежнойКартой',
      );
      expect(
        Integration1CDocumentTypes.resolve(
          custom,
          Integration1CEntityType.refund,
          const {},
        ),
        'ВозвратИзКассы',
      );
    });
  });

  group('Integration1CDataMasker', () {
    test('маскирует секреты, телефон, email и дату рождения рекурсивно', () {
      final masked = Integration1CDataMasker.mask({
        'apiKey': 'secret-key',
        'password': 'secret-pass',
        'nested': {
          'authorization': 'Bearer abc',
          'phone': '+79961234567',
          'email': 'client@example.com',
          'birthDate': '1990-01-01',
          'fullName': 'Иванов Иван',
        },
        'items': [
          {'token': 't', 'amount': 100},
        ],
      }) as Map<String, dynamic>;

      expect(masked['apiKey'], '***');
      expect(masked['password'], '***');
      final nested = masked['nested'] as Map<String, dynamic>;
      expect(nested['authorization'], '***');
      expect(nested['phone'], '+7***67');
      expect(nested['email'], 'c***@example.com');
      expect(nested['birthDate'], '***');
      expect(nested['fullName'], 'Иванов Иван');
      expect((masked['items'] as List).first['token'], '***');
      expect((masked['items'] as List).first['amount'], 100);
    });

    test('текст ошибки очищается от API-ключа, пароля и токена', () {
      final masked = Integration1CDataMasker.maskText(
        'Authorization: Bearer abc123; apiKey=key123; password="p@ss"; token: tkn',
      );
      expect(masked, isNot(contains('abc123')));
      expect(masked, isNot(contains('key123')));
      expect(masked, isNot(contains('p@ss')));
      expect(masked, isNot(contains('tkn')));
    });
  });

  group('Integration1CSecretStore', () {
    final key = base64Encode(List<int>.filled(32, 7));
    final store = Integration1CSecretStore(masterKeyBase64: key);

    test('AES-GCM шифрует и расшифровывает секрет', () async {
      final encrypted = await store.encrypt(
        jsonEncode({'apiKey': 'super-secret-key'}),
      );
      expect(encrypted, startsWith('v1:'));
      expect(encrypted, isNot(contains('super-secret-key')));
      final decrypted = await store.decrypt(encrypted);
      expect(
        jsonDecode(decrypted),
        {'apiKey': 'super-secret-key'},
      );
    });

    test('другой ключ не расшифровывает шифротекст', () async {
      final encrypted = await store.encrypt('secret');
      final other = Integration1CSecretStore(
        masterKeyBase64: base64Encode(List<int>.filled(32, 8)),
      );
      expect(() => other.decrypt(encrypted), throwsA(anything));
    });

    test('без мастер-ключа сохранение секрета недоступно', () async {
      final noKey = Integration1CSecretStore(masterKeyBase64: '');
      expect(noKey.canEncrypt, isFalse);
      expect(() => noKey.encrypt('secret'), throwsStateError);
    });

    test('ссылка на переменную окружения разрешается без БД', () {
      final envStore = Integration1CSecretStore(
        masterKeyBase64: key,
        envReader: (name) => name == 'FITMAN_1C_KEY' ? 'env-key' : null,
      );
      expect(envStore.envValue('FITMAN_1C_KEY'), 'env-key');
      expect(envStore.envValue('MISSING_KEY'), isNull);
      expect(envStore.envValue('  '), isNull);
    });

    test('сравнение секретов устойчиво к разной длине', () {
      expect(Integration1CSecretStore.secureEquals('abc', 'abc'), isTrue);
      expect(Integration1CSecretStore.secureEquals('abc', 'abd'), isFalse);
      expect(Integration1CSecretStore.secureEquals('abc', 'abcd'), isFalse);
      expect(Integration1CSecretStore.secureEquals(null, 'abc'), isFalse);
    });
  });

  group('Общие DTO интеграции', () {
    test('wire-значения статусов и сущностей совпадают с контрактом API', () {
      expect(Integration1CQueueStatus.deadLetter.wire, 'dead_letter');
      expect(
        Integration1CEntityType.serviceRendered.wire,
        'service_rendered',
      );
      expect(
        Integration1CMappingEntityType.clubCardTariff.wire,
        'club_card_tariff',
      );
    });

    test('JSON очереди разбирает snake_case и enum-статусы', () {
      final item = Integration1CQueueItem.fromJson({
        'id': 'queue-1',
        'profile_id': 'profile-1',
        'direction': 'incoming',
        'entity_type': 'service_rendered',
        'operation': 'create',
        'entity_version': 42,
        'idempotency_key': 'key-1',
        'payload': {'amount': 100},
        'status': 'dead_letter',
        'attempt_count': 5,
        'poll_attempt_count': 2,
        'correlation_id': 'corr-1',
      });
      expect(item.status, Integration1CQueueStatus.deadLetter);
      expect(item.entityType, Integration1CEntityType.serviceRendered);
      expect(item.pollAttemptCount, 2);
      expect(item.operation, Integration1COperation.create);
    });

    test('настройки не содержат полей секрета', () {
      final settings = Integration1CSettings.fromJson({
        'id': 'profile-1',
        'name': '1С',
        'base_url': 'https://1c.local/ws',
        'auth_type': 'api_key',
        'has_credentials': true,
        'sync_payments': false,
        'max_poll_attempts': 7,
      });
      expect(settings.authType, Integration1CAuthType.apiKey);
      expect(settings.hasCredentials, isTrue);
      expect(settings.syncPayments, isFalse);
      expect(settings.maxPollAttempts, 7);
      final json = settings.toJson();
      expect(json.containsKey('apiKey'), isFalse);
      expect(json.containsKey('password'), isFalse);
      expect(json['has_credentials'], isTrue);
    });
  });
}
