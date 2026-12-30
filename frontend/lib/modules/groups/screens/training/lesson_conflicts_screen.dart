import 'package:flutter/material.dart';

import '../../../../services/api_service.dart';
import '../../../../utils/center_time.dart';

/// Конфликты, возникшие при создании занятий группы.
///
/// Для каждого конфликта можно перенести занятие группы, перенести занятое
/// занятие или пропустить дату, затем повторить создание.
class LessonConflictsScreen extends StatefulWidget {
  const LessonConflictsScreen({
    super.key,
    required this.groupId,
    required this.slotId,
    required this.dates,
    required this.conflicts,
    this.trainerName,
    this.roomName,
  });

  final String groupId;
  final String slotId;
  final List<DateTime> dates;
  final List<Map<String, dynamic>> conflicts;
  final String? trainerName;
  final String? roomName;

  @override
  State<LessonConflictsScreen> createState() => _LessonConflictsScreenState();
}

class _LessonConflictsScreenState extends State<LessonConflictsScreen> {
  late final List<DateTime> _dates = [...widget.dates];
  late List<Map<String, dynamic>> _conflicts = [...widget.conflicts];
  final Map<DateTime, DateTime> _moves = {};
  bool _busy = false;

  Future<void> _retry() async {
    if (_dates.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не осталось дат для создания занятий')),
      );
      return;
    }
    setState(() => _busy = true);
    try {
      final result = await ApiService.generateGroupLessons(
        widget.groupId,
        dates: _dates,
        moves: _moves,
      );
      if (!mounted) return;
      final conflicts = (result['conflicts'] as List? ?? const [])
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
      if (conflicts.isEmpty) {
        Navigator.pop(context, true);
        return;
      }
      setState(() => _conflicts = conflicts);
    } catch (error) {
      if (!mounted) return;
      final colors = Theme.of(context).colorScheme;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: colors.error,
          content: Text(
            'Не удалось создать занятия: $error',
            style: TextStyle(color: colors.onError),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<DateTime?> _pickDateTime(DateTime initial) async {
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
      locale: const Locale('ru'),
    );
    if (date == null || !mounted) return null;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (time == null) return null;
    return DateTime(date.year, date.month, date.day, time.hour, time.minute);
  }

  Future<void> _moveGroupLesson(Map<String, dynamic> conflict) async {
    final oldStart = _conflictStart(conflict);
    if (oldStart == null) return;
    final picked = await _pickDateTime(oldStart);
    if (picked == null) return;
    final index = _dates.indexWhere(
      (date) => date.millisecondsSinceEpoch == oldStart.millisecondsSinceEpoch,
    );
    if (index < 0) return;
    final source = _moves[oldStart] ?? oldStart;
    setState(() {
      _dates[index] = picked;
      _moves.remove(oldStart);
      _moves[picked] = source;
    });
    await _retry();
  }

  Future<void> _moveExistingLesson(Map<String, dynamic> conflict) async {
    final lessonId = conflict['lesson_id']?.toString();
    final start = _conflictStart(conflict);
    if (lessonId == null || start == null) return;
    final picked = await _pickDateTime(start);
    if (picked == null) return;
    setState(() => _busy = true);
    try {
      await ApiService.rescheduleTrainingLesson(
        lessonId,
        startAt: picked.toIso8601String(),
        reasonCode: 'admin',
        comment: 'Перенесено из-за конфликта с занятием группы',
      );
      if (!mounted) return;
      await _retry();
    } catch (error) {
      if (!mounted) return;
      final colors = Theme.of(context).colorScheme;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: colors.error,
          content: Text(
            'Не удалось перенести занятие: $error',
            style: TextStyle(color: colors.onError),
          ),
        ),
      );
      setState(() => _busy = false);
    }
  }

  Future<void> _skip(DateTime start) async {
    setState(() {
      _dates.removeWhere(
        (date) => date.millisecondsSinceEpoch == start.millisecondsSinceEpoch,
      );
      _moves.remove(start);
    });
    await _retry();
  }

  static DateTime? _conflictStart(Map<String, dynamic> conflict) {
    final raw = conflict['start_at']?.toString();
    if (raw == null) return null;
    final parsed = DateTime.tryParse(raw);
    return parsed?.toLocal();
  }

  static String _kindLabel(String? kind) => switch (kind) {
        'room' => 'Помещение занято',
        'zone' => 'Зона занята',
        'room_limit' => 'Лимит одновременных занятий',
        'room_capacity' => 'Вместимость зала превышена',
        'zone_capacity' => 'Вместимость зоны превышена',
        'trainer' => 'Тренер занят',
        'instructor' => 'Инструктор занят',
        'client' => 'Клиент занят',
        'group' => 'Групповое занятие',
        'equipment' => 'Оборудование занято',
        'service' => 'Услуга недоступна',
        'medical' => 'Нет меддопуска',
        'capacity' => 'Нет мест',
        'closure' => 'Центр закрыт',
        'room_closure' => 'Помещение закрыто',
        'corporate_booking' => 'Корпоративная бронь',
        _ => 'Конфликт расписания',
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Конфликты занятий')),
      body: _conflicts.isEmpty
          ? const Center(child: Text('Конфликтов нет'))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'Найдено конфликтов: ${_conflicts.length}. '
                  'Перенесите занятие группы, перенесите занятое занятие '
                  'или пропустите дату.',
                  style: TextStyle(color: Colors.grey.shade700),
                ),
                const SizedBox(height: 12),
                for (final conflict in _conflicts)
                  _ConflictCard(
                    conflict: conflict,
                    kindLabel: _kindLabel(conflict['kind']?.toString()),
                    start: _conflictStart(conflict),
                    trainerName: widget.trainerName,
                    roomName: widget.roomName,
                    busy: _busy,
                    onMoveGroup: () => _moveGroupLesson(conflict),
                    onMoveExisting: conflict['lesson_id'] == null
                        ? null
                        : () => _moveExistingLesson(conflict),
                    onSkip: () {
                      final start = _conflictStart(conflict);
                      if (start != null) _skip(start);
                    },
                  ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _busy ? null : _retry,
                  icon: const Icon(Icons.refresh),
                  label: Text(_busy ? 'Проверяем…' : 'Повторить создание'),
                ),
              ],
            ),
    );
  }
}

