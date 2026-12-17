import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_common/fitman_common.dart';

/// Входные данные позиции тарифа.
class ClubCardTariffServiceInput {
  const ClubCardTariffServiceInput({
    required this.serviceId,
    required this.usageLimitMode,
    this.visitLimit,
  });

  final String serviceId;
  final int usageLimitMode;
  final int? visitLimit;

  factory ClubCardTariffServiceInput.fromJson(Map<String, dynamic> json) {
    return ClubCardTariffServiceInput(
      serviceId: json['serviceId']?.toString() ?? '',
      usageLimitMode: ClubCardInputParser.integer(
        json['usageLimitMode'],
        'usageLimitMode',
        fallback: ClubCardServiceLimitMode.unlimited,
      ),
      visitLimit: ClubCardInputParser.optionalInteger(
        json['visitLimit'],
        'visitLimit',
      ),
    );
  }
}

/// Входные данные создания и изменения тарифа.
class ClubCardTariffInput {
  const ClubCardTariffInput({
    required this.name,
    this.description,
    required this.price,
    required this.validityDays,
    required this.visitLimitMode,
    this.visitLimit,
    required this.freezeAllowed,
    required this.freezeMinDays,
    required this.freezeMaxDays,
    required this.isActive,
    required this.services,
    required this.schedules,
  });

  final String name;
  final String? description;
  final double price;
  final int validityDays;
  final int visitLimitMode;
  final int? visitLimit;
  final bool freezeAllowed;
  final int freezeMinDays;
  final int freezeMaxDays;
  final bool isActive;
  final List<ClubCardTariffServiceInput> services;
  final List<ClubCardAccessWindow> schedules;

  factory ClubCardTariffInput.fromJson(Map<String, dynamic> json) {
    final rawServices = json['services'];
    final rawSchedules = json['schedules'];
    return ClubCardTariffInput(
      name: json['name']?.toString() ?? '',
      description: json['description']?.toString(),
      price: ClubCardInputParser.decimal(json['price'], 'price', fallback: 0),
      validityDays: ClubCardInputParser.integer(
        json['validityDays'],
        'validityDays',
        fallback: 0,
      ),
      visitLimitMode: ClubCardInputParser.integer(
        json['visitLimitMode'],
        'visitLimitMode',
        fallback: ClubCardLimitMode.unlimited,
      ),
      visitLimit: ClubCardInputParser.optionalInteger(
        json['visitLimit'],
        'visitLimit',
      ),
      freezeAllowed: json['freezeAllowed'] == true,
      freezeMinDays: ClubCardInputParser.integer(
        json['freezeMinDays'],
        'freezeMinDays',
        fallback: 0,
      ),
      freezeMaxDays: ClubCardInputParser.integer(
        json['freezeMaxDays'],
        'freezeMaxDays',
        fallback: 0,
      ),
      isActive: json['isActive'] != false,
      services: [
        if (rawServices is List)
          for (final item in rawServices)
            if (item is Map)
              ClubCardTariffServiceInput.fromJson(item.cast<String, dynamic>()),
      ],
      schedules: [
        if (rawSchedules is List)
          for (final item in rawSchedules)
            if (item is Map)
              ClubCardAccessWindow(
                weekday: ClubCardInputParser.integer(
                  item['weekday'],
                  'weekday',
                  fallback: 0,
                ),
                timeFrom:
                    (item['timeFrom'] ?? item['time_from'])?.toString() ?? '',
                timeTo: (item['timeTo'] ?? item['time_to'])?.toString() ?? '',
                isActive:
                    item['isActive'] != false && item['is_active'] != false,
              ),
      ],
    );
  }
}

/// Входные данные выпуска карты.
class ClubCardIssueInput {
  const ClubCardIssueInput({
    required this.clientId,
    required this.tariffId,
    required this.activate,
    this.paymentSource,
    this.documentNumber,
  });

  final String clientId;
  final String tariffId;
  final bool activate;
  final int? paymentSource;
  final String? documentNumber;

  factory ClubCardIssueInput.fromJson(Map<String, dynamic> json) {
    return ClubCardIssueInput(
      clientId: json['clientId']?.toString() ?? '',
      tariffId: json['tariffId']?.toString() ?? '',
      activate: json['activate'] == true,
      paymentSource: ClubCardInputParser.optionalInteger(
        json['paymentSource'],
        'paymentSource',
      ),
      documentNumber: json['documentNumber']?.toString(),
    );
  }
}

/// Разбор JSON-полей без `dynamic` в доменных классах.
abstract final class ClubCardInputParser {
  static int integer(Object? value, String field, {required int fallback}) {
    if (value == null) return fallback;
    if (value is int) return value;
    if (value is num) return value.toInt();
    final parsed = int.tryParse(value.toString());
    if (parsed == null) {
      throw ValidationException('Поле $field должно быть целым числом');
    }
    return parsed;
  }

  static int? optionalInteger(Object? value, String field) {
    if (value == null || (value is String && value.trim().isEmpty)) {
      return null;
    }
    if (value is int) return value;
    if (value is num) return value.toInt();
    final parsed = int.tryParse(value.toString());
    if (parsed == null) {
      throw ValidationException('Поле $field должно быть целым числом');
    }
    return parsed;
  }

  static double decimal(
    Object? value,
    String field, {
    required double fallback,
  }) {
    if (value == null) return fallback;
    if (value is num) return value.toDouble();
    final parsed = double.tryParse(value.toString().replaceAll(',', '.'));
    if (parsed == null) {
      throw ValidationException('Поле $field должно быть числом');
    }
    return parsed;
  }
}
