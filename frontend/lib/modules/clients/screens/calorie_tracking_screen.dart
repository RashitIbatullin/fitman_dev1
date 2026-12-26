import 'package:fitman_common/fitman_common.dart';
import 'package:fitman_app/services/api_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../utils/center_time.dart';
import '../../users/providers/auth_provider.dart';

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

/// Занятия клиента для выбора в записи калорий: только завершённые.
final calorieLessonsProvider =
    FutureProvider.autoDispose.family<List<ScheduleItem>, String?>((
      ref,
      clientId,
    ) async {
      final now = DateTime.now();
      final lessons = await ApiService.getSchedule(
        userId: clientId,
        from: DateTime(2000),
        to: now.add(const Duration(minutes: 1)),
      );
      return lessons
          .where(
            (lesson) =>
                !lesson.isDraft && lesson.status == 'completed',
          )
          .toList()
        ..sort((a, b) => b.startTime.compareTo(a.startTime));
    });

class CalorieTrackingScreen extends ConsumerWidget {
  final String? clientId;

  const CalorieTrackingScreen({super.key, this.clientId});

  Future<void> _openAddDialog(BuildContext context, WidgetRef ref) async {
    final lessonUserId =
        clientId ?? ref.read(authProvider).value?.user?.id;
    final entry = await showDialog<CalorieTrackingData>(
      context: context,
      builder: (context) =>
          _AddCalorieEntryDialog(lessonUserId: lessonUserId),
    );
    if (entry == null || !context.mounted) return;

    try {
      await ApiService.addCalorieTrackingEntry(
        date: entry.date,
        training: entry.training,
        consumed: entry.consumed,
        burned: entry.burned,
        lessonId: entry.lessonId,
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
    final targetClientId =
        clientId ?? ref.watch(authProvider).value?.user?.id;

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
                final sourceLabel = item.createdBy == null
                    ? ''
                    : item.createdBy == targetClientId
                        ? ' · Внесено клиентом'
                        : ' · Внесено сотрудником';
                return ListTile(
                  title: Text(
                    '${item.training} - '
                    '${CenterTime.format(item.date, 'd MMM y', locale: 'ru')}',
                  ),
                  subtitle: Text(
                    'Потреблено: ${item.consumed} ккал, '
                    'Затрачено: ${item.burned} ккал$sourceLabel',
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
class _AddCalorieEntryDialog extends ConsumerStatefulWidget {
  final String? lessonUserId;

  const _AddCalorieEntryDialog({required this.lessonUserId});

  @override
  ConsumerState<_AddCalorieEntryDialog> createState() =>
      _AddCalorieEntryDialogState();
}

class _AddCalorieEntryDialogState
    extends ConsumerState<_AddCalorieEntryDialog> {
  final _formKey = GlobalKey<FormState>();
  final _consumedController = TextEditingController();
  final _burnedController = TextEditingController();
  ScheduleItem? _selectedLesson;

  @override
  void dispose() {
    _consumedController.dispose();
    _burnedController.dispose();
    super.dispose();
  }

  String? _validateCalories(String? value) {
    final parsed = int.tryParse((value ?? '').trim());
    if (parsed == null || parsed < 0) {
      return 'Введите целое неотрицательное число';
    }
    return null;
  }

  bool get _isStaff {
    final user = ref.read(authProvider).value?.user;
    return user?.roles.any(
          (role) => const {'admin', 'manager', 'trainer', 'instructor'}
              .contains(role.name),
        ) ??
        false;
  }

  void _submit(ScheduleItem lesson) {
    if (!_formKey.currentState!.validate()) return;
    final consumed = int.parse(_consumedController.text.trim());
    final burned = lesson.caloriesOut > 0
        ? lesson.caloriesOut
        : _isStaff
            ? int.parse(_burnedController.text.trim())
            : 0;
    Navigator.of(context).pop(
      CalorieTrackingData(
        date: lesson.startTime,
        training: lesson.trainingPlanName,
        consumed: consumed,
        burned: burned,
        balance: consumed - burned,
        lessonId: lesson.id,
      ),
    );
  }

  String _lessonLabel(ScheduleItem lesson) {
    final date = CenterTime.format(
      lesson.startTime,
      'd MMM y, HH:mm',
      locale: 'ru',
    );
    return '$date · ${lesson.trainingPlanName}';
  }

  @override
  Widget build(BuildContext context) {
    final lessonsAsync = ref.watch(
      calorieLessonsProvider(widget.lessonUserId),
    );
    final lessons = lessonsAsync.valueOrNull ?? const <ScheduleItem>[];
    final selectedLesson = _selectedLesson;
    final canEditManualBurned = _isStaff;

    return AlertDialog(
      title: const Text('Новая запись'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              lessonsAsync.when(
                data: (lessons) => lessons.isEmpty
                    ? const Align(
                        alignment: Alignment.centerLeft,
                        child: Text('Занятий пока нет — выбирать не из чего.'),
                      )
                    : DropdownButtonFormField<String>(
                        initialValue: selectedLesson?.id,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Занятие',
                        ),
                        items: [
                          for (final lesson in lessons)
                            DropdownMenuItem<String>(
                              value: lesson.id,
                              child: Text(
                                _lessonLabel(lesson),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: (id) {
                          setState(() {
                            _selectedLesson = id == null
                                ? null
                                : lessons.firstWhere(
                                    (lesson) => lesson.id == id,
                                  );
                            _burnedController.text =
                                _selectedLesson?.caloriesOut.toString() ?? '';
                          });
                        },
                        validator: (value) =>
                            value == null ? 'Выберите занятие' : null,
                      ),
                loading: () => const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (error, stackTrace) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Не удалось загрузить занятия: $error'),
                    TextButton(
                      onPressed: () => ref.invalidate(
                        calorieLessonsProvider(widget.lessonUserId),
                      ),
                      child: const Text('Повторить'),
                    ),
                  ],
                ),
              ),
              if (selectedLesson != null) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.event_outlined, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        CenterTime.format(
                          selectedLesson.startTime,
                          'd MMM y, HH:mm',
                          locale: 'ru',
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 8),
              TextFormField(
                controller: _consumedController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Потреблено, ккал'),
                validator: _validateCalories,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _burnedController,
                readOnly: selectedLesson == null ||
                    selectedLesson.caloriesOut > 0 ||
                    !canEditManualBurned,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Затрачено, ккал',
                  helperText: selectedLesson == null
                      ? 'Калории появятся после выбора занятия'
                      : selectedLesson.caloriesOut > 0
                      ? 'Калории выбранного занятия'
                      : canEditManualBurned
                      ? 'У занятия нет плана — укажите калории вручную'
                      : 'Калории занятия не заданы — затрачено внесёт сотрудник центра',
                ),
                validator: (value) {
                  if (selectedLesson == null ||
                      selectedLesson.caloriesOut > 0 ||
                      !canEditManualBurned) {
                    return null;
                  }
                  return _validateCalories(value);
                },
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
        FilledButton(
          onPressed: lessons.isEmpty
              ? null
              : () {
                  final lesson = _selectedLesson;
                  if (lesson == null) {
                    // Валидатор поля «Занятие» покажет ошибку.
                    _formKey.currentState!.validate();
                    return;
                  }
                  _submit(lesson);
                },
          child: const Text('Сохранить'),
        ),
      ],
    );
  }
}
