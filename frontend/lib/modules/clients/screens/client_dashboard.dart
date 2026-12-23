import 'package:fitman_app/modules/clients/screens/calorie_tracking_page.dart';
import 'package:fitman_app/modules/clients/screens/my_manager_page.dart';
import 'package:fitman_app/modules/clients/screens/progress_page.dart';
import 'package:fitman_app/modules/clients/screens/sessions_page.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/services.dart';

import '../../../screens/shared/profile_screen.dart';
import '../../../services/api_service.dart';
import '../../../utils/center_time.dart';
import '../../../widgets/logout_button.dart';
import '../../../theme/theme_mode_tile.dart';
import '../../users/access_policy.dart';
import '../../notifications/widgets/notification_bell.dart';
import '../../users/providers/auth_provider.dart';
import '../providers/dashboard_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fitman_common/fitman_common.dart';
import 'anthropometry_screen.dart';
import 'client_preference_schedule.dart';
import '../../groups/screens/client/client_groups_screen.dart';
import '../../groups/screens/client/client_trainer_booking_screen.dart';
import '../../chat/screens/chat_list_screen.dart';
import '../../club_cards/providers/club_card_providers.dart';
import '../../club_cards/screens/club_cards_screen.dart';
import '../../club_cards/utils/club_card_ui.dart';
import '../../schedule/screens/training_slots_screen.dart';
import '../../services/providers/services_provider.dart';
import '../../services/screens/my_services_screen.dart';
import '../../services/utils/purchase_ui.dart';
import '../../services/widgets/service_sale_dialog.dart';
import 'calorie_tracking_screen.dart';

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

class ClientDashboard extends ConsumerWidget {
  final User? client;
  final bool showBackButton;

