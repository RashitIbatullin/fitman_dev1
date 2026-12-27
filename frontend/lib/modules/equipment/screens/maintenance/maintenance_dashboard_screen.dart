import 'package:fitman_app/modules/equipment/widgets/equipment_stats_card.dart';
import 'package:fitman_app/modules/equipment/widgets/filtered_equipment_list.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class MaintenanceDashboardScreen extends ConsumerWidget {
  const MaintenanceDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final compact = MediaQuery.sizeOf(context).width < 700;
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
