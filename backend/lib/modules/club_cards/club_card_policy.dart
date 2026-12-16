import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/club_cards/club_card_inputs.dart';
import 'package:fitman_common/fitman_common.dart';

/// Чистые проверки клубных карт: без SQL и HTTP.
abstract final class ClubCardPolicy {
  static const int maxNameLength = 200;
  static const int maxDescriptionLength = 4000;
  static const int maxValidityDays = 3650;
  static const int maxVisitLimit = 100000;
  static const int maxFreezeDays = 365;
  static const int maxIssueQuantity = 10;
  static const Set<int> manualPaymentSources = {
    ServicePaymentSource.cash,
    ServicePaymentSource.terminal,
    ServicePaymentSource.sbp,
    ServicePaymentSource.transfer,
  };

  static final RegExp _uuidPattern = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-'
    r'[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  static bool isUuid(String value) => _uuidPattern.hasMatch(value.trim());

  /// Проверяет и нормализует тариф; возвращает очищенную копию.
  static ClubCardTariffInput validateTariff(ClubCardTariffInput input) {
    final name = input.name.trim();
    if (name.isEmpty) {
      throw const ValidationException('Укажите название вида карты');
    }
    if (name.length > maxNameLength) {
      throw const ValidationException(
        'Название вида карты — не более $maxNameLength символов',
      );
    }
    final description = input.description?.trim();
    if (description != null && description.length > maxDescriptionLength) {
      throw const ValidationException('Описание вида карты слишком длинное');
    }
    if (input.price < 0 || input.price > 100000000) {
      throw const ValidationException('Цена не может быть отрицательной');
    }
    if (input.validityDays < 1 || input.validityDays > maxValidityDays) {
      throw const ValidationException(
        'Срок действия — от 1 до $maxValidityDays дней',
      );
    }
    if (input.visitLimitMode < 0 || input.visitLimitMode > 2) {
      throw const ValidationException('Неизвестный режим лимита посещений');
    }
    final hasOverallLimit = input.visitLimitMode == ClubCardLimitMode.total;
    if (hasOverallLimit) {
      if (input.visitLimit == null ||
          input.visitLimit! < 1 ||
          input.visitLimit! > maxVisitLimit) {
        throw const ValidationException(
          'Для общего лимита укажите количество посещений',
        );
      }
    } else if (input.visitLimit != null) {
      throw const ValidationException(
        'Общий лимит указывается только в режиме общего лимита',
      );
    }

    final freezeMin = input.freezeAllowed ? input.freezeMinDays : 0;
    final freezeMax = input.freezeAllowed ? input.freezeMaxDays : 0;
    if (input.freezeAllowed) {
      if (freezeMin < 1 || freezeMax < freezeMin || freezeMax > maxFreezeDays) {
        throw const ValidationException(
          'Проверьте сроки заморозки: минимум от 1 дня, максимум не меньше '
          'минимума и не больше $maxFreezeDays дней',
        );
      }
    }

    if (input.services.isEmpty) {
      throw const ValidationException(
        'Добавьте хотя бы одну услугу, включённую в карту',
      );
    }
    final seenServices = <String>{};
    final services = <ClubCardTariffServiceInput>[];
    for (final service in input.services) {
      final serviceId = service.serviceId.trim();
      if (serviceId.isEmpty) {
        throw const ValidationException('Укажите услугу для включения в карту');
      }
      if (!seenServices.add(serviceId)) {
        throw const ValidationException('Услуга уже включена в карту');
      }
      if (service.usageLimitMode != ClubCardServiceLimitMode.unlimited &&
          service.usageLimitMode != ClubCardServiceLimitMode.limited) {
        throw const ValidationException('Неизвестный режим лимита услуги');
      }
      final limited =
          service.usageLimitMode == ClubCardServiceLimitMode.limited;
      if (limited) {
        if (service.visitLimit == null ||
            service.visitLimit! < 1 ||
            service.visitLimit! > maxVisitLimit) {
          throw const ValidationException(
            'Для ограниченной услуги укажите количество посещений',
          );
        }
      } else if (service.visitLimit != null) {
        throw const ValidationException(
          'У безлимитной услуги не должно быть лимита',
        );
      }
      if (input.visitLimitMode == ClubCardLimitMode.unlimited && limited) {
        throw const ValidationException(
          'В безлимитном тарифе услуги не могут иметь лимит',
        );
      }
      services.add(
        ClubCardTariffServiceInput(
          serviceId: serviceId,
          usageLimitMode: service.usageLimitMode,
          visitLimit: limited ? service.visitLimit : null,
        ),
      );
    }
    if (input.visitLimitMode == ClubCardLimitMode.perService &&
        !services.any(
          (service) =>
              service.usageLimitMode == ClubCardServiceLimitMode.limited,
        )) {
      throw const ValidationException(
        'В режиме «по услугам» задайте лимит хотя бы одной услуге',
      );
    }

    final seenSchedules = <String>{};
    final schedules = <ClubCardAccessWindow>[];
    for (final window in input.schedules) {
      if (window.weekday < 1 || window.weekday > 7) {
        throw const ValidationException('День недели должен быть от 1 до 7');
      }
      final from = ClubCardRules.parseTimeToMinutes(window.timeFrom);
      final to = ClubCardRules.parseTimeToMinutes(window.timeTo);
      if (from == null || to == null) {
        throw const ValidationException('Время окна доступа — в формате ЧЧ:ММ');
      }
      if (to <= from) {
        throw const ValidationException(
          'Окончание окна доступа должно быть позже начала',
        );
      }
      final key =
          '${window.weekday}|${window.timeFrom.trim()}|${window.timeTo.trim()}';
      if (!seenSchedules.add(key)) {
        throw const ValidationException('Окно доступа уже добавлено');
      }
      schedules.add(
        ClubCardAccessWindow(
          weekday: window.weekday,
          timeFrom: ClubCardRules.minutesToTime(from),
          timeTo: ClubCardRules.minutesToTime(to),
          isActive: window.isActive,
        ),
      );
    }

    return ClubCardTariffInput(
      name: name,
      description: description == null || description.isEmpty
          ? null
          : description,
      price: input.price,
      validityDays: input.validityDays,
      visitLimitMode: input.visitLimitMode,
      visitLimit: hasOverallLimit ? input.visitLimit : null,
      freezeAllowed: input.freezeAllowed,
      freezeMinDays: freezeMin,
      freezeMaxDays: freezeMax,
      isActive: input.isActive,
      services: services,
      schedules: schedules,
    );
  }