  const ClientDashboard({super.key, this.client, required this.showBackButton});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = client ?? ref.watch(authProvider).value!.user!;
    final dashboardData = ref.watch(dashboardDataProvider(user.id));
    final currentUser = ref.watch(authProvider).value?.user;
    final canSell = client != null && AppAccess.isManagerOrAdmin(currentUser);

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
            ListTile(
              leading: const Icon(Icons.schedule),
              title: const Text('Предпочтения по времени'),
              onTap: () =>
                  handleDrawerTap(ClientPreferenceSchedule(clientId: user.id)),
            ),
            ListTile(
              leading: const Icon(Icons.track_changes),
              title: const Text('Калории'),
              onTap: () => handleDrawerTap(
                CalorieTrackingPage(clientId: client?.id),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.show_chart),
              title: const Text('Прогресс'),
              onTap: () => handleDrawerTap(const ProgressPage()),
            ),
            ListTile(
              leading: const Icon(Icons.chat_bubble),
              title: const Text('Чаты'),
              onTap: () => handleDrawerTap(const ChatListScreen()),
            ),
            const Divider(),
            const ThemeModeTile(),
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
              _CaloriesTodayCard(
                clientId: user.id,
                onOpen: () =>
                    navigateTo(CalorieTrackingPage(clientId: user.id)),
              ),
              const SizedBox(height: 16),
              _ProgressChart(measurements: data.recentMeasurements ?? []),
              const SizedBox(height: 16),
              if (data.trainingProgress != null)
                _buildTrainingProgressWidget(context, data.trainingProgress!),
              const SizedBox(height: 16),
              if (data.goalProgress != null)
                _buildGoalProgressWidget(
                  context,
                  data.goalProgress!,
                  onOpenMeasurements: () => navigateTo(
                    AnthropometryScreen(clientId: user.id),
                  ),
                ),
              if (data.achievements.isNotEmpty) ...[
                const SizedBox(height: 16),
                _buildAchievementsWidget(context, data.achievements),
              ],
              const SizedBox(height: 16),
              _ClientContactsCard(user: user),
              const SizedBox(height: 16),
              _buildQuickMenu(
                context,
                navigateTo,
                user: user,
                isStaffView: client != null,
                canSell: canSell,
              ),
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
      child: ListTile(
        leading: const Icon(
          Icons.watch_later_outlined,
          color: Colors.orange,
          size: 40,
        ),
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
    TrainingProgress data,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Прогресс тренировок',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildProgressItem(
                  context,
                  'Завершено',
                  '${data.completed}/${data.total}',
                ),
                _buildProgressItem(
                  context,
                  'Сожжено ккал',
                  data.caloriesBurned.toString(),
                ),
                _buildProgressItem(
                  context,
                  'Посещаемость',
                  '${data.attendance}%',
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
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16.0, 12.0, 8.0, 12.0),
          child: Row(
            children: [
              const Icon(Icons.monitor_weight_outlined),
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
                      'Замеров веса пока нет',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: onOpenMeasurements,
                child: const Text('Добавить замер'),
              ),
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
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Прогресс по цели: ${data.goal}',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            if (progress != null) ...[
              LinearProgressIndicator(value: progress, minHeight: 10),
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
            if (data.avgDeficit != null) ...[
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
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Достижения', style: Theme.of(context).textTheme.titleLarge),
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
                        Icon(
                          iconMap[ach.icon] ?? Icons.emoji_events,
                          color: colorMap[ach.color] ?? Colors.amber,
                          size: 40,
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
    required bool canSell,
  }) {
    final tiles = <Widget>[
      _QuickTile(
        icon: Icons.fitness_center,
        label: 'Занятия',
        onTap: () => navigateTo(SessionsPage(userId: user.id)),
      ),
      _QuickTile(
        icon: Icons.track_changes,
        label: 'Учет калорий',
        onTap: () => navigateTo(CalorieTrackingPage(clientId: user.id)),
      ),
      if (!isStaffView) ...[
        _QuickTile(
          icon: Icons.event_available,
          label: 'Записаться к тренеру',
          onTap: () => navigateTo(const ClientTrainerBookingScreen()),
        ),
        _QuickTile(
          icon: Icons.business_center,
          label: 'Мой менеджер',
          onTap: () => navigateTo(const MyManagerPage()),
        ),
      ],
      if (isStaffView && canSell)
        _QuickTile(
          icon: Icons.add_task,
          label: 'Записать на занятие',
          onTap: () => navigateTo(
            const TrainingSlotsScreen(pickSlotForLessonOnStart: true),
          ),
        ),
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
      final colorScheme = Theme.of(context).colorScheme;
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              Icon(Icons.show_chart, color: colorScheme.primary, size: 32),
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

    final weightColor = Theme.of(context).primaryColor;
    final waistColor = Colors.orange;

    final weightSpots = sorted
        .map(
          (m) => FlSpot(m.dateTime.millisecondsSinceEpoch.toDouble(), m.weight),
        )
        .toList();
    final waistSpots = sorted
        .map(
          (m) => FlSpot(
            m.dateTime.millisecondsSinceEpoch.toDouble(),
            m.waistCirc.toDouble(),
          ),
        )
        .toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Динамика прогресса',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 24),
            AspectRatio(
              aspectRatio: 20,
              child: LineChart(
                LineChartData(
                  lineTouchData: const LineTouchData(),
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
                    // Weight Line
                    LineChartBarData(
                      spots: weightSpots,
                      isCurved: false,
                      color: weightColor,
                      barWidth: 4,
                      isStrokeCapRound: true,
                      dotData: const FlDotData(show: false),
                      belowBarData: BarAreaData(show: false),
                    ),
                    // Waist Line
                    LineChartBarData(
                      spots: waistSpots,
                      isCurved: false,
                      color: waistColor,
                      barWidth: 4,
                      isStrokeCapRound: true,
                      dotData: const FlDotData(show: false),
                      belowBarData: BarAreaData(show: false),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  children: [
                    Container(width: 10, height: 10, color: weightColor),
                    const SizedBox(width: 4),
                    const Text('Вес, кг'),
                  ],
                ),
                const SizedBox(width: 16),
                Row(
                  children: [
                    Container(width: 10, height: 10, color: waistColor),
                    const SizedBox(width: 4),
                    const Text('Талия, см'),
                  ],
                ),
              ],
            ),
          ],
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

    // Фото с заглушкой, если оно не загружено.
    Widget buildPhoto(double size) {
      return ClipOval(
        child: SizedBox(
          width: size,
          height: size,
          child: photoUrl == null || photoUrl.isEmpty
              ? _ClientPhotoPlaceholder(iconSize: size * 0.58)
              : Image.network(
                  _resolvePhotoUrl(photoUrl),
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) =>
                      _ClientPhotoPlaceholder(iconSize: size * 0.58),
                ),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: EdgeInsets.all(compact ? 12.0 : 16.0),
        child: Column(
          children: [
            if (compact)
              Row(
                children: [
                  buildPhoto(48),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      user.fullName,
                      style: theme.textTheme.titleMedium,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              )
            else ...[
              buildPhoto(96),
              const SizedBox(height: 12),
              Text(
                user.fullName,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium,
              ),
            ],
            if (hasActions) ...[
              SizedBox(height: compact ? 8 : 12),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (onOpenServices != null)
                    FilledButton.tonalIcon(
                      onPressed: onOpenServices,
                      icon: const Icon(Icons.add_shopping_cart),
                      label: const Text('Оформить услугу'),
                    ),
                  if (onOpenClubCard != null)
                    OutlinedButton.icon(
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
    );
  }
}

/// Заглушка фото клиента, если оно не загружено.
class _ClientPhotoPlaceholder extends StatelessWidget {
  const _ClientPhotoPlaceholder({this.iconSize = 56});

  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return ColoredBox(
      color: colorScheme.surfaceContainerHighest,
      child: Icon(
        Icons.person,
        size: iconSize,
        color: colorScheme.onSurfaceVariant,
      ),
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
class _ClientServicesCard extends ConsumerWidget {
  const _ClientServicesCard({required this.clientId, required this.onOpen});

  final String clientId;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final servicesAsync = ref.watch(clientServicesProvider(clientId));
    final theme = Theme.of(context);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListTile(
            leading: const Icon(Icons.card_membership_outlined),
            title: Text(
              'Услуги и абонементы',
              style: theme.textTheme.titleMedium,
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: onOpen,
          ),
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
                  for (final purchase in active.take(3))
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
                  if (active.length > 3)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16.0, 0.0, 16.0, 8.0),
                      child: Text(
                        'Ещё ${active.length - 3}',
                        style: theme.textTheme.bodySmall,
                      ),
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
      child: cardsAsync.when(
        data: (cards) {
          final card = _primaryCard(cards);
          if (card == null) {
            return ListTile(
              leading: const Icon(Icons.credit_card),
              title: const Text('Клубная карта'),
              subtitle: const Text('Нет активной карты'),
              trailing: const Icon(Icons.chevron_right),
              onTap: onOpen,
            );
          }
          return ListTile(
            leading: const Icon(Icons.credit_card),
            title: Text(
              'Клубная карта · ${card.tariffName}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              '№ ${card.cardNumber} · '
              '${clubCardStatusLabel(card.status, archivedAt: card.archivedAt)}\n'
              '${clubCardExpiryLabel(card)}',
            ),
            isThreeLine: true,
            trailing: const Icon(Icons.chevron_right),
            onTap: onOpen,
          );
        },
        loading: () => const ListTile(
          leading: Icon(Icons.credit_card),
          title: Text('Клубная карта'),
          trailing: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
        error: (error, stackTrace) => ListTile(
          leading: const Icon(Icons.credit_card),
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
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.local_fire_department_outlined),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Калории сегодня',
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
                    final local = CenterTime.from(item.date);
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
                      _MetricValue(title: 'Потреблено', value: '$consumed ккал'),
                      _MetricValue(title: 'Затрачено', value: '$burned ккал'),
                      _MetricValue(
                        title: 'Баланс',
                        value: '${balance > 0 ? '+' : ''}$balance ккал',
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

/// Небольшой показатель с подписью.
class _MetricValue extends StatelessWidget {
  const _MetricValue({required this.title, required this.value});

  final String title;
  final String value;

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
          ),
        ),
        const SizedBox(height: 2),
        Text(title, style: theme.textTheme.bodySmall),
      ],
    );
  }
}

/// Контактные данные клиента с копированием по нажатию.
class _ClientContactsCard extends StatelessWidget {
  const _ClientContactsCard({required this.user});

  final User user;

  Future<void> _copy(
    BuildContext context,
    String label,
    String value,
  ) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$label скопирован')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final phone = user.phone?.trim();
    final email = user.email?.trim();
    if ((phone == null || phone.isEmpty) &&
        (email == null || email.isEmpty)) {
      return const SizedBox.shrink();
    }

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          if (phone != null && phone.isNotEmpty)
            ListTile(
              leading: const Icon(Icons.phone_outlined),
              title: Text(phone),
              trailing: const Icon(Icons.copy, size: 20),
              onTap: () => _copy(context, 'Телефон', phone),
            ),
          if (email != null && email.isNotEmpty)
            ListTile(
              leading: const Icon(Icons.email_outlined),
              title: Text(email),
              trailing: const Icon(Icons.copy, size: 20),
              onTap: () => _copy(context, 'E-mail', email),
            ),
        ],
      ),
    );
  }
}

/// Плитка быстрого действия дашборда.
class _QuickTile extends StatelessWidget {
  const _QuickTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              Icon(icon, size: 40, color: theme.colorScheme.primary),
              const SizedBox(height: 8),
              Text(label, textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }
}
