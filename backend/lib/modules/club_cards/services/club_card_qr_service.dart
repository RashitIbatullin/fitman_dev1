import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:fitman_backend/config/app_config.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/club_cards/repositories/club_card_repository.dart';
import 'package:fitman_backend/modules/club_cards/services/club_card_access_service.dart';
import 'package:fitman_common/fitman_common.dart';

enum ClubCardQrFailure { malformed, badSignature, expired }

/// Проверенные данные QR-токена.
class ClubCardQrPayload {
  const ClubCardQrPayload({
    required this.cardId,
    required this.version,
    required this.issuedAt,
    required this.expiresAt,
  });

  final String cardId;
  final int version;
  final DateTime issuedAt;
  final DateTime expiresAt;
}

/// Подпись и разбор QR-токена без обращения к БД.
class ClubCardQrCodec {
  ClubCardQrCodec(
    String secret, {
    this.tokenLifetime = const Duration(minutes: 5),
  }) : _key = Hmac(sha256, utf8.encode('club-card-qr:$secret'));

  static const String _prefix = 'cc1';

  final Hmac _key;
  final Duration tokenLifetime;

  /// Выпускает подписанный токен.
  String issue({required String cardId, required int version, DateTime? now}) {
    final issuedAt = (now ?? DateTime.now()).toUtc();
    final expiresAt = issuedAt.add(tokenLifetime);
    final payload = {
      'c': cardId,
      'v': version,
      'i': issuedAt.millisecondsSinceEpoch ~/ 1000,
      'e': expiresAt.millisecondsSinceEpoch ~/ 1000,
    };
    final encoded = _b64(jsonEncode(payload));
    final signature = _sign('$_prefix.$encoded');
    return '$_prefix.$encoded.$signature';
  }

  /// Проверяет формат, подпись и срок действия токена.
  ({ClubCardQrPayload? payload, ClubCardQrFailure? failure}) decode(
    String token, {
    DateTime? now,
  }) {
    final parts = token.trim().split('.');
    if (parts.length != 3 || parts[0] != _prefix) {
      return (payload: null, failure: ClubCardQrFailure.malformed);
    }
    final expected = _sign('${parts[0]}.${parts[1]}');
    if (!_constantTimeEquals(expected, parts[2])) {
      return (payload: null, failure: ClubCardQrFailure.badSignature);
    }
    try {
      final decoded = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
      );
      if (decoded is! Map<String, dynamic>) {
        return (payload: null, failure: ClubCardQrFailure.malformed);
      }
      final cardId = decoded['c']?.toString() ?? '';
      final version = (decoded['v'] as num?)?.toInt();
      final issued = (decoded['i'] as num?)?.toInt();
      final expires = (decoded['e'] as num?)?.toInt();
      if (cardId.isEmpty ||
          version == null ||
          issued == null ||
          expires == null) {
        return (payload: null, failure: ClubCardQrFailure.malformed);
      }
      final issuedAt = DateTime.fromMillisecondsSinceEpoch(
        issued * 1000,
        isUtc: true,
      );
      final expiresAt = DateTime.fromMillisecondsSinceEpoch(
        expires * 1000,
        isUtc: true,
      );
      final current = (now ?? DateTime.now()).toUtc();
      if (!expiresAt.isAfter(current)) {
        return (payload: null, failure: ClubCardQrFailure.expired);
      }
      return (
        payload: ClubCardQrPayload(
          cardId: cardId,
          version: version,
          issuedAt: issuedAt,
          expiresAt: expiresAt,
        ),
        failure: null,
      );
    } catch (_) {
      return (payload: null, failure: ClubCardQrFailure.malformed);
    }
  }

  String _sign(String data) {
    final digest = _key.convert(utf8.encode(data));
    return base64Url.encode(digest.bytes).replaceAll('=', '');
  }

  static String _b64(String value) {
    return base64Url.encode(utf8.encode(value)).replaceAll('=', '');
  }

  static bool _constantTimeEquals(String a, String b) {
    final left = utf8.encode(a);
    final right = utf8.encode(b);
    if (left.length != right.length) return false;
    var result = 0;
    for (var i = 0; i < left.length; i++) {
      result |= left[i] ^ right[i];
    }
    return result == 0;
  }
}

/// Выпуск и проверка QR-токенов карты.
class ClubCardQrService {
  ClubCardQrService(
    this._repository,
    this._accessService,
    this._database, {
    ClubCardQrCodec? codec,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now,
       _codec = codec ?? ClubCardQrCodec(AppConfig.instance.jwtSecret);

  final ClubCardRepository _repository;
  final ClubCardAccessService _accessService;
  final Database _database;
  final DateTime Function() _clock;
  final ClubCardQrCodec _codec;

  /// Выпускает свежий токен для карты. Даже у недоступной карты токен
  /// подписан, но проверка вернёт отказ по статусу или времени.
  Future<ClubCardQrToken> issueForCard(String cardId) {
    return _database.runTx((session) async {
      await _repository.settleDue(session);
      final row = await _repository.getCardRow(cardId, session: session);
      if (row == null) {
        throw const NotFoundException('Клубная карта не найдена');
      }
      final schedules = await _repository.getCardSchedules(
        cardId,
        session: session,
      );
      final access = await _accessService.evaluate(
        row,
        schedules,
        session: session,
      );
      final now = _clock().toUtc();
      final token = _codec.issue(
        cardId: row.id,
        version: row.qrVersion,
        now: now,
      );
      return ClubCardQrToken(
        cardId: row.id,
        token: token,
        issuedAt: now,
        expiresAt: now.add(_codec.tokenLifetime),
        accessAllowed: access.allowed,
        accessReason: access.reason,
      );
    });
  }

  /// Проверяет токен для будущей интеграции со СКУД.
  Future<ClubCardQrValidation> validate(String token) {
    return _database.runTx((session) async {
      final now = _clock().toUtc();
      final decoded = _codec.decode(token, now: now);
      if (decoded.payload == null) {
        return ClubCardQrValidation(
          valid: false,
          reason: _failureReason(decoded.failure),
        );
      }
      final payload = decoded.payload!;
      await _repository.settleDue(session);
      final row = await _repository.getCardRow(
        payload.cardId,
        session: session,
      );
      if (row == null) {
        return const ClubCardQrValidation(
          valid: false,
          reason: 'Карта не найдена',
        );
      }
      if (row.qrVersion != payload.version) {
        return const ClubCardQrValidation(
          valid: false,
          reason: 'QR устарел — обновите его на экране карты',
        );
      }
      final schedules = await _repository.getCardSchedules(
        row.id,
        session: session,
      );
      final access = await _accessService.evaluate(
        row,
        schedules,
        session: session,
      );
      return ClubCardQrValidation(
        valid: access.allowed,
        reason: access.reason,
        cardId: row.id,
        cardNumber: row.cardNumber,
        clientId: row.clientId,
        clientName: row.clientName,
        status: row.status,
        expiresAt: row.expiresAt,
      );
    });
  }

  String _failureReason(ClubCardQrFailure? failure) {
    return switch (failure) {
      ClubCardQrFailure.expired => 'QR-токен истёк',
      ClubCardQrFailure.badSignature => 'Неверная подпись QR-токена',
      _ => 'Некорректный QR-токен',
    };
  }
}
