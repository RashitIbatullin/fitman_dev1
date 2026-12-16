import 'package:freezed_annotation/freezed_annotation.dart';

part 'club_card_tariff.model.freezed.dart';
part 'club_card_tariff.model.g.dart';

/// Включённая в тариф услуга и её лимит.
///
/// Каталог услуг не дублируется: хранится только ссылка на `services` и
/// снимок лимита. Название и тип услуги приходят в ответе для отображения.
@freezed
class ClubCardIncludedService with _$ClubCardIncludedService {
  const factory ClubCardIncludedService({
    required String serviceId,
    required String serviceName,
    String? serviceTypeCode,
    String? serviceTypeTitle,
    required int usageLimitMode,
    int? visitLimit,
  }) = _ClubCardIncludedService;

  factory ClubCardIncludedService.fromJson(Map<String, dynamic> json) =>
      _$ClubCardIncludedServiceFromJson(json);
}

/// Временное окно доступа: день недели (1 — понедельник … 7 — воскресенье)
/// и интервал в часовом поясе центра.
@freezed
class ClubCardAccessWindow with _$ClubCardAccessWindow {
  const factory ClubCardAccessWindow({
    String? id,
    required int weekday,
    required String timeFrom,
    required String timeTo,
    @Default(true) bool isActive,
  }) = _ClubCardAccessWindow;

  factory ClubCardAccessWindow.fromJson(Map<String, dynamic> json) =>
      _$ClubCardAccessWindowFromJson(json);
}

/// Вид (тариф) клубной карты.
@freezed
class ClubCardTariff with _$ClubCardTariff {
  const factory ClubCardTariff({
    required String id,
    required String name,
    String? description,
    required double price,
    required int validityDays,
    required int visitLimitMode,
    int? visitLimit,
    required bool freezeAllowed,
    required int freezeMinDays,
    required int freezeMaxDays,
    required bool isActive,
    DateTime? archivedAt,
    String? archivedBy,
    String? archivedReason,
    @Default(<ClubCardIncludedService>[])
    List<ClubCardIncludedService> services,
    @Default(<ClubCardAccessWindow>[]) List<ClubCardAccessWindow> schedules,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) = _ClubCardTariff;

  factory ClubCardTariff.fromJson(Map<String, dynamic> json) =>
      _$ClubCardTariffFromJson(json);
}
