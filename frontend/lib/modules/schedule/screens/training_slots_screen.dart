import 'package:flutter/material.dart';

import '../../../services/api_service.dart';

/// Список обобщённых слотов расписания.
class TrainingSlotsScreen extends StatefulWidget {
  const TrainingSlotsScreen({super.key});

  @override
  State<TrainingSlotsScreen> createState() => _TrainingSlotsScreenState();
}

class _TrainingSlotsScreenState extends State<TrainingSlotsScreen> {
  List<Map<String, dynamic>> _slots = [];
  Map<String, String> _trainerNames = {};
  Map<String, String> _roomNames = {};
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        ApiService.getTrainingSlots(),
        ApiService.getUsers(role: 'trainer'),
        ApiService.getTrainingSlotRooms(),
      ]);
      final slots = results[0]
          .map((e) => (e as Map).cast<String, dynamic>())
          .toList();
      final trainers = results[1];
      final rooms = results[2];
      if (!mounted) return;
      setState(() {
        _slots = slots;
        _trainerNames = {
          for (final trainer in trainers) trainer.id: trainer.fullName,
        };
        _roomNames = {
          for (final room in rooms)
            room['id'].toString(): room['name'].toString(),
        };
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _openCreateDialog() async {
    if (_trainerNames.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Сначала добавьте тренеров')),
      );
      return;
    }
    if (_roomNames.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Сначала добавьте помещения')),
      );
      return;
    }

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => _CreateTrainingSlotDialog(
        trainerNames: _trainerNames,
        roomNames: _roomNames,
      ),
    );
    if (result == null || !mounted) return;

    try {
      await ApiService.createTrainingSlot(result);
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Слот создан')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось создать слот: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Слоты расписания'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _load,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openCreateDialog,
        icon: const Icon(Icons.add),
        label: const Text('Слот'),
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return _ErrorState(message: _error!, onRetry: _load);
    }
    if (_slots.isEmpty) {
      return const _EmptyState();
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
        itemCount: _slots.length,
        itemBuilder: (context, index) => _SlotCard(
          slot: _slots[index],
          trainerName: _trainerNames[_slots[index]['trainer_id']],
          roomName: _roomNames[_slots[index]['room_id']],
        ),
      ),
    );
  }
}

class _SlotCard extends StatelessWidget {
  const _SlotCard({
    required this.slot,
    required this.trainerName,
    required this.roomName,
  });

  final Map<String, dynamic> slot;
  final String? trainerName;
  final String? roomName;

