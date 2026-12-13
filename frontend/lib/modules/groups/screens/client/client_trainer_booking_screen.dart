import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../services/api_service.dart';
import '../../providers/group_providers.dart';

/// Запись клиента на индивидуальные слоты тренеров.
class ClientTrainerBookingScreen extends ConsumerWidget {
  const ClientTrainerBookingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final slotsAsync = ref.watch(clientTrainerSlotsProvider);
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
          return RefreshIndicator(
            onRefresh: () => ref.refresh(clientTrainerSlotsProvider.future),
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: slots.length,
              itemBuilder: (context, index) => _SlotCard(
                slot: slots[index],
                onAction: () async {
                  final slot = slots[index];
                  try {
                    final result = slot.myStatus == 'none'
                        ? await ApiService.bookClientTrainerSlot(slot.id)
                        : await ApiService.cancelClientTrainerSlot(slot.id);
                    if (!context.mounted) return;
                    final status = result['status']?.toString();
                    final text = switch (status) {
                      'waitlisted' =>
                        'Вы в листе ожидания, позиция ${result['position'] ?? 1}',
                      'cancelled' => 'Запись отменена',
                      _ => 'Вы записаны к тренеру',
                    };
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(SnackBar(content: Text(text)));
                    ref.invalidate(clientTrainerSlotsProvider);
                  } catch (error) {
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Не удалось записаться: $error')),
                    );
                  }
                },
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
}

class _SlotCard extends StatelessWidget {
  const _SlotCard({required this.slot, required this.onAction});

  final ClientTrainerSlotView slot;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final full = slot.bookedCount >= slot.capacity;
    final actionLabel = switch (slot.myStatus) {
      'booked' => 'Отменить',
      'waitlisted' => 'Выйти из очереди',
      _ => full ? 'В лист ожидания' : 'Записаться',
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    slot.trainerName,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                if (slot.isTrial)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade100,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'Пробное',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(_scheduleLabel(slot)),
            const SizedBox(height: 4),
            Text(
              '${slot.bookedCount} из ${slot.capacity} мест · '
              '${slot.durationMinutes} мин',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
            if (slot.myStatus == 'booked')
              const Padding(
                padding: EdgeInsets.only(top: 4),
                child: Text(
                  'Вы записаны',
                  style: TextStyle(color: Colors.green),
                ),
              )
            else if (slot.myStatus == 'waitlisted')
              const Padding(
                padding: EdgeInsets.only(top: 4),
                child: Text(
                  'Вы в листе ожидания',
                  style: TextStyle(color: Colors.orange),
                ),
              ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(onPressed: onAction, child: Text(actionLabel)),
            ),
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
