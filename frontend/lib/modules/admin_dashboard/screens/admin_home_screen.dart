import 'package:fitman_app/modules/admin_dashboard/providers/admin_dashboard_providers.dart';
import 'package:fitman_app/modules/audit/screens/audit_log_screen.dart';
import 'package:fitman_app/modules/catalogs/configs/catalog_configs.dart';
import 'package:fitman_app/modules/catalogs/ui/catalog_dashboard_screen.dart';
import 'package:fitman_app/modules/chat/screens/chat_list_screen.dart';
import 'package:fitman_app/modules/chat/providers/chat_provider.dart';
import 'package:fitman_app/services/api/chat_api.dart';
import 'package:fitman_app/modules/club_cards/screens/club_cards_screen.dart';
import 'package:fitman_app/modules/equipment/screens/dashboard/equipment_dashboard_screen.dart';
import 'package:fitman_app/modules/equipment/screens/maintenance/maintenance_dashboard_screen.dart';
import 'package:fitman_app/modules/groups/screens/training/training_groups_screen.dart';
import 'package:fitman_app/modules/leads/screens/leads_admin_screen.dart';
import 'package:fitman_app/modules/login_page/screens/login_page_settings_screen.dart';
import 'package:fitman_app/modules/news/screens/news_admin_screen.dart';
import 'package:fitman_app/modules/schedule/screens/center_closures_screen.dart';
import 'package:fitman_app/modules/schedule/screens/training_slots_screen.dart';
import 'package:fitman_app/modules/services/screens/services_dashboard_screen.dart';
import 'package:fitman_app/modules/users/providers/auth_provider.dart';
import 'package:fitman_app/screens/manager/user_list_page.dart';
import 'package:fitman_app/screens/manager/schedule_page.dart';
import 'package:fitman_app/theme/app_colors.dart';
import 'package:fitman_app/utils/center_time.dart';
import 'package:fitman_app/utils/entity_labels.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

/// Имя для приветствия: полное имя и инициал фамилии.
String dashboardGreetingName(User user) {
  final firstName = user.firstName.trim();
  if (firstName.isEmpty) return user.shortName;
  final lastName = user.lastName.trim();
  final lastInitial = lastName.isEmpty ? '' : ' ${lastName[0]}.';
  return '$firstName$lastInitial';
}

/// Роль, для которой строится стартовый экран.
enum HomeDashboardRole { admin, manager, trainer }

/// Общий стартовый экран администратора, менеджера и тренера.
class HomeDashboardScreen extends ConsumerWidget {
  const HomeDashboardScreen({
    super.key,
    required this.summaryProvider,
    required this.role,
    this.managerId,
    this.trainerId,
    this.userName,
  });

  final AutoDisposeFutureProvider<AdminDashboardSummary> summaryProvider;
  final HomeDashboardRole role;
  final String? managerId;
  final String? trainerId;
  final String? userName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(summaryProvider);
    // Сводка по чатам нужна только плитке «Чаты» у сотрудников.
    final chatStats = role == HomeDashboardRole.admin
        ? null
        : ref.watch(chatStatsProvider);
    final defaultName = switch (role) {
      HomeDashboardRole.admin => 'Администратор',
      HomeDashboardRole.manager => 'Менеджер',
      HomeDashboardRole.trainer => 'Тренер',
    };
    final resolvedName = userName ?? _authGreetingName(ref, defaultName);

    Future<void> refresh() async {
      ref.invalidate(summaryProvider);
      if (role != HomeDashboardRole.admin) {
        ref.invalidate(chatStatsProvider);
      }
      try {
        await ref.read(summaryProvider.future);
      } catch (_) {
        // Ошибка показывается состоянием провайдера, индикатор обновления
        // просто завершает работу.
      }
    }

