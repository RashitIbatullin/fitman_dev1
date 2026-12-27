import 'package:fitman_app/modules/equipment/providers/equipment/equipment_provider.dart';
import 'package:fitman_common/modules/equipment/equipment/equipment_status.enum.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class EquipmentStatsCard extends ConsumerWidget {
  const EquipmentStatsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(equipmentStatsProvider);
    final theme = Theme.of(context);
    final activeFilter = ref.watch(dashboardEquipmentFilterProvider);

    void setFilter(EquipmentStatus? status) {
      ref.read(dashboardEquipmentFilterProvider.notifier).state = status;
    }

    List<Widget> buildTiles({required bool compact}) => [
      _StatTile(
        title: 'Всего',
        value: stats.total.toString(),
        color: theme.colorScheme.secondary,
        isActive: activeFilter == null,
        onTap: () => setFilter(null),
        compact: compact,
      ),
      _StatTile(
        title: 'Доступно',
        value: stats.available.toString(),
        color: Colors.green,
        isActive: activeFilter == EquipmentStatus.available,
        onTap: () => setFilter(EquipmentStatus.available),
        compact: compact,
      ),
      _StatTile(
        title: 'В работе',
        value: stats.inUse.toString(),
        color: Colors.blue,
        isActive: activeFilter == EquipmentStatus.inUse,
        onTap: () => setFilter(EquipmentStatus.inUse),
        compact: compact,
      ),
      _StatTile(
        title: 'На ТО',
        value: stats.inMaintenance.toString(),
        color: Colors.orange,
        isActive: activeFilter == EquipmentStatus.maintenance,
        onTap: () => setFilter(EquipmentStatus.maintenance),
        compact: compact,
      ),
      _StatTile(
        title: 'Неисправно',
        value: stats.outOfOrder.toString(),
        color: theme.colorScheme.error,
        isActive: activeFilter == EquipmentStatus.outOfOrder,
        onTap: () => setFilter(EquipmentStatus.outOfOrder),
        compact: compact,
      ),
    ];

    return Card(
      margin: EdgeInsets.zero,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 600;
          final tiles = buildTiles(compact: compact);
          if (!compact) {
            return Padding(
              padding: const EdgeInsets.all(16.0),
              child: Wrap(
                spacing: 16.0,
                runSpacing: 16.0,
                alignment: WrapAlignment.spaceAround,
                children: tiles,
              ),
            );
          }
          return Padding(
            padding: const EdgeInsets.all(6.0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < tiles.length; i++) ...[
                  if (i > 0) const SizedBox(width: 4.0),
                  Expanded(child: tiles[i]),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.title,
    required this.value,
    this.color,
    required this.isActive,
    required this.onTap,
    this.compact = false,
  });

  final String title;
  final String value;
  final Color? color;
  final bool isActive;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: compact
            ? const EdgeInsets.symmetric(horizontal: 2, vertical: 6)
            : const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isActive
              ? colorScheme.primary.withAlpha((255 * 0.1).round())
              : null,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isActive ? colorScheme.primary : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                maxLines: 1,
                style: (compact
                        ? textTheme.titleLarge
                        : textTheme.headlineMedium)
                    ?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
              ),
            ),
            if (compact) const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                title,
                maxLines: 1,
                style: compact ? textTheme.labelSmall : textTheme.bodyMedium,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
