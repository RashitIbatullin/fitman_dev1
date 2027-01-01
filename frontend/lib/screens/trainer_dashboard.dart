import 'package:fitman_app/widgets/logout_button.dart';
import 'package:fitman_app/modules/notifications/widgets/notification_bell.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fitman_app/screens/shared/profile_screen.dart';
import 'package:fitman_app/theme/theme_mode_tile.dart';

import '../modules/users/providers/auth_provider.dart';
import '../modules/offline/utils/logout_guard.dart';
import '../modules/roles/widgets/role_dialog_manager.dart';
import 'manager/schedule_page.dart';
import 'manager/timesheet_page.dart';
import '../modules/schedule/screens/training_slots_screen.dart';
import 'manager/user_list_page.dart';
import 'package:fitman_app/modules/groups/screens/training/training_groups_screen.dart';
import 'package:fitman_app/modules/catalogs/widgets/exercises_drawer_section.dart';
import 'package:fitman_app/modules/equipment/widgets/equipment_drawer_section.dart';
import 'package:fitman_app/modules/club_cards/screens/club_cards_screen.dart';
import 'package:fitman_app/modules/admin_dashboard/screens/admin_home_screen.dart';
import 'package:fitman_app/modules/trainer_dashboard/providers/trainer_dashboard_providers.dart';
import 'package:fitman_app/modules/chat/screens/chat_list_screen.dart';

class TrainerDashboard extends ConsumerWidget {
  final User? trainer;
  final bool showBackButton;
  const TrainerDashboard({
    super.key,
    this.trainer,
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
    final user = trainer ?? ref.watch(authProvider).value!.user!;
    final trainerId = trainer?.id ?? user.id;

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
          navigateTo(ProfileScreen(user: user));
          break;
        case 2:
          navigateTo(const UserListPage());
          break;
        case 3:
          navigateTo(SchedulePage(userId: trainerId, title: 'Мои занятия'));
          break;
      }
    }

    return Scaffold(
      appBar: AppBar(
        leading: showBackButton ? const BackButton() : null,
        title: trainer == null ? null : Text(user.shortName),
        actions: [
          const NotificationBell(),
          if (trainer == null) const LogoutButton(),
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
            ListTile(
              leading: const Icon(Icons.schedule),
              title: const Text('Занятия'),
              onTap: () => handleDrawerTap(
                SchedulePage(userId: trainerId, title: 'Мои занятия'),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.access_time),
              title: const Text('Табель'),
              onTap: () => handleDrawerTap(
                TimesheetPage(personal: true, employeeId: trainerId),
              ),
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
                TrainingGroupsScreen(userId: user.id, userRole: 'trainer'),
              ),
            ),
            EquipmentDrawerSection(
              employeeId: user.id,
              employeeName: user.shortName,
            ),
            const ExercisesDrawerSection(),
            ListTile(
              leading: const Icon(Icons.credit_card),
              title: const Text('Клубные карты'),
              onTap: () => handleDrawerTap(const ClubCardsScreen()),
            ),
            const Divider(),
            const ThemeModeTile(),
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
          ],
        ),
      ),
      body: HomeDashboardScreen(
        summaryProvider: trainerDashboardSummaryProvider(trainerId),
        role: HomeDashboardRole.trainer,
        trainerId: trainerId,
        userName: dashboardGreetingName(user),
      ),
      bottomNavigationBar: BottomNavigationBar(
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Главное'),
          BottomNavigationBarItem(
            icon: Icon(Icons.account_circle),
            label: 'Профиль',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.group), label: 'Клиенты'),
          BottomNavigationBarItem(icon: Icon(Icons.schedule), label: 'Занятия'),
        ],
        currentIndex: 0,
        selectedItemColor: Theme.of(context).colorScheme.primary,
        unselectedItemColor: Theme.of(context).colorScheme.outline,
        onTap: onBottomNavTapped,
        type: BottomNavigationBarType.fixed,
      ),
    );
  }
}