    return RefreshIndicator(
      onRefresh: refresh,
      child: summary.when(
        loading: () => const _DashboardSkeleton(),
        error: (error, stackTrace) => _DashboardError(
          error: error,
          onRetry: () => ref.invalidate(summaryProvider),
        ),
        data: (data) => _DashboardBody(
          summary: data,
          userName: resolvedName,
          role: role,
          metrics: switch (role) {
            HomeDashboardRole.admin => _adminMetricCards(context, data),
            HomeDashboardRole.manager => _managerMetricCards(
              context,
              data,
              managerId,
              chatStats!,
            ),
            HomeDashboardRole.trainer => _trainerMetricCards(
              context,
              data,
              trainerId,
              chatStats!,
            ),
          },
          schedulePage: switch (role) {
            HomeDashboardRole.admin => const TrainingSlotsScreen(),
            HomeDashboardRole.manager => SchedulePage(managerId: managerId),
            HomeDashboardRole.trainer => SchedulePage(
              userId: trainerId,
              title: 'Мои занятия',
            ),
          },
          quickActions: switch (role) {
            HomeDashboardRole.admin => _adminQuickActions(),
            HomeDashboardRole.manager => _managerQuickActions(managerId),
            HomeDashboardRole.trainer => _trainerQuickActions(trainerId),
          },
          quickActionsTitle: role == HomeDashboardRole.trainer
              ? 'Создать'
              : null,
        ),
      ),
    );
  }
}

String _authGreetingName(WidgetRef ref, String fallback) {
  final user = ref.watch(authProvider).valueOrNull?.user;
  return user == null ? fallback : dashboardGreetingName(user);
}

DateTime _todayCenterDate() {
  final now = CenterTime.now();
  return DateTime(now.year, now.month, now.day);
}

/// Обёртка для вкладки «Главное» администратора.
class AdminHomeScreen extends StatelessWidget {
  const AdminHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return HomeDashboardScreen(
      summaryProvider: adminDashboardSummaryProvider,
      role: HomeDashboardRole.admin,
    );
  }
}

class _DashboardBody extends StatelessWidget {
  const _DashboardBody({
    required this.summary,
    required this.userName,
    required this.role,
    required this.metrics,
    required this.schedulePage,
    required this.quickActions,
    this.quickActionsTitle,
  });

  final AdminDashboardSummary summary;
  final String userName;
  final HomeDashboardRole role;
  final List<_MetricCard> metrics;
  final Widget schedulePage;
  final List<_QuickActionData> quickActions;
  final String? quickActionsTitle;

