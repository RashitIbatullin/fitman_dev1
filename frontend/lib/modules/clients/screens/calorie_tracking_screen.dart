import 'package:fitman_common/fitman_common.dart';
import 'package:fitman_app/services/api_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../utils/center_time.dart';

final calorieTrackingProvider =
    FutureProvider.autoDispose.family<List<CalorieTrackingData>, String?>((
      ref,
      clientId,
    ) async {
      final data = await ApiService.getCalorieTrackingData(clientId: clientId);
      return data
          .map(
            (item) =>
                CalorieTrackingData.fromJson(item as Map<String, dynamic>),
          )
          .toList();
    });

class CalorieTrackingScreen extends ConsumerWidget {
  final String? clientId;

  const CalorieTrackingScreen({super.key, this.clientId});

  Future<void> _openAddDialog(BuildContext context, WidgetRef ref) async {
    final entry = await showDialog<CalorieTrackingData>(
      context: context,
      builder: (context) => const _AddCalorieEntryDialog(),
    );
    if (entry == null || !context.mounted) return;

    try {
      await ApiService.addCalorieTrackingEntry(
        date: entry.date,
        training: entry.training,
        consumed: entry.consumed,
        burned: entry.burned,
        clientId: clientId,
      );
      if (!context.mounted) return;
      ref.invalidate(calorieTrackingProvider(clientId));
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Запись добавлена')));
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось сохранить запись: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final calorieTrackingData = ref.watch(calorieTrackingProvider(clientId));

    return Stack(
      children: [
        calorieTrackingData.when(
          data: (data) {
            if (data.isEmpty) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(24.0),
                  child: Text(
                    'Записей пока нет. Нажмите «+», чтобы добавить.',
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            }
            return ListView.builder(
              padding: const EdgeInsets.only(bottom: 88.0),
              itemCount: data.length,
              itemBuilder: (context, index) {
                final item = data[index];
                return ListTile(
                  title: Text(
                    '${item.training} - '
                    '${CenterTime.format(item.date, 'd MMM y', locale: 'ru')}',
                  ),
                  subtitle: Text(
                    'Потреблено: ${item.consumed} ккал, '
                    'Затрачено: ${item.burned} ккал',
                  ),
                  trailing: Text(
                    '${item.balance > 0 ? '+' : ''}${item.balance} ккал',
                    style: TextStyle(
                      color: item.balance > 0 ? Colors.red : Colors.green,
                    ),
                  ),
                );
              },
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) => Center(child: Text('Ошибка: $error')),
        ),
        Positioned(
          bottom: 16.0,
          right: 16.0,
          child: FloatingActionButton(
            heroTag: 'calorie_tracking_fab',
            tooltip: 'Добавить запись',
            onPressed: () => _openAddDialog(context, ref),
            child: const Icon(Icons.add),
          ),
        ),
      ],
    );
  }
}

/// Диалог добавления записи учёта калорий.
class _AddCalorieEntryDialog extends StatefulWidget {
  const _AddCalorieEntryDialog();

  @override
  State<_AddCalorieEntryDialog> createState() => _AddCalorieEntryDialogState();
}

class _AddCalorieEntryDialogState extends State<_AddCalorieEntryDialog> {
  final _formKey = GlobalKey<FormState>();
  final _trainingController = TextEditingController();
  final _consumedController = TextEditingController();
  final _burnedController = TextEditingController();
  DateTime _date = DateTime.now();

  @override
  void dispose() {
    _trainingController.dispose();
    _consumedController.dispose();
    _burnedController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(now.year - 5),
      lastDate: now,
    );
    if (picked == null) return;
    setState(() {
      _date = DateTime(
        picked.year,
        picked.month,
        picked.day,
        _date.hour,
        _date.minute,
      );
    });
  }

  String? _validateCalories(String? value) {
    final parsed = int.tryParse((value ?? '').trim());
    if (parsed == null || parsed < 0) {
      return 'Введите целое неотрицательное число';
    }
    return null;
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final consumed = int.parse(_consumedController.text.trim());
    final burned = int.parse(_burnedController.text.trim());
    Navigator.of(context).pop(
      CalorieTrackingData(
        date: _date,
        training: _trainingController.text.trim(),
        consumed: consumed,
        burned: burned,
        balance: consumed - burned,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Новая запись'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const Icon(Icons.event_outlined, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      CenterTime.format(
                        _date,
                        'd MMM y, HH:mm',
                        locale: 'ru',
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: _pickDate,
                    child: const Text('Изменить'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _trainingController,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Тренировка',
                  hintText: 'Например, силовая',
                ),
                validator: (value) => (value ?? '').trim().isEmpty
                    ? 'Укажите название тренировки'
                    : null,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _consumedController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Получено, ккал'),
                validator: _validateCalories,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _burnedController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Затрачено, ккал'),
                validator: _validateCalories,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Отмена'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Сохранить')),
      ],
    );
  }
}
