import 'package:fitman_common/fitman_common.dart';
import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../permissions/providers/permissions_provider.dart';
import '../../services/utils/payment_source_options.dart';
import '../providers/club_card_providers.dart';
import '../utils/club_card_ui.dart';
import 'club_card_detail_screen.dart';
import 'club_card_tariff_form_screen.dart';
import 'package:fitman_app/screens/shared/profile_screen.dart';

/// Список выпущенных клубных карт для сотрудника.
///
/// Открывается из меню сотрудника (все клиенты) или из карточки клиента
/// с переданным `clientId`.
class ClubCardsScreen extends ConsumerStatefulWidget {
  const ClubCardsScreen({super.key, this.clientId, this.clientName});

  final String? clientId;
  final String? clientName;

  @override
  ConsumerState<ClubCardsScreen> createState() => _ClubCardsScreenState();
}

class _ClubCardsScreenState extends ConsumerState<ClubCardsScreen> {
  final TextEditingController _searchController = TextEditingController();
  int? _statusFilter;
  bool _showArchived = false;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _reload() {
    ref.invalidate(clubCardsProvider);
  }

  Future<void> _openIssue() async {
    final created = await showDialog<bool>(
      context: context,
      builder: (context) => _IssueCardDialog(
        initialClientId: widget.clientId,
        initialClientName: widget.clientName,
      ),
    );
    if (created == true && mounted) {
      _reload();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Клубная карта выпущена')));
    }
  }

