import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../permissions/providers/permissions_provider.dart';
import '../providers/club_card_providers.dart';
import '../utils/club_card_ui.dart';
import 'club_card_tariff_form_screen.dart';

/// Каталог «Виды клубных карт» по шаблону дашборда каталогов.
class ClubCardTariffsScreen extends ConsumerStatefulWidget {
  const ClubCardTariffsScreen({super.key});

  @override
  ConsumerState<ClubCardTariffsScreen> createState() =>
      _ClubCardTariffsScreenState();
}

class _ClubCardTariffsScreenState extends ConsumerState<ClubCardTariffsScreen> {
  final TextEditingController _searchController = TextEditingController();
  int? _limitModeFilter;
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

  Future<void> _openForm({ClubCardTariff? tariff, bool edit = false}) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (context) =>
            ClubCardTariffFormScreen(tariff: tariff, startEditing: edit),
      ),
    );
    if (changed == true && mounted) {
      _reload();
    }
  }

  void _reload() {
    ref.invalidate(clubCardTariffsProvider);
  }

  Future<void> _archive(ClubCardTariff tariff) async {
    final reason = await _askReason(
      title: 'Архивировать вид карты?',
      action: 'Архивировать',
    );
    if (reason == null) return;
    try {
      await ref
          .read(clubCardsApiProvider)
          .archiveTariff(tariff.id, reason: reason);
      if (!mounted) return;
      _reload();
      _message('Вид карты «${tariff.name}» в архиве');
    } catch (error) {
      if (!mounted) return;
      _message('Не удалось архивировать: $error');
    }
  }

  Future<void> _unarchive(ClubCardTariff tariff) async {
    try {
      await ref.read(clubCardsApiProvider).unarchiveTariff(tariff.id);
      if (!mounted) return;
      _reload();
      _message('Вид карты «${tariff.name}» восстановлен');
    } catch (error) {
      if (!mounted) return;
      _message('Не удалось восстановить: $error');
    }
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

  void _message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final activeAsync = ref.watch(clubCardTariffsProvider(false));
    final archivedAsync = ref.watch(clubCardTariffsProvider(true));
    final active = activeAsync.valueOrNull ?? const <ClubCardTariff>[];
    final archived = archivedAsync.valueOrNull ?? const <ClubCardTariff>[];
    final all = <ClubCardTariff>[...active, ...archived];
    final source = _showArchived ? archived : active;
    final currentAsync = _showArchived ? archivedAsync : activeAsync;
    final permissions =
        ref.watch(myPermissionsProvider).valueOrNull ?? const <String>{};
    final canCreate = permissions.contains('catalog.club_cards.create');
    final canEdit = permissions.contains('catalog.club_cards.edit');
    final canArchive = permissions.contains('catalog.club_cards.archive');
    final query = _searchController.text.trim().toLowerCase();
    final filtered = source.where((tariff) {
      if (_limitModeFilter != null &&
          tariff.visitLimitMode != _limitModeFilter) {
        return false;
      }
      if (query.isEmpty) return true;
      return tariff.name.toLowerCase().contains(query) ||
          (tariff.description ?? '').toLowerCase().contains(query);
    }).toList()..sort((a, b) => a.name.compareTo(b.name));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Виды клубных карт', overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            tooltip: 'Обновить',
            onPressed: _reload,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: canCreate
          ? FloatingActionButton(
              heroTag: 'club-card-tariff-create',
              tooltip: 'Создать',
              onPressed: () => _openForm(),
              child: const Icon(Icons.add),
            )
          : null,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 900;
          return Column(
            children: [
              if (wide)
                _StatsBar(
                  total: all.length,
                  active: active.length,
                  archived: archived.length,
                  unlimited: all
                      .where(
                        (tariff) =>
                            tariff.visitLimitMode ==
                            ClubCardLimitMode.unlimited,
                      )
                      .length,
                  showArchived: _showArchived,
                  onShowActive: () => setState(() => _showArchived = false),
                  onShowArchived: () => setState(() {
                    _showArchived = true;
                    _limitModeFilter = null;
                  }),
                ),
              _buildFilters(),
              Expanded(
                child: currentAsync.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (error, stackTrace) => _ErrorState(
                    message: 'Не удалось загрузить виды карт: $error',
                    onRetry: _reload,
                  ),
                  data: (_) {
                    if (filtered.isEmpty) {
                      return _EmptyState(
                        filtered: query.isNotEmpty || _limitModeFilter != null,
                        archived: _showArchived,
                      );
                    }
                    return RefreshIndicator(
                      onRefresh: () async {
                        _reload();
                        await ref.read(
                          (_showArchived
                                  ? clubCardTariffsProvider(true)
                                  : clubCardTariffsProvider(false))
                              .future,
                        );
                      },
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1100),
                          child: ListView.builder(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                            itemCount: filtered.length,
                            itemBuilder: (context, index) {
                              final tariff = filtered[index];
                              final isArchived = tariff.archivedAt != null;
                              final actions = <String>[
                                if (canEdit && !isArchived) 'edit',
                                if (canArchive && isArchived) 'unarchive',
                                if (canArchive &&
                                    !isArchived &&
                                    !tariff.isActive)
                                  'archive',
                              ];
                              return _TariffRow(
                                tariff: tariff,
                                onTap: () =>
                                    _openForm(tariff: tariff, edit: false),
                                actions: actions,
                                onAction: (action) {
                                  switch (action) {
                                    case 'edit':
                                      _openForm(tariff: tariff, edit: true);
                                    case 'archive':
                                      _archive(tariff);
                                    case 'unarchive':
                                      _unarchive(tariff);
                                  }
                                },
                              );
                            },
                          ),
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
      key: const ValueKey('club-card-tariff-limit-filter'),
      initialValue: _limitModeFilter ?? -1,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Режим лимита',
        border: OutlineInputBorder(),
        isDense: true,
      ),
      items: const [
        DropdownMenuItem(value: -1, child: Text('Все')),
        DropdownMenuItem(
          value: ClubCardLimitMode.unlimited,
          child: Text('Безлимит'),
        ),
        DropdownMenuItem(
          value: ClubCardLimitMode.total,
          child: Text('Общий лимит'),
        ),
        DropdownMenuItem(
          value: ClubCardLimitMode.perService,
          child: Text('По услугам'),
        ),
      ],
      onChanged: (value) => setState(() {
        _limitModeFilter = value == null || value < 0 ? null : value;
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
            _limitModeFilter = null;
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
              hintText: 'Поиск',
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

class _TariffRow extends StatelessWidget {
  const _TariffRow({
    required this.tariff,
    required this.onTap,
    required this.actions,
    required this.onAction,
  });

  final ClubCardTariff tariff;
  final VoidCallback onTap;
  final List<String> actions;
  final ValueChanged<String> onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final archived = tariff.archivedAt != null;
    final statusColor = archived
        ? theme.colorScheme.outline
        : tariff.isActive
        ? Colors.green
        : Colors.orange;
    final statusText = archived
        ? 'Архив'
        : tariff.isActive
        ? 'Активен'
        : 'Снят с продажи';
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      color: archived ? theme.colorScheme.surfaceContainerHighest : null,
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: archived
              ? theme.colorScheme.surfaceContainerHighest
              : theme.colorScheme.primaryContainer,
          child: Icon(
            Icons.card_membership,
            color: archived
                ? theme.colorScheme.onSurfaceVariant
                : theme.colorScheme.onPrimaryContainer,
          ),
        ),
        title: Text(
          tariff.name,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 2),
            Text(
              '${clubCardLimitModeLabel(tariff.visitLimitMode)} · '
              '${tariff.validityDays} дн. · услуг: ${tariff.services.length}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall,
            ),
            Text(
              clubCardFreezeRulesLabel(tariff),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                statusText,
                style: TextStyle(
                  color: statusColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (archived) ...[
              const SizedBox(width: 6),
              const Icon(Icons.archive_outlined, size: 18),
            ],
            if (actions.isNotEmpty)
              PopupMenuButton<String>(
                tooltip: 'Действия',
                onSelected: onAction,
                itemBuilder: (context) => [
                  if (actions.contains('edit'))
                    const PopupMenuItem(value: 'edit', child: Text('Изменить')),
                  if (actions.contains('unarchive'))
                    const PopupMenuItem(
                      value: 'unarchive',
                      child: Text('Восстановить'),
                    ),
                  if (actions.contains('archive'))
                    const PopupMenuItem(
                      value: 'archive',
                      child: Text('Архивировать'),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _StatsBar extends StatelessWidget {
  const _StatsBar({
    required this.total,
    required this.active,
    required this.archived,
    required this.unlimited,
    required this.showArchived,
    required this.onShowActive,
    required this.onShowArchived,
  });

  final int total;
  final int active;
  final int archived;
  final int unlimited;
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
          _StatTile(
            label: 'В архиве',
            value: '$archived',
            selected: showArchived,
            onTap: onShowArchived,
          ),
          _StatTile(label: 'Безлимитных', value: '$unlimited'),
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

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.filtered, required this.archived});

  final bool filtered;
  final bool archived;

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
                  ? 'Архивных видов карт нет'
                  : filtered
                  ? 'По фильтру видов карт нет'
                  : 'Видов клубных карт пока нет',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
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
