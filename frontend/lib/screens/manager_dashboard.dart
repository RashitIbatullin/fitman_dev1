import 'package:fitman_app/widgets/logout_button.dart';
import 'package:fitman_app/modules/notifications/widgets/notification_bell.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fitman_app/screens/shared/profile_screen.dart';

import '../modules/users/providers/auth_provider.dart';
import '../modules/offline/utils/logout_guard.dart';
import '../modules/roles/widgets/role_dialog_manager.dart';
import 'manager/schedule_page.dart';
import '../modules/schedule/screens/training_slots_screen.dart';
import '../modules/rooms/screens/dashboard/rooms_dashboard_screen.dart';
import 'manager/user_list_page.dart';
import 'manager/timesheet_page.dart';
import 'package:fitman_app/modules/reports/screens/trainer_load_report_screen.dart';
import 'package:fitman_app/modules/reports/screens/client_dynamics_report_screen.dart';
import 'package:fitman_app/modules/reports/screens/client_progress_report_screen.dart';
import 'package:fitman_app/modules/reports/screens/lesson_stats_report_screen.dart';
import 'package:fitman_app/modules/reports/screens/revenue_report_screen.dart';
import 'package:fitman_app/modules/reports/screens/room_load_report_screen.dart';
import 'package:fitman_app/modules/reports/screens/payroll_report_screen.dart';
import 'package:fitman_app/modules/reports/screens/equipment_usage_report_screen.dart';
import 'package:fitman_app/modules/reports/screens/maintenance_report_screen.dart';
import 'package:fitman_app/modules/reports/screens/club_card_sales_report_screen.dart';
import 'package:fitman_app/modules/reports/screens/service_sales_report_screen.dart';
import 'package:fitman_app/modules/reports/screens/group_activity_report_screen.dart';
import 'package:fitman_app/modules/groups/screens/training/training_groups_screen.dart';
import 'package:fitman_app/modules/groups/screens/analytic/analytic_groups_screen.dart';
import 'package:fitman_app/modules/catalogs/widgets/exercises_drawer_section.dart';
import 'package:fitman_app/modules/equipment/widgets/equipment_drawer_section.dart';

import 'package:fitman_app/modules/services/screens/services_dashboard_screen.dart';
import 'package:fitman_app/modules/club_cards/screens/club_cards_screen.dart';
import 'package:fitman_app/theme/theme_mode_tile.dart';
import 'package:fitman_app/modules/leads/screens/leads_admin_screen.dart';
import 'package:fitman_app/modules/admin_dashboard/screens/admin_home_screen.dart';
import 'package:fitman_app/modules/manager_dashboard/providers/manager_dashboard_providers.dart';
import 'package:fitman_app/modules/chat/screens/chat_list_screen.dart';

class ManagerDashboard extends ConsumerWidget {
  final User? manager;
  final bool showBackButton;
  const ManagerDashboard({
    super.key,
    this.manager,
    required this.showBackButton,
  });

