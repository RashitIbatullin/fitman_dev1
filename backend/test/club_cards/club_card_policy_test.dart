import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/club_cards/club_card_inputs.dart';
import 'package:fitman_backend/modules/club_cards/club_card_policy.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:test/test.dart';

ClubCardTariffInput _tariff({
  String name = 'Дневной формат',
  double price = 5000,
  int validityDays = 30,
  int visitLimitMode = ClubCardLimitMode.unlimited,
  int? visitLimit,
  bool freezeAllowed = true,
  int freezeMinDays = 7,
  int freezeMaxDays = 30,
  List<ClubCardTariffServiceInput>? services,
  List<ClubCardAccessWindow>? schedules,
}) {
  return ClubCardTariffInput(
    name: name,
    price: price,
    validityDays: validityDays,
    visitLimitMode: visitLimitMode,
    visitLimit: visitLimit,
    freezeAllowed: freezeAllowed,
    freezeMinDays: freezeMinDays,
    freezeMaxDays: freezeMaxDays,
    isActive: true,
    services:
        services ??
        const [
          ClubCardTariffServiceInput(
            serviceId: 'service-1',
            usageLimitMode: ClubCardServiceLimitMode.unlimited,
          ),
        ],
    schedules:
        schedules ??
        const [
          ClubCardAccessWindow(weekday: 1, timeFrom: '09:00', timeTo: '16:00'),
        ],
  );
}

