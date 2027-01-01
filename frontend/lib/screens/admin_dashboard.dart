import '../widgets/logout_button.dart';
import '../modules/notifications/widgets/notification_bell.dart';
import '../modules/groups/screens/analytic/analytic_groups_screen.dart';
import '../modules/groups/screens/training/training_groups_screen.dart';
import 'package:fitman_app/screens/shared/profile_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../modules/users/providers/auth_provider.dart';
import '../modules/offline/utils/logout_guard.dart';
import '../modules/notifications/screens/notification_channels_admin_screen.dart';
import '../modules/roles/widgets/role_dialog_manager.dart';
import '../modules/users/screens/user_list_screen.dart';
import 'admin/catalogs_screen.dart';
import 'admin/center_settings_screen.dart';
import '../modules/services/screens/services_dashboard_screen.dart';
import '../modules/admin_dashboard/screens/admin_home_screen.dart';
import '../modules/club_cards/screens/club_cards_screen.dart';
import '../modules/schedule/screens/training_slots_screen.dart';
import '../modules/rooms/screens/dashboard/rooms_dashboard_screen.dart';
import '../modules/audit/screens/audit_log_screen.dart';
import '../modules/integrations/screens/integration_1c_screen.dart';
import '../modules/data_exchange/screens/data_exchange_screen.dart';
import '../modules/permissions/screens/permissions_matrix_screen.dart';
import '../modules/login_page/screens/login_page_settings_screen.dart';
import '../modules/login_page/screens/club_info_screen.dart';
import '../modules/news/screens/news_admin_screen.dart';
import '../modules/leads/screens/leads_admin_screen.dart';
import '../theme/theme_mode_tile.dart';
import '../modules/chat/screens/chat_list_screen.dart';
import 'manager/user_list_page.dart';
import 'manager/timesheet_page.dart';
import '../modules/reports/screens/trainer_load_report_screen.dart';
import '../modules/reports/screens/client_dynamics_report_screen.dart';
import '../modules/reports/screens/client_progress_report_screen.dart';
import '../modules/reports/screens/lesson_stats_report_screen.dart';
import '../modules/reports/screens/revenue_report_screen.dart';
import '../modules/reports/screens/room_load_report_screen.dart';
import '../modules/reports/screens/payroll_report_screen.dart';
import '../modules/reports/screens/equipment_usage_report_screen.dart';
import '../modules/reports/screens/maintenance_report_screen.dart';
import '../modules/reports/screens/club_card_sales_report_screen.dart';
import '../modules/reports/screens/service_sales_report_screen.dart';
import '../modules/reports/screens/group_activity_report_screen.dart';

class AdminDashboard extends ConsumerStatefulWidget {
  final bool showBackButton;
  const AdminDashboard({super.key, required this.showBackButton});

  @override
  ConsumerState<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends ConsumerState<AdminDashboard> {
  int _selectedIndex = 0;

  final List<String> _titles = const [
    'Главное',
    'Пользователи',
    'Группы тренинга', // This title is now associated with a push, not IndexedStack
  ];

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
    if (confirmed == true) {
      if (!context.mounted) return;
      if (!await confirmOfflineLogout(context, ref)) return;
      await ref.read(authProvider.notifier).logout();
    }
  }

