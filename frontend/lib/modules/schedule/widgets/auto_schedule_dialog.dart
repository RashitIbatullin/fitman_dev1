import 'package:fitman_app/services/api_service.dart';
import 'package:fitman_app/utils/center_time.dart';
import 'package:fitman_common/modules/schedule/auto_schedule_result.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Открывает форму автоматического составления расписания.
Future<AutoScheduleResult?> showAutoScheduleDialog(BuildContext context) {
  return showDialog<AutoScheduleResult>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const _AutoScheduleDialog(),
  );
}

class _AutoScheduleDialog extends StatefulWidget {
  const _AutoScheduleDialog();

  @override
  State<_AutoScheduleDialog> createState() => _AutoScheduleDialogState();
}

class _AutoScheduleDialogState extends State<_AutoScheduleDialog> {
  late DateTime _startDate;
  late DateTime _endDate;
  int _sessionsPerWeek = 1;
  int _durationMinutes = 60;
  bool _onlyUnscheduled = true;
  bool _publish = false;
  bool _isRunning = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final now = CenterTime.now();
    _startDate = DateTime(now.year, now.month, now.day);
    _endDate = _startDate.add(const Duration(days: 6));
  }

  Future<void> _pickDate({required bool start}) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: start ? _startDate : _endDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    setState(() {
      if (start) {
        _startDate = picked;
        if (_endDate.isBefore(_startDate)) {
          _endDate = _startDate.add(const Duration(days: 6));
        }
      } else {
        _endDate = picked;
      }
      _error = null;
    });
  }

  Future<void> _run() async {
    if (_isRunning) return;
    if (_endDate.isBefore(_startDate)) {
      setState(() => _error = 'Дата окончания раньше даты начала');
      return;
    }
    if (_endDate.difference(_startDate).inDays > 31) {
      setState(() => _error = 'Период не должен превышать 31 день');
      return;
    }
    setState(() {
      _isRunning = true;
      _error = null;
    });
    try {
      final result = await ApiService.buildAutoSchedule(
        startDate: _isoDate(_startDate),
        endDate: _isoDate(_endDate),
        sessionsPerWeek: _sessionsPerWeek,
        durationMinutes: _durationMinutes,
        onlyUnscheduled: _onlyUnscheduled,
        publish: _publish,
      );
      if (!mounted) return;
      Navigator.of(context).pop(result);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isRunning = false;
        _error = 'Не удалось составить расписание: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      title: const Text('Автоматическое расписание'),
      content: SizedBox(
        width: 560,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Будут созданы индивидуальные слоты и занятия для клиентов '
                'с предпочтениями. Клиенты обрабатываются по дате регистрации: '
                'ранее зарегистрированный первым получает свободное время, '
                'тренера и помещение.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              _dateButton(
                label: 'Начало периода',
                value: _startDate,
                onTap: () => _pickDate(start: true),
              ),
              const SizedBox(height: 8),
              _dateButton(
                label: 'Окончание периода',
                value: _endDate,
                onTap: () => _pickDate(start: false),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      initialValue: _sessionsPerWeek,
                      decoration: const InputDecoration(
                        labelText: 'Занятий в неделю',
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        for (var i = 1; i <= 7; i++)
                          DropdownMenuItem(value: i, child: Text('$i')),
                      ],
                      onChanged: (value) {
                        if (value == null) return;
                        setState(() => _sessionsPerWeek = value);
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      initialValue: _durationMinutes,
                      decoration: const InputDecoration(
                        labelText: 'Длительность',
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(value: 30, child: Text('30 минут')),
                        DropdownMenuItem(value: 60, child: Text('60 минут')),
                        DropdownMenuItem(value: 90, child: Text('90 минут')),
                      ],
                      onChanged: (value) {
                        if (value == null) return;
                        setState(() => _durationMinutes = value);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Только клиенты без занятий в периоде'),
                subtitle: const Text(
                  'Не добавлять индивидуальные занятия тем, у кого уже есть '
                  'занятие в выбранном периоде',
                ),
                value: _onlyUnscheduled,
                onChanged: (value) => setState(() => _onlyUnscheduled = value),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Опубликовать созданные слоты'),
                subtitle: const Text(
                  'Иначе слоты останутся черновиками и их можно проверить '
                  'перед публикацией',
                ),
                value: _publish,
                onChanged: (value) => setState(() => _publish = value),
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isRunning ? null : () => Navigator.of(context).pop(),
          child: const Text('Отмена'),
        ),
        FilledButton.icon(
          onPressed: _isRunning ? null : _run,
          icon: _isRunning
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.auto_awesome_outlined),
          label: Text(_isRunning ? 'Составляем...' : 'Составить'),
        ),
      ],
    );
  }

  Widget _dateButton({
    required String label,
    required DateTime value,
    required VoidCallback onTap,
  }) {
    return OutlinedButton(
      onPressed: onTap,
      child: Row(
        children: [
          const Icon(Icons.calendar_month_outlined, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '$label: ${DateFormat('dd.MM.yyyy').format(value)}',
              textAlign: TextAlign.left,
            ),
          ),
        ],
      ),
    );
  }

  String _isoDate(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-'
      '${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';
}
