import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../permissions/providers/permissions_provider.dart';
import '../../users/providers/auth_provider.dart';
import '../providers/catalog_providers.dart';
import 'catalog_form_screen.dart';
import 'catalog_screen_config.dart';

/// Общий каркас экрана-каталога: фильтры, список, карточка и действия.
///
/// Плашки показателей показываются только на широких экранах (веб/десктоп):
/// на смартфоне они отнимают слишком много места. Показатели считаются по
/// всем данным (активные + архивные), а не по отфильтрованной выборке.
class CatalogDashboardScreen<T> extends ConsumerStatefulWidget {
  const CatalogDashboardScreen({super.key, required this.config});

  final CatalogScreenConfig<T> config;

  @override
  ConsumerState<CatalogDashboardScreen<T>> createState() =>
      _CatalogDashboardScreenState<T>();
}

class _CatalogDashboardScreenState<T>
    extends ConsumerState<CatalogDashboardScreen<T>> {
  final TextEditingController _searchController = TextEditingController();

  String? _groupFilter;
  String? _ownerFilter;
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

  CatalogScreenConfig<T> get _config => widget.config;

  void _reload() {
    ref.invalidate(_config.provider);
  }

  @override
  Widget build(BuildContext context) {
    final config = _config;
    final activeAsync = ref.watch(config.provider(false));
    final archivedAsync = ref.watch(config.provider(true));
    final active = activeAsync.valueOrNull ?? <T>[];
    final archived = archivedAsync.valueOrNull ?? <T>[];
    final all = <T>[...active, ...archived];
    final source = _showArchived ? archived : active;
    final currentAsync = _showArchived ? archivedAsync : activeAsync;

    final permissions =
        ref.watch(myPermissionsProvider).valueOrNull ?? const <String>{};
    final user = ref.watch(authProvider).valueOrNull?.user;
    final roles = user?.roles.map((role) => role.name).toSet() ?? const {};

    bool hasPermission(String action) =>
        permissions.contains('${config.resource}.$action');

    bool canModify(T item, String action) {
      if (!hasPermission(action)) return false;
      if (!config.trainerOwned) return true;
      if (roles.contains('admin')) return true;
      return config.createdByOf(item) == user?.id;
    }

    final groups = <String>{
      ...?config.groupOptions?.call(ref),
      ...source.map(config.groupOf),
    }.where((group) => group.isNotEmpty).toList()..sort();
    final effectiveGroup = _groupFilter != null && groups.contains(_groupFilter)
        ? _groupFilter
        : null;
    final ownerOf = config.ownerOf;
    final owners = ownerOf == null
        ? const <String>[]
        : (source
              .map(ownerOf)
              .where((owner) => owner.isNotEmpty)
              .toSet()
              .toList()
            ..sort());
    final effectiveOwner = _ownerFilter != null && owners.contains(_ownerFilter)
        ? _ownerFilter
        : null;

    final query = _searchController.text.trim().toLowerCase();
    final filtered = source.where((item) {
      if (effectiveGroup != null && config.groupOf(item) != effectiveGroup) {
        return false;
      }
      if (effectiveOwner != null && ownerOf?.call(item) != effectiveOwner) {
        return false;
      }
      if (query.isEmpty) return true;
      return config.searchTextOf(item).toLowerCase().contains(query);
    }).toList()..sort((a, b) => config.titleOf(a).compareTo(config.titleOf(b)));

    final canCreate = hasPermission('create');

    return Scaffold(
      appBar: AppBar(
        title: Text(config.title, overflow: TextOverflow.ellipsis),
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
              heroTag: 'catalog-create-${config.path}',
              tooltip: 'Создать',
              onPressed: _openCreate,
              child: const Icon(Icons.add),
            )
          : null,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 900;
          return Column(
            children: [
              if (wide && !config.listOnly)
                _CatalogStatsBar(
                  stats: [
                    _CatalogStat('Всего', all.length, () {
                      setState(() => _showArchived = false);
                    }),
                    _CatalogStat('Активных', active.length, () {
                      setState(() => _showArchived = false);
                    }),
                    _CatalogStat('В архиве', archived.length, () {
                      setState(() {
                        _showArchived = true;
                        _groupFilter = null;
                        _ownerFilter = null;
                      });
                    }),
                    _CatalogStat(
                      config.extraStatLabel,
                      config.extraStatValue(all).toString(),
                    ),
                  ],
                ),
              if (!config.listOnly)
                _buildFilters(
                  context,
                  groups,
                  effectiveGroup,
                  owners,
                  effectiveOwner,
                ),
              Expanded(
                child: currentAsync.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (error, stackTrace) => _ErrorState(
                    message: 'Не удалось загрузить каталог: $error',
                    onRetry: _reload,
                  ),
                  data: (_) {
                    if (filtered.isEmpty) {
                      return _EmptyState(
                        icon: config.icon,
                        filtered:
                            query.isNotEmpty ||
                            effectiveGroup != null ||
                            effectiveOwner != null,
                        archived: _showArchived,
                      );
                    }
                    return RefreshIndicator(
                      onRefresh: () async {
                        _reload();
                      },
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1100),
                          child: ListView.builder(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                            itemCount: filtered.length,
                            itemBuilder: (context, index) {
                              final item = filtered[index];
                              return _buildRow(
                                context,
                                item,
                                canModify: canModify,
                                canClone: config.cloneable && canCreate,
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

  Widget _buildFilters(
    BuildContext context,
    List<String> groups,
    String? effectiveGroup,
    List<String> owners,
    String? effectiveOwner,
  ) {
    final theme = Theme.of(context);
    final compact = MediaQuery.sizeOf(context).width < 700;
    final groupDropdown = groups.isEmpty
        ? null
        : DropdownButtonFormField<String>(
            key: ValueKey('catalog-group-${_config.path}'),
            value: effectiveGroup ?? '',
            isExpanded: true,
            decoration: InputDecoration(
              labelText: _config.groupLabel,
              border: const OutlineInputBorder(),
              isDense: true,
              labelStyle: compact ? theme.textTheme.labelSmall : null,
              contentPadding: compact
                  ? const EdgeInsets.symmetric(horizontal: 8, vertical: 10)
                  : null,
            ),
            items: [
              const DropdownMenuItem(value: '', child: Text('Все')),
              for (final group in groups)
                DropdownMenuItem(
                  value: group,
                  child: Text(group, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (value) => setState(() {
              _groupFilter = value == null || value.isEmpty ? null : value;
            }),
          );
    final ownerDropdown = owners.isEmpty
        ? null
        : DropdownButtonFormField<String>(
            key: ValueKey('catalog-owner-${_config.path}'),
            value: effectiveOwner ?? '',
            isExpanded: true,
            decoration: InputDecoration(
              labelText: 'Автор',
              border: const OutlineInputBorder(),
              isDense: true,
              labelStyle: compact ? theme.textTheme.labelSmall : null,
              contentPadding: compact
                  ? const EdgeInsets.symmetric(horizontal: 8, vertical: 10)
                  : null,
            ),
            items: [
              const DropdownMenuItem(value: '', child: Text('Все')),
              for (final owner in owners)
                DropdownMenuItem(
                  value: owner,
                  child: Text(owner, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (value) => setState(() {
              _ownerFilter = value == null || value.isEmpty ? null : value;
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
            _groupFilter = null;
            _ownerFilter = null;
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
          if (compact)
            Row(
              children: [
                if (groupDropdown != null) Expanded(child: groupDropdown),
                if (groupDropdown != null && ownerDropdown != null)
                  const SizedBox(width: 6),
                if (ownerDropdown != null) Expanded(child: ownerDropdown),
                if (groupDropdown != null || ownerDropdown != null)
                  const SizedBox(width: 6),
                FilterChip(
                  label: const Text('Архив'),
                  labelStyle: theme.textTheme.labelSmall,
                  selected: _showArchived,
                  visualDensity: VisualDensity.compact,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  onSelected: (value) => setState(() {
                    _showArchived = value;
                    _groupFilter = null;
                    _ownerFilter = null;
                  }),
                ),
              ],
            )
          else
            Row(
              children: [
                  if (groupDropdown != null) Expanded(child: groupDropdown),
                  if (ownerDropdown != null) ...[
                    if (groupDropdown != null) const SizedBox(width: 12),
                    Expanded(child: ownerDropdown),
                  ],
                  if (groupDropdown != null || ownerDropdown != null)
                    const SizedBox(width: 12),
                  archiveSwitch,
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildRow(
    BuildContext context,
    T item, {
    required bool Function(T item, String action) canModify,
    required bool canClone,
  }) {
    final config = _config;
    final theme = Theme.of(context);
    final archived = config.archivedAtOf(item) != null;
    final canEdit = canModify(item, 'edit');
    final canArchive = canModify(item, 'archive');
    final actions = <String>[
      if (canEdit) 'edit',
      if (canClone) 'clone',
      if (canArchive && archived) 'unarchive',
      if (canArchive && !archived) 'archive',
    ];
    final group = config.groupOf(item);
    final owner = config.ownerOf?.call(item) ?? '';
    final metric = config.metricOf(item);

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      color: archived ? theme.colorScheme.surfaceContainerHighest : null,
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        onTap: () => _openView(item, canEdit: canEdit),
        leading: CircleAvatar(
          backgroundColor: archived
              ? theme.colorScheme.surfaceContainerHighest
              : theme.colorScheme.primaryContainer,
          child: Icon(
            config.icon,
            color: archived
                ? theme.colorScheme.onSurfaceVariant
                : theme.colorScheme.onPrimaryContainer,
          ),
        ),
        title: Text(
          config.titleOf(item),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 2),
            Text(
              group.isEmpty ? config.singular : group,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall,
            ),
            if (owner.isNotEmpty)
              Text(
                'Автор: $owner',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            if (metric.isNotEmpty)
              Text(
                metric,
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
            if (config.path == 'exercises')
              IconButton(
                tooltip: 'Открыть карточку упражнения',
                icon: const Icon(Icons.search, size: 18),
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                onPressed: () => _openView(item, canEdit: canEdit),
              ),
            if (actions.isNotEmpty)
              PopupMenuButton<String>(
                tooltip: 'Действия',
                onSelected: (action) => _onAction(item, action),
                itemBuilder: (context) => [
                  if (actions.contains('edit'))
                    const PopupMenuItem(value: 'edit', child: Text('Изменить')),
                  if (actions.contains('clone'))
                    const PopupMenuItem(
                      value: 'clone',
                      child: Text('Клонировать'),
                    ),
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

  Future<void> _onAction(T item, String action) async {
    switch (action) {
      case 'edit':
        await _openEdit(item);
      case 'clone':
        await _clone(item);
      case 'archive':
        await _archive(item);
      case 'unarchive':
        await _unarchive(item);
    }
  }

  Future<void> _openCreate() async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (context) =>
            CatalogFormScreen<T>(config: _config, mode: CatalogFormMode.create),
      ),
    );
    if (created == true) _reload();
  }

  Future<void> _openView(T item, {required bool canEdit}) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (context) => CatalogFormScreen<T>(
          config: _config,
          item: item,
          mode: CatalogFormMode.view,
          canEdit: canEdit,
        ),
      ),
    );
    if (changed == true) _reload();
  }

  Future<void> _openEdit(T item) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (context) => CatalogFormScreen<T>(
          config: _config,
          item: item,
          mode: CatalogFormMode.edit,
        ),
      ),
    );
    if (saved == true) _reload();
  }

  Future<void> _clone(T item) async {
    try {
      final config = _config;
      final id = config.toJson(item)['id']?.toString() ?? '';
      await ref
          .read(catalogAdminApiProvider)
          .clone(config.path, id, config.parse);
      _reload();
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Создана копия записи')));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Не удалось клонировать: $error')));
    }
  }

  Future<void> _archive(T item) async {
    final reason = await _askArchiveReason();
    if (reason == null || !mounted) return;
    try {
      final id = _config.toJson(item)['id']?.toString() ?? '';
      await ref
          .read(catalogAdminApiProvider)
          .archive(_config.path, id, reason: reason);
      _reload();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Запись перенесена в архив')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось архивировать: $error')),
      );
    }
  }

  Future<void> _unarchive(T item) async {
    try {
      final id = _config.toJson(item)['id']?.toString() ?? '';
      await ref.read(catalogAdminApiProvider).unarchive(_config.path, id);
      _reload();
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Запись восстановлена')));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось восстановить: $error')),
      );
    }
  }

  Future<String?> _askArchiveReason() async {
    final controller = TextEditingController();
    var errorText = '';
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Архивировать: ${_config.singular}'),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: InputDecoration(
              labelText: 'Причина архивации',
              errorText: errorText.isEmpty ? null : errorText,
              border: const OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Отмена'),
            ),
            FilledButton(
              onPressed: () {
                final reason = controller.text.trim();
                if (reason.isEmpty) {
                  setDialogState(() => errorText = 'Укажите причину');
                  return;
                }
                Navigator.pop(dialogContext, reason);
              },
              child: const Text('Архивировать'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    return result;
  }
}

class _CatalogStat {
  const _CatalogStat(this.label, this.value, [this.onTap]);

  final String label;
  final Object value;
  final VoidCallback? onTap;
}

class _CatalogStatsBar extends StatelessWidget {
  const _CatalogStatsBar({required this.stats});

  final List<_CatalogStat> stats;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: SizedBox(
        height: 64,
        child: Row(
          children: [
            for (var i = 0; i < stats.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: Card(
                  margin: EdgeInsets.zero,
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: stats[i].onTap,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${stats[i].value}',
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            stats[i].label,
                            style: theme.textTheme.bodySmall,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.icon,
    required this.filtered,
    required this.archived,
  });

  final IconData icon;
  final bool filtered;
  final bool archived;

  @override
  Widget build(BuildContext context) {
    final message = filtered
        ? 'Ничего не найдено по текущим фильтрам'
        : archived
        ? 'В архиве пока нет записей'
        : 'Записей пока нет';
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            filtered ? Icons.search_off : icon,
            size: 44,
            color: Theme.of(context).colorScheme.outline,
          ),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
        ],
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
            const Icon(Icons.error_outline, size: 44),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: onRetry, child: const Text('Повторить')),
          ],
        ),
      ),
    );
  }
}
