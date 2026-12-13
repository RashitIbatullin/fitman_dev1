import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../services/api_service.dart';
import '../../providers/group_providers.dart';

/// Запись клиента к тренеру: попап с выбором тренера и слотов.
class ClientTrainerBookingScreen extends ConsumerWidget {
  const ClientTrainerBookingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final slotsAsync = ref.watch(clientTrainerSlotsProvider);
    final trainers = ref.watch(clientTrainersProvider).valueOrNull ?? const [];
    return Scaffold(
      appBar: AppBar(title: const Text('Запись к тренеру')),
      body: slotsAsync.when(
        data: (slots) {
          if (slots.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text('Свободных слотов к тренерам пока нет.'),
              ),
            );
          }
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: ListView(
                shrinkWrap: true,
                children: [
                  const Icon(Icons.event_available, size: 56),
                  const SizedBox(height: 12),
                  const Text(
                    'Выберите тренера и слот для записи',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  Center(
                    child: FilledButton.icon(
                      onPressed: () =>
                          _openBooking(context, ref, slots, trainers),
                      icon: const Icon(Icons.person_search),
                      label: const Text('Выбрать тренера'),
                    ),
                  ),
                  if (slots.any((slot) => slot.myStatus != 'none')) ...[
                    const SizedBox(height: 24),
                    const Text('Мои записи'),
                    const SizedBox(height: 8),
                    for (final slot in slots.where(
                      (slot) => slot.myStatus != 'none',
                    ))
                      _DialogSlotCard(
                        slot: slot,
                        onPressed: () => _cancel(context, ref, slot),
                      ),
                  ],
                ],
              ),
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) =>
            Center(child: Text('Не удалось загрузить слоты: $error')),
      ),
    );
  }

  Future<void> _openBooking(
    BuildContext context,
    WidgetRef ref,
    List<ClientTrainerSlotView> slots,
    List<ClientTrainerOption> trainers,
  ) async {
    final message = await showDialog<String>(
      context: context,
      builder: (context) =>
          _TrainerSlotsDialog(slots: slots, trainers: trainers),
    );
    if (message == null || !context.mounted) return;
    ref.invalidate(clientTrainerSlotsProvider);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _cancel(
    BuildContext context,
    WidgetRef ref,
    ClientTrainerSlotView slot,
  ) async {
    try {
      await ApiService.cancelClientTrainerSlot(slot.id);
      ref.invalidate(clientTrainerSlotsProvider);
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Запись отменена')));
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось отменить запись: $error')),
      );
    }
  }
}

class _TrainerSlotsDialog extends ConsumerStatefulWidget {
  const _TrainerSlotsDialog({required this.slots, required this.trainers});

  final List<ClientTrainerSlotView> slots;
  final List<ClientTrainerOption> trainers;

  @override
  ConsumerState<_TrainerSlotsDialog> createState() =>
      _TrainerSlotsDialogState();
}

class _TrainerSlotsDialogState extends ConsumerState<_TrainerSlotsDialog> {
  late String _trainerId;
  bool _trial = false;

  @override
  void initState() {
    super.initState();
    final withSlots = widget.slots.isNotEmpty
        ? widget.slots.first.trainerId
        : null;
    _trainerId =
        withSlots ??
        (widget.trainers.isNotEmpty ? widget.trainers.first.id : '');
  }

  List<ClientTrainerOption> get _trainerOptions {
    if (widget.trainers.isNotEmpty) return widget.trainers;
    final seen = <String, String>{};
    for (final slot in widget.slots) {
      seen.putIfAbsent(slot.trainerId, () => slot.trainerName);
    }
    return [
      for (final entry in seen.entries)
        ClientTrainerOption(id: entry.key, name: entry.value),
    ];
  }

  List<ClientTrainerSlotView> get _visibleSlots => widget.slots
      .where((slot) => slot.trainerId == _trainerId && slot.isTrial == _trial)
      .toList();

  Future<void> _toggle(ClientTrainerSlotView slot) async {
    try {
      final result = slot.myStatus == 'none'
          ? await ApiService.bookClientTrainerSlot(slot.id)
          : await ApiService.cancelClientTrainerSlot(slot.id);
      if (!mounted) return;
      final status = result['status']?.toString();
      final message = switch (status) {
        'waitlisted' =>
          'Вы в листе ожидания, позиция ${result['position'] ?? 1}',
        'cancelled' => 'Запись отменена',
        _ => 'Вы записаны к тренеру',
      };
      Navigator.pop(context, message);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Не удалось записаться: $error')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final slots = _visibleSlots;
    final options = _trainerOptions;
    return AlertDialog(
      title: const Text('Запись к тренеру'),
      content: SizedBox(
        width: 520,
        height: 470,
        child: Column(
          children: [
            DropdownButtonFormField<String>(
              initialValue: _trainerId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Тренер'),
              items: [
                for (final trainer in options)
                  DropdownMenuItem(
                    value: trainer.id,
                    child: Text(trainer.name),
                  ),
              ],
              onChanged: (value) {
                if (value == null) return;
                setState(() {
                  _trainerId = value;
                  _trial = false;
                });
              },
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Пробное занятие'),
              value: _trial,
              onChanged: (value) => setState(() => _trial = value),
            ),
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text(
                'Отменить запись можно сразу, новая запись — через час.',
                style: TextStyle(fontSize: 12),
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: slots.isEmpty
                  ? Center(
                      child: Text(
                        _trial ? 'Пробных слотов нет.' : 'Обычных слотов нет.',
                      ),
                    )
                  : ListView.builder(
                      itemCount: slots.length,
                      itemBuilder: (context, index) {
                        final slot = slots[index];
                        return _DialogSlotCard(
                          slot: slot,
                          onPressed: () => _toggle(slot),
                        );
                      },
                    ),
            ),
          ],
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
}

class _DialogSlotCard extends StatelessWidget {
  const _DialogSlotCard({required this.slot, required this.onPressed});

  final ClientTrainerSlotView slot;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final full = slot.bookedCount >= slot.capacity;
    final actionLabel = switch (slot.myStatus) {
      'booked' => 'Отменить',
      'waitlisted' => 'Выйти из очереди',
      _ => full ? 'В лист ожидания' : 'Записаться',
    };
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _scheduleLabel(slot),
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${slot.bookedCount} из ${slot.capacity} мест · '
                    '${slot.durationMinutes} мин',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                  if (slot.myStatus == 'booked')
                    const Text(
                      'Вы записаны',
                      style: TextStyle(color: Colors.green, fontSize: 12),
                    )
                  else if (slot.myStatus == 'waitlisted')
                    const Text(
                      'Вы в листе ожидания',
                      style: TextStyle(color: Colors.orange, fontSize: 12),
                    ),
                ],
              ),
            ),
            TextButton(onPressed: onPressed, child: Text(actionLabel)),
          ],
        ),
      ),
    );
  }

  String _scheduleLabel(ClientTrainerSlotView slot) {
    if (slot.schedule.isEmpty) return 'Расписание не задано';
    final days = <int>{};
    String? time;
    for (final item in slot.schedule) {
      final day = (item['day_of_week'] as num?)?.toInt();
      if (day != null) days.add(day);
      final start = item['start_time']?.toString();
      if (start != null) {
        time = start.length >= 5 ? start.substring(0, 5) : start;
      }
    }
    const names = ['', 'Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс'];
    final dayText = (days.toList()..sort())
        .where((day) => day >= 1 && day <= 7)
        .map((day) => names[day])
        .join(', ');
    return [dayText, ?time].where((part) => part.isNotEmpty).join(' · ');
  }
}
