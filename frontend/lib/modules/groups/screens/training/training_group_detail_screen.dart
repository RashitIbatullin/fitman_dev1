import 'package:fitman_common/modules/groups/training_group.model.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:fitman_common/custom/time_of_day_custom.dart';
import 'package:fitman_app/services/api_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../users/providers/users_provider.dart';
import '../../../users/providers/auth_provider.dart';
import '../../../users/access_policy.dart';
import '../../../rooms/providers/room/room_provider.dart';
import '../../../rooms/screens/room/room_detail_screen.dart';
import '../../../../screens/shared/profile_screen.dart';
import '../../providers/group_providers.dart';
import '../../../schedule/screens/slot_lessons_screen.dart';
import '../../../../utils/center_time.dart';
import '../../../catalogs/providers/catalog_providers.dart';
import '../../widgets/training/group_announcements_tab.dart';
import '../../widgets/training/group_history_tab.dart';
import '../../widgets/training/group_photos_tab.dart';
import 'training_group_edit_screen.dart';

/// Карточка просмотра тренировочной группы.
///
/// Вкладки совпадают с карточкой редактирования: «Основное», «Расписание»,
/// «Объявления», «История». Тренер и инструктор группы могут работать
/// только с объявлениями, остальные вкладки — просмотр.
class TrainingGroupDetailScreen extends ConsumerStatefulWidget {
  const TrainingGroupDetailScreen({
    super.key,
    required this.groupId,
    this.initialGroup,
    this.initialTabIndex = 0,
  });

  final String groupId;
  final TrainingGroup? initialGroup;
  final int initialTabIndex;

  @override
  ConsumerState<TrainingGroupDetailScreen> createState() =>
      _TrainingGroupDetailScreenState();
}

