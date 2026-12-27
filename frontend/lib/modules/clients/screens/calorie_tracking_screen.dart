import 'package:fitman_common/fitman_common.dart';
import 'package:fitman_app/services/api_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../utils/center_time.dart';
import '../../permissions/providers/permissions_provider.dart';
import '../../users/access_policy.dart';
import '../../users/providers/auth_provider.dart';

final calorieTrackingProvider = FutureProvider.autoDispose
    .family<List<CalorieTrackingData>, String?>((ref, clientId) async {
      final data = await ApiService.getCalorieTrackingData(clientId: clientId);
      return data
          .map(
            (item) =>
                CalorieTrackingData.fromJson(item as Map<String, dynamic>),
          )
          .toList();
    });

/// Занятия клиента для выбора в записи калорий: только завершённые.
final calorieLessonsProvider = FutureProvider.autoDispose
    .family<List<ScheduleItem>, String?>((ref, clientId) async {
      final now = DateTime.now();
      final lessons = await ApiService.getSchedule(
        userId: clientId,
        from: DateTime(2000),
        to: now.add(const Duration(minutes: 1)),
      );
      return lessons
          .where((lesson) => !lesson.isDraft && lesson.status == 'completed')
          .toList()
        ..sort((a, b) => b.startTime.compareTo(a.startTime));
    });

/// Действия над записью в меню-кебабе.
enum _EntryAction { edit, delete }

const int _calorieAllFormats = -1;
const String _calorieAllSlots = '';

/// Экран учёта калорий: список записей и действия над ними.
class CalorieTrackingScreen extends ConsumerStatefulWidget {
  final String? clientId;

  const CalorieTrackingScreen({super.key, this.clientId});

  @override
  ConsumerState<CalorieTrackingScreen> createState() =>
      _CalorieTrackingScreenState();
}

