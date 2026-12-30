import 'package:fitman_app/modules/employees/screens/competency_employee_list_screen.dart';
import 'package:fitman_app/modules/club_cards/screens/club_card_tariffs_screen.dart';
import 'package:fitman_app/modules/equipment/screens/maintenance/maintenance_dashboard_screen.dart';
import 'package:fitman_app/modules/equipment/screens/dashboard/equipment_dashboard_screen.dart';
import 'package:fitman_app/modules/equipment/screens/standards/repair_time_standards_screen.dart';
import 'package:fitman_app/modules/equipment/screens/type/equipment_types_list_screen.dart';
import 'package:fitman_app/modules/rooms/screens/dashboard/rooms_dashboard_screen.dart';
import 'package:fitman_app/modules/support_staff/screens/support_staff_list_screen.dart';
import 'package:fitman_app/modules/groups/screens/analytic/partner_companies_screen.dart';
import 'package:flutter/material.dart';

import '../../modules/catalogs/configs/catalog_configs.dart';
import '../../modules/catalogs/ui/catalog_dashboard_screen.dart';
import 'work_schedule_screen.dart';

/// Список каталогов для администратора.
class CatalogsScreen extends StatelessWidget {
  const CatalogsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Каталоги')),
      body: ListView(
        children: [
          _tile(
            context,
            icon: Icons.room,
            title: 'Помещения',
            builder: (_) => const RoomsDashboardScreen(),
          ),
          ExpansionTile(
            leading: const Icon(Icons.handyman_outlined),
            title: const Text('Оборудование'),
            childrenPadding: const EdgeInsets.only(left: 16),
            children: [
              _tile(
                context,
                icon: Icons.fitness_center,
                title: 'Оборудование',
                builder: (_) => const EquipmentDashboardScreen(),
              ),
              _tile(
                context,
                icon: Icons.category_outlined,
                title: 'Типы оборудования',
                builder: (_) => const EquipmentTypesListScreen(),
              ),
              _tile(
                context,
                icon: Icons.timer_outlined,
                title: 'Нормативы времени ремонта',
                builder: (_) => const RepairTimeStandardsScreen(),
              ),
              _tile(
                context,
                icon: Icons.build_outlined,
                title: 'ТО оборудования',
                builder: (_) => const MaintenanceDashboardScreen(),
              ),
              _tile(
                context,
                icon: Icons.school_outlined,
                title: 'Компетенции',
                builder: (_) => const CompetencyEmployeeListScreen(),
              ),
            ],
          ),
          ExpansionTile(
            leading: const Icon(Icons.accessibility_new),
            title: const Text('Упражнения'),
            childrenPadding: const EdgeInsets.only(left: 16),
            children: [
              _tile(
                context,
                icon: Icons.directions_run,
                title: 'Виды упражнений',
                builder: (_) =>
                    CatalogDashboardScreen(config: exerciseKindsCatalogConfig),
              ),
              _tile(
                context,
                icon: Icons.list_alt,
                title: 'Типы упражнений',
                builder: (_) => CatalogDashboardScreen(
                  config: exerciseTypesCatalogConfig,
                ),
              ),
              _tile(
                context,
                icon: Icons.accessibility,
                title: 'Упражнения',
                builder: (_) =>
                    CatalogDashboardScreen(config: exercisesCatalogConfig),
              ),
              _tile(
                context,
                icon: Icons.assignment,
                title: 'Наборы упражнений',
                builder: (_) =>
                    CatalogDashboardScreen(config: exerciseSetsCatalogConfig),
              ),
            ],
          ),
          _tile(
            context,
            icon: Icons.library_books,
            title: 'Планы тренировок',
            builder: (_) =>
                CatalogDashboardScreen(config: trainingPlansCatalogConfig),
          ),
          _tile(
            context,
            icon: Icons.calendar_month,
            title: 'Дежурства сотрудников',
            builder: (_) =>
                CatalogDashboardScreen(config: dutyScheduleCatalogConfig),
          ),
          _tile(
            context,
            icon: Icons.school,
            title: 'Квалификации',
            builder: (_) =>
                CatalogDashboardScreen(config: qualificationsCatalogConfig),
          ),
          _tile(
            context,
            icon: Icons.card_membership,
            title: 'Виды клубных карт',
            builder: (_) => const ClubCardTariffsScreen(),
          ),
          _tile(
            context,
            icon: Icons.business_outlined,
            title: 'Компании-партнёры',
            builder: (_) => const PartnerCompaniesScreen(),
          ),
          _tile(
            context,
            icon: Icons.people,
            title: 'Вспом. персонал',
            builder: (_) => const SupportStaffListScreen(),
          ),
          _tile(
            context,
            icon: Icons.schedule,
            title: 'Расписание работы центра',
            builder: (_) => const WorkScheduleScreen(),
          ),
          _tile(
            context,
            icon: Icons.flag,
            title: 'Цели тренировок',
            builder: (_) => CatalogDashboardScreen(config: goalsCatalogConfig),
          ),
          _tile(
            context,
            icon: Icons.trending_up,
            title: 'Уровни фитнес-подготовки',
            builder: (_) => CatalogDashboardScreen(config: levelsCatalogConfig),
          ),
        ],
      ),
    );
  }

  Widget _tile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required WidgetBuilder builder,
  }) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      onTap: () {
        Navigator.push(context, MaterialPageRoute<void>(builder: builder));
      },
    );
  }
}