  Widget _buildDrawer(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).value!.user!;
    return Drawer(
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
                  ? Text(
                      user.shortName.isNotEmpty == true
                          ? user.shortName[0]
                          : '',
                    )
                  : null,
            ),
          ),
          ListTile(
            leading: const Icon(Icons.account_circle),
            title: const Text('Профиль'),
            onTap: () {
              Navigator.pop(context); // Close drawer
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => ProfileScreen(user: user),
                ),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.people),
            title: const Text('Пользователи'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const UserListPage()),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.chat_bubble_outline),
            title: const Text('Чаты'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ChatListScreen()),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.folder_open),
            title: const Text('Каталоги'),
            onTap: () {
              Navigator.pop(context); // Close drawer
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const CatalogsScreen()),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.spa_outlined),
            title: const Text('Услуги'),
            onTap: () {
              Navigator.pop(context); // Close drawer
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const ServicesDashboardScreen(),
                ),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.event_available),
            title: const Text('Слоты расписания'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const TrainingSlotsScreen(),
                ),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.credit_card),
            title: const Text('Клубные карты'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const ClubCardsScreen(),
                ),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.group),
            title: const Text('Группы тренинга'),
            onTap: () {
              Navigator.pop(context); // Close drawer
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const TrainingGroupsScreen(),
                ),
              );
            },
          ),
          ExpansionTile(
            leading: const Icon(Icons.person_add_alt_1_outlined),
            title: const Text('Лидинг'),
            children: [
              ListTile(
                leading: const Icon(Icons.mark_email_unread_outlined),
                title: const Text('Заявки на пробное'),
                subtitle: const Text('Ручные заявки с ресепшена и звонков'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const LeadsAdminScreen(),
                    ),
                  );
                },
              ),
            ],
          ),
          ExpansionTile(
            leading: const Icon(Icons.bar_chart),
            title: const Text('Аналитика'),
            children: [
              ListTile(
                leading: const Icon(Icons.analytics),
                title: const Text('Группы анализа'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const AnalyticGroupsScreen(),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.insights),
                title: const Text('Загрузка центра'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const CenterLoadScreen(),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.access_time),
                title: const Text('Табели'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const TimesheetPage(),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.query_stats),
                title: const Text('Загрузка тренеров'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const TrainerLoadReportScreen(),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.groups_outlined),
                title: const Text('Динамика клиентов'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const ClientDynamicsReportScreen(),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.fact_check_outlined),
                title: const Text('Посещаемость и прогресс'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const ClientProgressReportScreen(),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.insights_outlined),
                title: const Text('Статистика занятий'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const LessonStatsReportScreen(),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.payments_outlined),
                title: const Text('Выручка и платежи'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const RevenueReportScreen(),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.meeting_room_outlined),
                title: const Text('Загрузка залов'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const RoomLoadReportScreen(),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.badge_outlined),
                title: const Text('Табель для зарплаты'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const PayrollReportScreen(),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.fitness_center_outlined),
                title: const Text('Использование оборудования'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const EquipmentUsageReportScreen(),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.build_outlined),
                title: const Text('Обслуживание оборудования'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const MaintenanceReportScreen(),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.credit_card_outlined),
                title: const Text('Продажи клубных карт'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const ClubCardSalesReportScreen(),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.sell_outlined),
                title: const Text('Услуги и пакеты'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const ServiceSalesReportScreen(),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.groups_2_outlined),
                title: const Text('Группы: состав и посещаемость'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const GroupActivityReportScreen(),
                    ),
                  );
                },
              ),
            ],
          ),
          ListTile(
            leading: const Icon(Icons.history),
            title: const Text('Аудит'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const AuditLogScreen()),
              );
            },
          ),
          ExpansionTile(
            leading: const Icon(Icons.settings),
            title: const Text('Настройки'),
            children: [
              ListTile(
                leading: const Icon(Icons.tune),
                title: const Text('Настройки центра'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const CenterSettingsScreen(),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.admin_panel_settings_outlined),
                title: const Text('Права доступа'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const PermissionsMatrixScreen(),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.sync_alt),
                title: const Text('Интеграция с 1С'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const Integration1CScreen(),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.notifications_active_outlined),
                title: const Text('Каналы уведомлений'),
                subtitle: const Text('Email, SMS, Push и журнал доставок'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          const NotificationChannelsAdminScreen(),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.swap_vert),
                title: const Text('Импорт и экспорт данных'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const DataExchangeScreen(),
                    ),
                  );
                },
              ),
              const ThemeModeTile(),
              ListTile(
                leading: const Icon(Icons.login),
                title: const Text('Страница входа'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const LoginPageSettingsScreen(),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.info_outline),
                title: const Text('О центре'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (context) => const ClubInfoScreen(),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.newspaper),
                title: const Text('Блок новостей'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const NewsAdminScreen(),
                    ),
                  );
                },
              ),
            ],
          ),
          const SwitchRoleDrawerTile(),
          const Divider(),
          Builder(
            builder: (drawerContext) => ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Выйти'),
              onTap: () {
                // First close the drawer
                Navigator.pop(drawerContext);
                // Then show the logout dialog
                _showLogoutDialog(context, ref);
              },
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Only include screens for IndexedStack. TrainingGroupsScreen will be pushed.
    final List<Widget> views = [
      const AdminHomeScreen(),
      const UserListScreen(showToolbar: true),
      // TrainingGroupsScreen is removed from IndexedStack views
    ];

    void onItemTapped(int index) {
      if (index == 2) {
        // 'Группы тренинга' bottom nav item
        Navigator.of(context).push(
          MaterialPageRoute(builder: (context) => const TrainingGroupsScreen()),
        );
        // Do not update _selectedIndex, stay on current tab (e.g., 'Главное')
        return;
      }
      setState(() {
        _selectedIndex = index;
      });
    }

    return PopScope(
      // Корневой экран обрабатывается в AuthNavigator (выход на вход).
      canPop: true,
      child: Scaffold(
        appBar: AppBar(
          // На главной заголовок не нужен: экран сразу начинается с дашборда.
          title: _selectedIndex == 0 ? null : Text(_titles[_selectedIndex]),
          actions: [
            const NotificationBell(),
            const LogoutButton(),
            if (widget.showBackButton)
              Builder(
                builder: (context) => IconButton(
                  icon: const Icon(Icons.menu),
                  onPressed: () => Scaffold.of(context).openDrawer(),
                  tooltip: MaterialLocalizations.of(
                    context,
                  ).openAppDrawerTooltip,
                ),
              ),
          ],
        ),
        drawer: _buildDrawer(context, ref),
        body: IndexedStack(index: _selectedIndex, children: views),
        bottomNavigationBar: BottomNavigationBar(
          items: const <BottomNavigationBarItem>[
            BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Главное'),
            BottomNavigationBarItem(
              icon: Icon(Icons.people),
              label: 'Пользователи',
            ),
            BottomNavigationBarItem(icon: Icon(Icons.group), label: 'Группы'),
          ],
          currentIndex: _selectedIndex,
          selectedItemColor: Theme.of(context).colorScheme.primary,
          unselectedItemColor: Theme.of(context).colorScheme.outline,
          onTap: onItemTapped,
          type: BottomNavigationBarType.fixed,
        ),
      ),
    );
  }
}
