import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/group_providers.dart';
import './analytic_group_edit_screen.dart';
import '../../widgets/analytic/analytic_group_card.dart';
import '../../widgets/analytic/analytic_group_mailing_dialog.dart';
import 'package:fitman_common/modules/groups/analytic_group.model.dart'; // Import for AnalyticGroup

class AnalyticGroupsScreen extends ConsumerStatefulWidget {
  const AnalyticGroupsScreen({super.key});

  @override
  ConsumerState<AnalyticGroupsScreen> createState() =>
      _AnalyticGroupsScreenState();
}

class _AnalyticGroupsScreenState extends ConsumerState<AnalyticGroupsScreen> {
  String _searchQuery = '';
  bool?
  _isArchivedFilter; // null for 'All', true for 'Archived', false for 'Not Archived'
  AnalyticGroupType? _typeFilter;
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text;
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // --- Widget Builder Functions ---

  AppBar _buildAppBar() {
    return AppBar(
      title: Text(
        'Аналитические группы',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(
          context,
        ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: TextField(
        controller: _searchController,
        decoration: InputDecoration(
          hintText: 'Поиск по названию',
          prefixIcon: const Icon(Icons.search),
          border: const OutlineInputBorder(),
          isDense: true,
        ),
      ),
    );
  }

  Widget _buildFilterChips() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          ChoiceChip(
            label: const Text('Все'),
            selected: _isArchivedFilter == null,
            onSelected: (selected) {
              setState(() {
                _isArchivedFilter = null;
              });
            },
          ),
          Padding(
            padding: const EdgeInsets.only(left: 8.0),
            child: ChoiceChip(
              label: const Text('Активные'),
              selected: _isArchivedFilter == false,
              onSelected: (selected) {
                setState(() {
                  _isArchivedFilter = selected ? false : null;
                });
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 8.0),
            child: ChoiceChip(
              label: const Text('Архивные'),
              selected: _isArchivedFilter == true,
              onSelected: (selected) {
                setState(() {
                  _isArchivedFilter = selected ? true : null;
                });
              },
            ),
          ),
        ],
      ),
    );
  }

  String _typeLabel(AnalyticGroupType type) {
    switch (type) {
      case AnalyticGroupType.corporate:
        return 'Корпоративная';
      case AnalyticGroupType.demographic:
        return 'Демографическая';
      case AnalyticGroupType.financial:
        return 'Финансовая';
      case AnalyticGroupType.behavioral:
        return 'Поведенческая';
      case AnalyticGroupType.custom:
        return 'Произвольная';
    }
  }

  Widget _buildTypeFilter() {
    return DropdownButtonFormField<AnalyticGroupType?>(
      key: ValueKey('analytic-type-filter-${_typeFilter?.name ?? 'all'}'),
      initialValue: _typeFilter,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Тип группы',
        border: OutlineInputBorder(),
        isDense: true,
        contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      ),
      items: [
        const DropdownMenuItem<AnalyticGroupType?>(
          value: null,
          child: Text('Все типы'),
        ),
        for (final type in AnalyticGroupType.values)
          DropdownMenuItem<AnalyticGroupType?>(
            value: type,
            child: Text(_typeLabel(type)),
          ),
      ],
      onChanged: (value) => setState(() => _typeFilter = value),
    );
  }

  Widget _buildTypeAndArchiveFilters() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(flex: 2, child: _buildTypeFilter()),
          const SizedBox(width: 8),
          Flexible(flex: 3, child: _buildFilterChips()),
        ],
      ),
    );
  }

  Widget _buildGroupList(AsyncValue<List<AnalyticGroup>> groupsAsyncValue) {
    return Expanded(
      child: groupsAsyncValue.when(
        data: (groups) {
          final filteredGroups = _typeFilter == null
              ? groups
              : groups.where((group) => group.type == _typeFilter).toList();
          if (filteredGroups.isEmpty) {
            return const Center(
              child: Text('Нет аналитических групп, соответствующих фильтру.'),
            );
          }
          return Padding(
            padding: const EdgeInsets.only(bottom: 80.0),
            child: ListView.builder(
              itemCount: filteredGroups.length,
              itemBuilder: (context, index) {
                final group = filteredGroups[index];
                return AnalyticGroupCard(
                  group: group,
                  onTap: () async {
                    if (group.id == null) return;
                    await Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) =>
                            AnalyticGroupViewScreen(groupId: group.id!),
                      ),
                    );
                    // Обновляем список после возможного редактирования.
                    ref.invalidate(
                      analyticGroupsProvider(
                        searchQuery: _searchQuery,
                        isArchived: _isArchivedFilter,
                      ),
                    );
                  },
                  onEdit: () async {
                    if (group.id == null) return;
                    await Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) =>
                            AnalyticGroupEditScreen(groupId: group.id),
                      ),
                    );
                    ref.invalidate(
                      analyticGroupsProvider(
                        searchQuery: _searchQuery,
                        isArchived: _isArchivedFilter,
                      ),
                    );
                  },
                  onNotify: () async {
                    await showAnalyticGroupMailingDialog(context, ref, group);
                    ref.invalidate(
                      analyticGroupsProvider(
                        searchQuery: _searchQuery,
                        isArchived: _isArchivedFilter,
                      ),
                    );
                  },
                  onDelete: () async {
                    if (group.id == null) return;
                    final confirmed = await showDialog<bool>(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: const Text('Архивировать группу?'),
                        content: Text(
                          'Группа «${group.name}» будет перенесена в архив.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.of(context).pop(false),
                            child: const Text('Отмена'),
                          ),
                          TextButton(
                            onPressed: () => Navigator.of(context).pop(true),
                            child: const Text('Архивировать'),
                          ),
                        ],
                      ),
                    );
                    if (confirmed == true) {
                      await ref
                          .read(
                            analyticGroupsProvider(
                              searchQuery: _searchQuery,
                              isArchived: _isArchivedFilter,
                            ).notifier,
                          )
                          .deleteAnalyticGroup(group.id!);
                    }
                  },
                );
              },
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(child: Text('Ошибка: $error')),
      ),
    );
  }

  FloatingActionButton _buildFloatingActionButton() {
    return FloatingActionButton(
      heroTag: 'analytic_groups_fab',
      onPressed: () async {
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => const AnalyticGroupEditScreen(),
          ),
        );
        // Refresh the list after creating
        ref.invalidate(
          analyticGroupsProvider(
            searchQuery: _searchQuery,
            isArchived: _isArchivedFilter,
          ),
        );
      },
      child: const Icon(Icons.add),
    );
  }

  @override
  Widget build(BuildContext context) {
    final analyticGroupsAsyncValue = ref.watch(
      analyticGroupsProvider(
        searchQuery: _searchQuery,
        isArchived: _isArchivedFilter,
      ),
    );

    return Scaffold(
      appBar: _buildAppBar(),
      body: Column(
        children: [
          _buildSearchBar(),
          _buildTypeAndArchiveFilters(),
          const Divider(),
          _buildGroupList(analyticGroupsAsyncValue),
        ],
      ),
      floatingActionButton: _buildFloatingActionButton(),
    );
  }
}