  Future<void> _showLogoutDialog(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Подтверждение выхода'),
          content: const Text('Вы уверены, что хотите выйти?'),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Нет'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Да'),
            ),
          ],
        );
      },
    );

    if (confirmed == true && context.mounted) {
      if (!await confirmOfflineLogout(context, ref)) return;
      await ref.read(authProvider.notifier).logout();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = manager ?? ref.watch(authProvider).value!.user!;
    final managerId = manager?.id ?? user.id;

    void navigateTo(Widget page) {
      Navigator.push(context, MaterialPageRoute(builder: (context) => page));
    }

    void handleDrawerTap(Widget? page) {
      Navigator.pop(context); // Close drawer first
      if (page != null) {
        navigateTo(page);
      }
    }

    void onBottomNavTapped(int index) {
      switch (index) {
        case 0:
          // Already on the main screen, do nothing.
          break;
        case 1:
          navigateTo(const UserListPage());
          break;
        case 2:
          navigateTo(SchedulePage(managerId: managerId));
          break;
        case 3:
          navigateTo(const TimesheetPage());
          break;
      }
    }

    return Scaffold(
      appBar: AppBar(
        leading: showBackButton ? const BackButton() : null,
        title: manager == null ? null : Text(user.shortName),
        actions: [
          const NotificationBell(),
          if (manager == null) const LogoutButton(),
          if (showBackButton)
            Builder(
              builder: (context) => IconButton(
                icon: const Icon(Icons.menu),
                onPressed: () => Scaffold.of(context).openDrawer(),
                tooltip: MaterialLocalizations.of(context).openAppDrawerTooltip,
              ),
            ),
        ],
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            UserAccountsDrawerHeader(
              accountName: Text(user.fullName),
              accountEmail: const SizedBox.shrink(),
              currentAccountPicture: CircleAvatar(
                backgroundImage: user.photoUrl != null
                    ? NetworkImage(user.photoUrl!)
                    : null,
                child: user.photoUrl == null
                    ? Text(user.shortName.isNotEmpty ? user.shortName[0] : '')
                    : null,
              ),
            ),
            ListTile(
              leading: const Icon(Icons.account_circle),
              title: const Text('Профиль'),
              onTap: () => handleDrawerTap(ProfileScreen(user: user)),
            ),
            ListTile(
              leading: const Icon(Icons.people),
              title: const Text('Пользователи'),
              onTap: () => handleDrawerTap(const UserListPage()),
            ),
            ListTile(
              leading: const Icon(Icons.chat_bubble_outline),
              title: const Text('Чаты'),
              onTap: () => handleDrawerTap(const ChatListScreen()),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.calendar_today),
              title: const Text('Занятия'),
              onTap: () => handleDrawerTap(SchedulePage(managerId: managerId)),
            ),
            ListTile(
              leading: const Icon(Icons.event_available),
              title: const Text('Слоты расписания'),
              onTap: () => handleDrawerTap(const TrainingSlotsScreen()),
            ),
            ListTile(
              leading: const Icon(Icons.group),
              title: const Text('Группы тренинга'),
              onTap: () => handleDrawerTap(
                TrainingGroupsScreen(userId: user.id, userRole: 'manager'),
              ),
            ),
            EquipmentDrawerSection(
              employeeId: user.id,
              employeeName: user.shortName,
            ),
            const ExercisesDrawerSection(),
            ExpansionTile(
              leading: const Icon(Icons.bar_chart),
              title: const Text('Аналитика'),
              children: [
                ListTile(
                  leading: const Icon(Icons.analytics),
                  title: const Text('Группы анализа'),
                  onTap: () => handleDrawerTap(const AnalyticGroupsScreen()),
                ),
                ListTile(
                  leading: const Icon(Icons.insights),
                  title: const Text('Загрузка центра'),
                  onTap: () => handleDrawerTap(const CenterLoadScreen()),
                ),
                ListTile(
                  leading: const Icon(Icons.access_time),
                  title: const Text('Табели'),
                  onTap: () => handleDrawerTap(const TimesheetPage()),
                ),
                ListTile(
                  leading: const Icon(Icons.query_stats),
                  title: const Text('Загрузка тренеров'),
                  onTap: () => handleDrawerTap(const TrainerLoadReportScreen()),
                ),
                ListTile(
                  leading: const Icon(Icons.groups_outlined),
                  title: const Text('Динамика клиентов'),
                  onTap: () =>
                      handleDrawerTap(const ClientDynamicsReportScreen()),
                ),
                ListTile(
                  leading: const Icon(Icons.fact_check_outlined),
                  title: const Text('Посещаемость и прогресс'),
                  onTap: () =>
                      handleDrawerTap(const ClientProgressReportScreen()),
                ),
                ListTile(
                  leading: const Icon(Icons.insights_outlined),
                  title: const Text('Статистика занятий'),
                  onTap: () => handleDrawerTap(const LessonStatsReportScreen()),
                ),
                ListTile(
                  leading: const Icon(Icons.payments_outlined),
                  title: const Text('Выручка и платежи'),
                  onTap: () => handleDrawerTap(const RevenueReportScreen()),
                ),
                ListTile(
                  leading: const Icon(Icons.meeting_room_outlined),
                  title: const Text('Загрузка залов'),
                  onTap: () => handleDrawerTap(const RoomLoadReportScreen()),
                ),
                ListTile(
                  leading: const Icon(Icons.badge_outlined),
                  title: const Text('Табель для зарплаты'),
                  onTap: () => handleDrawerTap(const PayrollReportScreen()),
                ),
                ListTile(
                  leading: const Icon(Icons.fitness_center_outlined),
                  title: const Text('Использование оборудования'),
                  onTap: () =>
                      handleDrawerTap(const EquipmentUsageReportScreen()),
                ),
                ListTile(
                  leading: const Icon(Icons.build_outlined),
                  title: const Text('Обслуживание оборудования'),
                  onTap: () => handleDrawerTap(const MaintenanceReportScreen()),
                ),
                ListTile(
                  leading: const Icon(Icons.credit_card_outlined),
                  title: const Text('Продажи клубных карт'),
                  onTap: () =>
                      handleDrawerTap(const ClubCardSalesReportScreen()),
                ),
                ListTile(
                  leading: const Icon(Icons.sell_outlined),
                  title: const Text('Услуги и пакеты'),
                  onTap: () =>
                      handleDrawerTap(const ServiceSalesReportScreen()),
                ),
                ListTile(
                  leading: const Icon(Icons.groups_2_outlined),
                  title: const Text('Группы: состав и посещаемость'),
                  onTap: () =>
                      handleDrawerTap(const GroupActivityReportScreen()),
                ),
              ],
            ),
            ListTile(
              leading: const Icon(Icons.spa_outlined),
              title: const Text('Услуги'),
              onTap: () => handleDrawerTap(const ServicesDashboardScreen()),
            ),
            ListTile(
              leading: const Icon(Icons.credit_card),
              title: const Text('Клубные карты'),
              onTap: () => handleDrawerTap(const ClubCardsScreen()),
            ),
            ListTile(
              leading: const Icon(Icons.mark_email_unread_outlined),
              title: const Text('Заявки на пробное'),
              onTap: () => handleDrawerTap(const LeadsAdminScreen()),
            ),
            const SwitchRoleDrawerTile(),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Выйти'),
              onTap: () {
                Navigator.pop(context);
                _showLogoutDialog(context, ref);
              },
            ),
            const Divider(),
            const ThemeModeTile(),
          ],
        ),
      ),
      body: HomeDashboardScreen(
        summaryProvider: managerDashboardSummaryProvider(managerId),
        role: HomeDashboardRole.manager,
        managerId: managerId,
        userName: dashboardGreetingName(user),
      ),
      bottomNavigationBar: BottomNavigationBar(
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Главное'),
          BottomNavigationBarItem(
            icon: Icon(Icons.people),
            label: 'Пользователи',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.calendar_today),
            label: 'Занятия',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.access_time),
            label: 'Табели',
          ),
        ],
        currentIndex: 0, // Always on 'Главное'
        selectedItemColor: Theme.of(context).colorScheme.primary,
        unselectedItemColor: Theme.of(context).colorScheme.outline,
        onTap: onBottomNavTapped,
        type: BottomNavigationBarType.fixed,
      ),
    );
  }
}
