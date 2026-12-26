import 'package:fitman_app/modules/clients/screens/calorie_tracking_page.dart';
import 'package:fitman_app/modules/clients/screens/my_manager_page.dart';
import 'package:fitman_app/modules/clients/screens/my_instructor_screen.dart';
import 'package:fitman_app/modules/clients/screens/my_trainer_screen.dart';
import 'package:fitman_app/modules/clients/screens/progress_page.dart';
import 'package:fitman_app/modules/clients/screens/sessions_page.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import '../../../screens/shared/profile_screen.dart';
import '../../../services/api_service.dart';
import '../../../theme/app_colors.dart';
import '../../../utils/center_time.dart';
import '../../../widgets/logout_button.dart';
import '../../../theme/theme_mode_tile.dart';
import '../../users/access_policy.dart';
import '../../notifications/widgets/notification_bell.dart';
import '../../users/providers/auth_provider.dart';
import '../../roles/widgets/role_dialog_manager.dart';
import '../providers/dashboard_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fitman_common/fitman_common.dart';
import 'anthropometry_screen.dart';
import 'client_preference_schedule.dart';
import '../../groups/screens/client/client_groups_screen.dart';
import '../../groups/screens/client/client_trainer_booking_screen.dart';
import '../../chat/screens/chat_list_screen.dart';
import '../../chat/providers/chat_provider.dart';
import '../../club_cards/providers/club_card_providers.dart';
import '../../club_cards/screens/club_cards_screen.dart';
import '../../club_cards/utils/club_card_ui.dart';
import '../../schedule/screens/training_slots_screen.dart';
import '../../services/providers/services_provider.dart';
import '../../services/screens/my_services_screen.dart';
import '../../services/utils/purchase_ui.dart';
import '../../services/widgets/service_sale_dialog.dart';
import 'calorie_tracking_screen.dart';
import 'anthropometry_visualization_screen.dart';

// Дополнительные акцентные цвета карточки клиента.
const Color _kCyan = Color(0xFF00B8D9);
const Color _kBlue = Color(0xFF2F6FED);
const Color _kViolet = Color(0xFF7B61FF);
const Color _kPink = Color(0xFFE0559A);
const Color _kOrange = Color(0xFFF2994A);
const Color _kGreen = Color(0xFF2E9E6B);
const Color _kTeal = Color(0xFF14A3A3);

/// Цветная круглая подложка под иконку блока.
Widget _iconBadge(
  BuildContext context,
  IconData icon,
  Color color, {
  double size = 44,
}) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  return Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: color.withValues(alpha: isDark ? 0.24 : 0.14),
    ),
    child: Icon(icon, color: color, size: size * 0.52),
  );
}

/// Слегка тонированный фон карточки, читаемый в любой теме.
Color _tintedSurface(BuildContext context, Color color) {
  final scheme = Theme.of(context).colorScheme;
  final alpha = Theme.of(context).brightness == Brightness.dark ? 0.14 : 0.07;
  return Color.alphaBlend(color.withValues(alpha: alpha), scheme.surface);
}

/// Рамка карточки в цвет её акцента.
ShapeBorder _tintedCardShape(BuildContext context, Color color) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  return RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(16),
    side: BorderSide(color: color.withValues(alpha: isDark ? 0.35 : 0.22)),
  );
}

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
    ref.read(authProvider.notifier).logout();
  }
}

class ClientDashboard extends ConsumerStatefulWidget {
  final User? client;
  final bool showBackButton;

  const ClientDashboard({super.key, this.client, required this.showBackButton});

  @override
  ConsumerState<ClientDashboard> createState() => _ClientDashboardState();
}

class _ClientDashboardState extends ConsumerState<ClientDashboard> {
  User? get client => widget.client;
  bool get showBackButton => widget.showBackButton;

