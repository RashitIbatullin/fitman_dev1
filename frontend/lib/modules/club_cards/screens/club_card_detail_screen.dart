import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../permissions/providers/permissions_provider.dart';
import '../../services/utils/payment_source_options.dart';
import '../providers/club_card_providers.dart';
import '../utils/club_card_ui.dart';
import '../widgets/digital_club_card.dart';
import '../../../services/api_service.dart';
import '../../../screens/shared/profile_screen.dart';
import 'club_card_tariff_form_screen.dart';

typedef _DaysReasonRequest = ({int days, String? reason});
typedef _UsageRequest = ({String serviceId, int quantity});
typedef _PaymentRequest = ({int paymentSource, String? documentNumber});

/// Карточка выпущенной клубной карты: цифровая карта, остатки, история
/// и действия сотрудника.
class ClubCardDetailScreen extends ConsumerWidget {
  const ClubCardDetailScreen({
    super.key,
    required this.cardId,
    required this.isOwn,
  });

  final String cardId;
  final bool isOwn;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cardAsync = isOwn
        ? ref.watch(myClubCardProvider(cardId))
        : ref.watch(clubCardProvider(cardId));
    final permissions =
        ref.watch(myPermissionsProvider).valueOrNull ?? const <String>{};
    final canEdit = !isOwn && permissions.contains('client_club_cards.edit');
    final canArchive =
        !isOwn && permissions.contains('client_club_cards.archive');

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(isOwn ? 'Моя клубная карта' : 'Клубная карта'),
          actions: [
            IconButton(
              tooltip: 'Обновить',
              onPressed: () => _refresh(ref, cardId),
              icon: const Icon(Icons.refresh),
            ),
            cardAsync.when(
              data: (card) {
                final items = _menuItems(
                  card,
                  canEdit: canEdit,
                  canArchive: canArchive,
                );
                if (items.isEmpty) return const SizedBox.shrink();
                return PopupMenuButton<String>(
                  tooltip: 'Действия',
                  onSelected: (action) => _onAction(context, ref, action, card),
                  itemBuilder: (context) => items,
                );
              },
              loading: () => const SizedBox.shrink(),
              error: (error, stackTrace) => const SizedBox.shrink(),
            ),
          ],
          bottom: cardAsync.hasValue
              ? const TabBar(
                  tabs: [
                    Tab(text: 'Карта'),
                    Tab(text: 'История операций'),
                  ],
                )
              : null,
        ),
        body: cardAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) => _ErrorState(
            message: 'Не удалось загрузить карту: $error',
            onRetry: () => _refresh(ref, cardId),
          ),
          data: (card) => _CardBody(card: card, isOwn: isOwn),
        ),
      ),
    );
  }

  void _refresh(WidgetRef ref, String id) {
    ref.invalidate(clubCardProvider(id));
    ref.invalidate(myClubCardProvider(id));
    ref.invalidate(clubCardsProvider);
    ref.invalidate(myClubCardsProvider);
    ref.invalidate(staffClubCardQrProvider(id));
    ref.invalidate(myClubCardQrProvider(id));
  }

  List<PopupMenuItem<String>> _menuItems(
    ClientClubCard card, {
    required bool canEdit,
    required bool canArchive,
  }) {
    if (card.archivedAt != null) {
      if (!canArchive) return const [];
      return const [
        PopupMenuItem(value: 'unarchive', child: Text('Восстановить')),
      ];
    }
    final items = <PopupMenuItem<String>>[];
    if (canEdit) {
      if (card.status == ClubCardStatus.sold) {
        items.add(
          const PopupMenuItem(value: 'activate', child: Text('Активировать')),
        );
      }
      if (card.status == ClubCardStatus.frozen) {
        items.add(
          const PopupMenuItem(value: 'unfreeze', child: Text('Разморозить')),
        );
      }
      if (card.status == ClubCardStatus.blocked) {
        items.add(
          const PopupMenuItem(value: 'unblock', child: Text('Разблокировать')),
        );
      }
      if (const {
        ClubCardStatus.active,
        ClubCardStatus.frozen,
        ClubCardStatus.expired,
      }.contains(card.status)) {
        items.add(
          const PopupMenuItem(value: 'extend', child: Text('Продлить')),
        );
      }
      if (card.status == ClubCardStatus.active && card.freezeAllowed) {
        items.add(
          const PopupMenuItem(value: 'freeze', child: Text('Заморозить')),
        );
      }
      if (card.status == ClubCardStatus.active) {
        items.add(
          const PopupMenuItem(
            value: 'consume',
            child: Text('Списать посещение'),
          ),
        );
      }
      if (const {
        ClubCardStatus.active,
        ClubCardStatus.frozen,
        ClubCardStatus.exhausted,
      }.contains(card.status)) {
        items.add(
          const PopupMenuItem(
            value: 'restore',
            child: Text('Вернуть посещение'),
          ),
        );
      }
      if (card.paymentStatus == ServicePaymentStatus.debt &&
          card.status != ClubCardStatus.closed) {
        items.add(
          const PopupMenuItem(
            value: 'pay',
            child: Text('Зафиксировать оплату'),
          ),
        );
      }
      if (const {
        ClubCardStatus.active,
        ClubCardStatus.frozen,
        ClubCardStatus.expired,
        ClubCardStatus.exhausted,
      }.contains(card.status)) {
        items.add(
          const PopupMenuItem(value: 'block', child: Text('Заблокировать')),
        );
      }
      if (card.status != ClubCardStatus.closed) {
        items.add(const PopupMenuItem(value: 'close', child: Text('Закрыть')));
      }
    }
    if (canArchive &&
        const {
          ClubCardStatus.expired,
          ClubCardStatus.exhausted,
          ClubCardStatus.closed,
        }.contains(card.status)) {
      items.add(
        const PopupMenuItem(value: 'archive', child: Text('Архивировать')),
      );
    }
    return items;
  }

  Future<void> _onAction(
    BuildContext context,
    WidgetRef ref,
    String action,
    ClientClubCard card,
  ) async {
    final api = ref.read(clubCardsApiProvider);
    String? success;
    try {
      switch (action) {
        case 'activate':
          if (!await _confirm(
            context,
            title: 'Активировать карту?',
            text: 'Срок действия начнёт течь с текущего момента.',
            action: 'Активировать',
          )) {
            return;
          }
          await api.activateCard(card.id);
          success = 'Карта активирована';
        case 'unfreeze':
          if (!await _confirm(
            context,
            title: 'Разморозить карту?',
            text:
                'Срок действия будет продлён на фактически '
                'замороженные дни.',
            action: 'Разморозить',
          )) {
            return;
          }
          await api.unfreezeCard(card.id);
          success = 'Карта разморожена';
        case 'unblock':
          if (!await _confirm(
            context,
            title: 'Разблокировать карту?',
            text: 'Доступ по карте восстановится с учётом статуса и срока.',
            action: 'Разблокировать',
          )) {
            return;
          }
          await api.unblockCard(card.id);
          success = 'Карта разблокирована';
        case 'extend':
          final request = await showDialog<_DaysReasonRequest>(
            context: context,
            builder: (context) => _DaysReasonDialog(
              title: 'Продлить карту',
              subtitle:
                  'Срок продлевается от текущей даты окончания, '
                  'а у истёкшей карты — от сегодняшнего дня.',
              daysLabel: 'На сколько дней',
              initialDays: 30,
              confirmLabel: 'Продлить',
              reasonLabel: 'Причина (необязательно)',
            ),
          );
          if (request == null) return;
          await api.extendCard(
            card.id,
            days: request.days,
            reason: request.reason,
          );
          success = 'Срок карты продлён';
        case 'freeze':
          final request = await showDialog<_DaysReasonRequest>(
            context: context,
            builder: (context) => _DaysReasonDialog(
              title: 'Заморозить карту',
              subtitle:
                  'Допустимо от ${card.freezeMinDays} до '
                  '${card.freezeMaxDays} дн.',
              daysLabel: 'Срок заморозки, дней',
              initialDays: card.freezeMinDays,
              confirmLabel: 'Заморозить',
              reasonLabel: 'Причина (необязательно)',
            ),
          );
          if (request == null) return;
          await api.freezeCard(
            card.id,
            days: request.days,
            reason: request.reason,
          );
          success = 'Карта заморожена';
        case 'consume':
        case 'restore':
          final isConsume = action == 'consume';
          final request = await showDialog<_UsageRequest>(
            context: context,
            builder: (context) => _UsageDialog(card: card, consume: isConsume),
          );
          if (request == null) return;
          if (isConsume) {
            await api.consumeCard(
              card.id,
              serviceId: request.serviceId,
              quantity: request.quantity,
            );
            success = 'Посещение списано';
          } else {
            await api.restoreCard(
              card.id,
              serviceId: request.serviceId,
              quantity: request.quantity,
            );
            success = 'Посещение возвращено';
          }
        case 'pay':
          final request = await showDialog<_PaymentRequest>(
            context: context,
            builder: (context) => const _PaymentDialog(),
          );
          if (request == null) return;
          await api.payCard(
            card.id,
            paymentSource: request.paymentSource,
            documentNumber: request.documentNumber,
          );
          success = 'Оплата зафиксирована';
        case 'block':
          final reason = await showDialog<String>(
            context: context,
            builder: (context) => _ReasonDialog(
              title: 'Заблокировать карту',
              label: 'Причина блокировки',
              confirmLabel: 'Заблокировать',
            ),
          );
          if (reason == null) return;
          await api.blockCard(card.id, reason: reason);
          success = 'Карта заблокирована';
        case 'close':
          final reason = await showDialog<String>(
            context: context,
            builder: (context) => _ReasonDialog(
              title: 'Закрыть карту',
              label: 'Причина закрытия',
              confirmLabel: 'Закрыть',
            ),
          );
          if (reason == null) return;
          await api.closeCard(card.id, reason: reason);
          success = 'Карта закрыта';
        case 'archive':
          final reason = await showDialog<String>(
            context: context,
            builder: (context) => _ReasonDialog(
              title: 'Архивировать карту',
              label: 'Причина архивации',
              confirmLabel: 'Архивировать',
            ),
          );
          if (reason == null) return;
          await api.archiveCard(card.id, reason: reason);
          success = 'Карта в архиве';
        case 'unarchive':
          await api.unarchiveCard(card.id);
          success = 'Карта восстановлена';
      }
      if (!context.mounted) return;
      _refresh(ref, card.id);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(success ?? 'Готово')));
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Операция не выполнена: $error')));
    }
  }

  Future<bool> _confirm(
    BuildContext context, {
    required String title,
    required String text,
    required String action,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(text),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(action),
          ),
        ],
      ),
    );
    return result == true;
  }
}

