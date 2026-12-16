import 'package:fitman_backend/logging/app_logger.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:postgres/postgres.dart';

/// Демонстрационные клубные карты: тарифы и выпущенные карты клиентов.
///
/// Сидер вызывается после пользователей и услуг: тарифы ссылаются на
/// существующий каталог `services`, а карты — на клиентов. Данные
/// вставляются напрямую, чтобы получить предсказуемые статусы, остатки
/// и историю операций без зависимости от текущего времени и часов
/// работы центра.
class ClubCardSeeder {
  ClubCardSeeder(this._connection);

  final Connection _connection;

  static const _serviceCodes = <String>[
    'GYM-01',
    'GROUP-01',
    'POOL-01',
    'GUEST-01',
    'PT-010',
    'MS-060',
    'SPA-090',
    'CS-060',
  ];

  static const _tariffs = <_TariffSeed>[
    _TariffSeed(
      name: 'Полный доступ',
      description:
          'Безлимитное посещение тренажёрного зала, групповых занятий '
          'и бассейна в течение года.',
      price: 36000,
      validityDays: 365,
      limitMode: ClubCardLimitMode.unlimited,
      freezeAllowed: true,
      freezeMinDays: 14,
      freezeMaxDays: 60,
      services: [
        _ServiceSeed(code: 'GYM-01'),
        _ServiceSeed(code: 'GROUP-01'),
        _ServiceSeed(code: 'POOL-01'),
      ],
    ),
    _TariffSeed(
      name: 'Дневной формат',
      description:
          'Посещение в будни до 16:00: тренажёрный зал, групповые занятия, '
          'бассейн и гостевые визиты. Всего 120 посещений.',
      price: 18000,
      validityDays: 180,
      limitMode: ClubCardLimitMode.total,
      visitLimit: 120,
      freezeAllowed: true,
      freezeMinDays: 7,
      freezeMaxDays: 30,
      services: [
        _ServiceSeed(code: 'GYM-01'),
        _ServiceSeed(code: 'GROUP-01'),
        _ServiceSeed(code: 'POOL-01'),
        _ServiceSeed(code: 'GUEST-01'),
      ],
      windows: [
        _WindowSeed(weekday: 1, from: '09:00', to: '16:00'),
        _WindowSeed(weekday: 2, from: '09:00', to: '16:00'),
        _WindowSeed(weekday: 3, from: '09:00', to: '16:00'),
        _WindowSeed(weekday: 4, from: '09:00', to: '16:00'),
        _WindowSeed(weekday: 5, from: '09:00', to: '16:00'),
      ],
    ),
    _TariffSeed(
      name: 'Премиум',
      description:
          'Безлимитный клубный доступ, персональные тренировки и '
          'студийные процедуры с индивидуальными лимитами.',
      price: 60000,
      validityDays: 365,
      limitMode: ClubCardLimitMode.perService,
      freezeAllowed: true,
      freezeMinDays: 14,
      freezeMaxDays: 60,
      services: [
        _ServiceSeed(code: 'GYM-01'),
        _ServiceSeed(code: 'GROUP-01'),
        _ServiceSeed(code: 'POOL-01'),
        _ServiceSeed(code: 'PT-010', visitLimit: 10),
        _ServiceSeed(code: 'GUEST-01', visitLimit: 4),
        _ServiceSeed(code: 'MS-060', visitLimit: 2),
        _ServiceSeed(code: 'SPA-090', visitLimit: 2),
        _ServiceSeed(code: 'CS-060', visitLimit: 1),
      ],
    ),
    _TariffSeed(
      name: 'Старт',
      description:
          'Пробный абонемент на 4 посещения тренажёрного зала, групповых '
          'занятий, бассейна или гостевых визитов.',
      price: 4000,
      validityDays: 30,
      limitMode: ClubCardLimitMode.total,
      visitLimit: 4,
      freezeAllowed: false,
      freezeMinDays: 0,
      freezeMaxDays: 0,
      services: [
        _ServiceSeed(code: 'GYM-01'),
        _ServiceSeed(code: 'GROUP-01'),
        _ServiceSeed(code: 'POOL-01'),
        _ServiceSeed(code: 'GUEST-01'),
      ],
    ),
  ];

