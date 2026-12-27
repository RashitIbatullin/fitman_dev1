import 'package:fitman_app/modules/equipment/providers/equipment/equipment_provider.dart';
import 'package:fitman_app/modules/equipment/screens/item/equipment_item_detail_screen.dart';
import 'package:fitman_app/modules/equipment/utils/schematic_icons.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fitman_app/extensions/equipment_ui_extensions.dart';
import 'package:collection/collection.dart';

class FilteredEquipmentList extends ConsumerWidget {
  const FilteredEquipmentList({
    super.key,
    this.searchQuery = '',
    this.typeId,
  });

  final String searchQuery;
  final String? typeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final allFilteredItems = ref.watch(filteredDashboardEquipmentProvider);
    final query = searchQuery.trim().toLowerCase();
    final filteredItems = allFilteredItems.where((item) {
      if (typeId != null && item.typeId != typeId) return false;
      if (query.isEmpty) return true;
      return [
        item.inventoryNumber,
        item.typeName ?? '',
        item.roomName ?? '',
        item.model ?? '',
        item.serialNumber ?? '',
        item.manufacturer ?? '',
      ].join(' ').toLowerCase().contains(query);
    }).toList();
    final activeFilter = ref.watch(dashboardEquipmentFilterProvider);
    final allTypesAsync = ref.watch(allEquipmentTypesIncludingArchivedProvider);
    final textTheme = Theme.of(context).textTheme;
    final compact = MediaQuery.sizeOf(context).width < 700;

    final title = activeFilter == null
        ? null
        : 'Оборудование: ${activeFilter.displayName}';

    return allTypesAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, stack) => Center(child: Text('Ошибка загрузки типов: $err')),
      data: (allTypes) {
        if (filteredItems.isEmpty) {
          final filtersApplied = query.isNotEmpty || typeId != null;
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text(
                filtersApplied
                    ? 'Нет оборудования по выбранным фильтрам'
                    : 'Нет оборудования в статусе '
                          '"${activeFilter?.displayName ?? 'Все'}"',
              ),
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (title != null) ...[
              Text(
                title,
                style: compact
                    ? textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      )
                    : textTheme.titleLarge,
              ),
              SizedBox(height: compact ? 4 : 8),
            ],
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: filteredItems.length,
              itemBuilder: (context, index) {
                final item = filteredItems[index];
                final type =
                    allTypes.firstWhereOrNull((t) => t.id == item.typeId);
                final icon = getSchematicIcon(type?.schematicIcon);
                void onTap() {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => EquipmentItemDetailScreen(
                        itemId: item.id,
                      ),
                    ),
                  );
                }

                if (compact) {
                  return _CompactEquipmentCard(
                    item: item,
                    icon: icon,
                    onTap: onTap,
                  );
                }

                return Card(
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  child: ListTile(
                    leading: Icon(icon),
                    title: Text(
                        '${item.inventoryNumber} (${item.typeName ?? 'N/A'})'),
                    subtitle: Text(item.roomName ?? 'Помещение не назначено'),
                    trailing: Chip(
                      label: Text(item.status.displayName),
                      backgroundColor:
                          item.status.color.withAlpha((255 * 0.2).round()),
                    ),
                    onTap: onTap,
                  ),
                );
              },
            ),
          ],
        );
      },
    );
  }
}

class _CompactEquipmentCard extends StatelessWidget {
  const _CompactEquipmentCard({
    required this.item,
    required this.icon,
    required this.onTap,
  });

  final EquipmentItem item;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${item.inventoryNumber} (${item.typeName ?? 'N/A'})',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.roomName ?? 'Помещение не назначено',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Chip(
                          label: Text(item.status.displayName),
                          labelStyle: theme.textTheme.labelSmall,
                          backgroundColor: item.status.color
                              .withAlpha((255 * 0.2).round()),
                          visualDensity: VisualDensity.compact,
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          labelPadding:
                              const EdgeInsets.symmetric(horizontal: 2),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
