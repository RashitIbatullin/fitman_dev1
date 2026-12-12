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
import '../../providers/group_providers.dart';
import '../../../schedule/screens/slot_lessons_screen.dart';
import '../../../../utils/center_time.dart';
import 'training_group_edit_screen.dart';

/// Карточка просмотра тренировочной группы.
///
/// Тап по строке списка открывает её; редактирование — отдельным действием.
class TrainingGroupDetailScreen extends ConsumerStatefulWidget {
  const TrainingGroupDetailScreen({
    super.key,
    required this.groupId,
    this.initialGroup,
  });

  final String groupId;
  final TrainingGroup? initialGroup;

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
      if (!mounted) return;
      setState(() {
        _group = results[0] as TrainingGroup;
        _members = (results[1] as List).cast<String>();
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

  Future<void> _createAnnouncement() async {
    final data = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => const _AnnouncementDialog(),
    );
    if (data == null || !mounted) return;
    try {
      await ApiService.createGroupAnnouncement(
        widget.groupId,
        title: data['title'] as String?,
        body: data['body'] as String,
        isPinned: data['is_pinned'] == true,
      );
      ref.invalidate(groupAnnouncementsProvider(widget.groupId));
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Объявление опубликовано')));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось опубликовать объявление: $error')),
      );
    }
  }

  Future<void> _hideAnnouncement(GroupAnnouncement announcement) async {
    try {
      await ApiService.hideGroupAnnouncement(widget.groupId, announcement.id);
      ref.invalidate(groupAnnouncementsProvider(widget.groupId));
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Объявление скрыто')));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось скрыть объявление: $error')),
      );
    }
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

  Widget _buildAnnouncements({
    required User? user,
    required bool canPublish,
    required bool canManage,
  }) {
    return ref
        .watch(groupAnnouncementsProvider(widget.groupId))
        .when(
          data: (announcements) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (canPublish)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: _createAnnouncement,
                      icon: const Icon(Icons.campaign_outlined, size: 18),
                      label: const Text('Добавить объявление'),
                    ),
                  ),
                if (announcements.isEmpty)
                  const Text('Объявлений пока нет')
                else
                  for (final announcement in announcements)
                    _AnnouncementTile(
                      announcement: announcement,
                      canHide: canManage || announcement.authorId == user?.id,
                      onHide: () => _hideAnnouncement(announcement),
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
              Text('Не удалось загрузить объявления: $error'),
        );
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

    return Scaffold(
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
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (_error != null)
              Card(
                color: Colors.red.shade50,
                child: ListTile(
                  leading: const Icon(Icons.error_outline, color: Colors.red),
                  title: Text('Не удалось загрузить группу: $_error'),
                  trailing: TextButton(
                    onPressed: _load,
                    child: const Text('Повторить'),
                  ),
                ),
              ),
            if (group == null && _loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(child: CircularProgressIndicator()),
              ),
            if (group != null) ...[
              _DetailCard(
                title: group.name,
                children: [
                  if (group.description != null &&
                      group.description!.isNotEmpty)
                    Text(group.description!),
                  const SizedBox(height: 8),
                  _InfoRow(label: 'Тип', value: typeTitle ?? '—'),
                  _InfoRow(
                    label: 'Помещение',
                    value: roomTitle ?? 'Не указано',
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
                  ),
                  _InfoRow(
                    label: 'Инструктор',
                    value: userById(group.primaryInstructorId)?.fullName ?? '—',
                  ),
                  _InfoRow(
                    label: 'Менеджер',
                    value:
                        userById(group.responsibleManagerId)?.fullName ?? '—',
                  ),
                ],
              ),
              const SizedBox(height: 12),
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
                          final weekdays =
                              GroupScheduleStep.usesWeekdays(rule.step)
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
                                      style: TextStyle(
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                  ),
                              ],
                              if (view.slotId != null &&
                                  view.lessons.isNotEmpty)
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
                                          title: 'Занятия группы',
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
              const SizedBox(height: 12),
              _DetailCard(
                title: 'Объявления',
                children: [
                  _buildAnnouncements(
                    user: currentUser,
                    canPublish: canAnnounce,
                    canManage: canManage,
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
                    for (final memberId in _members)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Row(
                          children: [
                            const Icon(Icons.person_outline, size: 18),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                userById(memberId)?.fullName ?? memberId,
                              ),
                            ),
                          ],
                        ),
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
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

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

class _AnnouncementTile extends StatelessWidget {
  const _AnnouncementTile({
    required this.announcement,
    required this.canHide,
    required this.onHide,
  });

  final GroupAnnouncement announcement;
  final bool canHide;
  final VoidCallback onHide;

  @override
  Widget build(BuildContext context) {
    final title = announcement.title?.trim();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (announcement.isPinned)
                const Padding(
                  padding: EdgeInsets.only(top: 2, right: 4),
                  child: Icon(Icons.push_pin, size: 16, color: Colors.orange),
                ),
              Expanded(
                child: Text(
                  title == null || title.isEmpty ? 'Объявление' : title,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              if (canHide)
                PopupMenuButton<String>(
                  padding: EdgeInsets.zero,
                  icon: const Icon(Icons.more_vert, size: 18),
                  onSelected: (_) => onHide(),
                  itemBuilder: (context) => const [
                    PopupMenuItem(value: 'hide', child: Text('Скрыть')),
                  ],
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(announcement.body),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              [
                if (announcement.authorName != null) announcement.authorName!,
                CenterTime.format(announcement.publishedAt, 'dd.MM.yyyy HH:mm'),
              ].join(' · '),
              style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class _AnnouncementDialog extends StatefulWidget {
  const _AnnouncementDialog();

  @override
  State<_AnnouncementDialog> createState() => _AnnouncementDialogState();
}

class _AnnouncementDialogState extends State<_AnnouncementDialog> {
  final _titleController = TextEditingController();
  final _bodyController = TextEditingController();
  bool _isPinned = false;
  String? _error;

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  void _submit() {
    final body = _bodyController.text.trim();
    if (body.isEmpty) {
      setState(() => _error = 'Введите текст объявления');
      return;
    }
    Navigator.pop(context, {
      'title': _titleController.text.trim(),
      'body': body,
      'is_pinned': _isPinned,
    });
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return AlertDialog(
      title: const Text('Новое объявление'),
      content: SizedBox(
        width: width > 640 ? 520 : width - 48,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _titleController,
                maxLength: 255,
                decoration: const InputDecoration(
                  labelText: 'Заголовок',
                  helperText: 'Необязательно',
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _bodyController,
                maxLines: 5,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: 'Текст объявления',
                  errorText: _error,
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _isPinned,
                onChanged: (value) => setState(() => _isPinned = value),
                title: const Text('Закрепить сверху'),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Назад'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Опубликовать')),
      ],
    );
  }
}
