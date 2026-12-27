import 'package:fitman_app/modules/equipment/providers/equipment/equipment_provider.dart';
import 'package:fitman_app/modules/equipment/providers/maintenance_provider.dart';
import 'package:fitman_app/modules/equipment/screens/item/equipment_maintenance_history_edit_screen.dart';
import 'package:fitman_app/modules/equipment/widgets/equipment_stats_card.dart';
import 'package:fitman_app/modules/equipment/widgets/filtered_equipment_list.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class MaintenanceDashboardScreen extends ConsumerStatefulWidget {
  const MaintenanceDashboardScreen({super.key});

  @override
  ConsumerState<MaintenanceDashboardScreen> createState() =>
      _MaintenanceDashboardScreenState();
}

class _MaintenanceDashboardScreenState
    extends ConsumerState<MaintenanceDashboardScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  String? _typeId;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openNewRequest() async {
    final itemsAsync = ref.read(allEquipmentItemsProvider);
    final items = itemsAsync.valueOrNull
        ?.where((item) => item.archivedAt == null)
        .toList();
    if (items == null || items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Нет активного оборудования для заявки')),
      );
      return;
    }

    final selectedId = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _MaintenanceEquipmentPickerSheet(items: items),
    );
    if (selectedId == null || !mounted) return;

    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => EquipmentMaintenanceHistoryEditScreen(
          equipmentItemId: selectedId,
        ),
      ),
    );
    if (created == true) {
      ref.invalidate(allEquipmentItemsProvider);
      ref.invalidate(allMaintenanceHistoryProvider);
    }
  }

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 700;
    final types =
        ref.watch(allEquipmentTypesIncludingArchivedProvider).valueOrNull ??
        const <EquipmentType>[];
    final searchField = TextField(
      key: const ValueKey('maintenance-search'),
      controller: _searchController,
      onChanged: (value) => setState(() => _searchQuery = value),
      decoration: InputDecoration(
        isDense: true,
        hintText: 'Поиск по оборудованию',
        prefixIcon: const Icon(Icons.search),
        border: const OutlineInputBorder(),
        suffixIcon: _searchController.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Очистить поиск',
                icon: const Icon(Icons.clear),
                onPressed: () {
                  _searchController.clear();
                  setState(() => _searchQuery = '');
                },
              ),
      ),
    );
    final typeDropdown = DropdownButtonFormField<String?>(
      key: ValueKey('maintenance-type-${_typeId ?? ''}-${types.length}'),
      initialValue: _typeId,
      isExpanded: true,
      decoration: const InputDecoration(
        isDense: true,
        labelText: 'Тип оборудования',
        border: OutlineInputBorder(),
      ),
      items: [
        const DropdownMenuItem<String?>(value: null, child: Text('Все типы')),
        for (final type in types)
          DropdownMenuItem<String?>(
            value: type.id,
            child: Text(
              type.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
      onChanged: (value) => setState(() => _typeId = value),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'ТО оборудования',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(allEquipmentItemsProvider);
          ref.invalidate(allEquipmentTypesIncludingArchivedProvider);
          await ref.read(allEquipmentItemsProvider.future);
        },
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            compact ? 8.0 : 16.0,
            compact ? 12.0 : 16.0,
            compact ? 8.0 : 16.0,
            96.0,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (compact)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    searchField,
                    const SizedBox(height: 8),
                    typeDropdown,
                  ],
                )
              else
                Row(
                  children: [
                    Expanded(child: searchField),
                    const SizedBox(width: 12),
                    SizedBox(width: 260, child: typeDropdown),
                  ],
                ),
              SizedBox(height: compact ? 8 : 16),
              const EquipmentStatsCard(),
              SizedBox(height: compact ? 12 : 24),
              FilteredEquipmentList(
                searchQuery: _searchQuery,
                typeId: _typeId,
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openNewRequest,
        icon: const Icon(Icons.build_circle_outlined),
        label: const Text('Подать заявку'),
      ),
    );
  }
}

class _MaintenanceEquipmentPickerSheet extends StatefulWidget {
  const _MaintenanceEquipmentPickerSheet({required this.items});

  final List<EquipmentItem> items;

  @override
  State<_MaintenanceEquipmentPickerSheet> createState() =>
      _MaintenanceEquipmentPickerSheetState();
}

class _MaintenanceEquipmentPickerSheetState
    extends State<_MaintenanceEquipmentPickerSheet> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.trim().toLowerCase();
    final filtered = widget.items.where((item) {
      if (query.isEmpty) return true;
      return [
        item.inventoryNumber,
        item.typeName ?? '',
        item.roomName ?? '',
      ].join(' ').toLowerCase().contains(query);
    }).toList();

    return SafeArea(
      child: FractionallySizedBox(
        heightFactor: 0.78,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Подать заявку на ТО',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _searchController,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  isDense: true,
                  hintText: 'Поиск по номеру, типу или помещению',
                  prefixIcon: Icon(Icons.search),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: filtered.isEmpty
                    ? const Center(child: Text('Оборудование не найдено'))
                    : ListView.builder(
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final item = filtered[index];
                          return ListTile(
                            leading: const Icon(Icons.fitness_center),
                            title: Text(
                              '${item.inventoryNumber} '
                              '(${item.typeName ?? 'N/A'})',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(
                              item.roomName ?? 'Помещение не назначено',
                            ),
                            onTap: () => Navigator.pop(context, item.id),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
