import 'package:fitman_app/modules/equipment/providers/equipment/equipment_provider.dart';
import 'package:fitman_app/modules/equipment/providers/maintenance_provider.dart';
import 'package:fitman_app/modules/equipment/screens/item/equipment_maintenance_history_edit_screen.dart';
import 'package:fitman_app/modules/equipment/widgets/equipment_stats_card.dart';
import 'package:fitman_app/modules/equipment/widgets/filtered_equipment_list.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class MaintenanceDashboardScreen extends ConsumerWidget {
  const MaintenanceDashboardScreen({super.key});

  Future<void> _openNewRequest(BuildContext context, WidgetRef ref) async {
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
    if (selectedId == null || !context.mounted) return;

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
  Widget build(BuildContext context, WidgetRef ref) {
    final compact = MediaQuery.sizeOf(context).width < 700;
    final newRequestButton = FilledButton.icon(
      onPressed: () => _openNewRequest(context, ref),
      icon: const Icon(Icons.build_circle_outlined),
      label: const Text('Подать заявку'),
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
          // Invalidate providers to refetch data
          // ref.invalidate(allEquipmentItemsProvider);
          // ref.invalidate(allMaintenanceHistoryProvider);
        },
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            compact ? 8.0 : 16.0,
            compact ? 12.0 : 16.0,
            compact ? 8.0 : 16.0,
            24.0,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const EquipmentStatsCard(),
              SizedBox(height: compact ? 12 : 24),
              if (compact)
                SizedBox(width: double.infinity, child: newRequestButton)
              else
                Align(
                  alignment: Alignment.centerRight,
                  child: newRequestButton,
                ),
              SizedBox(height: compact ? 8 : 12),
              const FilteredEquipmentList(),
              const SizedBox(height: 24),
              // Other dashboard widgets will go here
            ],
          ),
        ),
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
