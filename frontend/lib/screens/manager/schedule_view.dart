import 'package:fitman_app/services/api_service.dart';
import 'package:fitman_app/modules/users/providers/auth_provider.dart';
import 'package:fitman_app/modules/schedule/screens/slot_lessons_screen.dart';
import 'package:fitman_app/utils/center_time.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

/// Область расписания: занятия пользователя или занятия менеджера.
typedef ScheduleScope = ({String? userId, String? managerId});

/// Оставляет занятия за выбранный календарный день в часовом поясе центра.
List<ScheduleItem> filterScheduleByDay(
  List<ScheduleItem> items,
  DateTime? day,
) {
  if (day == null) return items;
  return [
    for (final item in items)
      if (_isSameDay(CenterTime.from(item.startTime), day)) item,
  ];
}

bool _isSameDay(DateTime a, DateTime b) {
  return a.year == b.year && a.month == b.month && a.day == b.day;
}

/// Провайдер расписания: своего или просматриваемого пользователя.
final scheduleProvider =
    AsyncNotifierProvider.family<
      ScheduleNotifier,
      List<ScheduleItem>,
      ScheduleScope
    >(ScheduleNotifier.new);

class ScheduleNotifier
    extends FamilyAsyncNotifier<List<ScheduleItem>, ScheduleScope> {
  @override
  Future<List<ScheduleItem>> build(ScheduleScope arg) {
    return ApiService.getSchedule(userId: arg.userId, managerId: arg.managerId);
  }

  /// Обновляет данные, сохраняя текущий список до ответа сервера.
  Future<void> refresh() async {
    final previous = state;
    state = const AsyncLoading<List<ScheduleItem>>().copyWithPrevious(previous);
    state = await AsyncValue.guard(
      () =>
          ApiService.getSchedule(userId: arg.userId, managerId: arg.managerId),
    );
  }
}

/// Расписание клиента, тренера или инструктора.
class ScheduleView extends ConsumerStatefulWidget {
  const ScheduleView({super.key, this.userId, this.managerId, this.day});

  final String? userId;
  final String? managerId;
  final DateTime? day;

  @override
  ConsumerState<ScheduleView> createState() => _ScheduleViewState();
}

class _ScheduleViewState extends ConsumerState<ScheduleView> {
  int? _formatFilter;
  bool _readOnly = false;

  ScheduleScope get _scope =>
      (userId: widget.userId, managerId: widget.managerId);

