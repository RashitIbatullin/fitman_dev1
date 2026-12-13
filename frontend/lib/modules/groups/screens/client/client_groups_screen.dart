import 'package:fitman_common/fitman_common.dart';
import 'package:fitman_common/custom/time_of_day_custom.dart';
import 'package:fitman_common/modules/groups/training_group.model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../services/api_service.dart';
import '../../../../utils/center_time.dart';
import '../../../notifications/providers/notification_providers.dart';
import '../../../rooms/providers/room/room_provider.dart';
import '../../../users/providers/auth_provider.dart';
import '../../../users/providers/users_provider.dart';
import '../../providers/group_providers.dart';

/// Экран клиента «Мои группы».
///
/// Если группа одна (типичный случай), сразу показывает её объявления,
/// без промежуточного списка групп.
class ClientGroupsScreen extends ConsumerWidget {
  const ClientGroupsScreen({super.key, this.clientId});

  /// Кого смотреть. `null` — текущий пользователь.
  final String? clientId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groupsAsync = ref.watch(clientGroupsProvider(clientId));
    return groupsAsync.when(
      data: (groups) {
        if (groups.isEmpty) {
          return Scaffold(
            appBar: AppBar(title: const Text('Мои группы')),
            body: const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text('Вы пока не состоите в группе.'),
              ),
            ),
          );
        }
        if (groups.length == 1) {
          return _ClientGroupScreen(group: groups.first, clientId: clientId);
        }
        return Scaffold(
          appBar: AppBar(title: const Text('Мои группы')),
          body: RefreshIndicator(
            onRefresh: () => ref.refresh(clientGroupsProvider(clientId).future),
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: groups.length,
              itemBuilder: (context, index) {
                final group = groups[index];
                return Card(
                  child: ListTile(
                    leading: const CircleAvatar(child: Icon(Icons.groups)),
                    title: Text(group.name),
                    subtitle: Text(
                      group.description?.isNotEmpty == true
                          ? group.description!
                          : 'Групповые занятия',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: group.announcementsCount > 0
                        ? Badge.count(
                            count: group.announcementsCount,
                            child: const Icon(Icons.campaign_outlined),
                          )
                        : const Icon(Icons.chevron_right),
                    onTap: () => Navigator.push<void>(
                      context,
                      MaterialPageRoute(
                        builder: (context) => _ClientGroupScreen(
                          group: group,
                          clientId: clientId,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (error, stackTrace) => Scaffold(
        appBar: AppBar(title: const Text('Мои группы')),
        body: Center(child: Text('Не удалось загрузить группы: $error')),
      ),
    );
  }
}

class _ClientGroupScreen extends ConsumerStatefulWidget {
  const _ClientGroupScreen({required this.group, this.clientId});

  final TrainingGroup group;
  final String? clientId;

  @override
  ConsumerState<_ClientGroupScreen> createState() => _ClientGroupScreenState();
}

class _ClientGroupScreenState extends ConsumerState<_ClientGroupScreen> {
  @override
  void initState() {
    super.initState();
    _markRead();
  }

  Future<void> _markRead() async {
    final currentUserId = ref.read(authProvider).value?.user?.id;
    if (widget.clientId != null && widget.clientId != currentUserId) {
      // Сотрудник смотрит карточку клиента — чужие уведомления не трогаем.
      return;
    }
    try {
      await ApiService.markClientGroupAnnouncementsRead(widget.group.id!);
      if (!mounted) return;
      ref.invalidate(clientGroupsProvider(widget.clientId));
      ref.invalidate(unreadNotificationsCountProvider);
      ref.invalidate(notificationsProvider);
    } catch (_) {
      // Счётчик обновится при следующем открытии.
    }
  }

  @override
  Widget build(BuildContext context) {
    final group = widget.group;
    final users = ref.watch(usersProvider).users;
    final rooms = ref.watch(allRoomsProvider).valueOrNull ?? const <Room>[];
    final roomMatches = rooms
        .where((room) => room.id == group.primaryRoomId)
        .toList();
    final roomName = roomMatches.isEmpty ? null : roomMatches.first.name;
    final trainerMatches = users
        .where((user) => user.id == group.primaryTrainerId)
        .toList();
    final trainerName = trainerMatches.isEmpty
        ? null
        : trainerMatches.first.fullName;
    final key = (groupId: group.id!, clientId: widget.clientId);
    final announcementsAsync = ref.watch(clientGroupAnnouncementsProvider(key));
    final scheduleAsync = ref.watch(clientGroupScheduleProvider(key));

    return Scaffold(
      appBar: AppBar(title: Text(group.name)),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(clientGroupAnnouncementsProvider(key));
          ref.invalidate(clientGroupScheduleProvider(key));
          ref.invalidate(clientGroupsProvider(widget.clientId));
          await ref.read(clientGroupAnnouncementsProvider(key).future);
        },
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      group.name,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    if (group.description != null &&
                        group.description!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(group.description!),
                    ],
                    const SizedBox(height: 8),
                    if (trainerName != null)
                      _InfoLine(label: 'Тренер', value: trainerName),
                    if (roomName != null)
                      _InfoLine(label: 'Помещение', value: roomName),
                    _InfoLine(
                      label: 'Участников',
                      value: 'до ${group.maxParticipants}',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text('Расписание', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            _buildSchedule(scheduleAsync),
            const SizedBox(height: 16),
            Text('Объявления', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            announcementsAsync.when(
              data: (announcements) {
                if (announcements.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Text('Объявлений пока нет.'),
                  );
                }
                return Column(
                  children: [
                    for (final announcement in announcements)
                      _ClientAnnouncementCard(announcement: announcement),
                  ],
                );
              },
              loading: () => const Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (error, stackTrace) => Padding(
                padding: const EdgeInsets.all(16),
                child: Text('Не удалось загрузить объявления: $error'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSchedule(AsyncValue<GroupScheduleRuleView> scheduleAsync) {
    return scheduleAsync.when(
      data: (view) {
        final rule = view.rule;
        if (rule == null) {
          return const Card(
            child: ListTile(
              leading: Icon(Icons.event_busy),
              title: Text('Расписание пока не задано'),
            ),
          );
        }
        final weekdays = GroupScheduleStep.usesWeekdays(rule.step)
            ? rule.weekdays.map(_weekdayName).join(', ')
            : null;
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.schedule),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${_timeText(rule.startTime)} · '
                        '${rule.durationMinutes} мин',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ),
                    if (!rule.isActive)
                      const Text(
                        'Отключено',
                        style: TextStyle(color: Colors.orange),
                      ),
                  ],
                ),
                if (weekdays != null) ...[
                  const SizedBox(height: 6),
                  Text(weekdays),
                ],
                const SizedBox(height: 6),
                Text(
                  view.periodEnd == null
                      ? 'с ${CenterTime.format(view.periodStart, 'dd.MM.yyyy')}'
                      : '${CenterTime.format(view.periodStart, 'dd.MM.yyyy')} — '
                            '${CenterTime.format(view.periodEnd!, 'dd.MM.yyyy')}',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
                if (view.lessons.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  const Text(
                    'Ближайшие занятия',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  for (final lesson in view.lessons.take(5))
                    Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Text(
                        CenterTime.format(lesson.startAt, 'dd.MM.yyyy HH:mm'),
                      ),
                    ),
                ] else if (view.dates.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  const Text(
                    'Занятия ещё не созданы. Ближайшие даты:',
                    style: TextStyle(color: Colors.orange),
                  ),
                  for (final date in view.dates.take(3))
                    Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Text(CenterTime.format(date, 'dd.MM.yyyy')),
                    ),
                ],
              ],
            ),
          ),
        );
      },
      loading: () => const Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Center(child: CircularProgressIndicator()),
        ),
      ),
      error: (error, stackTrace) => Card(
        child: ListTile(
          leading: const Icon(Icons.error_outline),
          title: Text('Не удалось загрузить расписание: $error'),
        ),
      ),
    );
  }

  String _weekdayName(int day) {
    const names = [
      '',
      'Понедельник',
      'Вторник',
      'Среда',
      'Четверг',
      'Пятница',
      'Суббота',
      'Воскресенье',
    ];
    return day >= 1 && day <= 7 ? names[day] : '—';
  }

  String _timeText(TimeOfDayCustom time) {
    return '${time.hour.toString().padLeft(2, '0')}:'
        '${time.minute.toString().padLeft(2, '0')}';
  }
}

class _ClientAnnouncementCard extends StatelessWidget {
  const _ClientAnnouncementCard({required this.announcement});

  final GroupAnnouncement announcement;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (announcement.isPinned)
                  const Padding(
                    padding: EdgeInsets.only(right: 6),
                    child: Icon(Icons.push_pin, size: 18),
                  ),
                Expanded(
                  child: Text(
                    announcement.title?.isNotEmpty == true
                        ? announcement.title!
                        : 'Объявление',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(announcement.body),
            const SizedBox(height: 8),
            Text(
              [
                if (announcement.authorName != null) announcement.authorName!,
                CenterTime.format(announcement.publishedAt, 'dd.MM.yyyy HH:mm'),
              ].join(' · '),
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          SizedBox(
            width: 110,
            child: Text(label, style: TextStyle(color: Colors.grey.shade600)),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}