  @override
  Widget build(BuildContext context) {
    final attention = role == HomeDashboardRole.trainer
        ? const <_AttentionItem>[]
        : _attentionItems(context);
    final lessonsTitle = role == HomeDashboardRole.trainer
        ? 'Мои занятия сегодня'
        : 'Сегодня в центре';
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1180),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _HeroCard(summary: summary, userName: userName),
                const SizedBox(height: 20),
                _MetricsGrid(cards: metrics),
                if (role != HomeDashboardRole.trainer) ...[
                  const SizedBox(height: 20),
                  _AttentionCard(items: attention),
                ],
                const SizedBox(height: 20),
                _TodayLessonsCard(
                  lessons: summary.lessons,
                  schedulePage: schedulePage,
                  title: lessonsTitle,
                ),
                const SizedBox(height: 20),
                _QuickActions(actions: quickActions, title: quickActionsTitle),
                if (role == HomeDashboardRole.admin) ...[
                  const SizedBox(height: 20),
                  _RecentAuditCard(items: summary.recentAudit),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  List<_AttentionItem> _attentionItems(BuildContext context) {
    final items = <_AttentionItem>[];
    final leads = summary.leads.newCount;
    final debt = summary.clubCards.debtCount;
    final expiring = summary.clubCards.expiringSoonCount;
    final maintenance = summary.maintenance.openCount;
    final closures = summary.closures.upcomingCount;

    if (leads > 0) {
      items.add(
        _AttentionItem(
          icon: Icons.mark_email_unread_outlined,
          title: 'Новые заявки на пробное',
          subtitle: 'Ждут обработки',
          count: leads,
          onTap: () => _open(context, const LeadsAdminScreen()),
        ),
      );
    }
    if (debt > 0) {
      items.add(
        _AttentionItem(
          icon: Icons.payments_outlined,
          title: 'Карты с долгом',
          subtitle: 'Нужно принять оплату',
          count: debt,
          onTap: () => _open(context, const ClubCardsScreen()),
        ),
      );
    }
    if (expiring > 0) {
      items.add(
        _AttentionItem(
          icon: Icons.event_busy_outlined,
          title: 'Истекают карты',
          subtitle: 'В ближайшие 7 дней',
          count: expiring,
          onTap: () => _open(context, const ClubCardsScreen()),
        ),
      );
    }
    if (maintenance > 0) {
      items.add(
        _AttentionItem(
          icon: Icons.build_circle_outlined,
          title: 'Открытые заявки на ТО оборудования',
          subtitle: 'Оборудование в работе',
          count: maintenance,
          onTap: () => _open(context, const MaintenanceDashboardScreen()),
        ),
      );
    }
    if (closures > 0) {
      final nearest = summary.closures.nearest;
      items.add(
        _AttentionItem(
          icon: Icons.event_busy,
          title: 'Закрытия центра',
          subtitle: nearest == null
              ? 'Запланировано'
              : '${DateFormat('d MMMM', 'ru').format(CenterTime.from(nearest.startsAt))} — ${nearest.title}',
          count: closures,
          onTap: () => _open(context, const CenterClosuresScreen()),
        ),
      );
    }
    return items;
  }
}

void _open(BuildContext context, Widget page) {
  Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (context) => page));
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.summary, required this.userName});

  final AdminDashboardSummary summary;
  final String userName;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final foreground = scheme.onPrimary;
    final edge = Color.lerp(scheme.primary, scheme.secondary, 0.3)!;
    final now = CenterTime.now();
    final greeting = switch (now.hour) {
      < 5 => 'Доброй ночи',
      < 12 => 'Доброе утро',
      < 18 => 'Добрый день',
      _ => 'Добрый вечер',
    };
    final dateText = DateFormat('d MMMM yyyy, EEEE', 'ru').format(now);
    final isOpen = summary.center.isOpen;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [scheme.primary, edge],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: scheme.shadow.withValues(alpha: 0.16),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: [
            Positioned(
              right: -46,
              top: -58,
              child: _DecorativeCircle(
                size: 190,
                color: foreground.withValues(alpha: 0.08),
              ),
            ),
            Positioned(
              right: 96,
              bottom: -90,
              child: _DecorativeCircle(
                size: 160,
                color: scheme.secondary.withValues(alpha: 0.12),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 18, 18),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$greeting, $userName',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(
                                color: foreground,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          dateText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: foreground.withValues(alpha: 0.76),
                              ),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: foreground.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                isOpen
                                    ? Icons.lock_open_rounded
                                    : Icons.lock_outline_rounded,
                                size: 16,
                                color: foreground,
                              ),
                              const SizedBox(width: 7),
                              Expanded(
                                child: Text(
                                  summary.center.statusText,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.labelMedium
                                      ?.copyWith(
                                        color: foreground,
                                        fontWeight: FontWeight.w600,
                                      ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  _LoadRing(
                    percent: summary.center.loadPercent,
                    foreground: foreground,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DecorativeCircle extends StatelessWidget {
  const _DecorativeCircle({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(shape: BoxShape.circle, color: color),
    );
  }
}

class _LoadRing extends StatelessWidget {
  const _LoadRing({required this.percent, required this.foreground});

  final int percent;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    final value = (percent.clamp(0, 100)) / 100;
    return SizedBox(
      width: 88,
      height: 88,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: value),
        duration: const Duration(milliseconds: 700),
        curve: Curves.easeOutCubic,
        builder: (context, animated, _) {
          return Stack(
            alignment: Alignment.center,
            children: [
              SizedBox.expand(
                child: CircularProgressIndicator(
                  value: animated,
                  strokeWidth: 8,
                  backgroundColor: foreground.withValues(alpha: 0.2),
                  valueColor: AlwaysStoppedAnimation<Color>(foreground),
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${(animated * 100).round()}%',
                    style: TextStyle(
                      color: foreground,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    'загрузка',
                    style: TextStyle(
                      color: foreground.withValues(alpha: 0.76),
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _MetricsGrid extends StatelessWidget {
  const _MetricsGrid({required this.cards});

  final List<_MetricCard> cards;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 860 ? 3 : 2;
        const spacing = 12.0;
        final width =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final card in cards)
              SizedBox(width: width, height: 142, child: card),
          ],
        );
      },
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.icon,
    required this.title,
    this.value,
    required this.caption,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final int? value;
  final String caption;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      icon,
                      size: 18,
                      color: scheme.onPrimaryContainer,
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 12,
                    color: scheme.outline,
                  ),
                ],
              ),
              const Spacer(),
              if (value != null)
                Text(
                  '$value',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: scheme.onSurface,
                  ),
                )
              else
                const SizedBox(height: 4),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 1),
              Text(
                caption,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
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

class _AttentionItem {
  const _AttentionItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.count,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final int count;
  final VoidCallback onTap;
}

List<_MetricCard> _adminMetricCards(
  BuildContext context,
  AdminDashboardSummary summary,
) {
  return [
    _MetricCard(
      icon: Icons.people_outline,
      title: 'Клиенты',
      value: summary.clients.activeCount,
      caption: 'новых за месяц: ${summary.clients.newThisMonth}',
      onTap: () => _open(
        context,
        const UserListPage(title: 'Клиенты', initialFilter: 'client'),
      ),
    ),
    _MetricCard(
      icon: Icons.badge_outlined,
      title: 'Сотрудники',
      value: summary.staff.activeCount,
      caption: 'активных сотрудников',
      onTap: () => _open(
        context,
        const UserListPage(title: 'Сотрудники', initialFilter: 'staff'),
      ),
    ),
    _MetricCard(
      icon: Icons.event_available_outlined,
      title: 'Занятия сегодня',
      value: summary.lessons.todayCount,
      caption: 'по расписанию',
      onTap: () => _open(
        context,
        SchedulePage(day: _todayCenterDate(), title: 'Занятия сегодня'),
      ),
    ),
    _MetricCard(
      icon: Icons.credit_card_outlined,
      title: 'Клубные карты',
      value: summary.clubCards.activeCount,
      caption:
          'долг: ${summary.clubCards.debtCount} · истекают: ${summary.clubCards.expiringSoonCount}',
      onTap: () => _open(context, const ClubCardsScreen()),
    ),
    _MetricCard(
      icon: Icons.fitness_center_outlined,
      title: 'Оборудование',
      value: summary.equipment.activeCount,
      caption: 'активных единиц',
      onTap: () => _open(context, const EquipmentDashboardScreen()),
    ),
    _MetricCard(
      icon: Icons.build_outlined,
      title: 'ТО оборудования',
      value: summary.maintenance.openCount,
      caption: 'в работе',
      onTap: () => _open(context, const MaintenanceDashboardScreen()),
    ),
  ];
}

List<_MetricCard> _managerMetricCards(
  BuildContext context,
  AdminDashboardSummary summary,
  String? managerId,
  AsyncValue<ChatStats> chatStats,
) {
  return [
    _MetricCard(
      icon: Icons.people_outline,
      title: 'Мои клиенты',
      value: summary.clients.activeCount,
      caption: 'новых за месяц: ${summary.clients.newThisMonth}',
      onTap: () => _open(
        context,
        UserListPage(
          title: 'Мои клиенты',
          initialFilter: 'client',
          managerId: managerId,
        ),
      ),
    ),
    _MetricCard(
      icon: Icons.groups_outlined,
      title: 'Мои группы',
      value: summary.groups.activeCount,
      caption: 'активных групп',
      onTap: () => _open(
        context,
        TrainingGroupsScreen(
          userId: managerId,
          userRole: managerId == null ? null : 'manager',
        ),
      ),
    ),
    _MetricCard(
      icon: Icons.event_available_outlined,
      title: 'Мои занятия',
      value: summary.lessons.todayCount,
      caption: 'по расписанию',
      onTap: () => _open(
        context,
        SchedulePage(
          managerId: managerId,
          day: _todayCenterDate(),
          title: 'Мои занятия сегодня',
        ),
      ),
    ),
    _chatMetricCard(context, chatStats),
    _MetricCard(
      icon: Icons.credit_card_outlined,
      title: 'Клубные карты',
      value: summary.clubCards.activeCount,
      caption:
          'долг: ${summary.clubCards.debtCount} · истекают: ${summary.clubCards.expiringSoonCount}',
      onTap: () => _open(context, const ClubCardsScreen()),
    ),
    _MetricCard(
      icon: Icons.fitness_center_outlined,
      title: 'Оборудование',
      value: summary.equipment.activeCount,
      caption: 'активных единиц',
      onTap: () => _open(context, const EquipmentDashboardScreen()),
    ),
  ];
}

List<_MetricCard> _trainerMetricCards(
  BuildContext context,
  AdminDashboardSummary summary,
  String? trainerId,
  AsyncValue<ChatStats> chatStats,
) {
  return [
    _MetricCard(
      icon: Icons.people_outline,
      title: 'Мои клиенты',
      value: summary.clients.activeCount,
      caption: 'новых за месяц: ${summary.clients.newThisMonth}',
      onTap: () => _open(
        context,
        UserListPage(
          title: 'Мои клиенты',
          initialFilter: 'client',
          trainerId: trainerId,
        ),
      ),
    ),
    _MetricCard(
      icon: Icons.groups_outlined,
      title: 'Мои группы',
      value: summary.groups.activeCount,
      caption: 'активных групп',
      onTap: () => _open(
        context,
        TrainingGroupsScreen(userId: trainerId, userRole: 'trainer'),
      ),
    ),
    _MetricCard(
      icon: Icons.event_available_outlined,
      title: 'Мои занятия',
      value: summary.lessons.todayCount,
      caption: 'сегодня',
      onTap: () => _open(
        context,
        SchedulePage(
          userId: trainerId,
          day: _todayCenterDate(),
          title: 'Мои занятия сегодня',
        ),
      ),
    ),
    _MetricCard(
      icon: Icons.event_repeat_outlined,
      title: 'Мои слоты',
      value: summary.slots.activeCount,
      caption: 'активных слотов',
      onTap: () =>
          _open(context, TrainingSlotsScreen(initialTrainerId: trainerId)),
    ),
    _chatMetricCard(context, chatStats),
    _MetricCard(
      icon: Icons.fitness_center_outlined,
      title: 'Оборудование',
      value: summary.equipment.activeCount,
      caption: 'активных единиц',
      onTap: () => _open(context, const EquipmentDashboardScreen()),
    ),
  ];
}

/// Плитка «Чаты» с актуальными числами: всего чатов и непрочитанные.
_MetricCard _chatMetricCard(
  BuildContext context,
  AsyncValue<ChatStats> chatStats,
) {
  final stats = chatStats.valueOrNull;
  final caption = chatStats.hasError
      ? 'не удалось загрузить'
      : stats == null
          ? 'загрузка…'
          : stats.unreadChats > 0
              ? 'непрочитанных чатов: ${stats.unreadChats}'
              : 'непрочитанных нет';
  return _MetricCard(
    icon: Icons.chat_bubble_outline,
    title: 'Чаты',
    value: stats?.total,
    caption: caption,
    onTap: () => _open(context, const ChatListScreen()),
  );
}

List<_QuickActionData> _adminQuickActions() {
  return [
    _QuickActionData(
      icon: Icons.mark_email_unread_outlined,
      label: 'Заявки на пробное',
      page: const LeadsAdminScreen(),
    ),
    _QuickActionData(
      icon: Icons.credit_card_outlined,
      label: 'Выпустить карту',
      page: const ClubCardsScreen(),
    ),
    _QuickActionData(
      icon: Icons.spa_outlined,
      label: 'Оформить услугу',
      page: const ServicesDashboardScreen(),
    ),
    _QuickActionData(
      icon: Icons.event_available_outlined,
      label: 'Создать слот',
      page: const TrainingSlotsScreen(),
    ),
    _QuickActionData(
      icon: Icons.newspaper_outlined,
      label: 'Добавить новость',
      page: const NewsAdminScreen(),
    ),
    _QuickActionData(
      icon: Icons.login_outlined,
      label: 'Страница входа',
      page: const LoginPageSettingsScreen(),
    ),
  ];
}

List<_QuickActionData> _managerQuickActions(String? managerId) {
  return [
    _QuickActionData(
      icon: Icons.mark_email_unread_outlined,
      label: 'Заявки на пробное',
      page: const LeadsAdminScreen(),
    ),
    _QuickActionData(
      icon: Icons.credit_card_outlined,
      label: 'Выпустить карту',
      page: const ClubCardsScreen(),
    ),
    _QuickActionData(
      icon: Icons.spa_outlined,
      label: 'Оформить услугу',
      page: const ServicesDashboardScreen(),
    ),
    _QuickActionData(
      icon: Icons.event_available_outlined,
      label: 'Создать слот',
      page: const TrainingSlotsScreen(),
    ),
    _QuickActionData(
      icon: Icons.groups_outlined,
      label: 'Группы тренинга',
      page: TrainingGroupsScreen(
        userId: managerId,
        userRole: managerId == null ? null : 'manager',
      ),
    ),
    _QuickActionData(
      icon: Icons.build_circle_outlined,
      label: 'ТО оборудования',
      page: const MaintenanceDashboardScreen(),
    ),
  ];
}

List<_QuickActionData> _trainerQuickActions(String? trainerId) {
  return [
    _QuickActionData(
      icon: Icons.event_available_outlined,
      label: 'Слот',
      page: TrainingSlotsScreen(
        initialTrainerId: trainerId,
        openCreateOnStart: true,
      ),
    ),
    _QuickActionData(
      icon: Icons.event_note_outlined,
      label: 'Занятие',
      page: TrainingSlotsScreen(
        initialTrainerId: trainerId,
        pickSlotForLessonOnStart: true,
      ),
    ),
    _QuickActionData(
      icon: Icons.accessibility,
      label: 'Упражнение',
      page: CatalogDashboardScreen(config: exercisesCatalogConfig),
    ),
    _QuickActionData(
      icon: Icons.assignment,
      label: 'Набор упражнений',
      page: CatalogDashboardScreen(config: exerciseSetsCatalogConfig),
    ),
    _QuickActionData(
      icon: Icons.library_books,
      label: 'План тренировок',
      page: CatalogDashboardScreen(config: trainingPlansCatalogConfig),
    ),
  ];
}

class _AttentionCard extends StatelessWidget {
  const _AttentionCard({required this.items});

  final List<_AttentionItem> items;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 12, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  Icons.notifications_active_outlined,
                  size: 20,
                  color: scheme.primary,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    'Требует внимания',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                if (items.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.warning.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${items.length}',
                      style: TextStyle(
                        color: AppColors.warning,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            if (items.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Row(
                  children: [
                    Icon(
                      Icons.check_circle_outline,
                      color: scheme.primary,
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Всё под контролем — срочных задач нет',
                        style: Theme.of(
                          context,
                        ).textTheme.bodyMedium?.copyWith(color: scheme.outline),
                      ),
                    ),
                  ],
                ),
              )
            else
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0) Divider(height: 1, color: scheme.outlineVariant),
                _AttentionRow(item: items[i]),
              ],
          ],
        ),
      ),
    );
  }
}