  @override
  Widget build(BuildContext context) {
    final currentUserId = ref.watch(authProvider).value?.user?.id;
    _readOnly =
        widget.managerId != null ||
        (widget.userId != null && widget.userId != currentUserId);
    final scheduleAsyncValue = ref.watch(scheduleProvider(_scope));

    return scheduleAsyncValue.when(
      skipLoadingOnRefresh: true,
      data: (items) {
        final day = widget.day;
        final dayItems = filterScheduleByDay(items, day);
        final filtered = _formatFilter == null
            ? dayItems
            : dayItems.where((item) => item.format == _formatFilter).toList();
        return Column(
          children: [
            _buildFilters(context, dayItems),
            const Divider(height: 1),
            Expanded(
              child: filtered.isEmpty
                  ? Center(
                      child: Text(
                        day == null
                            ? 'На ближайшее время занятий нет'
                            : 'На сегодня занятий нет',
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: () async {
                        await ref
                            .read(scheduleProvider(_scope).notifier)
                            .refresh();
                      },
                      child: _buildList(context, filtered),
                    ),
            ),
          ],
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Не удалось загрузить расписание: $error',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () => ref.invalidate(scheduleProvider(_scope)),
                child: const Text('Повторить'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilters(BuildContext context, List<ScheduleItem> items) {
    final counts = <int, int>{};
    for (final item in items) {
      counts[item.format] = (counts[item.format] ?? 0) + 1;
    }
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          FilterChip(
            label: Text('Все (${items.length})'),
            selected: _formatFilter == null,
            onSelected: (_) => setState(() => _formatFilter = null),
          ),
          for (final entry in const {
            1: 'Индивидуальные',
            2: 'Мини-группы',
            3: 'Групповые',
          }.entries) ...[
            const SizedBox(width: 8),
            FilterChip(
              label: Text('${entry.value} (${counts[entry.key] ?? 0})'),
              selected: _formatFilter == entry.key,
              onSelected: (_) => setState(() => _formatFilter = entry.key),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildList(BuildContext context, List<ScheduleItem> items) {
    final now = DateTime.now();
    final rows = <Widget>[];
    String? lastDate;
    for (final item in items) {
      final start = CenterTime.from(item.startTime);
      final dateKey = DateFormat('yyyy-MM-dd').format(start);
      if (dateKey != lastDate) {
        lastDate = dateKey;
        rows.add(
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
            child: Text(
              DateFormat('EEEE, d MMMM', 'ru_RU').format(start),
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
          ),
        );
      }
      rows.add(_buildCard(context, item, now));
    }
    return ListView(padding: const EdgeInsets.only(bottom: 24), children: rows);
  }

  Future<void> _cancelLesson(ScheduleItem item) async {
    final reason = await showDialog<({String code, String? comment})>(
      context: context,
      builder: (context) => const _CancelReasonDialog(),
    );
    if (reason == null || !mounted) return;
    try {
      await ApiService.cancelTrainingLesson(
        item.id,
        reasonCode: reason.code,
        comment: reason.comment,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Занятие отменено')));
      await ref.read(scheduleProvider(_scope).notifier).refresh();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось отменить занятие: $error')),
      );
    }
  }

  Future<void> _rescheduleLesson(ScheduleItem item) async {
    final changed = await showDialog<bool>(
      context: context,
      builder: (context) => RescheduleLessonDialog(
        lesson: {
          'id': item.id,
          'start_plan_at': item.startTime.toIso8601String(),
          'finish_plan_at': item.endTime.toIso8601String(),
        },
      ),
    );
    if (changed != true || !mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Занятие перенесено')));
    await ref.read(scheduleProvider(_scope).notifier).refresh();
  }

  Future<void> _openLesson(ScheduleItem item) async {
    await showDialog<bool>(
      context: context,
      builder: (context) => _LessonDetailsDialog(item: item),
    );
  }

  Widget _buildCard(BuildContext context, ScheduleItem item, DateTime now) {
    final canceled = item.status == 'canceled';
    final completed = item.status == 'completed';
    final rescheduleReason = [
      if (item.rescheduleReasonTitle != null) item.rescheduleReasonTitle!,
      if (item.rescheduleReason != null) item.rescheduleReason!,
    ].join(': ');
    final color = canceled
        ? Colors.red
        : completed
        ? Colors.green
        : Theme.of(context).colorScheme.primary;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: InkWell(
        onTap: () => _openLesson(item),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(_formatIcon(item.format), size: 20, color: color),
                  const SizedBox(width: 8),
                  Text(
                    '${CenterTime.format(item.startTime, 'HH:mm')}–'
                    '${CenterTime.format(item.endTime, 'HH:mm')}',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      decoration: canceled ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    item.formatTitle,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const Spacer(),
                  if (item.isDraft) ...[
                    _Badge(text: 'Черновик', color: Colors.orange),
                    const SizedBox(width: 4),
                  ],
                  _Badge(text: item.statusTitle, color: color),
                  if (!_readOnly && item.status == 'scheduled')
                    PopupMenuButton<String>(
                      tooltip: 'Действия',
                      padding: EdgeInsets.zero,
                      iconSize: 20,
                      onSelected: (value) {
                        if (value == 'cancel') _cancelLesson(item);
                        if (value == 'reschedule') _rescheduleLesson(item);
                      },
                      itemBuilder: (context) => [
                        const PopupMenuItem(
                          value: 'reschedule',
                          child: Text('Перенести'),
                        ),
                        const PopupMenuItem(
                          value: 'cancel',
                          child: Text('Отменить'),
                        ),
                      ],
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                item.trainingPlanName,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              Text(
                [
                  if (item.roomName != null) item.roomName!,
                  if (item.zoneName != null) item.zoneName!,
                  'Тренер: ${item.trainerName}',
                  if (item.groupName != null) 'Группа: ${item.groupName}',
                  if (item.format == 1)
                    'Клиент: ${item.clientName ?? (item.participantNames.isNotEmpty ? item.participantNames.first : 'не указан')}'
                  else if (item.participantsCount > 0)
                    'участников: ${item.participantsCount}',
                ].join(' · '),
                style: TextStyle(color: Colors.grey.shade700),
              ),
              if (canceled && item.cancelReasonTitle != null) ...[
                const SizedBox(height: 4),
                Text(
                  'Причина: ${item.cancelReasonTitle}',
                  style: TextStyle(color: Colors.red.shade700, fontSize: 12),
                ),
              ],
              if (item.rescheduledFrom != null) ...[
                const SizedBox(height: 4),
                Text(
                  'Перенесено с '
                  '${CenterTime.format(item.rescheduledFrom!, 'dd.MM.yyyy HH:mm')}'
                  '${rescheduleReason.isEmpty ? '' : '\nПричина: $rescheduleReason'}',
                  style: TextStyle(color: Colors.orange.shade900, fontSize: 12),
                ),
              ],
              if (!canceled && !completed && item.startTime.isBefore(now)) ...[
                const SizedBox(height: 4),
                Text(
                  'Занятие уже началось или прошло',
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  IconData _formatIcon(int format) => switch (format) {
    2 => Icons.people_outline,
    3 => Icons.groups,
    _ => Icons.person_outline,
  };
}

class _Badge extends StatelessWidget {
  const _Badge({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withAlpha(28),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(text, style: TextStyle(color: color, fontSize: 11)),
    );
  }
}

class _LessonDetailsDialog extends StatefulWidget {
  const _LessonDetailsDialog({required this.item});

  final ScheduleItem item;

  @override
  State<_LessonDetailsDialog> createState() => _LessonDetailsDialogState();
}

class _LessonDetailsDialogState extends State<_LessonDetailsDialog> {
  ScheduleItem get item => widget.item;

  @override
  Widget build(BuildContext context) {
    final participants = item.participantNames.isNotEmpty
        ? item.participantNames
        : [if (item.clientName != null) item.clientName!];
    return AlertDialog(
      title: Text(
        '${CenterTime.format(item.startTime, 'dd.MM.yyyy HH:mm')}–'
        '${CenterTime.format(item.endTime, 'HH:mm')}',
      ),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _field('Формат', item.formatTitle),
              _field('Программа', item.trainingPlanName),
              _field('Статус', item.isDraft ? 'Черновик' : item.statusTitle),
              _field(
                'Место',
                [
                  if (item.roomName != null) item.roomName!,
                  if (item.zoneName != null) item.zoneName!,
                ].join(' · '),
              ),
              _field('Тренер', item.trainerName),
              if (item.instructorName != null)
                _field('Инструктор', item.instructorName!),
              if (item.groupName != null) _field('Группа', item.groupName!),
              if (item.cancelReasonTitle != null)
                _field('Причина отмены', item.cancelReasonTitle!),
              if (item.rescheduledFrom != null)
                _field(
                  'Перенесено с',
                  CenterTime.format(item.rescheduledFrom!, 'dd.MM.yyyy HH:mm'),
                ),
              if (item.rescheduleReason != null ||
                  item.rescheduleReasonTitle != null)
                _field(
                  'Причина переноса',
                  [
                    if (item.rescheduleReasonTitle != null)
                      item.rescheduleReasonTitle!,
                    if (item.rescheduleReason != null) item.rescheduleReason!,
                  ].join(': '),
                ),
              const SizedBox(height: 8),
              Text(
                item.format == 1
                    ? 'Клиент'
                    : 'Участники (${participants.length})',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 4),
              if (participants.isEmpty)
                const Text('Участники не указаны')
              else
                for (final name in participants)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      children: [
                        const Icon(Icons.person_outline, size: 16),
                        const SizedBox(width: 6),
                        Expanded(child: Text(name)),
                      ],
                    ),
                  ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Закрыть'),
        ),
      ],
    );
  }

  Widget _field(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Text('$label: $value'),
    );
  }
}

class _CancelReasonDialog extends StatefulWidget {
  const _CancelReasonDialog();

  @override
  State<_CancelReasonDialog> createState() => _CancelReasonDialogState();
}

class _CancelReasonDialogState extends State<_CancelReasonDialog> {
  String _reason = LessonCancelReasons.clientRequest;
  final _commentController = TextEditingController();

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Отменить занятие?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DropdownButtonFormField<String>(
            initialValue: _reason,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Причина'),
            items: [
              for (final option in LessonCancelReasons.options)
                DropdownMenuItem(value: option.code, child: Text(option.label)),
            ],
            onChanged: (value) {
              if (value != null) setState(() => _reason = value);
            },
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _commentController,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Комментарий',
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Назад'),
        ),
        FilledButton(
          onPressed: () {
            final comment = _commentController.text.trim();
            Navigator.pop(context, (
              code: _reason,
              comment: comment.isEmpty ? null : comment,
            ));
          },
          child: const Text('Отменить занятие'),
        ),
      ],
    );
  }
}