  @override
  void initState() {
    super.initState();
    final clientId = widget.client?.id;
    if (clientId != null) {
      // При новом открытии карточки клиента запрашиваем свежие данные
      // дашборда, даже если провайдер уже был в кэше.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) ref.invalidate(dashboardDataProvider(clientId));
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = client ?? ref.watch(authProvider).value!.user!;
    final trackCalories = user.clientProfile?.trackCalories ?? true;
    final dashboardData = ref.watch(dashboardDataProvider(user.id));
    final authValue = ref.watch(authProvider).value;
    final selectedRole = authValue?.selectedRole;
    final canSell =
        client != null && AppAccess.isManagerOrAdminSelected(selectedRole);
    // Замеры антропометрии редактирует только сотрудник в рабочей роли;
    // в клиентском режиме — просмотр, даже если есть и рабочая роль.
    final canEditMeasurements =
        client != null && AppAccess.isStaffSelected(selectedRole);

    void navigateTo(Widget page) {
      Navigator.push(context, MaterialPageRoute(builder: (context) => page));
    }

    void openClubCards() {
      if (client == null) {
        navigateTo(const MyClubCardsScreen());
      } else {
        navigateTo(
          ClubCardsScreen(clientId: user.id, clientName: user.fullName),
        );
      }
    }

    Future<void> openServiceSale() async {
      final created = await showDialog<bool>(
        context: context,
        builder: (context) => ServiceSaleDialog(clientId: user.id),
      );
      if (created == true) {
        ref.invalidate(clientServicesProvider(user.id));
      }
    }

    void handleDrawerTap(Widget? page) {
      Navigator.pop(context); // Close drawer first
      if (page != null) {
        navigateTo(page);
      }
    }

    return Scaffold(
      appBar: AppBar(
        leading: showBackButton ? const BackButton() : null,
        title: Text(client == null ? 'Главное' : user.shortName),
        actions: [
          const NotificationBell(),
          if (client == null) const LogoutButton(),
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
      bottomNavigationBar: client == null ? _buildBottomNavigation() : null,
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: BoxDecoration(color: Theme.of(context).primaryColor),
              child: Text(
                user.fullName,
                style: const TextStyle(color: Colors.white, fontSize: 24),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.home),
              title: const Text('Главное'),
              onTap: () => Navigator.pop(context),
            ),
            ListTile(
              leading: const Icon(Icons.account_circle),
              title: const Text('Профиль'),
              onTap: () => handleDrawerTap(ProfileScreen(user: user)),
            ),
            ListTile(
              leading: const Icon(Icons.card_membership),
              title: const Text('Мои услуги'),
              onTap: () => handleDrawerTap(MyServicesScreen(clientId: user.id)),
            ),
            ListTile(
              leading: const Icon(Icons.credit_card),
              title: Text(
                client == null ? 'Моя клубная карта' : 'Клубная карта',
              ),
              onTap: () => handleDrawerTap(
                client == null
                    ? const MyClubCardsScreen()
                    : ClubCardsScreen(
                        clientId: user.id,
                        clientName: user.fullName,
                      ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.groups),
              title: const Text('Мои группы'),
              onTap: () =>
                  handleDrawerTap(ClientGroupsScreen(clientId: user.id)),
            ),
            ListTile(
              leading: const Icon(Icons.event_available),
              title: const Text('Запись к тренеру'),
              onTap: () => handleDrawerTap(const ClientTrainerBookingScreen()),
            ),
            ListTile(
              leading: const Icon(Icons.business_center),
              title: const Text('Мой менеджер'),
              onTap: () => handleDrawerTap(const MyManagerPage()),
            ),
            ListTile(
              leading: const Icon(Icons.fitness_center),
              title: const Text('Мой тренер'),
              onTap: () => handleDrawerTap(const MyTrainerPage()),
            ),
            ListTile(
              leading: const Icon(Icons.groups_outlined),
              title: const Text('Мой инструктор'),
              onTap: () => handleDrawerTap(const MyInstructorPage()),
            ),
            ListTile(
              leading: const Icon(Icons.accessibility),
              title: const Text('Антропометрия'),
              onTap: () => handleDrawerTap(
                AnthropometryScreen(clientId: user.id.toString()),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.fitness_center),
              title: const Text('Занятия'),
              onTap: () => handleDrawerTap(SessionsPage(userId: user.id)),
            ),
            if (canSell)
              ListTile(
                leading: const Icon(Icons.add_task),
                title: const Text('Записать на занятие'),
                onTap: () => handleDrawerTap(
                  const TrainingSlotsScreen(pickSlotForLessonOnStart: true),
                ),
              ),
            ListTile(
              leading: const Icon(Icons.schedule),
              title: const Text('Предпочтения по времени'),
              onTap: () =>
                  handleDrawerTap(ClientPreferenceSchedule(clientId: user.id)),
            ),
            if (trackCalories)
              ListTile(
                leading: const Icon(Icons.track_changes),
                title: const Text('Калории'),
                onTap: () => handleDrawerTap(
                  CalorieTrackingPage(clientId: user.id),
                ),
              ),
            ListTile(
              leading: const Icon(Icons.show_chart),
              title: const Text('Прогресс'),
              onTap: () => handleDrawerTap(
                ProgressPage(trackCalories: trackCalories),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.chat_bubble),
              title: const Text('Чаты'),
              onTap: () => handleDrawerTap(ChatListScreen(clientId: client?.id)),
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
      body: dashboardData.when(
        data: (data) => RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(clientServicesProvider(user.id));
            ref.invalidate(calorieTrackingProvider(user.id));
            ref.invalidate(chatStatsProvider);
            if (client == null) {
              ref.invalidate(myClubCardsProvider);
            } else {
              ref.invalidate(
                clubCardsProvider(ClubCardListFilter(clientId: user.id)),
              );
            }
            await ref
                .refresh(dashboardDataProvider(user.id).future)
                .then<void>((_) {});
          },
          child: ListView(
            padding: const EdgeInsets.all(16.0),
            children: [
              _ClientHeader(
                user: user,
                compact: client != null,
                onOpenServices: canSell ? openServiceSale : null,
                onOpenClubCard: client == null ? null : openClubCards,
              ),
              const SizedBox(height: 16),
              if (data.nextTraining != null)
                _buildNextTrainingWidget(
                  context,
                  data.nextTraining!,
                  onTap: () => navigateTo(SessionsPage(userId: user.id)),
                ),
              const SizedBox(height: 16),
              _ClientServicesCard(
                clientId: user.id,
                onOpen: () => navigateTo(MyServicesScreen(clientId: user.id)),
              ),
              const SizedBox(height: 16),
              _ClubCardStatusCard(
                clientId: user.id,
                isStaffView: client != null,
                onOpen: openClubCards,
              ),
              const SizedBox(height: 16),
              _buildQuickMenu(
                context,
                navigateTo,
                user: user,
                isStaffView: client != null,
                trackCalories: trackCalories,
                trainingProgress: data.trainingProgress,
              ),
              const SizedBox(height: 16),
              if (data.goalProgress != null) ...[
                _buildGoalProgressWidget(
                  context,
                  data.goalProgress!,
                  canAddMeasurements: canEditMeasurements,
                  trackCalories: trackCalories,
                  onOpenMeasurements: () => navigateTo(
                    AnthropometryScreen(clientId: user.id),
                  ),
                ),
                const SizedBox(height: 16),
              ],
              if (trackCalories) ...[
                _CaloriesTodayCard(
                  clientId: user.id,
                  onOpen: () =>
                      navigateTo(CalorieTrackingPage(clientId: user.id)),
                ),
                const SizedBox(height: 16),
              ],
              _ProgressChart(measurements: data.recentMeasurements ?? []),
              const SizedBox(height: 16),
              if (data.trainingProgress != null)
                _buildTrainingProgressWidget(
                  context,
                  data.trainingProgress!,
                  trackCalories: trackCalories,
                ),
              if (data.achievements.isNotEmpty) ...[
                const SizedBox(height: 16),
                _buildAchievementsWidget(context, data.achievements),
              ],
            ],
          ),
        ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(child: Text('Ошибка: $error')),
      ),
    );
  }

  Widget _buildNextTrainingWidget(
    BuildContext context,
    NextTraining data, {
    required VoidCallback onTap,
  }) {
    final duration = data.time.difference(DateTime.now());
    final formattedDuration = _formatTimeUntil(duration);

    return Card(
      color: _tintedSurface(context, _kOrange),
      shape: _tintedCardShape(context, _kOrange),
      child: ListTile(
        leading: _iconBadge(context, Icons.watch_later_outlined, _kOrange),
        title: Text(data.title),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(CenterTime.format(data.time, 'd MMM y, HH:mm', locale: 'ru')),
            Text('До начала: $formattedDuration'),
          ],
        ),
        onTap: onTap,
      ),
    );
  }

  Widget _buildTrainingProgressWidget(
    BuildContext context,
    TrainingProgress data, {
    required bool trackCalories,
  }) {
    return Card(
      color: _tintedSurface(context, _kGreen),
      shape: _tintedCardShape(context, _kGreen),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _iconBadge(context, Icons.fitness_center, _kGreen),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Прогресс тренировок',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _ProgressStat(
                    title: 'Завершено',
                    value: '${data.completed}/${data.total}',
                    color: _kBlue,
                  ),
                ),
                if (trackCalories) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: _ProgressStat(
                      title: 'Сожжено ккал',
                      value: data.caloriesBurned.toString(),
                      color: _kOrange,
                    ),
                  ),
                ],
                const SizedBox(width: 8),
                Expanded(
                  child: _ProgressStat(
                    title: 'Посещаемость',
                    value: '${data.attendance}%',
                    color: _kGreen,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGoalProgressWidget(
    BuildContext context,
    GoalProgress data, {
    required VoidCallback onOpenMeasurements,
    required bool canAddMeasurements,
    required bool trackCalories,
  }) {
    final currentWeight = data.currentWeight;
    final startWeight = data.startWeight;
    final targetWeight = data.targetWeight;
    final weightChange = currentWeight != null && startWeight != null
        ? currentWeight - startWeight
        : null;

    // Без замеров веса показываем компактную подсказку вместо пустой карточки.
    if (currentWeight == null) {
      return Card(
        color: _tintedSurface(context, _kTeal),
        shape: _tintedCardShape(context, _kTeal),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _iconBadge(context, Icons.monitor_weight_outlined, _kTeal),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Цель: ${data.goal}',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          canAddMeasurements
                              ? 'Замеров веса и обхватов пока нет'
                              : 'Замеры вносит сотрудник центра',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (canAddMeasurements) ...[
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: onOpenMeasurements,
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Добавить замер'),
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    }

    // Доля пути от стартового веса к целевому, если цель по весу задана.
    double? progress;
    if (startWeight != null &&
        targetWeight != null &&
        (targetWeight - startWeight).abs() > 0.0001) {
      progress = ((currentWeight - startWeight) / (targetWeight - startWeight))
          .clamp(0.0, 1.0);
    }

    return Card(
      color: _tintedSurface(context, _kTeal),
      shape: _tintedCardShape(context, _kTeal),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _iconBadge(context, Icons.track_changes, _kTeal),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Прогресс по цели: ${data.goal}',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (progress != null) ...[
              LinearProgressIndicator(
                value: progress,
                minHeight: 10,
                color: _kTeal,
                backgroundColor: _kTeal.withValues(alpha: 0.18),
              ),
              const SizedBox(height: 16),
            ],
            Wrap(
              spacing: 24,
              runSpacing: 12,
              children: [
                _buildProgressItem(
                  context,
                  'Текущий вес',
                  '${currentWeight.toStringAsFixed(1)} кг',
                ),
                if (weightChange != null)
                  _buildProgressItem(
                    context,
                    'Изменение',
                    '${weightChange > 0 ? '+' : ''}'
                        '${weightChange.toStringAsFixed(1)} кг',
                  ),
                if (targetWeight != null)
                  _buildProgressItem(
                    context,
                    'Цель',
                    '${targetWeight.toStringAsFixed(1)} кг',
                  ),
              ],
            ),
            if (trackCalories && data.avgDeficit != null) ...[
              const SizedBox(height: 12),
              Text('Средний дефицит: ${data.avgDeficit} ккал'),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildAchievementsWidget(
    BuildContext context,
    List<Achievement> data,
  ) {
    final iconMap = {
      'star': Icons.star,
      'local_fire_department': Icons.local_fire_department,
      'fitness_center': Icons.fitness_center,
      'emoji_events': Icons.emoji_events,
      'military_tech': Icons.military_tech,
    };
    final colorMap = {
      'amber': Colors.amber,
      'red': Colors.red,
      'blue': Colors.blue,
    };

    return Card(
      color: _tintedSurface(context, _kOrange),
      shape: _tintedCardShape(context, _kOrange),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _iconBadge(context, Icons.emoji_events, _kOrange),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Достижения',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (data.isEmpty)
              const Text('Пока нет достижений — завершите первую тренировку.')
            else
              Wrap(
                spacing: 16,
                runSpacing: 12,
                children: [
                  for (final ach in data)
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _iconBadge(
                          context,
                          iconMap[ach.icon] ?? Icons.emoji_events,
                          colorMap[ach.color] ?? Colors.amber,
                          size: 48,
                        ),
                        if (ach.title.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            ach.title,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ],
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickMenu(
    BuildContext context,
    void Function(Widget) navigateTo, {
    required User user,
    required bool isStaffView,
    required bool trackCalories,
    required TrainingProgress? trainingProgress,
  }) {
    final tiles = <Widget>[
      _ClientSessionsStatsTile(
        progress: trainingProgress,
        onOpen: () => navigateTo(SessionsPage(userId: user.id)),
      ),
      if (trackCalories)
        _QuickTile(
          icon: Icons.track_changes,
          label: 'Учет калорий',
          color: _kOrange,
          onTap: () => navigateTo(CalorieTrackingPage(clientId: user.id)),
        ),
      if (!isStaffView) ...[
        _ClientChatStatsTile(
          onOpen: () => navigateTo(const ChatListScreen()),
        ),
      ],
    ];

    // Плитки быстрых действий в два столбца.
    return LayoutBuilder(
      builder: (context, constraints) {
        final tileWidth = (constraints.maxWidth - 8) / 2;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final tile in tiles)
              SizedBox(width: tileWidth, child: tile),
          ],
        );
      },
    );
  }

  /// Нижняя навигация клиента: «Главное» и переходы к назначенным сотрудникам.
  Widget _buildBottomNavigation() {
    void open(Widget page) {
      Navigator.push(context, MaterialPageRoute(builder: (context) => page));
    }

    return BottomNavigationBar(
      type: BottomNavigationBarType.fixed,
      currentIndex: 0,
      selectedItemColor: Theme.of(context).colorScheme.primary,
      unselectedItemColor: Theme.of(context).colorScheme.outline,
      onTap: (index) {
        switch (index) {
          case 1:
            open(const MyManagerPage());
          case 2:
            open(const MyTrainerPage());
          case 3:
            open(const MyInstructorPage());
        }
      },
      items: const [
        BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Главное'),
        BottomNavigationBarItem(
          icon: Icon(Icons.business_center),
          label: 'Менеджер',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.fitness_center),
          label: 'Тренер',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.groups_outlined),
          label: 'Инструктор',
        ),
      ],
    );
  }

  Widget _buildProgressItem(BuildContext context, String title, String value) {
    return Column(
      children: [
        Text(
          value,
          style: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text(title, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

class _ProgressChart extends StatelessWidget {
  final List<AnthropometryMeasurement> measurements;
  const _ProgressChart({required this.measurements});

  @override
  Widget build(BuildContext context) {
    if (measurements.length < 2) {
      return Card(
        color: _tintedSurface(context, _kCyan),
        shape: _tintedCardShape(context, _kCyan),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              _iconBadge(context, Icons.show_chart, _kCyan),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Недостаточно данных для построения графика прогресса.',
                ),
              ),
            ],
          ),
        ),
      );
    }

    final sorted = List<AnthropometryMeasurement>.from(measurements)
      ..sort((a, b) => a.dateTime.compareTo(b.dateTime));

    final weightColor = _kCyan;
    final waistColor = _kOrange;

    // По оси X — порядковый номер замера: так точки не слипаются, даже
    // если замеры сделаны в одну минуту, а изменения видны по всей ширине.
    final weightSpots = <FlSpot>[
      for (var i = 0; i < sorted.length; i++)
        FlSpot(i.toDouble(), sorted[i].weight),
    ];
    final waistSpots = <FlSpot>[
      for (var i = 0; i < sorted.length; i++)
        FlSpot(i.toDouble(), sorted[i].waistCirc.toDouble()),
    ];
    final values = [
      ...weightSpots.map((spot) => spot.y),
      ...waistSpots.map((spot) => spot.y),
    ];
    var minValue = values.first;
    var maxValue = values.first;
    for (final value in values) {
      if (value < minValue) minValue = value;
      if (value > maxValue) maxValue = value;
    }
    final range = maxValue - minValue;
    final padding = range == 0 ? 1.0 : range * 0.15;
    final measurementIds = [
      for (final measurement in sorted)
        if (measurement.id != null) measurement.id!,
    ];

    return Card(
      clipBehavior: Clip.antiAlias,
      color: _tintedSurface(context, _kCyan),
      shape: _tintedCardShape(context, _kCyan),
      child: InkWell(
        onTap: measurementIds.isEmpty
            ? null
            : () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => AnthropometryVisualizationScreen(
                    measurementIds: measurementIds,
                  ),
                ),
              ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 12, 8),
          child: Row(
            children: [
              _iconBadge(context, Icons.show_chart, _kCyan),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Динамика прогресса',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Вес ${sorted.last.weight.toStringAsFixed(1)} кг · '
                      'талия ${sorted.last.waistCirc} см',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 72,
                height: 36,
                child: LineChart(
                  LineChartData(
                    minX: 0,
                    maxX: (sorted.length - 1).toDouble(),
                    minY: minValue - padding,
                    maxY: maxValue + padding,
                    lineTouchData: const LineTouchData(enabled: false),
                    gridData: const FlGridData(show: false),
                    titlesData: const FlTitlesData(
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      rightTitles: AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      topTitles: AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                    ),
                    borderData: FlBorderData(show: false),
                    lineBarsData: [
                      LineChartBarData(
                        spots: weightSpots,
                        isCurved: false,
                        color: weightColor,
                        barWidth: 2,
                        isStrokeCapRound: true,
                        dotData: const FlDotData(show: false),
                        belowBarData: BarAreaData(show: false),
                      ),
                      LineChartBarData(
                        spots: waistSpots,
                        isCurved: false,
                        color: waistColor,
                        barWidth: 2,
                        isStrokeCapRound: true,
                        dotData: const FlDotData(show: false),
                        belowBarData: BarAreaData(show: false),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 4),
              const Tooltip(
                message: 'Открыть график на весь экран',
                child: Icon(Icons.open_in_full, size: 18),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Шапка дашборда клиента: фото, имя и действия, перенесённые из AppBar.
class _ClientHeader extends StatelessWidget {
  const _ClientHeader({
    required this.user,
    required this.compact,
    required this.onOpenServices,
    required this.onOpenClubCard,
  });

  final User user;
  final bool compact;
  final VoidCallback? onOpenServices;
  final VoidCallback? onOpenClubCard;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final photoUrl = user.photoUrl;
    final hasActions = onOpenServices != null || onOpenClubCard != null;
    final phone = user.phone?.trim();
    final email = user.email?.trim();

    // Копирование контакта по нажатию.
    Future<void> copyContact(String label, String value) async {
      await Clipboard.setData(ClipboardData(text: value));
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$label скопирован')),
      );
    }

    // Контактная строка шапки.
    Widget buildContact(IconData icon, String value, String label) {
      return InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => copyContact(label, value),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 3.0),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: Colors.white70),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ),
              const SizedBox(width: 4),
              const Icon(Icons.copy, size: 13, color: Colors.white54),
            ],
          ),
        ),
      );
    }

    final contactWidgets = <Widget>[
      if (phone != null && phone.isNotEmpty)
        buildContact(Icons.phone_outlined, phone, 'Телефон'),
      if (email != null && email.isNotEmpty)
        buildContact(Icons.email_outlined, email, 'E-mail'),
    ];

    // Фото с заглушкой, если оно не загружено.
    Widget buildPhoto(double size) {
      return Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.accent, _kPink],
          ),
        ),
        child: ClipOval(
          child: SizedBox(
            width: size,
            height: size,
            child: photoUrl == null || photoUrl.isEmpty
                ? _ClientPhotoPlaceholder(
                    iconSize: size * 0.48,
                    backgroundColor: AppColors.panel,
                    iconColor: Colors.white70,
                  )
                : _ClientNetworkPhoto(
                    url: _resolvePhotoUrl(photoUrl),
                    size: size,
                  ),
          ),
        ),
      );
    }

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.gradientStart, AppColors.panel, Color(0xFF15566E)],
          stops: [0.0, 0.55, 1.0],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withValues(alpha: 0.22),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        children: [
          const Positioned(
            right: -42,
            top: -46,
            child: _HeaderBubble(size: 140, color: _kCyan),
          ),
          const Positioned(
            left: -50,
            bottom: -56,
            child: _HeaderBubble(size: 160, color: _kViolet),
          ),
          Padding(
            padding: EdgeInsets.all(compact ? 12.0 : 16.0),
            child: Column(
              children: [
                Row(
                  children: [
                    buildPhoto(96),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user.fullName,
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (contactWidgets.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Wrap(
                              spacing: 2,
                              runSpacing: 2,
                              children: contactWidgets,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                if (hasActions) ...[
                  SizedBox(height: compact ? 8 : 12),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (onOpenServices != null)
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.accent,
                            foregroundColor: AppColors.ink,
                          ),
                          onPressed: onOpenServices,
                          icon: const Icon(Icons.add_shopping_cart),
                          label: const Text('Оформить услугу'),
                        ),
                      if (onOpenClubCard != null)
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: BorderSide(
                              color: Colors.white.withValues(alpha: 0.55),
                            ),
                          ),
                          onPressed: onOpenClubCard,
                          icon: const Icon(Icons.credit_card),
                          label: const Text('Клубная карта'),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Декоративный полупрозрачный круг в шапке.
class _HeaderBubble extends StatelessWidget {
  const _HeaderBubble({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: 0.22),
      ),
    );
  }
}

/// Заглушка фото клиента, если оно не загружено.
class _ClientPhotoPlaceholder extends StatelessWidget {
  const _ClientPhotoPlaceholder({
    this.iconSize = 56,
    this.backgroundColor,
    this.iconColor,
  });

  final double iconSize;
  final Color? backgroundColor;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return ColoredBox(
      color: backgroundColor ?? colorScheme.surfaceContainerHighest,
      child: Icon(
        Icons.person,
        size: iconSize,
        color: iconColor ?? colorScheme.onSurfaceVariant,
      ),
    );
  }
}

/// Загружает аватар через тот же HTTP-клиент, что и API: на Android
/// `Image.network` иногда не получает файл по LAN-адресу.
class _ClientNetworkPhoto extends StatefulWidget {
  const _ClientNetworkPhoto({required this.url, required this.size});

  final String url;
  final double size;

  @override
  State<_ClientNetworkPhoto> createState() => _ClientNetworkPhotoState();
}

class _ClientNetworkPhotoState extends State<_ClientNetworkPhoto> {
  late Future<Uint8List> _photo;

  @override
  void initState() {
    super.initState();
    _photo = _load();
  }

  @override
  void didUpdateWidget(covariant _ClientNetworkPhoto oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) {
      _photo = _load();
    }
  }

  Future<Uint8List> _load() async {
    final response = await http
        .get(Uri.parse(widget.url))
        .timeout(const Duration(seconds: 10));
    if (response.statusCode != 200) {
      throw StateError('HTTP ${response.statusCode}');
    }
    return response.bodyBytes;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Uint8List>(
      future: _photo,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return _ClientPhotoPlaceholder(
            iconSize: widget.size * 0.48,
            backgroundColor: AppColors.panel,
            iconColor: Colors.white70,
          );
        }
        return Image.memory(
          snapshot.data!,
          fit: BoxFit.cover,
          gaplessPlayback: true,
          errorBuilder: (context, error, stackTrace) =>
              _ClientPhotoPlaceholder(
                iconSize: widget.size * 0.48,
                backgroundColor: AppColors.panel,
                iconColor: Colors.white70,
              ),
        );
      },
    );
  }
}

/// Полный адрес фото: относительный путь дополняется адресом API.
String _resolvePhotoUrl(String photoUrl) {
  if (photoUrl.startsWith('http')) return photoUrl;
  return Uri.parse(ApiService.baseUrl).replace(path: photoUrl).toString();
}

/// Время до занятия: дни вместо десятков часов, для коротких сроков — часы и минуты.
String _formatTimeUntil(Duration duration) {
  if (duration.isNegative) return 'Прошло';
  final days = duration.inDays;
  final hours = duration.inHours.remainder(24);
  final minutes = duration.inMinutes.remainder(60);
  if (days > 0) return '$days д $hours ч';
  if (hours > 0) return '$hours ч $minutes мин';
  if (minutes > 0) return '$minutes мин';
  return 'меньше минуты';
}

/// Активные услуги и абонементы клиента с переходом в полный список.
class _ClientServicesCard extends ConsumerStatefulWidget {
  const _ClientServicesCard({required this.clientId, required this.onOpen});

  final String clientId;
  final VoidCallback onOpen;

  @override
  ConsumerState<_ClientServicesCard> createState() => _ClientServicesCardState();
}

class _ClientServicesCardState extends ConsumerState<_ClientServicesCard> {
  bool _expanded = false;

  String get clientId => widget.clientId;
  VoidCallback get onOpen => widget.onOpen;

  @override
  Widget build(BuildContext context) {
    final servicesAsync = ref.watch(clientServicesProvider(clientId));
    final theme = Theme.of(context);

    return Card(
      clipBehavior: Clip.antiAlias,
      color: _tintedSurface(context, _kBlue),
      shape: _tintedCardShape(context, _kBlue),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListTile(
            leading: _iconBadge(
              context,
              Icons.card_membership_outlined,
              _kBlue,
            ),
            title: Text(
              'Услуги и абонементы',
              style: theme.textTheme.titleMedium,
            ),
            trailing: IconButton(
              tooltip: _expanded ? 'Свернуть услуги' : 'Развернуть услуги',
              icon: Icon(
                _expanded ? Icons.expand_less : Icons.chevron_right,
              ),
              onPressed: () => setState(() => _expanded = !_expanded),
            ),
            onTap: onOpen,
          ),
          if (_expanded)
            servicesAsync.when(
            data: (purchases) {
              final active = purchases
                  .where(
                    (purchase) =>
                        purchase.archivedAt == null &&
                        (purchase.status == ServicePurchaseStatus.active ||
                            purchase.status == ServicePurchaseStatus.frozen),
                  )
                  .toList()
                ..sort((a, b) {
                  final aActivity = a.lastActivityAt ?? a.purchaseDate;
                  final bActivity = b.lastActivityAt ?? b.purchaseDate;
                  final byActivity = bActivity.compareTo(aActivity);
                  if (byActivity != 0) return byActivity;
                  final aDate = a.actualExpiryDate ?? a.expiryDate;
                  final bDate = b.actualExpiryDate ?? b.expiryDate;
                  if (aDate == null && bDate == null) return 0;
                  if (aDate == null) return 1;
                  if (bDate == null) return -1;
                  return aDate.compareTo(bDate);
                });

              if (active.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.fromLTRB(16.0, 0.0, 16.0, 16.0),
                  child: Text(
                    'Активных услуг нет',
                    style: theme.textTheme.bodyMedium,
                  ),
                );
              }

              return Column(
                children: [
                  for (final purchase in active)
                    ListTile(
                      dense: true,
                      title: Text(
                        purchase.serviceName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(_purchaseSubtitle(purchase)),
                      trailing: Text(
                        purchaseStatusLabel(purchase.status),
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: purchaseStatusColor(purchase.status),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      onTap: onOpen,
                    ),
                  const SizedBox(height: 4),
                ],
              );
            },
            loading: () => const Padding(
              padding: EdgeInsets.fromLTRB(16.0, 0.0, 16.0, 16.0),
              child: LinearProgressIndicator(),
            ),
            error: (error, stackTrace) => Padding(
              padding: const EdgeInsets.fromLTRB(16.0, 0.0, 16.0, 16.0),
              child: Text(
                'Не удалось загрузить услуги',
                style: theme.textTheme.bodySmall,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _purchaseSubtitle(ServicePurchase purchase) {
    final expiry = purchase.actualExpiryDate ?? purchase.expiryDate;
    final parts = <String>[purchaseRemainingLabel(purchase)];
    if (purchase.usageLimitMode != ServiceUsageLimitMode.unlimited &&
        expiry != null) {
      parts.add('до ${formatPurchaseDate(expiry)}');
    }
    return parts.join(' · ');
  }
}

/// Статус клубной карты клиента: тариф, номер, статус и срок действия.
class _ClubCardStatusCard extends ConsumerWidget {
  const _ClubCardStatusCard({
    required this.clientId,
    required this.isStaffView,
    required this.onOpen,
  });

  final String clientId;
  final bool isStaffView;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cardsAsync = isStaffView
        ? ref.watch(clubCardsProvider(ClubCardListFilter(clientId: clientId)))
        : ref.watch(myClubCardsProvider);

    return Card(
      clipBehavior: Clip.antiAlias,
      color: _tintedSurface(context, _kViolet),
      shape: _tintedCardShape(context, _kViolet),
      child: cardsAsync.when(
        data: (cards) {
          final card = _primaryCard(cards);
          if (card == null) {
            return ListTile(
              leading: _iconBadge(context, Icons.credit_card, _kViolet),
              title: const Text('Клубная карта'),
              subtitle: const Text('Нет активной карты'),
              trailing: const Icon(Icons.chevron_right),
              onTap: onOpen,
            );
          }
          final theme = Theme.of(context);
          return InkWell(
            onTap: onOpen,
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _iconBadge(context, Icons.credit_card, _kViolet),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Клубная карта',
                                style: theme.textTheme.titleMedium,
                              ),
                            ),
                            const Icon(Icons.chevron_right),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          card.tariffName,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            _StatusBadge(
                              label: clubCardStatusLabel(
                                card.status,
                                archivedAt: card.archivedAt,
                              ),
                              color: clubCardStatusColor(card.status),
                            ),
                            Text(
                              clubCardExpiryLabel(card),
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '№ ${card.cardNumber}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
        loading: () => ListTile(
          leading: _iconBadge(context, Icons.credit_card, _kViolet),
          title: const Text('Клубная карта'),
          trailing: const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
        error: (error, stackTrace) => ListTile(
          leading: _iconBadge(context, Icons.credit_card, _kViolet),
          title: const Text('Клубная карта'),
          subtitle: const Text('Не удалось загрузить данные карты'),
          trailing: const Icon(Icons.chevron_right),
          onTap: onOpen,
        ),
      ),
    );
  }

  /// Самая актуальная неархивная карта: активная, замороженная или проданная.
  ClientClubCard? _primaryCard(List<ClientClubCard> cards) {
    int rank(int status) {
      return switch (status) {
        ClubCardStatus.active => 0,
        ClubCardStatus.frozen => 1,
        ClubCardStatus.sold => 2,
        _ => 3,
      };
    }

    ClientClubCard? result;
    for (final card in cards) {
      if (card.archivedAt != null) continue;
      if (rank(card.status) >= 3) continue;
      if (result == null || rank(card.status) < rank(result.status)) {
        result = card;
      }
    }
    return result;
  }
}

/// Показатели калорий за сегодня по данным учёта калорий.
class _CaloriesTodayCard extends ConsumerWidget {
  const _CaloriesTodayCard({required this.clientId, required this.onOpen});

  final String clientId;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dataAsync = ref.watch(calorieTrackingProvider(clientId));
    final theme = Theme.of(context);

    return Card(
      clipBehavior: Clip.antiAlias,
      color: _tintedSurface(context, _kOrange),
      shape: _tintedCardShape(context, _kOrange),
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _iconBadge(
                    context,
                    Icons.local_fire_department_outlined,
                    _kOrange,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Калории за сегодня',
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  const Icon(Icons.chevron_right),
                ],
              ),
              const SizedBox(height: 12),
              dataAsync.when(
                data: (items) {
                  final now = CenterTime.now();
                  final today = items.where((item) {
                    final local = CenterTime.from(item.createdAt ?? item.date);
                    return local.year == now.year &&
                        local.month == now.month &&
                        local.day == now.day;
                  }).toList();
                  if (today.isEmpty) {
                    return Text(
                      'Записей за сегодня нет',
                      style: theme.textTheme.bodyMedium,
                    );
                  }
                  final consumed = today.fold<int>(
                    0,
                    (sum, item) => sum + item.consumed,
                  );
                  final burned = today.fold<int>(
                    0,
                    (sum, item) => sum + item.burned,
                  );
                  final balance = consumed - burned;
                  return Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _MetricValue(
                        title: 'Потреблено',
                        value: '$consumed ккал',
                        color: _kBlue,
                      ),
                      _MetricValue(
                        title: 'Затрачено',
                        value: '$burned ккал',
                        color: _kOrange,
                      ),
                      _MetricValue(
                        title: 'Баланс',
                        value: '${balance > 0 ? '+' : ''}$balance ккал',
                        color: balance > 0 ? _kOrange : _kGreen,
                      ),
                    ],
                  );
                },
                loading: () => const LinearProgressIndicator(),
                error: (error, stackTrace) => Text(
                  'Не удалось загрузить калории',
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Показатель в цветной плашке карточки прогресса.
class _ProgressStat extends StatelessWidget {
  const _ProgressStat({
    required this.title,
    required this.value,
    required this.color,
  });

  final String title;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4.0, vertical: 10.0),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.20 : 0.11),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: isDark ? null : AppColors.ink,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            title,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

/// Компактный бейдж статуса.
class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 2.0),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.24 : 0.13),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// Небольшой показатель с подписью.
class _MetricValue extends StatelessWidget {
  const _MetricValue({
    required this.title,
    required this.value,
    this.color,
  });

  final String title;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        const SizedBox(height: 2),
        Text(title, style: theme.textTheme.bodySmall),
      ],
    );
  }
}

/// Плитка быстрого действия дашборда.
/// Плитка «Занятия» на дашборде клиента: завершённые, всего и посещаемость.
class _ClientSessionsStatsTile extends StatelessWidget {
  const _ClientSessionsStatsTile({
    required this.progress,
    required this.onOpen,
  });

  final TrainingProgress? progress;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final progress = this.progress;
    final caption = progress == null
        ? 'загрузка…'
        : progress.total == 0
            ? 'занятий пока нет'
            : 'из ${progress.total} · посещаемость ${progress.attendance}%';
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _iconBadge(context, Icons.fitness_center, _kCyan, size: 34),
                  const Spacer(),
                  Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 12,
                    color: scheme.outline,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (progress != null)
                Text(
                  '${progress.completed}',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              Text(
                'Занятия',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall,
              ),
              const SizedBox(height: 1),
              Text(
                caption,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.outline,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Плитка «Чаты» на дашборде клиента — как у сотрудников: число чатов
/// и число чатов с непрочитанными сообщениями.
class _ClientChatStatsTile extends ConsumerWidget {
  const _ClientChatStatsTile({required this.onOpen});

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final chatStats = ref.watch(chatStatsProvider);
    final stats = chatStats.valueOrNull;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final caption = chatStats.hasError
        ? 'не удалось загрузить'
        : stats == null
            ? 'загрузка…'
            : stats.unreadChats > 0
                ? 'непрочитанных чатов: ${stats.unreadChats}'
                : 'непрочитанных нет';
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _iconBadge(
                    context,
                    Icons.chat_bubble_outline,
                    _kViolet,
                    size: 34,
                  ),
                  const Spacer(),
                  Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 12,
                    color: scheme.outline,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (stats != null)
                Text(
                  '${stats.total}',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              Text(
                'Чаты',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall,
              ),
              const SizedBox(height: 1),
              Text(
                caption,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.outline,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickTile extends StatelessWidget {
  const _QuickTile({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      color: _tintedSurface(context, color),
      shape: _tintedCardShape(context, color),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              _iconBadge(context, icon, color, size: 52),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleSmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
