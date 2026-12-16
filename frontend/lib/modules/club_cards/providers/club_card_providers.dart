import 'package:fitman_common/fitman_common.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/api/auth_api.dart';
import '../../../services/api/club_cards_api.dart';

/// HTTP-клиент клубных карт.
final clubCardsApiProvider = Provider<ClubCardsApi>((ref) {
  return ClubCardsApi();
});

/// Тарифы: `false` — действующие, `true` — архив.
final clubCardTariffsProvider = FutureProvider.autoDispose
    .family<List<ClubCardTariff>, bool>((ref, archived) {
      return ref.read(clubCardsApiProvider).getTariffs(archived: archived);
    });

/// Ключ списка выпущенных карт.
class ClubCardListFilter {
  const ClubCardListFilter({this.clientId, this.archived = false});

  final String? clientId;
  final bool archived;

  @override
  bool operator ==(Object other) {
    return other is ClubCardListFilter &&
        other.clientId == clientId &&
        other.archived == archived;
  }

  @override
  int get hashCode => Object.hash(clientId, archived);
}

/// Выпущенные карты сотрудника: все или выбранного клиента.
final clubCardsProvider = FutureProvider.autoDispose
    .family<List<ClientClubCard>, ClubCardListFilter>((ref, filter) {
      return ref
          .read(clubCardsApiProvider)
          .getCards(clientId: filter.clientId, archived: filter.archived);
    });

/// Карточка выпущенной карты для сотрудника.
final clubCardProvider = FutureProvider.autoDispose
    .family<ClientClubCard, String>((ref, id) {
      return ref.read(clubCardsApiProvider).getCard(id);
    });

/// Свои карты клиента.
final myClubCardsProvider = FutureProvider.autoDispose<List<ClientClubCard>>((
  ref,
) {
  return ref.read(clubCardsApiProvider).getMyCards();
});

/// Своя карта клиента.
final myClubCardProvider = FutureProvider.autoDispose
    .family<ClientClubCard, String>((ref, id) {
      return ref.read(clubCardsApiProvider).getMyCard(id);
    });

/// QR для сотрудника.
final staffClubCardQrProvider = FutureProvider.autoDispose
    .family<ClubCardQrToken, String>((ref, id) {
      return ref.read(clubCardsApiProvider).getCardQr(id);
    });

/// QR своей карты клиента.
final myClubCardQrProvider = FutureProvider.autoDispose
    .family<ClubCardQrToken, String>((ref, id) {
      return ref.read(clubCardsApiProvider).getMyCardQr(id);
    });

/// Клиенты для оформления карты.
final clubCardClientsProvider = FutureProvider.autoDispose<List<User>>((
  ref,
) async {
  final users = await AuthApiService().getUsers(role: 'client');
  return users.where((user) => user.archivedAt == null).toList();
});