  /// Создаёт тарифы и до 7 демонстрационных карт для переданных клиентов.
  ///
  /// Первый клиент получает активную карту «Полный доступ», следующие —
  /// карты с разными статусами, оплатой, остатками и историей.
  Future<void> seedCards({
    required List<String> clientIds,
    required String createdBy,
  }) async {
    if (clientIds.isEmpty) return;

    final serviceIds = await _serviceIds();
    final tariffIds = <String, String>{};
    for (final spec in _tariffs) {
      tariffIds[spec.name] = await _insertTariff(spec, serviceIds, createdBy);
    }

    final now = DateTime.now().toUtc();
    final seededClients = clientIds.take(7).toList();
    var cardsCreated = 0;

    // 0. Активная карта «Полный доступ» с двумя списаниями.
    if (seededClients.isNotEmpty) {
      final tariff = _tariffByName('Полный доступ');
      final purchase = now.subtract(const Duration(days: 45));
      await _insertCard(
        clientId: seededClients[0],
        tariff: tariff,
        tariffId: tariffIds[tariff.name]!,
        serviceIds: serviceIds,
        createdBy: createdBy,
        status: ClubCardStatus.active,
        purchaseDate: purchase,
        activationDate: purchase,
        expiresAt: purchase.add(Duration(days: tariff.validityDays)),
        paymentStatus: ServicePaymentStatus.paid,
        paymentSource: ServicePaymentSource.cash,
        consumes: [
          _ConsumeSeed(
            serviceCode: 'GYM-01',
            quantity: 1,
            occurredAt: now.subtract(const Duration(days: 30)),
            reason: 'Посещение тренажёрного зала',
          ),
          _ConsumeSeed(
            serviceCode: 'GYM-01',
            quantity: 1,
            occurredAt: now.subtract(const Duration(days: 10)),
            reason: 'Посещение тренажёрного зала',
          ),
        ],
      );
      cardsCreated++;
    }

    // 1. Активная карта с долгом по оплате.
    if (seededClients.length > 1) {
      final tariff = _tariffByName('Полный доступ');
      final purchase = now.subtract(const Duration(days: 10));
      await _insertCard(
        clientId: seededClients[1],
        tariff: tariff,
        tariffId: tariffIds[tariff.name]!,
        serviceIds: serviceIds,
        createdBy: createdBy,
        status: ClubCardStatus.active,
        purchaseDate: purchase,
        activationDate: purchase,
        expiresAt: purchase.add(Duration(days: tariff.validityDays)),
        paymentStatus: ServicePaymentStatus.debt,
        paymentSource: null,
      );
      cardsCreated++;
    }

    // 2. Замороженная карта «Дневной формат» с историей посещений.
    if (seededClients.length > 2) {
      final tariff = _tariffByName('Дневной формат');
      final purchase = now.subtract(const Duration(days: 25));
      final freezeStart = now.subtract(const Duration(days: 2));
      await _insertCard(
        clientId: seededClients[2],
        tariff: tariff,
        tariffId: tariffIds[tariff.name]!,
        serviceIds: serviceIds,
        createdBy: createdBy,
        status: ClubCardStatus.frozen,
        purchaseDate: purchase,
        activationDate: purchase,
        expiresAt: purchase.add(Duration(days: tariff.validityDays)),
        paymentStatus: ServicePaymentStatus.paid,
        paymentSource: ServicePaymentSource.terminal,
        consumes: [
          _ConsumeSeed(
            serviceCode: 'GROUP-01',
            quantity: 1,
            occurredAt: now.subtract(const Duration(days: 20)),
            reason: 'Групповое занятие',
          ),
          _ConsumeSeed(
            serviceCode: 'GYM-01',
            quantity: 1,
            occurredAt: now.subtract(const Duration(days: 15)),
            reason: 'Посещение тренажёрного зала',
          ),
        ],
        freeze: _FreezeSeed(
          startsAt: freezeStart,
          endsAt: freezeStart.add(const Duration(days: 14)),
          days: 14,
          reason: 'Отпуск',
        ),
      );
      cardsCreated++;
    }

    // 3. Активная карта «Премиум» с лимитами по услугам.
    if (seededClients.length > 3) {
      final tariff = _tariffByName('Премиум');
      final purchase = now.subtract(const Duration(days: 60));
      await _insertCard(
        clientId: seededClients[3],
        tariff: tariff,
        tariffId: tariffIds[tariff.name]!,
        serviceIds: serviceIds,
        createdBy: createdBy,
        status: ClubCardStatus.active,
        purchaseDate: purchase,
        activationDate: purchase,
        expiresAt: purchase.add(Duration(days: tariff.validityDays)),
        paymentStatus: ServicePaymentStatus.paid,
        paymentSource: ServicePaymentSource.sbp,
        consumes: [
          _ConsumeSeed(
            serviceCode: 'PT-010',
            quantity: 2,
            occurredAt: now.subtract(const Duration(days: 50)),
            reason: 'Персональные тренировки',
          ),
          _ConsumeSeed(
            serviceCode: 'MS-060',
            quantity: 1,
            occurredAt: now.subtract(const Duration(days: 45)),
            reason: 'Массаж',
          ),
          _ConsumeSeed(
            serviceCode: 'SPA-090',
            quantity: 1,
            occurredAt: now.subtract(const Duration(days: 35)),
            reason: 'СПА-программа',
          ),
          _ConsumeSeed(
            serviceCode: 'GROUP-01',
            quantity: 3,
            occurredAt: now.subtract(const Duration(days: 30)),
            reason: 'Групповые занятия',
          ),
          _ConsumeSeed(
            serviceCode: 'GYM-01',
            quantity: 4,
            occurredAt: now.subtract(const Duration(days: 25)),
            reason: 'Посещение тренажёрного зала',
          ),
        ],
      );
      cardsCreated++;
    }

    // 4. Проданная, но ещё не активированная карта «Дневной формат».
    if (seededClients.length > 4) {
      final tariff = _tariffByName('Дневной формат');
      final purchase = now.subtract(const Duration(days: 3));
      await _insertCard(
        clientId: seededClients[4],
        tariff: tariff,
        tariffId: tariffIds[tariff.name]!,
        serviceIds: serviceIds,
        createdBy: createdBy,
        status: ClubCardStatus.sold,
        purchaseDate: purchase,
        activationDate: null,
        expiresAt: null,
        paymentStatus: ServicePaymentStatus.paid,
        paymentSource: ServicePaymentSource.cash,
      );
      cardsCreated++;
    }

    // 5. Истёкшая карта «Полный доступ».
    if (seededClients.length > 5) {
      final tariff = _tariffByName('Полный доступ');
      final purchase = now.subtract(const Duration(days: 400));
      await _insertCard(
        clientId: seededClients[5],
        tariff: tariff,
        tariffId: tariffIds[tariff.name]!,
        serviceIds: serviceIds,
        createdBy: createdBy,
        status: ClubCardStatus.expired,
        purchaseDate: purchase,
        activationDate: purchase,
        expiresAt: purchase.add(Duration(days: tariff.validityDays)),
        paymentStatus: ServicePaymentStatus.paid,
        paymentSource: ServicePaymentSource.cash,
      );
      cardsCreated++;
    }

    // 6. Исчерпанная карта «Старт»: все 4 посещения списаны.
    if (seededClients.length > 6) {
      final tariff = _tariffByName('Старт');
      final purchase = now.subtract(const Duration(days: 20));
      await _insertCard(
        clientId: seededClients[6],
        tariff: tariff,
        tariffId: tariffIds[tariff.name]!,
        serviceIds: serviceIds,
        createdBy: createdBy,
        status: ClubCardStatus.exhausted,
        purchaseDate: purchase,
        activationDate: purchase,
        expiresAt: purchase.add(Duration(days: tariff.validityDays)),
        paymentStatus: ServicePaymentStatus.paid,
        paymentSource: ServicePaymentSource.cash,
        consumes: [
          _ConsumeSeed(
            serviceCode: 'GYM-01',
            quantity: 2,
            occurredAt: now.subtract(const Duration(days: 18)),
            reason: 'Посещение тренажёрного зала',
          ),
          _ConsumeSeed(
            serviceCode: 'GROUP-01',
            quantity: 1,
            occurredAt: now.subtract(const Duration(days: 15)),
            reason: 'Групповое занятие',
          ),
          _ConsumeSeed(
            serviceCode: 'POOL-01',
            quantity: 1,
            occurredAt: now.subtract(const Duration(days: 8)),
            reason: 'Посещение бассейна',
          ),
        ],
      );
      cardsCreated++;
    }

    appLog.info(
      '   🎫 Created ${_tariffs.length} club card tariffs and '
      '$cardsCreated cards for ${seededClients.length} clients',
    );
  }

