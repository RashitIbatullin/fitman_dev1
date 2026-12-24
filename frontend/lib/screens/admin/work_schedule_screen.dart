import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../modules/clients/providers/work_schedule_provider.dart';
import '../../modules/schedule/screens/center_closures_screen.dart';
import '../../services/api_service.dart';

/// Расписание работы центра.
///
/// Изменения сохраняются только после проверки коллизий с расписаниями
/// помещений и групп: при конфликте показывается список виновников.
class WorkScheduleScreen extends ConsumerStatefulWidget {
  const WorkScheduleScreen({super.key});

  @override
  ConsumerState<WorkScheduleScreen> createState() => _WorkScheduleScreenState();
}

class _WorkScheduleScreenState extends ConsumerState<WorkScheduleScreen> {
  bool _saving = false;
  int? _selectedDayOff;

  /// Состояние переключателя «Без выходных»; `null` — выводится из данных.
  bool? _noDaysOff;

  String _dayOfWeekToString(int day) {
    switch (day) {
      case 1:
        return 'Понедельник';
      case 2:
        return 'Вторник';
      case 3:
        return 'Среда';
      case 4:
        return 'Четверг';
      case 5:
        return 'Пятница';
      case 6:
        return 'Суббота';
      case 7:
        return 'Воскресенье';
      default:
        return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final workSchedules = ref.watch(workScheduleProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Расписание работы центра',
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          TextButton.icon(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const CenterClosuresScreen(),
                ),
              );
            },
            icon: const Icon(Icons.event_busy),
            label: const Text(
              'Закрытия центра',
              style: TextStyle(fontSize: 13),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: workSchedules.when(
        data: (schedules) {
          final sorted = [...schedules]
            ..sort((a, b) => a.dayOfWeek.compareTo(b.dayOfWeek));
          if (sorted.isEmpty) {
            return const Center(
              child: Text('Расписание работы центра не задано.'),
            );
          }
          return _buildContent(sorted);
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(child: Text('Ошибка: $error')),
      ),
    );
  }

  Widget _buildContent(List<WorkSchedule> schedules) {
    final selectedDay = _selectedDayOff ?? _defaultDayOff(schedules);
    final selected = schedules.firstWhere(
      (schedule) => schedule.dayOfWeek == selectedDay,
      orElse: () => schedules.first,
    );
    final noDaysOff =
        _noDaysOff ?? schedules.every((schedule) => !schedule.isDayOff);

    return ListView(
      padding: const EdgeInsets.all(8),
      children: [
        _buildDayOffCard(schedules, selectedDay, selected, noDaysOff),
        ...schedules.map(_buildDayTile),
      ],
    );
  }

  int _defaultDayOff(List<WorkSchedule> schedules) {
    for (final schedule in schedules) {
      if (schedule.isDayOff) return schedule.dayOfWeek;
    }
    return schedules.first.dayOfWeek;
  }

  Widget _buildDayOffCard(
    List<WorkSchedule> schedules,
    int selectedDay,
    WorkSchedule selected,
    bool noDaysOff,
  ) {
    return Card(
      margin: const EdgeInsets.all(8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Выходной по умолчанию',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Без выходных'),
              subtitle: const Text('Центр работает каждый день'),
              value: noDaysOff,
              onChanged: _saving
                  ? null
                  : (value) => _setNoDaysOff(value, schedules),
            ),
            if (noDaysOff)
              const Text(
                'Выбор выходного недоступен, пока включён режим '
                '«Без выходных».',
              )
            else ...[
              const Text('Выберите день недели и отметьте его выходным.'),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                isExpanded: true,
                value: selectedDay,
                decoration: const InputDecoration(
                  labelText: 'День недели',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final schedule in schedules)
                    DropdownMenuItem<int>(
                      value: schedule.dayOfWeek,
                      child: Text(_dayOfWeekToString(schedule.dayOfWeek)),
                    ),
                ],
                onChanged: _saving
                    ? null
                    : (value) {
                        if (value != null) {
                          setState(() => _selectedDayOff = value);
                        }
                      },
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _saving || selected.isDayOff
                      ? null
                      : () => _apply(selected.copyWith(isDayOff: true)),
                  icon: const Icon(Icons.event_busy),
                  label: Text(
                    selected.isDayOff
                        ? 'Этот день уже выходной'
                        : 'Сделать выходным',
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildDayTile(WorkSchedule schedule) {
    return Card(
      margin: const EdgeInsets.all(8),
      child: ListTile(
        title: Text(_dayOfWeekToString(schedule.dayOfWeek)),
        subtitle: Text(
          schedule.isDayOff
              ? 'Выходной'
              : '${schedule.startTime} - ${schedule.endTime}',
        ),
        trailing: Switch(
          value: !schedule.isDayOff,
          onChanged: _saving
              ? null
              : (value) => _apply(schedule.copyWith(isDayOff: !value)),
        ),
        onTap: _saving ? null : () => _showEditDialog(schedule),
      ),
    );
  }

  Future<bool> _apply(WorkSchedule updated) async {
    if (_saving) return false;
    setState(() => _saving = true);

    try {
      final conflicts = await _loadConflicts(updated);
      if (conflicts.hasAny) {
        if (mounted) {
          await _showConflictsDialog(conflicts);
        }
        return false;
      }

      await ref.read(workScheduleProvider.notifier).updateWorkSchedule(updated);
      if (mounted) {
        setState(() => _noDaysOff = updated.isDayOff ? false : null);
        _showMessage('Расписание сохранено');
      }
      return true;
    } catch (error) {
      if (mounted) {
        _showMessage('Ошибка сохранения: $error', isError: true);
      }
      return false;
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Future<void> _setNoDaysOff(bool value, List<WorkSchedule> schedules) async {
    if (!value) {
      setState(() => _noDaysOff = false);
      return;
    }

    final saved = await _clearDaysOff(schedules);
    if (saved && mounted) {
      setState(() => _noDaysOff = true);
    }
  }

  /// Снимает выходные со всех дней, предварительно проверив коллизии.
  Future<bool> _clearDaysOff(List<WorkSchedule> schedules) async {
    if (_saving) return false;
    final daysOff = schedules.where((schedule) => schedule.isDayOff).toList();
    setState(() => _saving = true);

    try {
      final conflictsByDay = <int, _Conflicts>{};
      for (final schedule in daysOff) {
        final conflicts = await _loadConflicts(
          schedule.copyWith(isDayOff: false),
        );
        if (conflicts.hasAny) {
          conflictsByDay[schedule.dayOfWeek] = conflicts;
        }
      }

      if (conflictsByDay.isNotEmpty) {
        if (mounted) {
          await _showDaysConflictsDialog(conflictsByDay);
        }
        return false;
      }

      if (daysOff.isNotEmpty) {
        await ref.read(workScheduleProvider.notifier).updateWorkSchedules([
          for (final schedule in daysOff) schedule.copyWith(isDayOff: false),
        ]);
      }
      if (mounted) {
        _showMessage('Выходные сняты: центр работает каждый день');
      }
      return true;
    } catch (error) {
      if (mounted) {
        _showMessage('Ошибка сохранения: $error', isError: true);
      }
      return false;
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Future<_Conflicts> _loadConflicts(WorkSchedule schedule) async {
    final data = await ApiService.getWorkScheduleConflicts(
      schedule.id,
      startTime: schedule.startTime,
      endTime: schedule.endTime,
      isDayOff: schedule.isDayOff,
    );
    final conflicts = data['conflicts'];
    if (conflicts is Map) {
      return _Conflicts.fromJson(conflicts.cast<String, dynamic>());
    }
    return const _Conflicts(rooms: [], groups: []);
  }

  Future<void> _showEditDialog(WorkSchedule schedule) async {
    final startTimeController = TextEditingController(text: schedule.startTime);
    final endTimeController = TextEditingController(text: schedule.endTime);
    final formKey = GlobalKey<FormState>();

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Редактировать ${_dayOfWeekToString(schedule.dayOfWeek)}'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: startTimeController,
                decoration: const InputDecoration(
                  labelText: 'Начало работы (ЧЧ:ММ)',
                ),
                validator: (value) => _validateTime(
                  value,
                  startTimeController.text,
                  endTimeController.text,
                  isStart: true,
                ),
              ),
              TextFormField(
                controller: endTimeController,
                decoration: const InputDecoration(
                  labelText: 'Конец работы (ЧЧ:ММ)',
                ),
                validator: (value) => _validateTime(
                  value,
                  startTimeController.text,
                  endTimeController.text,
                  isStart: false,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: _saving
                ? null
                : () async {
                    if (!(formKey.currentState?.validate() ?? false)) {
                      return;
                    }
                    final updated = schedule.copyWith(
                      startTime: startTimeController.text,
                      endTime: endTimeController.text,
                    );
                    final saved = await _apply(updated);
                    if (saved && dialogContext.mounted) {
                      Navigator.pop(dialogContext);
                    }
                  },
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );

    startTimeController.dispose();
    endTimeController.dispose();
  }

  String? _validateTime(
    String? value,
    String startTime,
    String endTime, {
    required bool isStart,
  }) {
    if (value == null || value.isEmpty) {
      return 'Введите время в формате ЧЧ:ММ';
    }
    final timeRegex = RegExp(r'^([01]\d|2[0-3]):([0-5]\d)$');
    if (!timeRegex.hasMatch(startTime) || !timeRegex.hasMatch(endTime)) {
      return isStart ? 'Неверный формат времени' : null;
    }
    if (_toMinutes(startTime) >= _toMinutes(endTime)) {
      return isStart ? 'Начало должно быть раньше окончания' : null;
    }
    return null;
  }

  int _toMinutes(String time) {
    final parts = time.split(':');
    return int.parse(parts[0]) * 60 + int.parse(parts[1]);
  }

  Future<void> _showConflictsDialog(_Conflicts conflicts) {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Невозможно изменить расписание'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Новые часы конфликтуют с уже утверждённым расписанием:',
              ),
              if (conflicts.rooms.isNotEmpty) ...[
                const SizedBox(height: 12),
                const Text(
                  'Помещения:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                ...conflicts.rooms.map(_buildConflictRow),
              ],
              if (conflicts.groups.isNotEmpty) ...[
                const SizedBox(height: 12),
                const Text(
                  'Группы:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                ...conflicts.groups.map(_buildConflictRow),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Понятно'),
          ),
        ],
      ),
    );
  }

  Future<void> _showDaysConflictsDialog(Map<int, _Conflicts> conflictsByDay) {
    final days = conflictsByDay.keys.toList()..sort();
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Невозможно снять все выходные'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('В эти дни уже запланированы помещения или группы:'),
              for (final day in days) ...[
                const SizedBox(height: 12),
                Text(
                  _dayOfWeekToString(day),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                if (conflictsByDay[day]!.rooms.isNotEmpty) ...[
                  const Text('Помещения:'),
                  ...conflictsByDay[day]!.rooms.map(_buildConflictRow),
                ],
                if (conflictsByDay[day]!.groups.isNotEmpty) ...[
                  const Text('Группы:'),
                  ...conflictsByDay[day]!.groups.map(_buildConflictRow),
                ],
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Понятно'),
          ),
        ],
      ),
    );
  }

  Widget _buildConflictRow(_ConflictItem item) {
    final time = item.start == null || item.end == null
        ? 'время не задано'
        : '${item.start} - ${item.end}';
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Text('• ${item.name}: $time'),
    );
  }

  void _showMessage(String text, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        backgroundColor: isError ? Colors.red : Colors.green,
      ),
    );
  }
}

class _Conflicts {
  const _Conflicts({required this.rooms, required this.groups});

  final List<_ConflictItem> rooms;
  final List<_ConflictItem> groups;

  bool get hasAny => rooms.isNotEmpty || groups.isNotEmpty;

  factory _Conflicts.fromJson(Map<String, dynamic> json) {
    return _Conflicts(
      rooms: _parseList(
        json['rooms'],
        openField: 'open_time',
        closeField: 'close_time',
      ),
      groups: _parseList(
        json['groups'],
        openField: 'start_time',
        closeField: 'end_time',
      ),
    );
  }

  static List<_ConflictItem> _parseList(
    Object? value, {
    required String openField,
    required String closeField,
  }) {
    if (value is! List) return const [];
    return value.whereType<Map>().map((item) {
      final map = item.cast<String, dynamic>();
      return _ConflictItem(
        name: map['name']?.toString() ?? '',
        start: map[openField]?.toString(),
        end: map[closeField]?.toString(),
      );
    }).toList();
  }
}

class _ConflictItem {
  const _ConflictItem({
    required this.name,
    required this.start,
    required this.end,
  });

  final String name;
  final String? start;
  final String? end;
}