void main() {
  group('ClubCardPolicy: тариф', () {
    test('корректный тариф нормализуется', () {
      final normalized = ClubCardPolicy.validateTariff(
        _tariff(name: '  Дневной формат  '),
      );

      expect(normalized.name, 'Дневной формат');
      expect(normalized.services, hasLength(1));
      expect(normalized.schedules.single.timeFrom, '09:00');
    });

    test('название, срок и цена проверяются', () {
      expect(
        () => ClubCardPolicy.validateTariff(_tariff(name: ' ')),
        throwsA(isA<ValidationException>()),
      );
      expect(
        () => ClubCardPolicy.validateTariff(_tariff(validityDays: 0)),
        throwsA(isA<ValidationException>()),
      );
      expect(
        () => ClubCardPolicy.validateTariff(_tariff(price: -1)),
        throwsA(isA<ValidationException>()),
      );
    });

    test('общий лимит требует количества и несовместим с безлимитом', () {
      expect(
        () => ClubCardPolicy.validateTariff(
          _tariff(visitLimitMode: ClubCardLimitMode.total),
        ),
        throwsA(isA<ValidationException>()),
      );
      final normalized = ClubCardPolicy.validateTariff(
        _tariff(visitLimitMode: ClubCardLimitMode.total, visitLimit: 12),
      );
      expect(normalized.visitLimit, 12);
      expect(
        () => ClubCardPolicy.validateTariff(
          _tariff(visitLimitMode: ClubCardLimitMode.unlimited, visitLimit: 12),
        ),
        throwsA(isA<ValidationException>()),
      );
    });

    test('режим по услугам требует хотя бы одного лимита', () {
      expect(
        () => ClubCardPolicy.validateTariff(
          _tariff(visitLimitMode: ClubCardLimitMode.perService),
        ),
        throwsA(isA<ValidationException>()),
      );
      final normalized = ClubCardPolicy.validateTariff(
        _tariff(
          visitLimitMode: ClubCardLimitMode.perService,
          services: const [
            ClubCardTariffServiceInput(
              serviceId: 'service-1',
              usageLimitMode: ClubCardServiceLimitMode.limited,
              visitLimit: 8,
            ),
          ],
        ),
      );
      expect(normalized.services.single.visitLimit, 8);
    });

    test('услуги: пусто, дубли, лимит без режима', () {
      expect(
        () => ClubCardPolicy.validateTariff(_tariff(services: const [])),
        throwsA(isA<ValidationException>()),
      );
      expect(
        () => ClubCardPolicy.validateTariff(
          _tariff(
            services: const [
              ClubCardTariffServiceInput(
                serviceId: 'service-1',
                usageLimitMode: ClubCardServiceLimitMode.unlimited,
              ),
              ClubCardTariffServiceInput(
                serviceId: 'service-1',
                usageLimitMode: ClubCardServiceLimitMode.unlimited,
              ),
            ],
          ),
        ),
        throwsA(isA<ValidationException>()),
      );
      expect(
        () => ClubCardPolicy.validateTariff(
          _tariff(
            services: const [
              ClubCardTariffServiceInput(
                serviceId: 'service-1',
                usageLimitMode: ClubCardServiceLimitMode.limited,
              ),
            ],
          ),
        ),
        throwsA(isA<ValidationException>()),
      );
    });

    test('безлимитный тариф не принимает лимит услуги', () {
      expect(
        () => ClubCardPolicy.validateTariff(
          _tariff(
            services: const [
              ClubCardTariffServiceInput(
                serviceId: 'service-1',
                usageLimitMode: ClubCardServiceLimitMode.limited,
                visitLimit: 5,
              ),
            ],
          ),
        ),
        throwsA(isA<ValidationException>()),
      );
    });

    test('правила и окна заморозки проверяются', () {
      expect(
        () => ClubCardPolicy.validateTariff(
          _tariff(freezeMinDays: 10, freezeMaxDays: 5),
        ),
        throwsA(isA<ValidationException>()),
      );
      for (final window in const [
        ClubCardAccessWindow(weekday: 0, timeFrom: '09:00', timeTo: '10:00'),
        ClubCardAccessWindow(weekday: 1, timeFrom: '16:00', timeTo: '09:00'),
        ClubCardAccessWindow(weekday: 1, timeFrom: '9', timeTo: '10:00'),
      ]) {
        expect(
          () => ClubCardPolicy.validateTariff(_tariff(schedules: [window])),
          throwsA(isA<ValidationException>()),
        );
      }
    });

    test('выключенная заморозка обнуляет сроки', () {
      final normalized = ClubCardPolicy.validateTariff(
        _tariff(freezeAllowed: false, freezeMinDays: 0, freezeMaxDays: 0),
      );
      expect(normalized.freezeMinDays, 0);
      expect(normalized.freezeMaxDays, 0);
    });
  });

  group('ClubCardPolicy: операции', () {
    test('срок заморозки и понятные сообщения', () {
      expect(
        () => ClubCardPolicy.validateFreeze(
          allowed: false,
          minDays: 0,
          maxDays: 0,
          days: 7,
        ),
        throwsA(isA<ConflictException>()),
      );
      expect(
        () => ClubCardPolicy.validateFreeze(
          allowed: true,
          minDays: 7,
          maxDays: 30,
          days: 6,
        ),
        throwsA(isA<ValidationException>()),
      );
      ClubCardPolicy.validateFreeze(
        allowed: true,
        minDays: 7,
        maxDays: 30,
        days: 30,
      );
    });

    test('количество, оплата, причина и UUID', () {
      expect(ClubCardPolicy.validateQuantity(10), 10);
      expect(
        () => ClubCardPolicy.validateQuantity(0),
        throwsA(isA<ValidationException>()),
      );
      expect(
        ClubCardPolicy.validatePaymentSource(ServicePaymentSource.cash),
        ServicePaymentSource.cash,
      );
      expect(
        () =>
            ClubCardPolicy.validatePaymentSource(ServicePaymentSource.account),
        throwsA(isA<ValidationException>()),
      );
      expect(
        () => ClubCardPolicy.requireReason('no', 'закрытие'),
        throwsA(isA<ValidationException>()),
      );
      expect(
        ClubCardPolicy.requireReason('Долг клиента', 'закрытие'),
        'Долг клиента',
      );
      expect(
        ClubCardPolicy.isUuid('00000000-0000-0000-0000-000000000000'),
        isTrue,
      );
      expect(ClubCardPolicy.isUuid('not-a-uuid'), isFalse);
    });
  });
}