class _AttentionRow extends StatelessWidget {
  const _AttentionRow({required this.item});

  final _AttentionItem item;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: item.onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.warning.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(item.icon, color: AppColors.warning, size: 19),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    item.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: scheme.outline),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.warning.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '${item.count}',
                style: TextStyle(
                  color: AppColors.warning,
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
            ),
            const SizedBox(width: 4),
            Icon(Icons.chevron_right, color: scheme.outline, size: 20),
          ],
        ),
      ),
    );
  }
}

class _TodayLessonsCard extends StatelessWidget {
  const _TodayLessonsCard({
    required this.lessons,
    required this.schedulePage,
    required this.title,
  });

  final AdminDashboardLessons lessons;
  final Widget schedulePage;
  final String title;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 12, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.schedule_outlined, size: 20, color: scheme.primary),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                TextButton(
                  onPressed: () => _open(context, schedulePage),
                  child: const Text('Всё расписание'),
                ),
              ],
            ),
            if (lessons.upcoming.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Row(
                  children: [
                    Icon(
                      Icons.event_available_outlined,
                      color: scheme.outline,
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        lessons.todayCount == 0
                            ? 'На сегодня занятий нет'
                            : 'Занятия на сегодня завершены',
                        style: Theme.of(
                          context,
                        ).textTheme.bodyMedium?.copyWith(color: scheme.outline),
                      ),
                    ),
                  ],
                ),
              )
            else
              for (var i = 0; i < lessons.upcoming.length; i++) ...[
                if (i > 0) Divider(height: 1, color: scheme.outlineVariant),
                _LessonRow(lesson: lessons.upcoming[i]),
              ],
          ],
        ),
      ),
    );
  }
}