class _CardBody extends StatelessWidget {
  const _CardBody({required this.card, required this.isOwn});

  final ClientClubCard card;
  final bool isOwn;

  @override
  Widget build(BuildContext context) {
    return TabBarView(
      children: [
        _buildCardTab(context),
        _OperationsHistoryTab(operations: card.operations),
      ],
    );
  }

  Widget _buildCardTab(BuildContext context) {
    final theme = Theme.of(context);
    final accessColor = card.accessAllowed
        ? Colors.green
        : theme.colorScheme.error;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        DigitalClubCard(card: card, isOwn: isOwn),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Доступ по карте',
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                    Icon(
                      card.accessAllowed
                          ? Icons.check_circle_outline
                          : Icons.lock_outline,
                      color: accessColor,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  card.accessReason.isEmpty
                      ? (card.accessAllowed
                            ? 'Доступ разрешён'
                            : 'Доступ запрещён')
                      : card.accessReason,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: accessColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                if (card.schedules.isEmpty)
                  Text(
                    'Ограничений по времени нет: доступ в часы работы центра.',
                    style: theme.textTheme.bodySmall,
                  )
                else
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final window in card.schedules)
                        Chip(
                          label: Text(clubCardTariffWindowLabel(window)),
                          visualDensity: VisualDensity.compact,
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        _InfoCard(card: card),
        if (card.activeFreeze != null) ...[
          const SizedBox(height: 12),
          _FreezeCard(freeze: card.activeFreeze!),
        ],
        if (card.blockedReason != null) ...[
          const SizedBox(height: 12),
          _TextCard(
            title: 'Блокировка',
            text:
                '${card.blockedReason}'
                '${card.blockedAt == null ? '' : ' · ${formatClubCardDateTime(card.blockedAt!)}'}',
          ),
        ],
        if (card.closedReason != null) ...[
          const SizedBox(height: 12),
          _TextCard(
            title: 'Закрытие',
            text:
                '${card.closedReason}'
                '${card.closedAt == null ? '' : ' · ${formatClubCardDateTime(card.closedAt!)}'}',
          ),
        ],
        if (card.archivedReason != null) ...[
          const SizedBox(height: 12),
          _TextCard(title: 'Архив', text: card.archivedReason!),
        ],
        const SizedBox(height: 12),
        _ServicesCard(card: card),
      ],
    );
  }
}

