import 'package:flutter/material.dart';

import '../screens/dashboard/equipment_dashboard_screen.dart';
import '../screens/maintenance/maintenance_dashboard_screen.dart';

/// Подменю «Оборудование» для бокового меню сотрудников.
class EquipmentDrawerSection extends StatelessWidget {
  const EquipmentDrawerSection({super.key});

  @override
  Widget build(BuildContext context) {
    return ExpansionTile(
      leading: const Icon(Icons.handyman_outlined),
      title: const Text('Оборудование'),
      childrenPadding: const EdgeInsets.only(left: 16),
      children: [
        _tile(
          context,
          icon: Icons.inventory_2_outlined,
          title: 'Оборудование',
          page: const EquipmentDashboardScreen(),
        ),
        _tile(
          context,
          icon: Icons.build_outlined,
          title: 'Заявки ТО',
          page: const MaintenanceDashboardScreen(),
        ),
      ],
    );
  }

  Widget _tile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required Widget page,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.only(left: 32, right: 16),
      leading: Icon(icon, size: 20),
      title: Text(title),
      onTap: () {
        Navigator.pop(context);
        Navigator.push(context, MaterialPageRoute<void>(builder: (_) => page));
      },
    );
  }
}
