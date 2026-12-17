import 'package:freezed_annotation/freezed_annotation.dart';

import 'club_card_tariff.model.dart';

part 'club_card.model.freezed.dart';
part 'club_card.model.g.dart';

/// Остаток по включённой в карту услуге.
@freezed
class ClientClubCardServiceBalance with _$ClientClubCardServiceBalance {
  const factory ClientClubCardServiceBalance({
    required String serviceId,
    required String serviceName,
    String? serviceTypeCode,
    String? serviceTypeTitle,
    required int usageLimitMode,
    int? visitLimit,
    required int usedCount,
    int? remainingVisits,
  }) = _ClientClubCardServiceBalance;

  factory ClientClubCardServiceBalance.fromJson(Map<String, dynamic> json) =>
      _$ClientClubCardServiceBalanceFromJson(json);
}

/// Заморозка карты.
@freezed
class ClientClubCardFreeze with _$ClientClubCardFreeze {
  const factory ClientClubCardFreeze({
    required String id,
    required DateTime startsAt,
    required DateTime endsAt,
    DateTime? actualEndsAt,
    required int days,
    String? reason,
    required int status,
  }) = _ClientClubCardFreeze;

  factory ClientClubCardFreeze.fromJson(Map<String, dynamic> json) =>
      _$ClientClubCardFreezeFromJson(json);
}

/// Запись журнала операций карты.
@freezed
class ClientClubCardOperation with _$ClientClubCardOperation {
  const factory ClientClubCardOperation({
    required String id,
    required int kind,
    String? serviceId,
    String? serviceName,
    required int quantity,
    int? days,
    double? amount,
    int? paymentSource,
    String? reason,
    required DateTime occurredAt,
    String? createdBy,
    String? createdByName,
  }) = _ClientClubCardOperation;

  factory ClientClubCardOperation.fromJson(Map<String, dynamic> json) =>
      _$ClientClubCardOperationFromJson(json);
}

/// Выпущенная карта клиента.
@freezed
class ClientClubCard with _$ClientClubCard {
  const factory ClientClubCard({
    required String id,
    required String clientId,
    required String clientName,
    required String tariffId,
    required String tariffName,
    required String cardNumber,
    required int status,
    required DateTime purchaseDate,
    DateTime? activationDate,
    DateTime? expiresAt,
    required double price,
    required int paymentStatus,
    int? paymentSource,
    required int visitLimitMode,
    int? visitLimit,
    int? remainingVisits,
    required bool freezeAllowed,
    required int freezeMinDays,
    required int freezeMaxDays,
    required int validityDays,
    String? blockedReason,
    DateTime? blockedAt,
    String? closedReason,
    DateTime? closedAt,
    DateTime? archivedAt,
    String? archivedBy,
    String? archivedReason,
    @Default(<ClientClubCardServiceBalance>[])
    List<ClientClubCardServiceBalance> services,
    @Default(<ClubCardAccessWindow>[]) List<ClubCardAccessWindow> schedules,
    ClientClubCardFreeze? activeFreeze,
    @Default(<ClientClubCardOperation>[])
    List<ClientClubCardOperation> operations,
    @Default(false) bool accessAllowed,
    @Default('') String accessReason,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) = _ClientClubCard;

  factory ClientClubCard.fromJson(Map<String, dynamic> json) =>
      _$ClientClubCardFromJson(json);
}