  _TariffSeed _tariffByName(String name) {
    for (final tariff in _tariffs) {
      if (tariff.name == name) return tariff;
    }
    throw StateError('Демо-тариф "$name" не найден');
  }

  Future<Map<String, String>> _serviceIds() async {
    final result = await _connection.execute(
      Sql.named('''
        SELECT code, id FROM services
         WHERE code = ANY(CAST(@codes AS text[]))
      '''),
      parameters: {'codes': '{${_serviceCodes.join(',')}}'},
    );
    final ids = {
      for (final row in result) row[0].toString(): row[1].toString(),
    };
    final missing = [
      for (final code in _serviceCodes)
        if (!ids.containsKey(code)) code,
    ];
    if (missing.isNotEmpty) {
      throw StateError(
        'Для клубных карт не найдены услуги: ${missing.join(', ')}. '
        'Сначала выполните сид услуг.',
      );
    }
    return ids;
  }

  Future<String> _insertTariff(
    _TariffSeed spec,
    Map<String, String> serviceIds,
    String createdBy,
  ) async {
    final result = await _connection.execute(
      Sql.named('''
        INSERT INTO club_card_tariffs (
          name, description, price, validity_days, visit_limit_mode,
          visit_limit, freeze_allowed, freeze_min_days, freeze_max_days,
          is_active, created_by, updated_by
        ) VALUES (
          @name, @description, @price, @validityDays, @limitMode,
          @visitLimit, @freezeAllowed, @freezeMinDays, @freezeMaxDays,
          true, CAST(@createdBy AS uuid), CAST(@createdBy AS uuid)
        )
        RETURNING id
      '''),
      parameters: {
        'name': spec.name,
        'description': spec.description,
        'price': spec.price,
        'validityDays': spec.validityDays,
        'limitMode': spec.limitMode,
        'visitLimit': spec.visitLimit,
        'freezeAllowed': spec.freezeAllowed,
        'freezeMinDays': spec.freezeMinDays,
        'freezeMaxDays': spec.freezeMaxDays,
        'createdBy': createdBy,
      },
    );
    final tariffId = result.first[0].toString();

    for (var i = 0; i < spec.services.length; i++) {
      final service = spec.services[i];
      await _connection.execute(
        Sql.named('''
          INSERT INTO club_card_tariff_services (
            tariff_id, service_id, usage_limit_mode, visit_limit, sort_order,
            created_by, updated_by
          ) VALUES (
            CAST(@tariffId AS uuid), CAST(@serviceId AS uuid),
            @usageLimitMode, @visitLimit, @sortOrder,
            CAST(@createdBy AS uuid), CAST(@createdBy AS uuid)
          )
        '''),
        parameters: {
          'tariffId': tariffId,
          'serviceId': serviceIds[service.code],
          'usageLimitMode': service.visitLimit == null
              ? ClubCardServiceLimitMode.unlimited
              : ClubCardServiceLimitMode.limited,
          'visitLimit': service.visitLimit,
          'sortOrder': i,
          'createdBy': createdBy,
        },
      );
    }
    for (final window in spec.windows) {
      await _connection.execute(
        Sql.named('''
          INSERT INTO club_card_tariff_schedules (
            tariff_id, weekday, time_from, time_to, is_active,
            created_by, updated_by
          ) VALUES (
            CAST(@tariffId AS uuid), @weekday, CAST(@timeFrom AS time),
            CAST(@timeTo AS time), true,
            CAST(@createdBy AS uuid), CAST(@createdBy AS uuid)
          )
        '''),
        parameters: {
          'tariffId': tariffId,
          'weekday': window.weekday,
          'timeFrom': window.from,
          'timeTo': window.to,
          'createdBy': createdBy,
        },
      );
    }
    return tariffId;
  }