  Future<void> _openDetail(ClientClubCard card) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (context) =>
            ClubCardDetailScreen(cardId: card.id, isOwn: false),
      ),
    );
    if (mounted) _reload();
  }

  Future<String?> _askReason({
    required String title,
    required String action,
  }) async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 1000,
          decoration: const InputDecoration(
            labelText: 'Причина',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: Text(action),
          ),
        ],
      ),
    );
    controller.dispose();
    if (result == null || result.length < 3) return null;
    return result;
  }

  Future<void> _archive(ClientClubCard card) async {
    final reason = await _askReason(
      title: 'Архивировать карту?',
      action: 'Архивировать',
    );
    if (reason == null) return;
    try {
      await ref.read(clubCardsApiProvider).archiveCard(card.id, reason: reason);
      if (!mounted) return;
      _reload();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Карта в архиве')));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось архивировать: $error')),
      );
    }
  }

  Future<void> _unarchive(ClientClubCard card) async {
    try {
      await ref.read(clubCardsApiProvider).unarchiveCard(card.id);
      if (!mounted) return;
      _reload();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Карта восстановлена')));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось восстановить: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeFilter = ClubCardListFilter(
      clientId: widget.clientId,
      archived: false,
    );
    final archivedFilter = ClubCardListFilter(
      clientId: widget.clientId,
      archived: true,
    );
    final activeAsync = ref.watch(clubCardsProvider(activeFilter));
    final archivedAsync = ref.watch(clubCardsProvider(archivedFilter));
    final active = activeAsync.valueOrNull ?? const <ClientClubCard>[];
    final archived = archivedAsync.valueOrNull ?? const <ClientClubCard>[];
    final all = <ClientClubCard>[...active, ...archived];
    final source = _showArchived ? archived : active;
    final currentAsync = _showArchived ? archivedAsync : activeAsync;
    final permissions =
        ref.watch(myPermissionsProvider).valueOrNull ?? const <String>{};
    final canCreate = permissions.contains('client_club_cards.create');
    final canArchive = permissions.contains('client_club_cards.archive');
    final query = _searchController.text.trim().toLowerCase();
    final filtered = source.where((card) {
      if (_statusFilter != null && card.status != _statusFilter) return false;
      if (query.isEmpty) return true;
      return card.cardNumber.toLowerCase().contains(query) ||
          card.clientName.toLowerCase().contains(query) ||
          card.tariffName.toLowerCase().contains(query);
    }).toList()..sort((a, b) => b.purchaseDate.compareTo(a.purchaseDate));
    final hasClient = widget.clientId != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          hasClient
              ? (widget.clientName == null || widget.clientName!.isEmpty
                    ? 'Клубные карты клиента'
                    : 'Карта: ${widget.clientName}')
              : 'Клубные карты',
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            tooltip: 'Обновить',
            onPressed: _reload,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: canCreate
          ? FloatingActionButton.extended(
              heroTag: 'club-card-issue',
              onPressed: _openIssue,
              icon: const Icon(Icons.add_card),
              label: const Text('Выпустить карту'),
              shape: const StadiumBorder(),
            )
          : null,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 900;
          return Column(
            children: [
              if (wide)
                _CardsStats(
                  total: all.length,
                  active: all
                      .where((card) => card.status == ClubCardStatus.active)
                      .length,
                  frozen: all
                      .where((card) => card.status == ClubCardStatus.frozen)
                      .length,
                  archived: archived.length,
                  showArchived: _showArchived,
                  onShowActive: () => setState(() => _showArchived = false),
                  onShowArchived: () => setState(() {
                    _showArchived = true;
                    _statusFilter = null;
                  }),
                ),
              _buildFilters(),
              Expanded(
                child: currentAsync.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (error, stackTrace) => _CardsError(
                    message: 'Не удалось загрузить карты: $error',
                    onRetry: _reload,
                  ),
                  data: (_) {
                    if (filtered.isEmpty) {
                      return _CardsEmpty(
                        archived: _showArchived,
                        filtered: query.isNotEmpty || _statusFilter != null,
                        hasClient: hasClient,
                      );
                    }
                    return Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1100),
                        child: ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                          itemCount: filtered.length,
                          itemBuilder: (context, index) {
                            final card = filtered[index];
                            final archivedCard = card.archivedAt != null;
                            return _CardRow(
                              card: card,
                              hideClientName: hasClient,
                              onTap: () => _openDetail(card),
                              canArchive: canArchive,
                              onArchive: archivedCard
                                  ? null
                                  : () => _archive(card),
                              onUnarchive: archivedCard
                                  ? () => _unarchive(card)
                                  : null,
                            );
                          },
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildFilters() {
    final theme = Theme.of(context);
    final dropdown = DropdownButtonFormField<int>(
      key: ValueKey('club-card-status-$_statusFilter'),
      initialValue: _statusFilter ?? -1,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Статус',
        border: OutlineInputBorder(),
        isDense: true,
      ),
      items: [
        const DropdownMenuItem(value: -1, child: Text('Все')),
        for (var status = 0; status <= 6; status++)
          DropdownMenuItem(
            value: status,
            child: Text(clubCardStatusLabel(status)),
          ),
      ],
      onChanged: (value) => setState(() {
        _statusFilter = value == null || value < 0 ? null : value;
      }),
    );
    final archiveSwitch = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('Архив', style: theme.textTheme.bodyMedium),
        Switch(
          value: _showArchived,
          onChanged: (value) => setState(() {
            _showArchived = value;
            _statusFilter = null;
          }),
        ),
      ],
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _searchController,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Поиск: клиент, номер, тариф',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _searchController.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Очистить',
                      icon: const Icon(Icons.clear),
                      onPressed: _searchController.clear,
                    ),
              border: const OutlineInputBorder(),
              isDense: true,
            ),
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth < 480) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    dropdown,
                    const SizedBox(height: 4),
                    Align(
                      alignment: Alignment.centerRight,
                      child: archiveSwitch,
                    ),
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(child: dropdown),
                  const SizedBox(width: 12),
                  archiveSwitch,
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _CardRow extends StatelessWidget {
  const _CardRow({
    required this.card,
    required this.hideClientName,
    required this.onTap,
    required this.canArchive,
    required this.onArchive,
    required this.onUnarchive,
  });

  final ClientClubCard card;
  final bool hideClientName;
  final VoidCallback onTap;
  final bool canArchive;
  final VoidCallback? onArchive;
  final VoidCallback? onUnarchive;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final archived = card.archivedAt != null;
    final statusColor = clubCardStatusColor(card.status);
    final hasActions = canArchive && (onArchive != null || onUnarchive != null);
    final title = hideClientName ? card.tariffName : card.clientName;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      color: archived ? theme.colorScheme.surfaceContainerHighest : null,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.fromLTRB(14, 12, hasActions ? 4 : 14, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _StatusChip(
                    label: clubCardStatusLabel(card.status),
                    color: statusColor,
                  ),
                  if (archived) ...[
                    const SizedBox(width: 6),
                    const _StatusChip(label: 'Архив', color: Colors.brown),
                  ],
                  if (hasActions)
                    PopupMenuButton<String>(
                      tooltip: 'Действия',
                      padding: EdgeInsets.zero,
                      onSelected: (action) {
                        if (action == 'archive') onArchive?.call();
                        if (action == 'unarchive') onUnarchive?.call();
                      },
                      itemBuilder: (context) => [
                        if (onUnarchive != null)
                          const PopupMenuItem(
                            value: 'unarchive',
                            child: Text('Восстановить'),
                          ),
                        if (onArchive != null)
                          const PopupMenuItem(
                            value: 'archive',
                            child: Text('Архивировать'),
                          ),
                      ],
                    ),
                ],
              ),
              if (!hideClientName) ...[
                const SizedBox(height: 4),
                Padding(
                  padding: EdgeInsets.only(right: hasActions ? 10 : 0),
                  child: Text(
                    card.tariffName,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
              ],
              const SizedBox(height: 4),
              Padding(
                padding: EdgeInsets.only(right: hasActions ? 10 : 0),
                child: Text(
                  '№ ${card.cardNumber} · ${clubCardExpiryLabel(card)}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _CardsStats extends StatelessWidget {
  const _CardsStats({
    required this.total,
    required this.active,
    required this.frozen,
    required this.archived,
    required this.showArchived,
    required this.onShowActive,
    required this.onShowArchived,
  });

  final int total;
  final int active;
  final int frozen;
  final int archived;
  final bool showArchived;
  final VoidCallback onShowActive;
  final VoidCallback onShowArchived;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Wrap(
        spacing: 12,
        runSpacing: 8,
        children: [
          _StatTile(
            label: 'Всего',
            value: '$total',
            selected: !showArchived,
            onTap: onShowActive,
          ),
          _StatTile(
            label: 'Активных',
            value: '$active',
            selected: !showArchived,
            onTap: onShowActive,
          ),
          _StatTile(label: 'Заморожено', value: '$frozen'),
          _StatTile(
            label: 'В архиве',
            value: '$archived',
            selected: showArchived,
            onTap: onShowArchived,
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    this.selected = false,
    this.onTap,
  });

  final String label;
  final String value;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        width: 150,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected
                ? theme.colorScheme.primary
                : theme.colorScheme.outlineVariant,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _CardsEmpty extends StatelessWidget {
  const _CardsEmpty({
    required this.archived,
    required this.filtered,
    required this.hasClient,
  });

  final bool archived;
  final bool filtered;
  final bool hasClient;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.card_membership,
              size: 64,
              color: Theme.of(context).colorScheme.outline,
            ),
            const SizedBox(height: 12),
            Text(
              archived
                  ? 'Архивных карт нет'
                  : filtered
                  ? 'По фильтру карт нет'
                  : hasClient
                  ? 'У клиента пока нет клубных карт'
                  : 'Клубных карт пока нет',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _CardsError extends StatelessWidget {
  const _CardsError({required this.message, required this.onRetry});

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

/// «Моя клубная карта»: при одной карте сразу открывает цифровую карту.
class MyClubCardsScreen extends ConsumerWidget {
  const MyClubCardsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cardsAsync = ref.watch(myClubCardsProvider);
    return cardsAsync.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (error, stackTrace) => Scaffold(
        appBar: AppBar(title: const Text('Моя клубная карта')),
        body: _CardsError(
          message: 'Не удалось загрузить карту: $error',
          onRetry: () => ref.invalidate(myClubCardsProvider),
        ),
      ),
      data: (cards) {
        if (cards.length == 1) {
          return ClubCardDetailScreen(cardId: cards.first.id, isOwn: true);
        }
        return Scaffold(
          appBar: AppBar(title: const Text('Моя клубная карта')),
          body: cards.isEmpty
              ? const _MyCardsEmpty()
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: cards.length,
                  itemBuilder: (context, index) {
                    final card = cards[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        leading: const Icon(Icons.card_membership),
                        title: Text(card.tariffName),
                        subtitle: Text(
                          '№ ${card.cardNumber} · '
                          '${clubCardStatusLabel(card.status)} · '
                          '${clubCardExpiryLabel(card)}',
                        ),
                        onTap: () async {
                          await Navigator.of(context).push<void>(
                            MaterialPageRoute<void>(
                              builder: (context) => ClubCardDetailScreen(
                                cardId: card.id,
                                isOwn: true,
                              ),
                            ),
                          );
                          ref.invalidate(myClubCardsProvider);
                        },
                      ),
                    );
                  },
                ),
        );
      },
    );
  }
}

class _MyCardsEmpty extends StatelessWidget {
  const _MyCardsEmpty();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Text(
          'У вас пока нет клубной карты. Обратитесь к администратору '
          'или менеджеру клуба.',
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}

class _IssueCardDialog extends ConsumerStatefulWidget {
  const _IssueCardDialog({
    required this.initialClientId,
    required this.initialClientName,
  });

  final String? initialClientId;
  final String? initialClientName;

  @override
  ConsumerState<_IssueCardDialog> createState() => _IssueCardDialogState();
}

class _IssueCardDialogState extends ConsumerState<_IssueCardDialog> {
  late String? _clientId = widget.initialClientId;
  String? _tariffId;
  bool _activate = true;
  int? _paymentSource;
  bool _saving = false;
  String? _error;

  Future<void> _issue() async {
    if (_clientId == null || _tariffId == null) {
      setState(() => _error = 'Выберите клиента и вид карты');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(clubCardsApiProvider)
          .issueCard(
            clientId: _clientId!,
            tariffId: _tariffId!,
            activate: _activate,
            paymentSource: _paymentSource,
          );
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = '$error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tariffsAsync = ref.watch(clubCardTariffsProvider(false));
    final clientsAsync = ref.watch(clubCardClientsProvider);
    final tariffs = (tariffsAsync.valueOrNull ?? const <ClubCardTariff>[])
        .where((tariff) => tariff.isActive)
        .toList();
    final clients = clientsAsync.valueOrNull ?? const <User>[];
    final selectedTariff = _tariffId == null
        ? null
        : tariffs.where((tariff) => tariff.id == _tariffId).firstOrNull;
    final hasInitialClient = widget.initialClientId != null;
    final needPayment = (selectedTariff?.price ?? 0) > 0;

    return AlertDialog(
      title: const Text('Выпуск клубной карты'),
      content: SizedBox(
        width: 440,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (hasInitialClient)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.person_outline),
                title: Text(widget.initialClientName ?? 'Клиент'),
                subtitle: const Text('Владелец карты'),
              )
            else
              DropdownButtonFormField<String>(
                key: ValueKey('club-card-issue-client-$_clientId'),
                initialValue: _clientId,
                isExpanded: true,
                menuMaxHeight: 300,
                decoration: InputDecoration(
                  labelText: 'Клиент',
                  border: const OutlineInputBorder(),
                  errorText: clientsAsync.hasError
                      ? 'Не удалось загрузить клиентов'
                      : null,
                  suffixIcon: _clientId == null
                      ? null
                      : IconButton(
                          tooltip: 'Открыть карточку клиента',
                          icon: const Icon(Icons.search),
                          onPressed: () {
                            final client = clients.firstWhereOrNull(
                              (item) => item.id == _clientId,
                            );
                            if (client == null) return;
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => ProfileScreen(user: client),
                              ),
                            );
                          },
                        ),
                ),
                items: [
                  for (final client in clients)
                    DropdownMenuItem(
                      value: client.id,
                      child: Text(
                        '${client.fullName}'
                        '${client.phone == null ? '' : ' · ${client.phone}'}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: _saving
                    ? null
                    : (value) => setState(() => _clientId = value),
              ),
            const SizedBox(height: 10),
            tariffsAsync.when(
              loading: () => const LinearProgressIndicator(),
              error: (error, stackTrace) =>
                  Text('Не удалось загрузить виды карт: $error'),
              data: (_) {
                if (tariffs.isEmpty) {
                  return const Text('Нет видов карт, доступных для продажи.');
                }
                return DropdownButtonFormField<String>(
                  key: ValueKey('club-card-issue-tariff-$_tariffId'),
                  initialValue: _tariffId,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: 'Вид карты',
                    border: const OutlineInputBorder(),
                    suffixIcon: _tariffId == null
                        ? null
                        : IconButton(
                            tooltip: 'Открыть карточку вида карты',
                            icon: const Icon(Icons.search),
                            onPressed: () {
                              final tariff = tariffs.firstWhereOrNull(
                                (item) => item.id == _tariffId,
                              );
                              if (tariff == null) return;
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) =>
                                      ClubCardTariffFormScreen(tariff: tariff),
                                ),
                              );
                            },
                          ),
                  ),
                  items: [
                    for (final tariff in tariffs)
                      DropdownMenuItem(
                        value: tariff.id,
                        child: Text(
                          '${tariff.name} · ${tariff.validityDays} дн.',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: _saving
                      ? null
                      : (value) => setState(() {
                          _tariffId = value;
                          _paymentSource = null;
                        }),
                );
              },
            ),
            if (selectedTariff != null) ...[
              const SizedBox(height: 8),
              Text(
                '${clubCardLimitModeLabel(selectedTariff.visitLimitMode)} · '
                '${clubCardFreezeRulesLabel(selectedTariff)}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 4),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Активировать сразу'),
              subtitle: const Text('Иначе карта останется проданной'),
              value: _activate,
              onChanged: _saving
                  ? null
                  : (value) => setState(() => _activate = value),
            ),
            if (needPayment) ...[
              const SizedBox(height: 6),
              DropdownButtonFormField<int>(
                key: ValueKey('club-card-issue-payment-$_paymentSource'),
                initialValue: _paymentSource ?? -1,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Оплата при выпуске',
                  border: OutlineInputBorder(),
                ),
                items: [
                  const DropdownMenuItem(
                    value: -1,
                    child: Text('Не оплачивать сейчас (долг)'),
                  ),
                  for (final option in manualPaymentSourceOptions)
                    DropdownMenuItem(
                      value: option.value,
                      child: Text(option.label),
                    ),
                ],
                onChanged: _saving
                    ? null
                    : (value) => setState(() {
                        _paymentSource = value == null || value < 0
                            ? null
                            : value;
                      }),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: const Text('Отмена'),
        ),
        FilledButton(
          onPressed: _saving ? null : _issue,
          child: _saving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Выпустить'),
        ),
      ],
    );
  }
}
