import 'package:freezed_annotation/freezed_annotation.dart';

part 'club_card_qr.model.freezed.dart';
part 'club_card_qr.model.g.dart';

/// Подписанный QR-токен карты и состояние доступа на момент выдачи.
@freezed
class ClubCardQrToken with _$ClubCardQrToken {
  const factory ClubCardQrToken({
    required String cardId,
    required String token,
    required DateTime issuedAt,
    required DateTime expiresAt,
    required bool accessAllowed,
    required String accessReason,
  }) = _ClubCardQrToken;

  factory ClubCardQrToken.fromJson(Map<String, dynamic> json) =>
      _$ClubCardQrTokenFromJson(json);
}

/// Результат проверки QR-токена для будущей интеграции со СКУД.
@freezed
class ClubCardQrValidation with _$ClubCardQrValidation {
  const factory ClubCardQrValidation({
    required bool valid,
    required String reason,
    String? cardId,
    String? cardNumber,
    String? clientId,
    String? clientName,
    int? status,
    DateTime? expiresAt,
  }) = _ClubCardQrValidation;

  factory ClubCardQrValidation.fromJson(Map<String, dynamic> json) =>
      _$ClubCardQrValidationFromJson(json);
}