  Future<void> _insertCard({
    required String clientId,
    required _TariffSeed tariff,
    required String tariffId,
    required Map<String, String> serviceIds,
    required String createdBy,
    required int status,
    required DateTime purchaseDate,
    required DateTime? activationDate,
    required DateTime? expiresAt,
    required int paymentStatus,
    required int? paymentSource,
    List<_ConsumeSeed> consumes = const [],
    _FreezeSeed? freeze,
  }) async {
    final result = await _connection.execute(
      Sql.named('''
        INSERT INTO client_club_cards (
          client_id, tariff_id, tariff_name, status, purchase_date,
          activation_date, expires_at, price, payment_status, payment_source,
          visit_limit_mode, visit_limit, freeze_allowed, freeze_min_days,
          freeze_max_days, validity_days, created_by, updated_by
        ) VALUES (
          CAST(@clientId AS uuid), CAST(@tariffId AS uuid), @tariffName,
          @status, @purchaseDate, @activationDate, @expiresAt, @price,
          @paymentStatus, @paymentSource, @visitLimitMode, @visitLimit,
          @freezeAllowed, @freezeMinDays, @freezeMaxDays, @validityDays,
          CAST(@createdBy AS uuid), CAST(@createdBy AS uuid)
        )
        RETURNING id
      '''),
      parameters: {
        'clientId': clientId,
        'tariffId': tariffId,
        'tariffName': tariff.name,
        'status': status,
        'purchaseDate': purchaseDate,
        'activationDate': activationDate,
        'expiresAt': expiresAt,
        'price': tariff.price,
        'paymentStatus': paymentStatus,
        'paymentSource': paymentSource,
        'visitLimitMode': tariff.limitMode,
        'visitLimit': tariff.visitLimit,
        'freezeAllowed': tariff.freezeAllowed,
        'freezeMinDays': tariff.freezeMinDays,
        'freezeMaxDays': tariff.freezeMaxDays,
        'validityDays': tariff.validityDays,
        'createdBy': createdBy,
      },
    );
    final cardId = result.first[0].toString();

    for (var i = 0; i < tariff.services.length; i++) {
      final service = tariff.services[i];
      await _connection.execute(
        Sql.named('''
          INSERT INTO client_club_card_services (
            card_id, service_id, usage_limit_mode, visit_limit, sort_order,
            created_by, updated_by
          ) VALUES (
            CAST(@cardId AS uuid), CAST(@serviceId AS uuid),
            @usageLimitMode, @visitLimit, @sortOrder,
            CAST(@createdBy AS uuid), CAST(@createdBy AS uuid)
          )
        '''),
        parameters: {
          'cardId': cardId,
          'serviceId': serviceIds[service.code],
          'usageLimitMode': service.visitLimit == null
              ? ClubCardServiceLimitMode.unlimited
              : ClubCardServiceLimitMode.limited,
          'visitLimit': service.visitLimit,
          'sortOrder': i,
          'createdBy': createdBy,
        },
      );
    }
    for (final window in tariff.windows) {
      await _connection.execute(
        Sql.named('''
          INSERT INTO client_club_card_schedules (
            card_id, weekday, time_from, time_to, is_active,
            created_by, updated_by
          ) VALUES (
            CAST(@cardId AS uuid), @weekday, CAST(@timeFrom AS time),
            CAST(@timeTo AS time), true,
            CAST(@createdBy AS uuid), CAST(@createdBy AS uuid)
          )
        '''),
        parameters: {
          'cardId': cardId,
          'weekday': window.weekday,
          'timeFrom': window.from,
          'timeTo': window.to,
          'createdBy': createdBy,
        },
      );
    }

    // Продажа и оплата при продаже.
    await _insertOperation(
      cardId: cardId,
      kind: ClubCardOperationKind.sale,
      amount: tariff.price.toDouble(),
      paymentSource: paymentStatus == ServicePaymentStatus.paid
          ? paymentSource
          : null,
      reason: 'Продажа клубной карты',
      occurredAt: purchaseDate,
      createdBy: createdBy,
    );
    if (paymentStatus == ServicePaymentStatus.paid &&
        paymentSource != null &&
        tariff.price > 0) {
      await _insertOperation(
        cardId: cardId,
        kind: ClubCardOperationKind.payment,
        amount: tariff.price.toDouble(),
        paymentSource: paymentSource,
        reason: 'Оплата при продаже',
        occurredAt: purchaseDate,
        createdBy: createdBy,
      );
    }
    if (activationDate != null) {
      await _insertOperation(
        cardId: cardId,
        kind: ClubCardOperationKind.activation,
        reason: 'Активация клубной карты',
        occurredAt: activationDate,
        createdBy: createdBy,
      );
    }

    for (final consume in consumes) {
      await _insertOperation(
        cardId: cardId,
        kind: ClubCardOperationKind.consume,
        serviceId: serviceIds[consume.serviceCode],
        quantity: consume.quantity,
        reason: consume.reason,
        occurredAt: consume.occurredAt,
        createdBy: createdBy,
      );
    }

    if (freeze != null) {
      await _connection.execute(
        Sql.named('''
          INSERT INTO client_club_card_freezes (
            card_id, starts_at, ends_at, days, reason, status,
            created_by, updated_by
          ) VALUES (
            CAST(@cardId AS uuid), @startsAt, @endsAt, @days, @reason, 1,
            CAST(@createdBy AS uuid), CAST(@createdBy AS uuid)
          )
        '''),
        parameters: {
          'cardId': cardId,
          'startsAt': freeze.startsAt,
          'endsAt': freeze.endsAt,
          'days': freeze.days,
          'reason': freeze.reason,
          'createdBy': createdBy,
        },
      );
      await _insertOperation(
        cardId: cardId,
        kind: ClubCardOperationKind.freeze,
        days: freeze.days,
        reason: freeze.reason,
        occurredAt: freeze.startsAt,
        createdBy: createdBy,
      );
    }
  }