class _LessonRow extends StatelessWidget {
  const _LessonRow({required this.lesson});

  final PublicScheduleLesson lesson;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final start = CenterTime.format(lesson.startAt, 'HH:mm');
    final finish = CenterTime.format(lesson.finishAt, 'HH:mm');
    final details = [
      if ((lesson.roomName ?? '').isNotEmpty) lesson.roomName!,
      if ((lesson.trainerName ?? '').isNotEmpty) lesson.trainerName!,
    ].join(' · ');
    final load = lesson.capacity <= 0
        ? 0.0
        : (lesson.participants / lesson.capacity).clamp(0.0, 1.0);
    final full = lesson.capacity > 0 && lesson.participants >= lesson.capacity;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              SizedBox(
                width: 48,
                child: Text(
                  start,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: scheme.primary,
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      lesson.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      details.isEmpty ? 'Занятие' : details,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(
                        context,
                      ).textTheme.bodySmall?.copyWith(color: scheme.outline),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '$start–$finish',
                    style: Theme.of(
                      context,
                    ).textTheme.labelSmall?.copyWith(color: scheme.outline),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${lesson.participants}/${lesson.capacity}',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: full ? scheme.error : scheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: load,
              minHeight: 4,
              backgroundColor: scheme.outlineVariant,
              valueColor: AlwaysStoppedAnimation<Color>(
                full ? scheme.error : scheme.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions({required this.actions, this.title});

  final List<_QuickActionData> actions;
  final String? title;

  @override
  Widget build(BuildContext context) {
    final grid = LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 860 ? 3 : 2;
        const spacing = 12.0;
        final width =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final action in actions)
              SizedBox(
                width: width,
                height: 64,
                child: _QuickActionTile(action: action),
              ),
          ],
        );
      },
    );
    if (title == null) return grid;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title!, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            grid,
          ],
        ),
      ),
    );
  }
}

