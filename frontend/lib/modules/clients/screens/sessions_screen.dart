import 'package:flutter/material.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:fitman_app/services/api_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../schedule/screens/slot_lessons_screen.dart';
import '../../users/access_policy.dart';
import '../../users/providers/auth_provider.dart';
import '../../../utils/center_time.dart';

// 1. Modern Notifier for managing schedule state
class ScheduleNotifier extends Notifier<AsyncValue<List<ScheduleItem>>> {
  
  @override
  AsyncValue<List<ScheduleItem>> build() {
    // Return loading by default, fetch will be triggered manually
    return const AsyncValue.loading();
  }

  Future<void> fetchSchedule({String? userId}) async {
    state = const AsyncValue.loading();
    try {
      final schedule = await ApiService.getSchedule(userId: userId);
      state = AsyncValue.data(schedule);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }
}

// 2. Provider is now a NotifierProvider
final scheduleProvider = NotifierProvider<ScheduleNotifier, AsyncValue<List<ScheduleItem>>>(ScheduleNotifier.new);

// 3. Widget is a ConsumerStatefulWidget to use initState
class SessionsScreen extends ConsumerStatefulWidget {
  const SessionsScreen({super.key, this.userId});

  final String? userId;

  @override
  ConsumerState<SessionsScreen> createState() => _SessionsScreenState();
}

class _SessionsScreenState extends ConsumerState<SessionsScreen> {

  @override
  void initState() {
    super.initState();
    // 4. Fetch data when the widget is initialized
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref
          .read(scheduleProvider.notifier)
          .fetchSchedule(userId: widget.userId);
    });
  }

  @override
  Widget build(BuildContext context) {
    // 5. Watch the provider
    final scheduleData = ref.watch(scheduleProvider);
    final selectedRole = ref.watch(authProvider).value?.selectedRole;
    final showSlotButton = AppAccess.isStaffSelected(selectedRole);

    return scheduleData.when(
      data: (schedule) => schedule.isEmpty
          ? _buildEmptyState(context)
          : _buildLessonsList(
              context,
              schedule,
              showSlotButton: showSlotButton,
            ),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stackTrace) {
        // Provide a button to retry fetching data
        return Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('Ошибка загрузки расписания: $error'),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => ref
                    .read(scheduleProvider.notifier)
                    .fetchSchedule(userId: widget.userId),
                child: const Text('Попробовать снова'),
              )
            ],
          ),
        );
      }
    );
  }

  Widget _buildLessonsList(
    BuildContext context,
    List<ScheduleItem> schedule, {
    required bool showSlotButton,
  }) {
    return RefreshIndicator(
      onRefresh: () => ref
          .read(scheduleProvider.notifier)
          .fetchSchedule(userId: widget.userId),
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: schedule.length,
        itemBuilder: (context, index) {
          final item = schedule[index];
          final canceled = item.status == 'canceled';
          final rescheduleReason = [
            if (item.rescheduleReasonTitle != null)
              item.rescheduleReasonTitle!,
            if (item.rescheduleReason != null) item.rescheduleReason!,
          ].join(': ');
          return Card(
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              leading: Icon(
                _formatIcon(item.format),
                color: canceled ? Colors.red : Colors.blueGrey,
              ),
              title: Text(
                '${CenterTime.format(item.startTime, 'd MMM, HH:mm', locale: 'ru')}–'
                '${CenterTime.format(item.endTime, 'HH:mm')} · ${item.formatTitle}',
                style: TextStyle(
                  decoration: canceled ? TextDecoration.lineThrough : null,
                ),
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      [
                        item.trainingPlanName,
                        if (item.roomName != null) item.roomName!,
                        if (item.zoneName != null) item.zoneName!,
                        'Тренер: ${item.trainerName}',
                        if (item.groupName != null) item.groupName!,
                        if (item.participantsCount > 1)
                          'участников: ${item.participantsCount}',
                        if (canceled && item.cancelReasonTitle != null)
                          'Причина: ${item.cancelReasonTitle}',
                      ].join(' · '),
                    ),
                    if (item.rescheduledFrom != null)
                      Text(
                        'Перенесено с '
                        '${CenterTime.format(item.rescheduledFrom!, 'dd.MM.yyyy HH:mm')}'
                        '${rescheduleReason.isEmpty ? '' : '\nПричина: $rescheduleReason'}',
                        style: TextStyle(
                          color: Colors.orange.shade800,
                          fontSize: 12,
                        ),
                      ),
                  ],
                ),
              ),
              isThreeLine: true,
              trailing: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Chip(
                    label: Text(item.statusTitle),
                    backgroundColor: _getStatusColor(item.status).withAlpha(28),
                    labelStyle: TextStyle(
                      color: _getStatusColor(item.status),
                      fontSize: 11,
                    ),
                  ),
                  if (showSlotButton) ...[
                    const SizedBox(height: 2),
                    TextButton.icon(
                      onPressed: () => _openSlot(item),
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        minimumSize: const Size(0, 30),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      icon: const Icon(Icons.layers_outlined, size: 16),
                      label: const Text('Слот', style: TextStyle(fontSize: 12)),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _openSlot(ScheduleItem item) async {
    try {
      final lesson = await ApiService.getTrainingLesson(item.id);
      final slotId = lesson['training_slot_id']?.toString();
      if (!mounted) return;
      if (slotId == null || slotId.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('У занятия нет слота')),
        );
        return;
      }
      final slot = await ApiService.getTrainingSlot(slotId);
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => SlotLessonsScreen(
            slot: slot,
            initialTabIndex: 1,
          ),
        ),
      );
      if (mounted) {
        await ref
            .read(scheduleProvider.notifier)
            .fetchSchedule(userId: widget.userId);
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось открыть слот: $error')),
      );
    }
  }

  IconData _formatIcon(int format) => switch (format) {
        2 => Icons.people_outline,
        3 => Icons.groups,
        _ => Icons.person_outline,
      };

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'Вам ещё не назначены занятия.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'completed':
        return Colors.green;
      case 'scheduled':
        return Colors.blue;
      case 'canceled':
        return Colors.red;
      default:  
        return Colors.grey;
    }
  }
}