  Future<void> _insertOperation({
    required String cardId,
    required int kind,
    String? serviceId,
    int quantity = 0,
    int? days,
    double? amount,
    int? paymentSource,
    String? reason,
    required DateTime occurredAt,
    required String createdBy,
  }) async {
    await _connection.execute(
      Sql.named('''
        INSERT INTO client_club_card_operations (
          card_id, kind, service_id, quantity, days, amount, payment_source,
          reason, occurred_at, created_by
        ) VALUES (
          CAST(@cardId AS uuid), @kind, CAST(@serviceId AS uuid),
          @quantity, @days, @amount, @paymentSource, @reason, @occurredAt,
          CAST(@createdBy AS uuid)
        )
      '''),
      parameters: {
        'cardId': cardId,
        'kind': kind,
        'serviceId': serviceId,
        'quantity': quantity,
        'days': days,
        'amount': amount,
        'paymentSource': paymentSource,
        'reason': reason,
        'occurredAt': occurredAt,
        'createdBy': createdBy,
      },
    );
  }
}

class _TariffSeed {
  const _TariffSeed({
    required this.name,
    required this.description,
    required this.price,
    required this.validityDays,
    required this.limitMode,
    this.visitLimit,
    required this.freezeAllowed,
    required this.freezeMinDays,
    required this.freezeMaxDays,
    required this.services,
    this.windows = const [],
  });

  final String name;
  final String description;
  final int price;
  final int validityDays;
  final int limitMode;
  final int? visitLimit;
  final bool freezeAllowed;
  final int freezeMinDays;
  final int freezeMaxDays;
  final List<_ServiceSeed> services;
  final List<_WindowSeed> windows;
}

class _ServiceSeed {
  const _ServiceSeed({required this.code, this.visitLimit});

  final String code;
  final int? visitLimit;
}

class _WindowSeed {
  const _WindowSeed({
    required this.weekday,
    required this.from,
    required this.to,
  });

  final int weekday;
  final String from;
  final String to;
}

class _ConsumeSeed {
  const _ConsumeSeed({
    required this.serviceCode,
    required this.quantity,
    required this.occurredAt,
    required this.reason,
  });

  final String serviceCode;
  final int quantity;
  final DateTime occurredAt;
  final String reason;
}

class _FreezeSeed {
  const _FreezeSeed({
    required this.startsAt,
    required this.endsAt,
    required this.days,
    required this.reason,
  });

  final DateTime startsAt;
  final DateTime endsAt;
  final int days;
  final String reason;
}