class _QuickActionData {
  const _QuickActionData({
    required this.icon,
    required this.label,
    required this.page,
  });

  final IconData icon;
  final String label;
  final Widget page;
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({required this.action});

  final _QuickActionData action;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _open(context, action.page),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: scheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  action.icon,
                  size: 18,
                  color: scheme.onSecondaryContainer,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  action.label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: scheme.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecentAuditCard extends StatelessWidget {
  const _RecentAuditCard({required this.items});

  final List<AdminDashboardAuditItem> items;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 12, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.history, size: 20, color: scheme.primary),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    'Последние действия',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                TextButton(
                  onPressed: () => _open(context, const AuditLogScreen()),
                  child: const Text('Весь журнал'),
                ),
              ],
            ),
            const SizedBox(height: 4),
            if (items.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Text(
                  'Пока нет записей',
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: scheme.outline),
                ),
              )
            else
              Column(
                children: [
                  for (var i = 0; i < items.length; i++) ...[
                    if (i > 0) Divider(height: 1, color: scheme.outlineVariant),
                    _AuditRow(record: items[i]),
                  ],
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _AuditRow extends StatelessWidget {
  const _AuditRow({required this.record});

  final AdminDashboardAuditItem record;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final entity =
        EntityLabels.tableLabels[record.tableName] ?? record.tableName;
    final actor = record.changedByName ?? 'система';
    final time = CenterTime.format(
      record.changedAt,
      'd MMM, HH:mm',
      locale: 'ru',
    );
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () => _open(context, const AuditLogScreen()),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                _auditIcon(record.action),
                size: 17,
                color: scheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${_auditAction(record.action)} · $entity',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    [
                      if ((record.rowLabel ?? '').isNotEmpty) record.rowLabel!,
                      actor,
                      time,
                    ].join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: scheme.outline),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: scheme.outline, size: 18),
          ],
        ),
      ),
    );
  }
}