class _InfoCard extends ConsumerWidget {
  const _InfoCard({required this.card});

  final ClientClubCard card;

  Future<void> _openClient(BuildContext context, String clientId) async {
    try {
      final client = await ApiService.getUserById(clientId);
      if (!context.mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => ProfileScreen(user: client)),
      );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось открыть карточку клиента: $error')),
      );
    }
  }

  Future<void> _openTariff(
    BuildContext context,
    WidgetRef ref,
    String tariffId,
  ) async {
    try {
      ClubCardTariff? found;
      for (final archived in [false, true]) {
        final tariffs = await ref.read(
          clubCardTariffsProvider(archived).future,
        );
        for (final tariff in tariffs) {
          if (tariff.id == tariffId) {
            found = tariff;
            break;
          }
        }
        if (found != null) break;
      }
      if (!context.mounted) return;
      final tariff = found;
      if (tariff == null) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Вид карты не найден')));
        return;
      }
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ClubCardTariffFormScreen(tariff: tariff),
        ),
      );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Не удалось открыть карточку вида карты: $error'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final payment = _paymentLabel(card);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Данные карты',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            _InfoRow(
              label: 'Владелец',
              value: card.clientName,
              onLookup: () => _openClient(context, card.clientId),
            ),
            _InfoRow(
              label: 'Тариф',
              value: card.tariffName,
              onLookup: () => _openTariff(context, ref, card.tariffId),
            ),
            _InfoRow(label: 'Номер', value: card.cardNumber),
            _InfoRow(label: 'Статус', value: clubCardStatusLabel(card.status)),
            _InfoRow(
              label: 'Продана',
              value: formatClubCardDate(card.purchaseDate),
            ),
            if (card.activationDate != null)
              _InfoRow(
                label: 'Активирована',
                value: formatClubCardDate(card.activationDate!),
              ),
            _InfoRow(label: 'Срок действия', value: clubCardExpiryLabel(card)),
            _InfoRow(label: 'Оплата', value: payment),
            _InfoRow(
              label: 'Лимит посещений',
              value: clubCardLimitModeLabel(card.visitLimitMode),
            ),
            _InfoRow(label: 'Остаток', value: clubCardRemainingLabel(card)),
            if (card.archivedAt != null)
              _InfoRow(
                label: 'В архиве с',
                value: formatClubCardDate(card.archivedAt!),
              ),
          ],
        ),
      ),
    );
  }

  String _paymentLabel(ClientClubCard card) {
    if (card.paymentStatus == ServicePaymentStatus.notRequired ||
        card.price <= 0) {
      return 'Оплата не требуется';
    }
    if (card.paymentStatus == ServicePaymentStatus.debt) return 'Долг';
    if (card.paymentStatus == ServicePaymentStatus.paid) {
      return 'Оплачено${card.paymentSource == null ? '' : ' · ${paymentSourceLabel(card.paymentSource)}'}';
    }
    return 'Не указано';
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value, this.onLookup});

  final String label;
  final String value;
  final VoidCallback? onLookup;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(child: Text(value, style: theme.textTheme.bodyMedium)),
          if (onLookup != null)
            IconButton(
              tooltip: 'Открыть карточку значения',
              icon: const Icon(Icons.search, size: 18),
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              onPressed: onLookup,
            ),
        ],
      ),
    );
  }
}