class _CalorieTrackingScreenState
    extends ConsumerState<CalorieTrackingScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  int _selectedFormat = _calorieAllFormats;
  String _selectedSlotId = _calorieAllSlots;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String? _targetClientId(WidgetRef ref) =>
      widget.clientId ?? ref.read(authProvider).value?.user?.id;

  Future<void> _openEntryDialog(
    BuildContext context,
    WidgetRef ref, {
    CalorieTrackingData? entry,
  }) async {
    final targetClientId = _targetClientId(ref);
    final input = await showDialog<_CalorieEntryInput>(
      context: context,
      builder: (context) =>
          _CalorieEntryDialog(clientId: targetClientId, entry: entry),
    );
    if (input == null || !context.mounted) return;

    try {
      if (entry == null) {
        await ApiService.addCalorieTrackingEntry(
          date: input.date,
          training: input.training,
          consumed: input.consumed,
          burned: input.burned,
          lessonId: input.lessonId,
          clientId: widget.clientId,
        );
      } else {
        await ApiService.updateCalorieTrackingEntry(
          id: entry.id,
          date: input.date,
          training: input.training,
          consumed: input.consumed,
          burned: input.burned,
          lessonId: input.lessonId,
        );
      }
      if (!context.mounted) return;
      ref.invalidate(calorieTrackingProvider(targetClientId));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(entry == null ? 'Запись добавлена' : 'Запись изменена'),
        ),
      );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось сохранить запись: $error')),
      );
    }
  }

  Future<void> _deleteEntry(
    BuildContext context,
    WidgetRef ref,
    CalorieTrackingData entry,
  ) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (context) => _DeleteCalorieEntryDialog(entry: entry),
    );
    if (reason == null || !context.mounted) return;

    try {
      await ApiService.deleteCalorieTrackingEntry(id: entry.id, reason: reason);
      if (!context.mounted) return;
      ref.invalidate(calorieTrackingProvider(_targetClientId(ref)));
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Запись удалена')));
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось удалить запись: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final targetClientId =
        widget.clientId ?? ref.watch(authProvider).value?.user?.id;
    final calorieTrackingData = ref.watch(
      calorieTrackingProvider(targetClientId),
    );
    final permissions =
        ref.watch(myPermissionsProvider).valueOrNull ?? const <String>{};
    final canCreate = permissions.contains('calorie_tracking.create');
    final canEdit = permissions.contains('calorie_tracking.edit');
    final canDelete = permissions.contains('calorie_tracking.archive');
    final data =
        calorieTrackingData.valueOrNull ?? const <CalorieTrackingData>[];
    final formatOptions = <int, String>{};
    final slotOptions = <String, String>{};
    for (final item in data) {
      final format = item.lessonFormat;
      if (format != null) {
        formatOptions[format] =
            item.lessonFormatTitle ?? _formatTitle(format);
      }
      final slotId = item.trainingSlotId;
      if (slotId != null) {
        slotOptions[slotId] = item.trainingSlotTitle ?? 'Слот';
      }
    }
    final formatEntries = formatOptions.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    final slotEntries = slotOptions.entries.toList()
      ..sort((a, b) => a.value.compareTo(b.value));
    final activeFormat = formatOptions.containsKey(_selectedFormat)
        ? _selectedFormat
        : _calorieAllFormats;
    final activeSlotId = slotOptions.containsKey(_selectedSlotId)
        ? _selectedSlotId
        : _calorieAllSlots;

    return Stack(
      children: [
        Column(
          children: [
            _CalorieSearchField(
              controller: _searchController,
              showClear: _searchController.text.isNotEmpty,
              onChanged: (value) {
                setState(() => _query = value.trim().toLowerCase());
              },
              onClear: () {
                _searchController.clear();
                setState(() => _query = '');
              },
            ),
            _CalorieFiltersBar(
              formatOptions: formatEntries,
              slotOptions: slotEntries,
              selectedFormat: activeFormat,
              selectedSlotId: activeSlotId,
              onFormatChanged: (value) {
                setState(() => _selectedFormat = value);
              },
              onSlotChanged: (value) {
                setState(() => _selectedSlotId = value);
              },
            ),
            Expanded(
              child: calorieTrackingData.when(
                data: (data) {
                  if (data.isEmpty) {
                    return _CaloriesEmptyState(canCreate: canCreate);
                  }
                  final filtered = data.where((item) {
                    if (activeFormat != _calorieAllFormats &&
                        item.lessonFormat != activeFormat) {
                      return false;
                    }
                    if (activeSlotId != _calorieAllSlots &&
                        item.trainingSlotId != activeSlotId) {
                      return false;
                    }
                    return _query.isEmpty ||
                        _matches(item, targetClientId, _query);
                  }).toList();
                  if (filtered.isEmpty) {
                    return _CaloriesNotFoundState(query: _query);
                  }
                  return RefreshIndicator(
                    onRefresh: () async {
                      ref.invalidate(calorieTrackingProvider(targetClientId));
                      await ref.read(
                        calorieTrackingProvider(targetClientId).future,
                      );
                    },
                    child: ListView.builder(
                      padding: const EdgeInsets.only(top: 4, bottom: 96),
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final item = filtered[index];
                        return _CalorieEntryTile(
                          entry: item,
                          sourceLabel: _sourceLabel(item, targetClientId),
                          canEdit: canEdit,
                          canDelete: canDelete,
                          onEdit: () =>
                              _openEntryDialog(context, ref, entry: item),
                          onDelete: () => _deleteEntry(context, ref, item),
                        );
                      },
                    ),
                  );
                },
                loading: () =>
                    const Center(child: CircularProgressIndicator()),
                error: (error, stackTrace) => Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('Ошибка: $error', textAlign: TextAlign.center),
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: () => ref.invalidate(
                            calorieTrackingProvider(targetClientId),
                          ),
                          child: const Text('Повторить'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        if (canCreate)
          Positioned(
            bottom: 16.0,
            right: 16.0,
            child: FloatingActionButton(
              heroTag: 'calorie_tracking_fab',
              tooltip: 'Добавить запись',
              onPressed: () => _openEntryDialog(context, ref),
              child: const Icon(Icons.add),
            ),
          ),
      ],
    );
  }

  String? _sourceLabel(CalorieTrackingData item, String? targetClientId) {
    if (item.createdBy == null) return null;
    return item.createdBy == targetClientId
        ? 'Внесено клиентом'
        : 'Внесено сотрудником';
  }

  String _formatTitle(int format) => switch (format) {
    2 => 'Мини-группа',
    3 => 'Групповое',
    _ => 'Индивидуальное',
  };

  /// Ищет по видимому тексту записи: занятию, дате, источнику и калориям.
  bool _matches(
    CalorieTrackingData item,
    String? targetClientId,
    String query,
  ) {
    final dateLabel = CenterTime.format(
      item.date,
      'd MMM y, HH:mm',
      locale: 'ru',
    );
    final sourceLabel = _sourceLabel(item, targetClientId) ?? '';
    final balanceLabel =
        '${item.balance > 0 ? '+' : ''}${item.balance} ккал';
    final searchText = [
      item.training,
      dateLabel,
      sourceLabel,
      'Потреблено: ${item.consumed} ккал',
      'Затрачено: ${item.burned} ккал',
      balanceLabel,
    ].join(' · ').toLowerCase();
    return searchText.contains(query);
  }
}

/// Поле поиска по списку записей учёта калорий.
class _CalorieSearchField extends StatelessWidget {
  const _CalorieSearchField({
    required this.controller,
    required this.showClear,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final bool showClear;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: 'Поиск по записям',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: showClear
              ? IconButton(
                  tooltip: 'Очистить поиск',
                  onPressed: onClear,
                  icon: const Icon(Icons.clear),
                )
              : null,
          isDense: true,
        ),
      ),
    );
  }
}

/// Фильтры списка по типу занятия и слоту расписания.
class _CalorieFiltersBar extends StatelessWidget {
  const _CalorieFiltersBar({
    required this.formatOptions,
    required this.slotOptions,
    required this.selectedFormat,
    required this.selectedSlotId,
    required this.onFormatChanged,
    required this.onSlotChanged,
  });

  final List<MapEntry<int, String>> formatOptions;
  final List<MapEntry<String, String>> slotOptions;
  final int selectedFormat;
  final String selectedSlotId;
  final ValueChanged<int> onFormatChanged;
  final ValueChanged<String> onSlotChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
      child: Row(
        children: [
          Expanded(
            child: DropdownButtonFormField<int>(
              key: ValueKey(
                'calorie-format-$selectedFormat-${formatOptions.length}',
              ),
              initialValue: selectedFormat,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Тип занятия',
                border: OutlineInputBorder(),
                isDense: true,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
              ),
              items: [
                const DropdownMenuItem<int>(
                  value: _calorieAllFormats,
                  child: Text(
                    'Все типы',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                for (final entry in formatOptions)
                  DropdownMenuItem<int>(
                    value: entry.key,
                    child: Text(
                      entry.value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (value) {
                if (value != null) onFormatChanged(value);
              },
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: DropdownButtonFormField<String>(
              key: ValueKey(
                'calorie-slot-$selectedSlotId-${slotOptions.length}',
              ),
              initialValue: selectedSlotId,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Слот',
                border: OutlineInputBorder(),
                isDense: true,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
              ),
              items: [
                const DropdownMenuItem<String>(
                  value: _calorieAllSlots,
                  child: Text(
                    'Все слоты',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                for (final entry in slotOptions)
                  DropdownMenuItem<String>(
                    value: entry.key,
                    child: Text(
                      entry.value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (value) {
                if (value != null) onSlotChanged(value);
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Состояние, когда по поисковому запросу ничего не найдено.
class _CaloriesNotFoundState extends StatelessWidget {
  const _CaloriesNotFoundState({required this.query});

  final String query;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.search_off,
              size: 48,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 12),
            Text(
              query.isEmpty
                  ? 'По выбранным фильтрам ничего не найдено.'
                  : 'По запросу «$query» ничего не найдено.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge,
            ),
          ],
        ),
      ),
    );
  }
}

/// Пустое состояние списка записей учёта калорий.
class _CaloriesEmptyState extends StatelessWidget {
  const _CaloriesEmptyState({required this.canCreate});

  final bool canCreate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.local_fire_department_outlined,
              size: 48,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: 12),
            Text(
              canCreate
                  ? 'Записей пока нет. Нажмите «+», чтобы добавить.'
                  : 'Записей пока нет.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge,
            ),
          ],
        ),
      ),
    );
  }
}

/// Карточка одной записи учёта калорий.
class _CalorieEntryTile extends StatelessWidget {
  const _CalorieEntryTile({
    required this.entry,
    required this.sourceLabel,
    required this.canEdit,
    required this.canDelete,
    required this.onEdit,
    required this.onDelete,
  });

  final CalorieTrackingData entry;
  final String? sourceLabel;
  final bool canEdit;
  final bool canDelete;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final balance = entry.balance;
    final balanceColor = balance > 0
        ? theme.colorScheme.error
        : balance < 0
        ? Colors.green.shade700
        : theme.colorScheme.onSurfaceVariant;
    final hasActions = canEdit || canDelete;
    final dateLabel = CenterTime.format(
      entry.date,
      'd MMM y, HH:mm',
      locale: 'ru',
    );
    final details = [
      'Потреблено: ${entry.consumed} ккал',
      'Затрачено: ${entry.burned} ккал',
      ?sourceLabel,
    ].join(' · ');

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 4, 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: theme.colorScheme.primaryContainer,
              child: Icon(
                Icons.local_fire_department_outlined,
                size: 20,
                color: theme.colorScheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: dateLabel,
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const TextSpan(text: ' · '),
                        TextSpan(
                          text: entry.training,
                          style: theme.textTheme.titleMedium,
                        ),
                      ],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    details,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 4),
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 1, right: 8),
                  child: Text(
                    '${balance > 0 ? '+' : ''}$balance ккал',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: balanceColor,
                    ),
                  ),
                ),
                if (hasActions)
                  PopupMenuButton<_EntryAction>(
                    tooltip: 'Действия',
                    padding: const EdgeInsets.all(4),
                    iconSize: 22,
                    onSelected: (action) {
                      switch (action) {
                        case _EntryAction.edit:
                          onEdit();
                        case _EntryAction.delete:
                          onDelete();
                      }
                    },
                    itemBuilder: (context) => [
                      if (canEdit)
                        const PopupMenuItem<_EntryAction>(
                          value: _EntryAction.edit,
                          child: Row(
                            children: [
                              Icon(Icons.edit_outlined),
                              SizedBox(width: 8),
                              Text('Изменить'),
                            ],
                          ),
                        ),
                      if (canDelete)
                        PopupMenuItem<_EntryAction>(
                          value: _EntryAction.delete,
                          child: Row(
                            children: [
                              Icon(
                                Icons.delete_outline,
                                color: theme.colorScheme.error,
                              ),
                              const SizedBox(width: 8),
                              const Text('Удалить'),
                            ],
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Введённые в диалоге значения записи учёта калорий.
class _CalorieEntryInput {
  const _CalorieEntryInput({
    required this.date,
    required this.training,
    required this.consumed,
    required this.burned,
    required this.lessonId,
  });

  final DateTime date;
  final String training;
  final int consumed;
  final int burned;
  final String? lessonId;
}

/// Диалог добавления или изменения записи учёта калорий.
class _CalorieEntryDialog extends ConsumerStatefulWidget {
  final String? clientId;
  final CalorieTrackingData? entry;

  const _CalorieEntryDialog({required this.clientId, this.entry});

  @override
  ConsumerState<_CalorieEntryDialog> createState() =>
      _CalorieEntryDialogState();
}

class _CalorieEntryDialogState extends ConsumerState<_CalorieEntryDialog> {
  final _formKey = GlobalKey<FormState>();
  final _consumedController = TextEditingController();
  final _burnedController = TextEditingController();
  ScheduleItem? _selectedLesson;
  bool _initialLessonApplied = false;

  bool get _isEditing => widget.entry != null;

  /// У старых записей не сохранена связь с занятием: сотрудник может
  /// изменить такие калории, не выбирая занятие заново.
  bool get _isLegacyEntry => _isEditing && widget.entry!.lessonId == null;

  bool get _isStaff {
    final selectedRole = ref.read(authProvider).value?.selectedRole;
    return AppAccess.isStaffSelected(selectedRole);
  }

  bool get _canSaveWithoutLesson => _isLegacyEntry && _isStaff;

  @override
  void initState() {
    super.initState();
    final entry = widget.entry;
    if (entry != null) {
      _consumedController.text = entry.consumed.toString();
      _burnedController.text = entry.burned.toString();
    }
  }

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

  /// Подставляет занятие изменяемой записи после загрузки списка занятий.
  void _applyInitialLesson(List<ScheduleItem> availableLessons) {
    if (_initialLessonApplied) return;
    final entry = widget.entry;
    if (entry == null || entry.lessonId == null) {
      _initialLessonApplied = true;
      return;
    }
    for (final lesson in availableLessons) {
      if (lesson.id == entry.lessonId) {
        _selectedLesson = lesson;
        break;
      }
    }
    _initialLessonApplied = true;
    if (_selectedLesson != null && _selectedLesson!.caloriesOut > 0) {
      _burnedController.text = _selectedLesson!.caloriesOut.toString();
    }
  }

  String _lessonLabel(ScheduleItem lesson) {
    final date = CenterTime.format(
      lesson.startTime,
      'd MMM y, HH:mm',
      locale: 'ru',
    );
    return '$date · ${lesson.trainingPlanName}';
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final selectedLesson = _selectedLesson;
    final entry = widget.entry;
    if (selectedLesson == null && !_canSaveWithoutLesson) {
      return;
    }

    final consumed = int.parse(_consumedController.text.trim());
    if (selectedLesson == null) {
      Navigator.of(context).pop(
        _CalorieEntryInput(
          date: entry!.date,
          training: entry.training,
          consumed: consumed,
          burned: int.parse(_burnedController.text.trim()),
          lessonId: null,
        ),
      );
      return;
    }

    final burned = selectedLesson.caloriesOut > 0
        ? selectedLesson.caloriesOut
        : _isStaff
        ? int.parse(_burnedController.text.trim())
        : 0;
    Navigator.of(context).pop(
      _CalorieEntryInput(
        date: selectedLesson.startTime,
        training: selectedLesson.trainingPlanName,
        consumed: consumed,
        burned: burned,
        lessonId: selectedLesson.id,
      ),
    );
  }

  String _burnedHelperText(ScheduleItem? selectedLesson) {
    if (selectedLesson == null) {
      return _canSaveWithoutLesson
          ? 'Занятие не указано — можно изменить затраченные калории'
          : 'Калории появятся после выбора занятия';
    }
    if (selectedLesson.caloriesOut > 0) {
      return 'Калории выбранного занятия';
    }
    return _isStaff
        ? 'У занятия нет плана — укажите калории вручную'
        : 'Калории занятия не заданы — затрачено внесёт сотрудник центра';
  }

  @override
  Widget build(BuildContext context) {
    final lessonsAsync = ref.watch(calorieLessonsProvider(widget.clientId));
    final entriesAsync = ref.watch(calorieTrackingProvider(widget.clientId));
    final allLessons = lessonsAsync.valueOrNull ?? const <ScheduleItem>[];
    final entries = entriesAsync.valueOrNull ?? const <CalorieTrackingData>[];
    final usedLessonIds = entries
        .where((item) => item.id != widget.entry?.id)
        .map((item) => item.lessonId)
        .whereType<String>()
        .toSet();
    final availableLessons = allLessons
        .where((lesson) => !usedLessonIds.contains(lesson.id))
        .toList();
    if (lessonsAsync.hasValue && entriesAsync.hasValue) {
      _applyInitialLesson(availableLessons);
    }

    final selectedLesson = _selectedLesson;
    final canEditManualBurned = _isStaff;
    final canSave = availableLessons.isNotEmpty || _canSaveWithoutLesson;
    final burnedReadOnly = selectedLesson != null
        ? selectedLesson.caloriesOut > 0 || !canEditManualBurned
        : !_canSaveWithoutLesson;
    final burnedValidator = selectedLesson == null
        ? (_canSaveWithoutLesson ? _validateCalories : null)
        : selectedLesson.caloriesOut == 0 && canEditManualBurned
        ? _validateCalories
        : null;
    final shownDate =
        selectedLesson?.startTime ??
        (_isLegacyEntry ? widget.entry!.date : null);

    return AlertDialog(
      title: Text(_isEditing ? 'Изменить запись' : 'Новая запись'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              lessonsAsync.when(
                data: (lessons) {
                  final completedLessons = lessons;
                  if (completedLessons.isEmpty) {
                    return const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Завершённых занятий пока нет — выбирать не из чего.',
                      ),
                    );
                  }
                  if (availableLessons.isEmpty && !_canSaveWithoutLesson) {
                    return const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Все завершённые занятия уже внесены в учёт калорий.',
                      ),
                    );
                  }
                  return DropdownButtonFormField<String>(
                    key: ValueKey('lesson-${selectedLesson?.id ?? 'none'}'),
                    initialValue: selectedLesson?.id,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Занятие'),
                    items: [
                      for (final lesson in availableLessons)
                        DropdownMenuItem<String>(
                          value: lesson.id,
                          child: Text(
                            _lessonLabel(lesson),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (id) {
                      setState(() {
                        _selectedLesson = id == null
                            ? null
                            : availableLessons.firstWhere(
                                (lesson) => lesson.id == id,
                              );
                        _burnedController.text =
                            _selectedLesson?.caloriesOut.toString() ?? '';
                      });
                    },
                    validator: (value) =>
                        value == null && !_canSaveWithoutLesson
                        ? 'Выберите занятие'
                        : null,
                  );
                },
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
                        calorieLessonsProvider(widget.clientId),
                      ),
                      child: const Text('Повторить'),
                    ),
                  ],
                ),
              ),
              if (shownDate != null) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.event_outlined, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        CenterTime.format(
                          shownDate,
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
                decoration: const InputDecoration(
                  labelText: 'Потреблено, ккал',
                ),
                validator: _validateCalories,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _burnedController,
                readOnly: burnedReadOnly,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Затрачено, ккал',
                  helperText: _burnedHelperText(selectedLesson),
                ),
                validator: burnedValidator,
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
          onPressed: canSave ? _submit : null,
          child: const Text('Сохранить'),
        ),
      ],
    );
  }
}

/// Диалог удаления записи с обязательным примечанием.
class _DeleteCalorieEntryDialog extends StatefulWidget {
  final CalorieTrackingData entry;

  const _DeleteCalorieEntryDialog({required this.entry});

  @override
  State<_DeleteCalorieEntryDialog> createState() =>
      _DeleteCalorieEntryDialogState();
}

class _DeleteCalorieEntryDialogState extends State<_DeleteCalorieEntryDialog> {
  final _formKey = GlobalKey<FormState>();
  final _reasonController = TextEditingController();

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  void _confirm() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(_reasonController.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      title: const Text('Удалить запись?'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '«${widget.entry.training}» будет удалена из учёта калорий. '
              'Примечание сохранится в журнале аудита.',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _reasonController,
              autofocus: true,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Примечание',
                hintText: 'Укажите причину удаления',
              ),
              validator: (value) =>
                  (value ?? '').trim().isEmpty ? 'Укажите примечание' : null,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Отмена'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: theme.colorScheme.error,
            foregroundColor: theme.colorScheme.onError,
          ),
          onPressed: _confirm,
          child: const Text('Удалить'),
        ),
      ],
    );
  }
}
