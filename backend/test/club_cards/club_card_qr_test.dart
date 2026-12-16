import 'package:fitman_backend/modules/club_cards/services/club_card_qr_service.dart';
import 'package:test/test.dart';

void main() {
  group('ClubCardQrCodec', () {
    late ClubCardQrCodec codec;
    final now = DateTime.utc(2026, 12, 16, 10);
    const cardId = '11111111-1111-1111-1111-111111111111';

    setUp(() {
      codec = ClubCardQrCodec('test-secret');
    });

    test('выпускает и проверяет токен', () {
      final token = codec.issue(cardId: cardId, version: 3, now: now);
      expect(token, startsWith('cc1.'));

      final result = codec.decode(
        token,
        now: now.add(const Duration(minutes: 1)),
      );
      expect(result.failure, isNull);
      expect(result.payload?.cardId, cardId);
      expect(result.payload?.version, 3);
      expect(result.payload?.expiresAt, now.add(const Duration(minutes: 5)));
    });

    test('истёкший токен отклоняется', () {
      final token = codec.issue(cardId: cardId, version: 1, now: now);
      final result = codec.decode(
        token,
        now: now.add(const Duration(minutes: 5)),
      );
      expect(result.failure, ClubCardQrFailure.expired);
      expect(result.payload, isNull);
    });

    test('подмена подписи отклоняется', () {
      final token = codec.issue(cardId: cardId, version: 1, now: now);
      final parts = token.split('.');
      final tampered = '${parts[0]}.${parts[1]}.AAAA';
      expect(
        codec.decode(tampered, now: now).failure,
        ClubCardQrFailure.badSignature,
      );
    });

    test('подмена версии карты ломает подпись', () {
      final token = codec.issue(cardId: cardId, version: 1, now: now);
      final parts = token.split('.');
      final replaced = token.replaceFirst(parts[1], '${parts[1]}x');
      expect(
        codec.decode(replaced, now: now).failure,
        ClubCardQrFailure.badSignature,
      );
    });

    test('чужой секрет не принимает токен', () {
      final token = codec.issue(cardId: cardId, version: 1, now: now);
      final other = ClubCardQrCodec('other-secret');
      expect(
        other.decode(token, now: now).failure,
        ClubCardQrFailure.badSignature,
      );
    });

    test('мусорный токен отклоняется', () {
      expect(codec.decode('not-a-token').failure, ClubCardQrFailure.malformed);
      expect(codec.decode('').failure, ClubCardQrFailure.malformed);
    });
  });
}
