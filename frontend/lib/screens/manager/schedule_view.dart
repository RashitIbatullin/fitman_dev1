import 'package:fitman_app/services/api_service.dart';
import 'package:fitman_app/utils/center_time.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

/// Провайдер расписания текущего пользователя.
final scheduleProvider = FutureProvider<List<ScheduleItem>>((ref) async {
  return ApiService.getSchedule();
});

/// Расписание клиента, тренера или инструктора.
class ScheduleView extends ConsumerStatefulWidget {
  const ScheduleView({super.key});

  @override
  ConsumerState<ScheduleView> createState() => _ScheduleViewState();
}

class _ScheduleViewState extends ConsumerState<ScheduleView> {
  int? _formatFilter;

  @override
  Widget build(BuildContext context) {
    final scheduleAsyncValue = ref.watch(scheduleProvider);

    return scheduleAsyncValue.when(
      data: (items) {
        final filtered = _formatFilter == null
            ? items
            : items.where((item) => item.format == _formatFilter).toList();
        return Column(
          children: [
            _buildFilters(context, items),
            const Divider(height: 1),
            Expanded(
              child: filtered.isEmpty
                  ? const Center(child: Text('На ближайшее время занятий нет'))
                  : RefreshIndicator(
                      onRefresh: () async {
                        ref.invalidate(scheduleProvider);
                        await ref.read(scheduleProvider.future);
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
                onPressed: () => ref.invalidate(scheduleProvider),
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
              onSelected: (_) =>
                  setState(() => _formatFilter = entry.key),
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
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: rows,
    );
  }

  Widget _buildCard(BuildContext context, ScheduleItem item, DateTime now) {
    final canceled = item.status == 'canceled';
    final completed = item.status == 'completed';
    final color = canceled
        ? Colors.red
        : completed
            ? Colors.green
            : Theme.of(context).colorScheme.primary;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  _formatIcon(item.format),
                  size: 20,
                  color: color,
                ),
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
                if (item.isDraft)
                  _Badge(text: 'Черновик', color: Colors.orange)
                else
                  _Badge(text: item.statusTitle, color: color),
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
                if (item.participantsCount > 0)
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