  /// Проверка срока заморозки с понятным сообщением для API.
  static void validateFreeze({
    required bool allowed,
    required int minDays,
    required int maxDays,
    required int days,
  }) {
    final error = ClubCardRules.validateFreeze(
      allowed: allowed,
      minDays: minDays,
      maxDays: maxDays,
      days: days,
    );
    switch (error) {
      case null:
        return;
      case ClubCardFreezeError.notAllowed:
        throw const ConflictException('Заморозка по этому тарифу запрещена');
      case ClubCardFreezeError.invalidDays:
        throw const ValidationException('Укажите срок заморозки в днях');
      case ClubCardFreezeError.tooShort:
        throw ValidationException('Минимальный срок заморозки — $minDays дн.');
      case ClubCardFreezeError.tooLong:
        throw ValidationException('Максимальный срок заморозки — $maxDays дн.');
    }
  }

  /// Проверка количества списания/возврата.
  static int validateQuantity(int quantity) {
    if (quantity < 1 || quantity > maxIssueQuantity) {
      throw const ValidationException('Количество — от 1 до $maxIssueQuantity');
    }
    return quantity;
  }

  /// Проверка ручного способа оплаты.
  static int validatePaymentSource(int source) {
    if (!manualPaymentSources.contains(source)) {
      throw const ValidationException(
        'Выберите способ оплаты: наличные, карта, СБП или перевод',
      );
    }
    return source;
  }

  /// Проверка причины блокировки/закрытия/архивации.
  static String requireReason(String? value, String action) {
    final reason = value?.trim() ?? '';
    if (reason.length < 3) {
      throw ValidationException('Укажите $action');
    }
    if (reason.length > 1000) {
      throw const ValidationException('Причина слишком длинная');
    }
    return reason;
  }
}