class _ConflictCard extends StatelessWidget {
  const _ConflictCard({
    required this.conflict,
    required this.kindLabel,
    required this.start,
    required this.trainerName,
    required this.roomName,
    required this.busy,
    required this.onMoveGroup,
    required this.onMoveExisting,
    required this.onSkip,
  });

  final Map<String, dynamic> conflict;
  final String kindLabel;
  final DateTime? start;
  final String? trainerName;
  final String? roomName;
  final bool busy;
  final VoidCallback onMoveGroup;
  final VoidCallback? onMoveExisting;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.warning_amber_rounded,
                    color: Colors.orange),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    kindLabel,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              start == null
                  ? 'Время не указано'
                  : 'Занятие группы: ${CenterTime.format(start!, 'dd.MM.yyyy HH:mm')}',
            ),
            Text(
              [
                if (trainerName != null) 'Тренер: $trainerName',
                if (roomName != null) 'Помещение: $roomName',
                if (conflict['message'] != null)
                  conflict['message'].toString(),
              ].join(' · '),
              style: TextStyle(color: Colors.grey.shade700, fontSize: 12),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                OutlinedButton(
                  onPressed: busy ? null : onMoveGroup,
                  child: const Text('Перенести группу'),
                ),
                if (onMoveExisting != null)
                  OutlinedButton(
                    onPressed: busy ? null : onMoveExisting,
                    child: const Text('Перенести занятое'),
                  ),
                TextButton(
                  onPressed: busy ? null : onSkip,
                  child: const Text('Пропустить'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