  @override
  Widget build(BuildContext context) {
    final format = slot['format'] as int? ?? 1;
    final style = _formatStyle(format);
    final schedule = (slot['schedule'] as List? ?? const [])
        .whereType<Map>()
        .toList();

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: style.color.withAlpha(30),
                  child: Icon(style.icon, color: style.color),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        style.label,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        trainerName ?? 'Тренер не назначен',
                        style: TextStyle(color: Colors.grey.shade700),
                      ),
                    ],
                  ),
                ),
                _CapacityBadge(
                  min: slot['capacity_min'] as int? ?? 1,
                  max: slot['capacity_max'] as int? ?? 1,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 16,
              runSpacing: 6,
              children: [
                _Meta(
                  icon: Icons.place_outlined,
                  text: roomName ?? 'Место не указано',
                ),
                _Meta(
                  icon: Icons.timer_outlined,
                  text: '${slot['duration_minutes'] ?? 60} мин',
                ),
                _Meta(
                  icon: schedule.isEmpty
                      ? Icons.event_repeat_outlined
                      : Icons.event_repeat,
                  text: schedule.isEmpty
                      ? 'Разовая серия'
                      : _scheduleText(schedule),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _scheduleText(List<Map> schedule) {
    const days = ['', 'Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс'];
    return schedule.map((item) {
      final day = item['day_of_week'] as int? ?? 0;
      final start = item['start_time']?.toString().substring(0, 5) ?? '';
      final end = item['end_time']?.toString().substring(0, 5) ?? '';
      return '${day >= 1 && day <= 7 ? days[day] : '?'} $start–$end';
    }).join(', ');
  }
}

class _CreateTrainingSlotDialog extends StatefulWidget {
  const _CreateTrainingSlotDialog({
    required this.trainerNames,
    required this.roomNames,
  });

  final Map<String, String> trainerNames;
  final Map<String, String> roomNames;

  @override
  State<_CreateTrainingSlotDialog> createState() =>
      _CreateTrainingSlotDialogState();
}

class _CreateTrainingSlotDialogState extends State<_CreateTrainingSlotDialog> {
  int _format = 1;
  late String _trainerId = widget.trainerNames.keys.first;
  late String _roomId = widget.roomNames.keys.first;
  int _duration = 60;

  @override
  Widget build(BuildContext context) {
    final isSemi = _format == 2;
    return AlertDialog(
      title: const Text('Новый слот'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<int>(
              initialValue: _format,
              decoration: const InputDecoration(labelText: 'Формат'),
              items: const [
                DropdownMenuItem(value: 1, child: Text('Индивидуальный')),
                DropdownMenuItem(value: 2, child: Text('Полуперсональный')),
              ],
              onChanged: (value) => setState(() => _format = value ?? 1),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _trainerId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Тренер'),
              items: [
                for (final entry in widget.trainerNames.entries)
                  DropdownMenuItem(
                    value: entry.key,
                    child: Text(entry.value, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (value) =>
                  setState(() => _trainerId = value ?? _trainerId),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _roomId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Помещение'),
              items: [
                for (final entry in widget.roomNames.entries)
                  DropdownMenuItem(
                    value: entry.key,
                    child: Text(entry.value, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (value) => setState(() => _roomId = value ?? _roomId),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              initialValue: _duration,
              decoration: const InputDecoration(labelText: 'Длительность'),
              items: const [
                DropdownMenuItem(value: 45, child: Text('45 минут')),
                DropdownMenuItem(value: 60, child: Text('60 минут')),
                DropdownMenuItem(value: 90, child: Text('90 минут')),
              ],
              onChanged: (value) =>
                  setState(() => _duration = value ?? 60),
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                isSemi
                    ? 'Вместимость: 2–4 клиента, у каждого свой план'
                    : 'Вместимость: 1 клиент',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Отмена'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, {
            'format': _format,
            'trainer_id': _trainerId,
            'venue_type': 1,
            'room_id': _roomId,
            'capacity_min': isSemi ? 2 : 1,
            'capacity_max': isSemi ? 4 : 1,
            'duration_minutes': _duration,
            'schedule': const [],
          }),
          child: const Text('Создать'),
        ),
      ],
    );
  }
}

class _CapacityBadge extends StatelessWidget {
  const _CapacityBadge({required this.min, required this.max});

  final int min;
  final int max;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.blueGrey.shade50,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        min == max ? '$max чел.' : '$min–$max чел.',
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: Colors.grey.shade600),
        const SizedBox(width: 4),
        Text(text, style: TextStyle(color: Colors.grey.shade700)),
      ],
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.event_available, size: 64, color: Colors.grey),
          SizedBox(height: 12),
          Text('Слотов пока нет'),
          SizedBox(height: 4),
          Text(
            'Создайте индивидуальный или полуперсональный слот',
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 48, color: Colors.red),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(onPressed: onRetry, child: const Text('Повторить')),
          ],
        ),
      ),
    );
  }
}

class _FormatStyle {
  const _FormatStyle(this.label, this.icon, this.color);

  final String label;
  final IconData icon;
  final Color color;
}

_FormatStyle _formatStyle(int format) {
  switch (format) {
    case 2:
      return const _FormatStyle(
        'Полуперсональный',
        Icons.people_outline,
        Colors.orange,
      );
    case 3:
      return const _FormatStyle('Групповой', Icons.groups, Colors.purple);
    default:
      return const _FormatStyle(
        'Индивидуальный',
        Icons.person_outline,
        Colors.teal,
      );
  }
}
