import 'package:fitman_app/modules/clients/screens/calorie_tracking_page.dart';
import 'package:fitman_app/modules/clients/screens/my_manager_page.dart';
import 'package:fitman_app/modules/clients/screens/progress_page.dart';
import 'package:fitman_app/modules/clients/screens/sessions_page.dart';
import 'package:fl_chart/fl_chart.dart';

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
import '../../club_cards/screens/club_cards_screen.dart';
import '../../services/providers/services_provider.dart';
import '../../services/screens/my_services_screen.dart';
import '../../services/widgets/service_sale_dialog.dart';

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
          onRefresh: () => ref.refresh(dashboardDataProvider(user.id).future),
          child: ListView(
            padding: const EdgeInsets.all(16.0),
            children: [
              _ClientHeader(
                user: user,
                onOpenServices: canSell ? openServiceSale : null,
                onOpenClubCard: client == null
                    ? null
                    : () => navigateTo(
                        ClubCardsScreen(
                          clientId: user.id,
                          clientName: user.fullName,
                        ),
                      ),
              ),
              const SizedBox(height: 16),
              if (data.nextTraining != null)
                _buildNextTrainingWidget(context, data.nextTraining!),
              const SizedBox(height: 16),
              _ProgressChart(measurements: data.recentMeasurements ?? []),
              const SizedBox(height: 16),
              if (data.trainingProgress != null)
                _buildTrainingProgressWidget(context, data.trainingProgress!),
              const SizedBox(height: 16),
              if (data.goalProgress != null)
                _buildGoalProgressWidget(context, data.goalProgress!),
              const SizedBox(height: 16),
              _buildAchievementsWidget(context, data.achievements),
              const SizedBox(height: 16),
              _buildQuickMenu(context, navigateTo),
            ],
          ),
        ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(child: Text('Ошибка: $error')),
      ),
    );
  }

  Widget _buildNextTrainingWidget(BuildContext context, NextTraining data) {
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

  Widget _buildGoalProgressWidget(BuildContext context, GoalProgress data) {
    final currentWeight = data.currentWeight;
    final startWeight = data.startWeight;
    final targetWeight = data.targetWeight;
    final weightChange = currentWeight != null && startWeight != null
        ? currentWeight - startWeight
        : null;

    // Доля пути от стартового веса к целевому, если цель по весу задана.
    double? progress;
    if (currentWeight != null &&
        startWeight != null &&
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
            if (currentWeight == null)
              const Text(
                'Нет замеров веса. Добавьте замер антропометрии, '
                'чтобы видеть прогресс.',
              )
            else ...[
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
    void Function(Widget) navigateTo,
  ) {
    return Row(
      children: [
        Expanded(
          child: Card(
            child: InkWell(
              onTap: () => navigateTo(SessionsPage(userId: client?.id)),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    Icon(
                      Icons.fitness_center,
                      size: 40,
                      color: Theme.of(context).primaryColor,
                    ),
                    const SizedBox(height: 8),
                    const Text('Занятия'),
                  ],
                ),
              ),
            ),
          ),
        ),
        Expanded(
          child: Card(
            child: InkWell(
              onTap: () => navigateTo(
                CalorieTrackingPage(clientId: client?.id),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    Icon(
                      Icons.track_changes,
                      size: 40,
                      color: Theme.of(context).primaryColor,
                    ),
                    const SizedBox(height: 8),
                    const Text('Учет калорий'),
                  ],
                ),
              ),
            ),
          ),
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
    required this.onOpenServices,
    required this.onOpenClubCard,
  });

  final User user;
  final VoidCallback? onOpenServices;
  final VoidCallback? onOpenClubCard;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final photoUrl = user.photoUrl;
    final hasActions = onOpenServices != null || onOpenClubCard != null;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            ClipOval(
              child: SizedBox(
                width: 96,
                height: 96,
                child: photoUrl == null || photoUrl.isEmpty
                    ? const _ClientPhotoPlaceholder()
                    : Image.network(
                        _resolvePhotoUrl(photoUrl),
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            const _ClientPhotoPlaceholder(),
                      ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              user.fullName,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
            if (hasActions) ...[
              const SizedBox(height: 12),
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
  const _ClientPhotoPlaceholder();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return ColoredBox(
      color: colorScheme.surfaceContainerHighest,
      child: Icon(
        Icons.person,
        size: 56,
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