class _TrainingGroupDetailScreenState
    extends ConsumerState<TrainingGroupDetailScreen> {
  TrainingGroup? _group;
  List<String> _members = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _group = widget.initialGroup;
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait<Object>([
        ApiService.getTrainingGroupById(widget.groupId),
        ApiService.getTrainingGroupMembers(widget.groupId),
      ]);
      final members = (results[1] as List).cast<String>();
      final knownUserIds = ref
          .read(usersProvider)
          .users
          .map((user) => user.id)
          .toSet();
      if (members.any((id) => !knownUserIds.contains(id))) {
        await ref.read(usersProvider.notifier).fetchUsers();
      }
      if (!mounted) return;
      setState(() {
        _group = results[0] as TrainingGroup;
        _members = members;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = '$error';
      });
    }
  }

  Future<void> _openEdit() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (context) => TrainingGroupEditScreen(groupId: widget.groupId),
      ),
    );
    if (mounted) await _load();
  }

  Future<void> _openUserCard(String? userId) async {
    if (userId == null || userId.isEmpty) return;
    try {
      final user = await ApiService.getUserById(userId);
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => ProfileScreen(user: user)),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Не удалось открыть карточку сотрудника: $error'),
        ),
      );
    }
  }

  Future<void> _openRoomCard(String? roomId) async {
    if (roomId == null || roomId.isEmpty) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => RoomDetailScreen(roomId: roomId)),
    );
  }

  bool _canManageGroup(User? user, TrainingGroup? group) {
    if (user == null || group == null) return false;
    if (AppAccess.isAdmin(user)) return true;
    return group.responsibleManagerId == user.id;
  }

  bool _canAnnounce(User? user, TrainingGroup? group) {
    if (user == null || group == null) return false;
    if (_canManageGroup(user, group)) return true;
    return user.id == group.primaryTrainerId ||
        user.id == group.primaryInstructorId;
  }

  @override
  Widget build(BuildContext context) {
    final group = _group;
    final users = ref.watch(usersProvider).users;
    final types = ref.watch(trainingGroupTypesProvider).valueOrNull ?? const [];
    final rooms = ref.watch(allRoomsProvider).valueOrNull ?? const [];
    final roomMatches = rooms
        .where((room) => room.id == group?.primaryRoomId)
        .toList();
    final roomTitle = roomMatches.isEmpty ? null : roomMatches.first.name;
    final typeMatches = types
        .where((type) => type.id == group?.trainingGroupTypeId)
        .toList();
    final typeTitle = typeMatches.isEmpty ? null : typeMatches.first.title;
    final plans =
        ref.watch(trainingPlansCatalogProvider(false)).valueOrNull ?? const [];
    final planMatches =
        plans.where((plan) => plan.id == group?.programId).toList();
    final programTitle = planMatches.isEmpty ? null : planMatches.first.name;
    final currentUser = ref.watch(authProvider).value?.user;
    final canManage = _canManageGroup(currentUser, group);
    final canAnnounce = _canAnnounce(currentUser, group);

    User? userById(String? id) {
      if (id == null) return null;
      for (final user in users) {
        if (user.id == id) return user;
      }
      return null;
    }

    return DefaultTabController(
      length: 5,
      initialIndex: widget.initialTabIndex,
      child: Scaffold(
        appBar: AppBar(
          title: Text(group?.name ?? 'Группа', overflow: TextOverflow.ellipsis),
          actions: [
            if (group != null && canManage)
              IconButton(
                tooltip: 'Редактировать',
                icon: const Icon(Icons.edit),
                onPressed: _openEdit,
              ),
          ],
          bottom: const TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              Tab(text: 'Основное'),
              Tab(text: 'Расписание'),
              Tab(text: 'Объявления'),
              Tab(text: 'Фото'),
              Tab(text: 'История'),
            ],
          ),
        ),
        body: _buildBody(
          group: group,
          userById: userById,
          typeTitle: typeTitle,
          roomTitle: roomTitle,
          programTitle: programTitle,
          currentUser: currentUser,
          canManage: canManage,
          canAnnounce: canAnnounce,
        ),
      ),
    );
  }

  Widget _buildBody({
    required TrainingGroup? group,
    required User? Function(String?) userById,
    required String? typeTitle,
    required String? roomTitle,
    required String? programTitle,
    required User? currentUser,
    required bool canManage,
    required bool canAnnounce,
  }) {
    if (group == null && _loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (group == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'Не удалось загрузить группу: $_error',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              FilledButton(onPressed: _load, child: const Text('Повторить')),
            ],
          ),
        ),
      );
    }
    return TabBarView(
      children: [
        _buildOverview(group, userById, typeTitle, roomTitle, programTitle),
        _buildSchedule(group, userById),
        GroupAnnouncementsTab(
          groupId: widget.groupId,
          canPublish: canAnnounce,
          canManage: canManage,
          currentUserId: currentUser?.id,
        ),
        GroupPhotosTab(
          groupId: widget.groupId,
          photoUrls: group.photoUrls,
          canEdit: canAnnounce,
          onChanged: _load,
        ),
        GroupHistoryTab(groupId: widget.groupId),
      ],
    );
  }

  Widget _buildOverview(
    TrainingGroup group,
    User? Function(String?) userById,
    String? typeTitle,
    String? roomTitle,
    String? programTitle,
  ) {
    // Участники в карточке — по алфавиту ФИО.
    final sortedMembers = [..._members]
      ..sort(
        (a, b) => (userById(a)?.fullName ?? a).toLowerCase().compareTo(
          (userById(b)?.fullName ?? b).toLowerCase(),
        ),
      );
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _DetailCard(
            title: group.name,
            children: [
              if (group.description != null && group.description!.isNotEmpty)
                Text(group.description!),
              const SizedBox(height: 8),
              _InfoRow(label: 'Тип', value: typeTitle ?? '—'),
              _InfoRow(
                label: 'Программа тренировок',
                value: group.programId == null
                    ? 'Не выбрана'
                    : (programTitle ?? '—'),
              ),
              _InfoRow(
                label: 'Помещение',
                value: roomTitle ?? 'Не указано',
                onLookup: group.primaryRoomId == null
                    ? null
                    : () => _openRoomCard(group.primaryRoomId),
              ),
              _InfoRow(
                label: 'Участников',
                value: '${_members.length} из ${group.maxParticipants}',
              ),
              _InfoRow(
                label: 'Период',
                value: [
                  DateFormat('dd.MM.yyyy').format(group.startDate),
                  if (group.endDate != null)
                    DateFormat('dd.MM.yyyy').format(group.endDate!),
                ].join(' — '),
              ),
              _InfoRow(
                label: 'Статус',
                value: group.isActive == true ? 'Активна' : 'Неактивна',
              ),
            ],
          ),
          const SizedBox(height: 12),
          _DetailCard(
            title: 'Персонал',
            children: [
              _InfoRow(
                label: 'Тренер',
                value: userById(group.primaryTrainerId)?.fullName ?? '—',
                onLookup: group.primaryTrainerId == null
                    ? null
                    : () => _openUserCard(group.primaryTrainerId),
              ),
              _InfoRow(
                label: 'Инструктор',
                value: userById(group.primaryInstructorId)?.fullName ?? '—',
                onLookup: group.primaryInstructorId == null
                    ? null
                    : () => _openUserCard(group.primaryInstructorId),
              ),
              _InfoRow(
                label: 'Менеджер',
                value: userById(group.responsibleManagerId)?.fullName ?? '—',
                onLookup: group.responsibleManagerId == null
                    ? null
                    : () => _openUserCard(group.responsibleManagerId),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _DetailCard(
            title: 'Участники (${_members.length})',
            children: [
              if (_members.isEmpty)
                const Text('В группе пока нет участников')
              else
                for (final memberId in sortedMembers)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(
                      children: [
                        const Icon(Icons.person_outline, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(userById(memberId)?.fullName ?? memberId),
                        ),
                      ],
                    ),
                  ),
            ],
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Card(
              color: Colors.red.shade50,
              child: ListTile(
                leading: const Icon(Icons.error_outline, color: Colors.red),
                title: Text('Не удалось обновить группу: $_error'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSchedule(TrainingGroup group, User? Function(String?) userById) {
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _DetailCard(
            title: 'Расписание',
            children: [
              ref
                  .watch(groupScheduleRuleProvider(widget.groupId))
                  .when(
                    data: (view) {
                      final rule = view.rule;
                      if (rule == null) {
                        return const Text('Расписание не задано');
                      }
                      final weekdays = GroupScheduleStep.usesWeekdays(rule.step)
                          ? rule.weekdays.map(_weekdayName).join(', ')
                          : null;
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _InfoRow(
                            label: 'Периодичность',
                            value: GroupScheduleStep.label(rule.step),
                          ),
                          _InfoRow(
                            label: 'Время',
                            value:
                                '${_timeText(rule.startTime)} · '
                                '${rule.durationMinutes} мин',
                          ),
                          if (weekdays != null)
                            _InfoRow(label: 'Дни', value: weekdays),
                          _InfoRow(
                            label: 'Период',
                            value: view.periodEnd == null
                                ? 'с ${DateFormat('dd.MM.yyyy').format(view.periodStart)}, '
                                      'без окончания'
                                : '${DateFormat('dd.MM.yyyy').format(view.periodStart)} — '
                                      '${DateFormat('dd.MM.yyyy').format(view.periodEnd!)}',
                          ),
                          if (!rule.isActive)
                            const Padding(
                              padding: EdgeInsets.only(top: 4),
                              child: Text(
                                'Расписание отключено',
                                style: TextStyle(color: Colors.orange),
                              ),
                            ),
                          if (view.lessons.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text(
                              'Ближайшие занятия',
                              style: Theme.of(context).textTheme.labelLarge,
                            ),
                            for (final lesson in view.lessons.take(5))
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Text(
                                  CenterTime.format(
                                    lesson.startAt,
                                    'dd.MM.yyyy HH:mm',
                                  ),
                                ),
                              ),
                          ] else if (rule.isActive &&
                              view.dates.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            const Text(
                              'Занятия ещё не созданы',
                              style: TextStyle(color: Colors.orange),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Ближайшие даты по правилу',
                              style: Theme.of(context).textTheme.labelLarge,
                            ),
                            for (final date in view.dates.take(5))
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Text(
                                  '${CenterTime.format(date, 'dd.MM.yyyy')}, '
                                  '${_timeText(rule.startTime)}',
                                  style: TextStyle(color: Colors.grey.shade600),
                                ),
                              ),
                          ],
                          if (view.slotId != null && view.lessons.isNotEmpty)
                            Align(
                              alignment: Alignment.centerLeft,
                              child: TextButton.icon(
                                onPressed: () => Navigator.push<void>(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => SlotLessonsScreen(
                                      slot: {
                                        'id': view.slotId,
                                        'format': 3,
                                        'group_id': widget.groupId,
                                        'duration_minutes':
                                            rule.durationMinutes,
                                      },
                                      trainerName:
                                          userById(
                                            group.primaryTrainerId,
                                          )?.fullName ??
                                          view.trainerName,
                                      roomName: view.roomName,
                                      seriesLabel: GroupScheduleStep.label(
                                        rule.step,
                                      ),
                                      initialTabIndex: 1,
                                    ),
                                  ),
                                ),
                                icon: const Icon(Icons.list_alt),
                                label: const Text('Все занятия группы'),
                              ),
                            ),
                        ],
                      );
                    },
                    loading: () => const Center(
                      child: Padding(
                        padding: EdgeInsets.all(8),
                        child: CircularProgressIndicator(),
                      ),
                    ),
                    error: (error, stackTrace) =>
                        Text('Не удалось загрузить расписание: $error'),
                  ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DetailCard extends StatelessWidget {
  const _DetailCard({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value, this.onLookup});

  final String label;
  final String value;
  final VoidCallback? onLookup;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(label, style: TextStyle(color: Colors.grey.shade600)),
          ),
          Expanded(child: Text(value)),
          if (onLookup != null)
            IconButton(
              tooltip: 'Открыть карточку значения',
              icon: const Icon(Icons.search, size: 18),
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              onPressed: onLookup,
            ),
        ],
      ),
    );
  }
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
