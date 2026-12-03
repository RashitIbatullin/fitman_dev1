import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fitman_common/fitman_common.dart';

import '../../../services/api_service.dart';
import '../../users/access_policy.dart';
import '../../users/providers/auth_provider.dart';
import '../providers/work_schedule_provider.dart';

/// Предпочтения клиента по времени занятий.
///
/// Клиент видит только свои предпочтения и не может их менять: полный
/// доступ к редактированию есть только у администратора и менеджера.
class ClientPreferenceSchedule extends ConsumerWidget {
  const ClientPreferenceSchedule({super.key, this.clientId});

  /// Клиент, чьи предпочтения открыты. `null` — текущий пользователь.
  final String? clientId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final currentUser = authState.value?.user;
    if (currentUser == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Предпочтения по времени')),
        body: Center(
          child: authState.isLoading
              ? const CircularProgressIndicator()
              : const Text('Требуется авторизация'),
        ),
      );
    }

    final targetId = clientId ?? currentUser.id;
    final canEdit = AppAccess.isManagerOrAdmin(currentUser);
    final args = (clientId: targetId, self: targetId == currentUser.id);

    final schedulesAsync = ref.watch(workScheduleProvider);
    final preferencesAsync = ref.watch(clientPreferencesProvider(args));

    return Scaffold(
      appBar: AppBar(title: const Text('Предпочтения по времени')),
      body: schedulesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => _ErrorState(
          message: 'Не удалось загрузить расписание центра',
          details: error,
        ),
        data: (schedules) => preferencesAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) => _ErrorState(
            message: 'Не удалось загрузить предпочтения',
            details: error,
          ),
          data: (preferences) {
            final sorted = [...preferences]
              ..sort((a, b) => a.dayOfWeek.compareTo(b.dayOfWeek));
            final signature = sorted
                .map(
                  (p) =>
                      '${p.dayOfWeek}:${p.preferredStartTime}-${p.preferredEndTime}',
                )
                .join('|');
            final scheduleSignature = schedules
                .map(
                  (s) =>
                      '${s.dayOfWeek}:${s.startTime}-${s.endTime}:${s.isDayOff}',
                )
                .join(',');
            return _PreferenceForm(
              key: ValueKey('$targetId:$scheduleSignature:$signature'),
              clientId: targetId,
              schedules: schedules,
              preferences: sorted,
              canEdit: canEdit,
              onSaved: () => ref.invalidate(clientPreferencesProvider(args)),
            );
          },
        ),
      ),
    );
  }
}

class _PreferenceForm extends StatefulWidget {
  const _PreferenceForm({
    super.key,
    required this.clientId,
    required this.schedules,
    required this.preferences,
    required this.canEdit,
    required this.onSaved,
  });

  final String clientId;
  final List<WorkSchedule> schedules;
  final List<ClientSchedulePreference> preferences;
  final bool canEdit;
  final VoidCallback onSaved;

  @override
  State<_PreferenceForm> createState() => _PreferenceFormState();
}

class _PreferenceFormState extends State<_PreferenceForm> {
  final _formKey = GlobalKey<FormState>();
  final Map<int, TextEditingController> _startTimes = {};
  final Map<int, TextEditingController> _endTimes = {};
  bool _saving = false;

  List<WorkSchedule> get _workingDays =>
      widget.schedules.where((schedule) => !schedule.isDayOff).toList()
        ..sort((a, b) => a.dayOfWeek.compareTo(b.dayOfWeek));

  @override
  void initState() {
    super.initState();
    for (final schedule in _workingDays) {
      final preference = _preferenceFor(schedule.dayOfWeek);
      _startTimes[schedule.dayOfWeek] = TextEditingController(
        text: preference?.preferredStartTime ?? '',
      );
      _endTimes[schedule.dayOfWeek] = TextEditingController(
        text: preference?.preferredEndTime ?? '',
      );
    }
  }

  ClientSchedulePreference? _preferenceFor(int dayOfWeek) {
    for (final preference in widget.preferences) {
      if (preference.dayOfWeek == dayOfWeek) {
        return preference;
      }
    }
    return null;
  }

  @override
  void dispose() {
    for (final controller in _startTimes.values) {
      controller.dispose();
    }
    for (final controller in _endTimes.values) {
      controller.dispose();
    }
    super.dispose();
  }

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

  String? _validateWindow(
    String? value,
    int dayOfWeek, {
    required bool isStart,
  }) {
    final start = _startTimes[dayOfWeek]!.text.trim();
    final end = _endTimes[dayOfWeek]!.text.trim();
    if (start.isEmpty && end.isEmpty) {
      return null;
    }
    if (start.isEmpty || end.isEmpty) {
      return 'Заполните оба времени';
    }
    if (!isStart) {
      return null;
    }

    final timeRegex = RegExp(r'^([01]\d|2[0-3]):([0-5]\d)$');
    if (!timeRegex.hasMatch(start)) {
      return 'Неверный формат (ЧЧ:ММ)';
    }
    if (!timeRegex.hasMatch(end)) {
      return 'Неверный формат (ЧЧ:ММ)';
    }

    final schedule = _workingDays.firstWhere(
      (item) => item.dayOfWeek == dayOfWeek,
    );
    final startMinutes = _toMinutes(start);
    final endMinutes = _toMinutes(end);
    if (startMinutes >= endMinutes) {
      return 'Начало должно быть раньше окончания';
    }
    if (startMinutes < _toMinutes(schedule.startTime) ||
        endMinutes > _toMinutes(schedule.endTime)) {
      return 'Время вне работы центра';
    }
    return null;
  }

