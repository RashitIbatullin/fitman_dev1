import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../utils/center_time.dart';
import '../providers/public_info_providers.dart';

/// Публичное расписание центра на выбранную дату. Без клиентов и состава.
class TodayScheduleScreen extends ConsumerStatefulWidget {
  const TodayScheduleScreen({super.key});

  @override
  ConsumerState<TodayScheduleScreen> createState() =>
      _TodayScheduleScreenState();
}

class _TodayScheduleScreenState extends ConsumerState<TodayScheduleScreen> {
  late DateTime _date;

  @override
  void initState() {
    super.initState();
    final now = CenterTime.now();
    _date = DateTime(now.year, now.month, now.day);
  }

  String get _dateKey {
    final month = _date.month.toString().padLeft(2, '0');
    final day = _date.day.toString().padLeft(2, '0');
    return '${_date.year}-$month-$day';
  }

  @override
  Widget build(BuildContext context) {
    final schedule = ref.watch(publicScheduleProvider(_dateKey));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Расписание'),
        actions: [
          IconButton(
            tooltip: 'Обновить',
            onPressed: () => ref.invalidate(publicScheduleProvider(_dateKey)),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: schedule.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => _ErrorView(
          error: error,
          onRetry: () => ref.invalidate(publicScheduleProvider(_dateKey)),
        ),
        data: (data) => _ScheduleBody(
          data: data,
          onPickDate: _pickDate,
          onRefresh: () async {
            ref.invalidate(publicScheduleProvider(_dateKey));
            await ref.read(publicScheduleProvider(_dateKey).future);
          },
        ),
      ),
    );
  }

  Future<void> _pickDate() async {
    final now = CenterTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(now.year - 1, now.month, now.day),
      lastDate: DateTime(now.year + 1, now.month, now.day),
      locale: const Locale('ru'),
      helpText: 'Дата расписания',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _date = DateTime(picked.year, picked.month, picked.day);
    });
  }
}

class _ScheduleBody extends StatelessWidget {
  const _ScheduleBody({
    required this.data,
    required this.onPickDate,
    required this.onRefresh,
  });

  final PublicSchedule data;
  final VoidCallback onPickDate;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final date = DateTime.tryParse(data.date);
    final dateText = date == null
        ? data.date
        : DateFormat('d MMMM, EEEE', 'ru').format(date);

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      dateText,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      data.lessons.isEmpty
                          ? 'На выбранную дату занятий нет'
                          : 'Занятий: ${data.lessons.length}',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.outline,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton.filledTonal(
                tooltip: 'Выбрать дату',
                onPressed: onPickDate,
                icon: const Icon(Icons.calendar_month_outlined),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (data.lessons.isEmpty)
            const _EmptyView()
          else
            for (final lesson in data.lessons) ...[
              _LessonCard(lesson: lesson),
              const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }
}

class _LessonCard extends StatelessWidget {
  const _LessonCard({required this.lesson});

  final PublicScheduleLesson lesson;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final room = lesson.roomName?.trim();
    final trainer = lesson.trainerName?.trim();
    final hasCapacity = lesson.capacity > 0;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 58,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    CenterTime.format(lesson.startAt, 'HH:mm'),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    CenterTime.format(lesson.finishAt, 'HH:mm'),
                    style: TextStyle(
                      color: theme.colorScheme.outline,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              width: 3,
              height: 62,
              margin: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withAlpha(70),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    lesson.title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  if (room != null && room.isNotEmpty)
                    _InfoLine(icon: Icons.meeting_room_outlined, text: room),
                  if (trainer != null && trainer.isNotEmpty)
                    _InfoLine(icon: Icons.person_outline, text: trainer),
                  const SizedBox(height: 6),
                  if (!hasCapacity)
                    Text(
                      'Свободные места уточняются',
                      style: TextStyle(
                        color: theme.colorScheme.outline,
                        fontSize: 12,
                      ),
                    )
                  else if (lesson.freeSpots > 0)
                    Text(
                      'Свободно мест: ${lesson.freeSpots}',
                      style: TextStyle(
                        color: theme.colorScheme.primary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    )
                  else
                    Text(
                      'Мест нет',
                      style: TextStyle(
                        color: theme.colorScheme.error,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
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

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Row(
        children: [
          Icon(icon, size: 14, color: Theme.of(context).colorScheme.outline),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: Theme.of(context).colorScheme.outline,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyView extends StatelessWidget {
  const _EmptyView();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 36),
        child: Column(
          children: [
            Icon(
              Icons.event_busy_outlined,
              size: 40,
              color: Theme.of(context).colorScheme.outline,
            ),
            const SizedBox(height: 12),
            const Text(
              'На выбранную дату занятий нет',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            Text(
              'Выберите другую дату в календаре.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Theme.of(context).colorScheme.outline,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_outlined, size: 40),
            const SizedBox(height: 12),
            Text(
              'Не удалось загрузить расписание: $error',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: onRetry, child: const Text('Повторить')),
          ],
        ),
      ),
    );
  }
}
