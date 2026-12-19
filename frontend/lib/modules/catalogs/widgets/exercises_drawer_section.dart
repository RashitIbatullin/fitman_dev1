import 'package:flutter/material.dart';

import '../configs/catalog_configs.dart';
import '../ui/catalog_dashboard_screen.dart';

/// Подменю «Упражнения» для бокового меню сотрудников.
class ExercisesDrawerSection extends StatelessWidget {
  const ExercisesDrawerSection({super.key});

  @override
  Widget build(BuildContext context) {
    return ExpansionTile(
      leading: const Icon(Icons.accessibility_new),
      title: const Text('Упражнения'),
      childrenPadding: const EdgeInsets.only(left: 16),
      children: [
        _tile(
          context,
          icon: Icons.directions_run,
          title: 'Виды упражнений',
          page: CatalogDashboardScreen(config: exerciseKindsCatalogConfig),
        ),
        _tile(
          context,
          icon: Icons.list_alt,
          title: 'Типы упражнений',
          page: CatalogDashboardScreen(config: exerciseTypesCatalogConfig),
        ),
        _tile(
          context,
          icon: Icons.accessibility,
          title: 'Упражнения',
          page: CatalogDashboardScreen(config: exercisesCatalogConfig),
        ),
        _tile(
          context,
          icon: Icons.assignment,
          title: 'Наборы упражнений',
          page: CatalogDashboardScreen(config: exerciseSetsCatalogConfig),
        ),
        _tile(
          context,
          icon: Icons.library_books,
          title: 'Планы тренировок',
          page: CatalogDashboardScreen(config: trainingPlansCatalogConfig),
        ),
        _tile(
          context,
          icon: Icons.trending_up,
          title: 'Уровни фитнес-подготовки',
          page: CatalogDashboardScreen(config: levelsCatalogConfig),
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