  int _toMinutes(String time) {
    final parts = time.split(':');
    return int.parse(parts[0]) * 60 + int.parse(parts[1]);
  }

  Future<void> _save() async {
    if (_saving || !(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final preferences = <Map<String, dynamic>>[];
    for (final schedule in _workingDays) {
      final start = _startTimes[schedule.dayOfWeek]!.text.trim();
      final end = _endTimes[schedule.dayOfWeek]!.text.trim();
      if (start.isEmpty || end.isEmpty) continue;
      preferences.add({
        'day_of_week': schedule.dayOfWeek,
        'preferred_start_time': start,
        'preferred_end_time': end,
      });
    }

    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    try {
      await ApiService.saveClientPreferences(widget.clientId, {
        'preferences': preferences,
      });
      widget.onSaved();
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Предпочтения сохранены'),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 2),
        ),
      );
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(
          content: Text('Ошибка сохранения предпочтений: $error'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 4),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final workingDays = _workingDays;
    if (workingDays.isEmpty) {
      return const Center(
        child: Text('Нет доступного расписания работы центра.'),
      );
    }

    return Form(
      key: _formKey,
      child: Column(
        children: [
          if (!widget.canEdit) const _ReadOnlyBanner(),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(8),
              itemCount: workingDays.length,
              itemBuilder: (context, index) {
                final schedule = workingDays[index];
                return _DayCard(
                  title: _dayOfWeekToString(schedule.dayOfWeek),
                  schedule: schedule,
                  canEdit: widget.canEdit,
                  startController: _startTimes[schedule.dayOfWeek]!,
                  endController: _endTimes[schedule.dayOfWeek]!,
                  validatorStart: (value) =>
                      _validateWindow(value, schedule.dayOfWeek, isStart: true),
                  validatorEnd: (value) => _validateWindow(
                    value,
                    schedule.dayOfWeek,
                    isStart: false,
                  ),
                );
              },
            ),
          ),
          if (widget.canEdit)
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _saving ? null : _save,
                    icon: _saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.save),
                    label: const Text('Сохранить предпочтения'),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ReadOnlyBanner extends StatelessWidget {
  const _ReadOnlyBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: const Row(
        children: [
          Icon(Icons.lock_outline, size: 20),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Только просмотр. Изменять предпочтения могут '
              'администратор и менеджер.',
            ),
          ),
        ],
      ),
    );
  }
}

class _DayCard extends StatelessWidget {
  const _DayCard({
    required this.title,
    required this.schedule,
    required this.canEdit,
    required this.startController,
    required this.endController,
    required this.validatorStart,
    required this.validatorEnd,
  });

  final String title;
  final WorkSchedule schedule;
  final bool canEdit;
  final TextEditingController startController;
  final TextEditingController endController;
  final String? Function(String?) validatorStart;
  final String? Function(String?) validatorEnd;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.all(8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            Text('Центр работает: ${schedule.startTime} - ${schedule.endTime}'),
            const SizedBox(height: 10),
            if (canEdit) ...[
              TextFormField(
                controller: startController,
                decoration: const InputDecoration(
                  labelText: 'Свободно с (ЧЧ:ММ)',
                  border: OutlineInputBorder(),
                ),
                validator: validatorStart,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: endController,
                decoration: const InputDecoration(
                  labelText: 'Свободно до (ЧЧ:ММ)',
                  border: OutlineInputBorder(),
                ),
                validator: validatorEnd,
              ),
            ] else
              _ReadOnlyWindow(
                start: startController.text,
                end: endController.text,
              ),
          ],
        ),
      ),
    );
  }
}

class _ReadOnlyWindow extends StatelessWidget {
  const _ReadOnlyWindow({required this.start, required this.end});

  final String start;
  final String end;

  @override
  Widget build(BuildContext context) {
    final isSet = start.isNotEmpty && end.isNotEmpty;
    return Row(
      children: [
        Icon(
          isSet ? Icons.check_circle_outline : Icons.remove_circle_outline,
          size: 20,
          color: isSet ? Colors.green : Colors.grey,
        ),
        const SizedBox(width: 8),
        Text(
          isSet ? 'Свободно: $start - $end' : 'Предпочтение не задано',
          style: Theme.of(context).textTheme.bodyLarge,
        ),
      ],
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.details});

  final String message;
  final Object details;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(
              details.toString(),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