class _FreezeCard extends StatelessWidget {
  const _FreezeCard({required this.freeze});

  final ClientClubCardFreeze freeze;

  @override
  Widget build(BuildContext context) {
    return _TextCard(
      title: 'Активная заморозка',
      text:
          '${formatClubCardDateTime(freeze.startsAt)} — '
          '${formatClubCardDateTime(freeze.endsAt)} · ${freeze.days} дн.'
          '${freeze.reason == null || freeze.reason!.isEmpty ? '' : '\n${freeze.reason}'}',
    );
  }
}

class _TextCard extends StatelessWidget {
  const _TextCard({required this.title, required this.text});

  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 6),
            Text(text),
          ],
        ),
      ),
    );
  }
}

class _ServicesCard extends StatelessWidget {
  const _ServicesCard({required this.card});

  final ClientClubCard card;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Остатки по услугам',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            if (card.services.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text('Услуги не указаны'),
              )
            else
              for (final service in card.services)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.fitness_center),
                  title: Text(service.serviceName),
                  subtitle: Text(
                    service.serviceTypeTitle ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: Text(
                    service.visitLimit == null
                        ? '∞'
                        : '${service.remainingVisits ?? 0} / '
                              '${service.visitLimit}',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

/// Вкладка «История операций» с поиском по тексту.
class _OperationsHistoryTab extends StatefulWidget {
  const _OperationsHistoryTab({required this.operations});

  final List<ClientClubCardOperation> operations;

  @override
  State<_OperationsHistoryTab> createState() => _OperationsHistoryTabState();
}

class _OperationsHistoryTabState extends State<_OperationsHistoryTab> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _searchableText(ClientClubCardOperation operation) {
    return [
      clubCardOperationLabel(operation.kind),
      clubCardOperationDetails(operation),
      formatClubCardDateTime(operation.occurredAt),
      operation.createdByName ?? '',
    ].join(' ').toLowerCase();
  }

  @override
  Widget build(BuildContext context) {
    final query = _query.trim().toLowerCase();
    final operations = query.isEmpty
        ? widget.operations
        : widget.operations
              .where((operation) => _searchableText(operation).contains(query))
              .toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16.0, 12.0, 16.0, 8.0),
          child: TextField(
            controller: _searchController,
            onChanged: (value) => setState(() => _query = value),
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Поиск по истории операций',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Очистить поиск',
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _query = '');
                      },
                    ),
            ),
          ),
        ),
        Expanded(
          child: operations.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Text(
                      query.isEmpty
                          ? 'Операций пока нет'
                          : 'По запросу ничего не найдено',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16.0, 4.0, 16.0, 32.0),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  itemCount: operations.length,
                  itemBuilder: (context, index) {
                    final operation = operations[index];
                    final details = clubCardOperationDetails(operation);
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8.0),
                      child: ListTile(
                        leading: Icon(
                          clubCardOperationIcon(operation.kind),
                        ),
                        title: Text(clubCardOperationLabel(operation.kind)),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (details.isNotEmpty) Text(details),
                            Text(
                              '${formatClubCardDateTime(operation.occurredAt)}'
                              '${operation.createdByName == null || operation.createdByName!.isEmpty ? '' : ' · ${operation.createdByName}'}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _DaysReasonDialog extends StatefulWidget {
  const _DaysReasonDialog({
    required this.title,
    required this.subtitle,
    required this.daysLabel,
    required this.initialDays,
    required this.confirmLabel,
    required this.reasonLabel,
  });

  final String title;
  final String subtitle;
  final String daysLabel;
  final int initialDays;
  final String confirmLabel;
  final String reasonLabel;

  @override
  State<_DaysReasonDialog> createState() => _DaysReasonDialogState();
}

class _DaysReasonDialogState extends State<_DaysReasonDialog> {
  late final TextEditingController _daysController = TextEditingController(
    text: widget.initialDays.toString(),
  );
  final TextEditingController _reasonController = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _daysController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: 380,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.subtitle),
            const SizedBox(height: 12),
            TextField(
              controller: _daysController,
              autofocus: true,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: widget.daysLabel,
                border: const OutlineInputBorder(),
                errorText: _error,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _reasonController,
              maxLength: 1000,
              decoration: InputDecoration(
                labelText: widget.reasonLabel,
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Отмена'),
        ),
        FilledButton(
          onPressed: () {
            final days = int.tryParse(_daysController.text.trim());
            if (days == null || days < 1 || days > 3650) {
              setState(() => _error = 'Укажите целое число дней');
              return;
            }
            final reason = _reasonController.text.trim();
            Navigator.pop(context, (
              days: days,
              reason: reason.isEmpty ? null : reason,
            ));
          },
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}

class _ReasonDialog extends StatefulWidget {
  const _ReasonDialog({
    required this.title,
    required this.label,
    required this.confirmLabel,
  });

  final String title;
  final String label;
  final String confirmLabel;

  @override
  State<_ReasonDialog> createState() => _ReasonDialogState();
}

class _ReasonDialogState extends State<_ReasonDialog> {
  final TextEditingController _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: 380,
        child: TextField(
          controller: _controller,
          autofocus: true,
          maxLength: 1000,
          decoration: InputDecoration(
            labelText: widget.label,
            border: const OutlineInputBorder(),
            errorText: _error,
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Отмена'),
        ),
        FilledButton(
          onPressed: () {
            final value = _controller.text.trim();
            if (value.length < 3) {
              setState(() => _error = 'Причина — не менее 3 символов');
              return;
            }
            Navigator.pop(context, value);
          },
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}

class _UsageDialog extends StatefulWidget {
  const _UsageDialog({required this.card, required this.consume});

  final ClientClubCard card;
  final bool consume;

  @override
  State<_UsageDialog> createState() => _UsageDialogState();
}

class _UsageDialogState extends State<_UsageDialog> {
  late List<ClientClubCardServiceBalance> _services;
  String? _serviceId;
  final TextEditingController _quantityController = TextEditingController(
    text: '1',
  );
  String? _error;

  @override
  void initState() {
    super.initState();
    _services = widget.card.services.where((service) {
      if (widget.consume) {
        return service.visitLimit == null || (service.remainingVisits ?? 0) > 0;
      }
      return service.usedCount > 0;
    }).toList();
    _serviceId = _services.isEmpty ? null : _services.first.serviceId;
  }

  @override
  void dispose() {
    _quantityController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final blocked = widget.consume && !widget.card.accessAllowed;
    return AlertDialog(
      title: Text(widget.consume ? 'Списать посещение' : 'Вернуть посещение'),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (blocked) ...[
              Text(
                'Списание сейчас недоступно: ${widget.card.accessReason}.',
                style: TextStyle(color: theme.colorScheme.error),
              ),
              const SizedBox(height: 8),
            ],
            if (_services.isEmpty)
              const Text('Нет подходящих услуг для этой операции.')
            else ...[
              DropdownButtonFormField<String>(
                initialValue: _serviceId,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Услуга',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final service in _services)
                    DropdownMenuItem(
                      value: service.serviceId,
                      child: Text(
                        '${service.serviceName} · '
                        '${service.visitLimit == null ? 'безлимит' : 'осталось ${service.remainingVisits ?? 0} из ${service.visitLimit}'}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (value) => setState(() => _serviceId = value),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _quantityController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Количество',
                  border: const OutlineInputBorder(),
                  errorText: _error,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Отмена'),
        ),
        FilledButton(
          onPressed: _services.isEmpty || blocked
              ? null
              : () {
                  final quantity = int.tryParse(
                    _quantityController.text.trim(),
                  );
                  if (quantity == null || quantity < 1 || quantity > 10) {
                    setState(() => _error = 'Количество — от 1 до 10');
                    return;
                  }
                  Navigator.pop(context, (
                    serviceId: _serviceId!,
                    quantity: quantity,
                  ));
                },
          child: Text(widget.consume ? 'Списать' : 'Вернуть'),
        ),
      ],
    );
  }
}

class _PaymentDialog extends StatefulWidget {
  const _PaymentDialog();

  @override
  State<_PaymentDialog> createState() => _PaymentDialogState();
}

class _PaymentDialogState extends State<_PaymentDialog> {
  int _source = manualPaymentSourceOptions.first.value;
  final TextEditingController _documentController = TextEditingController();

  @override
  void dispose() {
    _documentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Фиксация оплаты'),
      content: SizedBox(
        width: 380,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<int>(
              isExpanded: true,
              key: ValueKey('club-card-payment-source-$_source'),
              initialValue: _source,
              decoration: const InputDecoration(
                labelText: 'Способ оплаты',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final option in manualPaymentSourceOptions)
                  DropdownMenuItem(
                    value: option.value,
                    child: Text(option.label),
                  ),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _source = value);
              },
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _documentController,
              maxLength: 100,
              decoration: const InputDecoration(
                labelText: 'Номер документа (необязательно)',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Отмена'),
        ),
        FilledButton(
          onPressed: () {
            final document = _documentController.text.trim();
            Navigator.pop(context, (
              paymentSource: _source,
              documentNumber: document.isEmpty ? null : document,
            ));
          },
          child: const Text('Зафиксировать'),
        ),
      ],
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 64, color: Colors.redAccent),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(onPressed: onRetry, child: const Text('Повторить')),
          ],
        ),
      ),
    );
  }
}