IconData _auditIcon(String action) {
  return switch (action) {
    'INSERT' => Icons.add_circle_outline,
    'UPDATE' => Icons.edit_outlined,
    'DELETE' => Icons.delete_outline,
    'ARCHIVE' => Icons.archive_outlined,
    'RESTORE' => Icons.restore,
    'RESET' => Icons.restart_alt,
    _ => Icons.history,
  };
}

String _auditAction(String action) {
  return switch (action) {
    'INSERT' => 'Создание',
    'UPDATE' => 'Изменение',
    'DELETE' => 'Удаление',
    'ARCHIVE' => 'Архивация',
    'RESTORE' => 'Восстановление',
    'RESET' => 'Сброс',
    _ => action,
  };
}

class _DashboardSkeleton extends StatelessWidget {
  const _DashboardSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: const [
        _SkeletonBox(height: 190, radius: 24),
        SizedBox(height: 22),
        _SkeletonBox(width: 120, height: 18),
        SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: _SkeletonBox(height: 142)),
            SizedBox(width: 12),
            Expanded(child: _SkeletonBox(height: 142)),
          ],
        ),
        SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _SkeletonBox(height: 142)),
            SizedBox(width: 12),
            Expanded(child: _SkeletonBox(height: 142)),
          ],
        ),
        SizedBox(height: 20),
        _SkeletonBox(height: 120),
        SizedBox(height: 20),
        _SkeletonBox(height: 180),
      ],
    );
  }
}

class _SkeletonBox extends StatelessWidget {
  const _SkeletonBox({this.width, required this.height, this.radius = 16});

  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

class _DashboardError extends StatelessWidget {
  const _DashboardError({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 80),
        Icon(Icons.cloud_off_outlined, size: 48, color: scheme.outline),
        const SizedBox(height: 14),
        Text(
          'Не удалось загрузить сводку',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 6),
        Text(
          '$error',
          textAlign: TextAlign.center,
          maxLines: 4,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: scheme.outline),
        ),
        const SizedBox(height: 18),
        Center(
          child: FilledButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('Повторить'),
          ),
        ),
      ],
    );
  }
}
