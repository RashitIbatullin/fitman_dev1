import 'package:fitman_common/fitman_common.dart';

import 'base_api.dart';

/// HTTP-клиент клубных карт: тарифы, выпущенные карты, действия и QR.
class ClubCardsApi extends BaseApiService {
  ClubCardsApi({super.client});

  Future<List<ClubCardTariff>> getTariffs({bool archived = false}) async {
    final data = await get(
      '/api/catalog/club-cards',
      queryParams: {'archived': archived ? 'true' : 'false'},
    );
    return _parseList(data, ClubCardTariff.fromJson);
  }

  Future<ClubCardTariff> getTariff(String id) async {
    final data = await get('/api/catalog/club-cards/$id');
    return ClubCardTariff.fromJson(_asMap(data));
  }

  Future<ClubCardTariff> createTariff(Map<String, dynamic> body) async {
    final data = await post('/api/catalog/club-cards', body: body);
    return ClubCardTariff.fromJson(_asMap(data));
  }

  Future<ClubCardTariff> updateTariff(
    String id,
    Map<String, dynamic> body,
  ) async {
    final data = await put('/api/catalog/club-cards/$id', body: body);
    return ClubCardTariff.fromJson(_asMap(data));
  }

  Future<void> archiveTariff(String id, {required String reason}) async {
    await post('/api/catalog/club-cards/$id/archive', body: {'reason': reason});
  }

  Future<void> unarchiveTariff(String id) async {
    await post(
      '/api/catalog/club-cards/$id/unarchive',
      body: const <String, dynamic>{},
    );
  }

  Future<List<ClientClubCard>> getCards({
    String? clientId,
    bool archived = false,
  }) async {
    final params = <String, String>{'archived': archived ? 'true' : 'false'};
    if (clientId != null && clientId.isNotEmpty) {
      params['clientId'] = clientId;
    }
    final data = await get('/api/club-cards', queryParams: params);
    return _parseList(data, ClientClubCard.fromJson);
  }

  Future<ClientClubCard> getCard(String id) async {
    final data = await get('/api/club-cards/$id');
    return ClientClubCard.fromJson(_asMap(data));
  }

  Future<ClientClubCard> issueCard({
    required String clientId,
    required String tariffId,
    required bool activate,
    int? paymentSource,
    String? documentNumber,
  }) async {
    final data = await post(
      '/api/club-cards',
      body: {
        'clientId': clientId,
        'tariffId': tariffId,
        'activate': activate,
        'paymentSource': ?paymentSource,
        if (documentNumber != null && documentNumber.trim().isNotEmpty)
          'documentNumber': documentNumber.trim(),
      },
    );
    return ClientClubCard.fromJson(_asMap(data));
  }

  Future<ClientClubCard> activateCard(String id) {
    return _cardAction('/api/club-cards/$id/activate', const {});
  }

  Future<ClientClubCard> freezeCard(
    String id, {
    required int days,
    String? reason,
  }) {
    return _cardAction('/api/club-cards/$id/freeze', {
      'days': days,
      'reason': ?reason,
    });
  }

  Future<ClientClubCard> unfreezeCard(String id, {String? reason}) {
    return _cardAction('/api/club-cards/$id/unfreeze', {'reason': ?reason});
  }

  Future<ClientClubCard> extendCard(
    String id, {
    required int days,
    String? reason,
  }) {
    return _cardAction('/api/club-cards/$id/extend', {
      'days': days,
      'reason': ?reason,
    });
  }

  Future<ClientClubCard> blockCard(String id, {required String reason}) {
    return _cardAction('/api/club-cards/$id/block', {'reason': reason});
  }

  Future<ClientClubCard> unblockCard(String id, {String? reason}) {
    return _cardAction('/api/club-cards/$id/unblock', {'reason': ?reason});
  }

  Future<ClientClubCard> closeCard(String id, {required String reason}) {
    return _cardAction('/api/club-cards/$id/close', {'reason': reason});
  }

  Future<ClientClubCard> archiveCard(String id, {required String reason}) {
    return _cardAction('/api/club-cards/$id/archive', {'reason': reason});
  }

  Future<ClientClubCard> unarchiveCard(String id) {
    return _cardAction('/api/club-cards/$id/unarchive', const {});
  }

  Future<ClientClubCard> payCard(
    String id, {
    required int paymentSource,
    String? documentNumber,
  }) {
    return _cardAction('/api/club-cards/$id/payment', {
      'paymentSource': paymentSource,
      if (documentNumber != null && documentNumber.trim().isNotEmpty)
        'documentNumber': documentNumber.trim(),
    });
  }

  Future<ClientClubCard> consumeCard(
    String id, {
    required String serviceId,
    int quantity = 1,
    String? reason,
  }) {
    return _cardAction('/api/club-cards/$id/consume', {
      'serviceId': serviceId,
      'quantity': quantity,
      'reason': ?reason,
    });
  }

  Future<ClientClubCard> restoreCard(
    String id, {
    required String serviceId,
    int quantity = 1,
    String? reason,
  }) {
    return _cardAction('/api/club-cards/$id/restore', {
      'serviceId': serviceId,
      'quantity': quantity,
      'reason': ?reason,
    });
  }

  Future<ClientClubCard> _cardAction(
    String endpoint,
    Map<String, dynamic> body,
  ) async {
    final data = await post(endpoint, body: body);
    return ClientClubCard.fromJson(_asMap(data));
  }

  Future<ClubCardQrToken> getCardQr(String id) async {
    final data = await get('/api/club-cards/$id/qr');
    return ClubCardQrToken.fromJson(_asMap(data));
  }

  Future<ClubCardQrToken> getMyCardQr(String id) async {
    final data = await get('/api/client/club-cards/$id/qr');
    return ClubCardQrToken.fromJson(_asMap(data));
  }

  Future<List<ClientClubCard>> getMyCards() async {
    final data = await get('/api/client/club-cards');
    return _parseList(data, ClientClubCard.fromJson);
  }

  Future<ClientClubCard> getMyCard(String id) async {
    final data = await get('/api/client/club-cards/$id');
    return ClientClubCard.fromJson(_asMap(data));
  }

  Future<ClubCardQrValidation> validateQr(String token) async {
    final data = await post(
      '/api/club-cards/qr/validate',
      body: {'token': token},
    );
    return ClubCardQrValidation.fromJson(_asMap(data));
  }

  List<T> _parseList<T>(Object? data, T Function(Map<String, dynamic>) parse) {
    if (data is! List) return <T>[];
    return [
      for (final item in data)
        if (item is Map) parse(item.cast<String, dynamic>()),
    ];
  }

  Map<String, dynamic> _asMap(Object? data) {
    if (data is Map) return data.cast<String, dynamic>();
    return <String, dynamic>{};
  }
}
