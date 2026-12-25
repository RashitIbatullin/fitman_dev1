import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/api/catalog_admin_api.dart';
import '../../users/providers/auth_provider.dart';
import '../providers/catalog_providers.dart';
import 'catalog_screen_config.dart';

enum CatalogFormMode { view, create, edit }

/// Карточка записи каталога: просмотр, создание или редактирование.
///
/// Сохранение — иконка дискеты в AppBar; после успеха показывается
/// сообщение и экран возвращает `true`, чтобы список обновился.
class CatalogFormScreen<T> extends ConsumerStatefulWidget {
  const CatalogFormScreen({
    super.key,
    required this.config,
    this.item,
    this.mode = CatalogFormMode.view,
    this.canEdit = false,
  });

  final CatalogScreenConfig<T> config;
  final T? item;
  final CatalogFormMode mode;
  final bool canEdit;

  @override
  ConsumerState<CatalogFormScreen<T>> createState() =>
      _CatalogFormScreenState<T>();
}

class _CatalogFormScreenState<T> extends ConsumerState<CatalogFormScreen<T>> {
  final _formKey = GlobalKey<FormState>();
  final Map<String, TextEditingController> _controllers = {};
  final Map<String, Object?> _values = {};

  bool _dirty = false;
  bool _saving = false;

  bool get _isView => widget.mode == CatalogFormMode.view;
  bool get _isCreate => widget.mode == CatalogFormMode.create;

  @override
  void initState() {
    super.initState();
    final initial = widget.item == null
        ? <String, dynamic>{}
        : catalogItemToCamelCase(
            jsonDecode(jsonEncode(widget.config.toJson(widget.item as T)))
                as Map<String, dynamic>,
          );
    for (final field in widget.config.fields) {
      final raw = initial[field.key];
      switch (field.kind) {
        case CatalogFieldKind.text:
        case CatalogFieldKind.multiline:
        case CatalogFieldKind.integer:
        case CatalogFieldKind.decimal:
          var text = raw == null ? '' : raw.toString();
          if (widget.item == null &&
              field.readOnly &&
              field.key == 'createdByName' &&
              text.isEmpty) {
            text = _currentUserAuthorName();
          }
          final controller = TextEditingController(text: text);
          controller.addListener(_markDirty);
          _controllers[field.key] = controller;
        case CatalogFieldKind.date:
        case CatalogFieldKind.dateTime:
          final parsed = raw == null ? null : DateTime.tryParse(raw.toString());
          _values[field.key] = parsed?.toUtc().toIso8601String();
          final controller = TextEditingController(
            text: parsed == null ? '' : _formatDateTime(field.kind, parsed),
          );
          controller.addListener(_markDirty);
          _controllers[field.key] = controller;
        case CatalogFieldKind.boolean:
          _values[field.key] = raw == null ? field.defaultBool : raw == true;
        case CatalogFieldKind.select:
          _values[field.key] = raw == null || raw.toString().isEmpty
              ? field.defaultValue
              : raw.toString();
        case CatalogFieldKind.multiSelect:
          _values[field.key] = raw is List
              ? raw.map((item) => item.toString()).toList()
              : <String>[];
        case CatalogFieldKind.exerciseList:
          _values[field.key] = raw is List
              ? [
                  for (final item in raw)
                    if (item is Map) Map<String, dynamic>.from(item),
                ]
              : <Map<String, dynamic>>[];
      }
    }
    final calculatedSources = <String>{
      for (final field in widget.config.fields)
        if (field.calculatedFrom != null) field.calculatedFrom!,
    };
    for (final key in calculatedSources) {
      _controllers[key]?.addListener(_recalculateCalculatedFields);
    }
    _controllers['calorieMultiplier']?.addListener(_onCalorieMultiplierChanged);
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  /// Автор новой записи — текущий пользователь: «Фамилия И.».
  String _currentUserAuthorName() {
    final user = ref.read(authProvider).valueOrNull?.user;
    if (user == null) return '';
    final lastName = user.lastName.trim();
    final firstName = user.firstName.trim();
    final initial = firstName.isEmpty
        ? ''
        : ' ${firstName.substring(0, 1).toUpperCase()}.';
    return '$lastName$initial'.trim();
  }

  void _markDirty() {
    if (!_dirty && mounted) {
      setState(() => _dirty = true);
    }
  }

  void _onCalorieMultiplierChanged() {
    if (mounted) setState(() {});
  }

  /// Пересчитывает зависимые поля (например, калории от времени).
  void _recalculateCalculatedFields() {
    for (final field in widget.config.fields) {
      final sourceKey = field.calculatedFrom;
      if (sourceKey == null) continue;
      final controller = _controllers[field.key];
      if (controller == null) continue;
      final sourceText = _controllers[sourceKey]?.text.trim() ?? '';
      final duration = double.tryParse(sourceText.replaceAll(',', '.'));
      final rate = _rateForCalculatedField(field);
      final nextText = duration == null || rate == null
          ? ''
          : _formatCalculatedValue(rate * duration);
      if (controller.text != nextText) {
        controller.text = nextText;
      }
    }
  }

  double? _rateForCalculatedField(CatalogFieldSpec field) {
    final resolver = field.optionRate;
    final rateKey = field.rateFrom;
    if (resolver == null || rateKey == null) return null;
    final value = _values[rateKey]?.toString();
    if (value == null || value.isEmpty) return null;
    return resolver(ref, value);
  }

  String _formatCalculatedValue(double value) {
    final rounded = double.parse(value.toStringAsFixed(1));
    if (rounded == rounded.roundToDouble()) {
      return rounded.toInt().toString();
    }
    return rounded.toString();
  }

  String _formatDateTime(CatalogFieldKind kind, DateTime value) {
    final local = value.toLocal();
    String two(int v) => v.toString().padLeft(2, '0');
    final date = '${two(local.day)}.${two(local.month)}.${local.year}';
    if (kind == CatalogFieldKind.date) return date;
    return '$date ${two(local.hour)}:${two(local.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final config = widget.config;
    final user = ref.watch(authProvider).valueOrNull?.user;
    final isAdmin = user?.roles.any((role) => role.name == 'admin') ?? false;
    final title = switch (widget.mode) {
      CatalogFormMode.create => config.createTitle ?? 'Создание',
      CatalogFormMode.edit => 'Редактирование',
      CatalogFormMode.view =>
        widget.item == null
            ? config.title
            : (config.viewTitleOf ?? config.titleOf)(widget.item as T),
    };
    final canSave = !_isView && !_saving && _dirty;

    return Scaffold(
      appBar: AppBar(
        title: Text(title, overflow: TextOverflow.ellipsis),
        actions: [
          if (!_isView)
            IconButton(
              tooltip: 'Сохранить',
              onPressed: canSave ? _save : null,
              icon: const Icon(Icons.save),
            )
          else if (widget.canEdit)
            PopupMenuButton<String>(
              tooltip: 'Действия',
              onSelected: (_) => _openEdit(),
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'edit', child: Text('Изменить')),
              ],
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            for (final field in config.fields)
              _buildField(field, isAdmin: isAdmin),
            if (widget.item != null && config.detailsBuilder != null)
              config.detailsBuilder!(context, ref, widget.item as T),
          ],
        ),
      ),
    );
  }

  Widget _buildField(CatalogFieldSpec field, {required bool isAdmin}) {
    final editable =
        !_isView && !field.readOnly && (!field.adminOnly || isAdmin);
    switch (field.kind) {
      case CatalogFieldKind.text:
      case CatalogFieldKind.multiline:
      case CatalogFieldKind.integer:
      case CatalogFieldKind.decimal:
        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: TextFormField(
            controller: _controllers[field.key],
            readOnly: !editable,
            maxLines: field.kind == CatalogFieldKind.multiline ? 3 : 1,
            keyboardType: switch (field.kind) {
              CatalogFieldKind.integer => TextInputType.number,
              CatalogFieldKind.decimal => const TextInputType.numberWithOptions(
                decimal: true,
              ),
              _ => TextInputType.text,
            },
            decoration: InputDecoration(
              labelText: field.label,
              hintText: field.hint,
              border: const OutlineInputBorder(),
            ),
            validator: (value) => _validateText(field, value),
          ),
        );
      case CatalogFieldKind.boolean:
        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(field.label),
            value: _values[field.key] == true,
            onChanged: editable
                ? (value) => setState(() {
                    _values[field.key] = value;
                    _dirty = true;
                  })
                : null,
          ),
        );
      case CatalogFieldKind.select:
        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: _buildSelect(field, editable),
        );
      case CatalogFieldKind.multiSelect:
        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: _buildMultiSelect(field, editable),
        );
      case CatalogFieldKind.exerciseList:
        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: _buildExerciseList(field, editable),
        );
      case CatalogFieldKind.date:
      case CatalogFieldKind.dateTime:
        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: TextFormField(
            controller: _controllers[field.key],
            readOnly: true,
            onTap: editable ? () => _pickDate(field) : null,
            decoration: InputDecoration(
              labelText: field.label,
              hintText: field.hint,
              border: const OutlineInputBorder(),
              suffixIcon: editable ? const Icon(Icons.event) : null,
            ),
            validator: (value) {
              if (field.required && (value == null || value.trim().isEmpty)) {
                return 'Заполните поле «${field.label}»';
              }
              return null;
            },
          ),
        );
    }
  }

  Widget _buildSelect(CatalogFieldSpec field, bool editable) {
    final options = field.options?.call(ref) ?? const <CatalogOption>[];
    final selected = _values[field.key]?.toString();
    final hasSelected =
        selected != null && options.any((option) => option.value == selected);
    final selectedOption = hasSelected
        ? options.firstWhere((option) => option.value == selected)
        : null;
    final dropdown = DropdownButtonFormField<String?>(
      key: ValueKey('catalog-select-${field.key}'),
      value: selected,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: field.label,
        helperText: field.hint,
        helperMaxLines: 4,
        border: const OutlineInputBorder(),
      ),
      items: [
        if (field.allowEmpty)
          const DropdownMenuItem<String?>(
            value: null,
            child: Text('Не выбрано'),
          ),
        for (final option in options)
          DropdownMenuItem<String?>(
            value: option.value,
            child: Text(option.label, overflow: TextOverflow.ellipsis),
          ),
        if (selected != null && selected.isNotEmpty && !hasSelected)
          DropdownMenuItem<String?>(
            value: selected,
            child: const Text('Текущее значение'),
          ),
      ],
      onChanged: editable
          ? (value) => setState(() {
              _values[field.key] = value;
              _dirty = true;
              _recalculateCalculatedFields();
            })
          : null,
      validator: (value) {
        if (field.required && (value == null || value.isEmpty)) {
          return 'Выберите значение';
        }
        return null;
      },
    );
    final lookup = field.lookup;
    if (lookup == null) return dropdown;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: dropdown),
        Padding(
          padding: const EdgeInsets.only(left: 4, top: 4),
          child: IconButton(
            tooltip: 'Открыть карточку значения',
            icon: const Icon(Icons.search),
            onPressed: selected == null || selected.isEmpty
                ? null
                : () => lookup(
                    context,
                    ref,
                    selected,
                    selectedOption?.label ?? '',
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildMultiSelect(CatalogFieldSpec field, bool editable) {
    final options = field.options?.call(ref) ?? const <CatalogOption>[];
    final labels = {for (final option in options) option.value: option.label};
    final selected = <String>[
      ...(_values[field.key] as List?)?.cast<String>() ?? const <String>[],
    ];
    final available = options
        .where((option) => !selected.contains(option.value))
        .toList();

    void update(List<String> next) {
      setState(() {
        _values[field.key] = next;
        _dirty = true;
      });
    }

    return InputDecorator(
      decoration: InputDecoration(
        labelText: field.label,
        border: const OutlineInputBorder(),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (options.isEmpty && selected.isEmpty)
            const Text('Нет доступных элементов')
          else if (selected.isEmpty)
            const Text('Ничего не выбрано')
          else
            for (var i = 0; i < selected.length; i++)
              Row(
                children: [
                  Expanded(
                    child: Text(
                      labels[selected[i]] ?? 'Недоступный элемент',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (editable) ...[
                    IconButton(
                      tooltip: 'Выше',
                      visualDensity: VisualDensity.compact,
                      onPressed: i == 0
                          ? null
                          : () {
                              final next = [...selected];
                              final moved = next.removeAt(i);
                              next.insert(i - 1, moved);
                              update(next);
                            },
                      icon: const Icon(Icons.arrow_upward),
                    ),
                    IconButton(
                      tooltip: 'Ниже',
                      visualDensity: VisualDensity.compact,
                      onPressed: i == selected.length - 1
                          ? null
                          : () {
                              final next = [...selected];
                              final moved = next.removeAt(i);
                              next.insert(i + 1, moved);
                              update(next);
                            },
                      icon: const Icon(Icons.arrow_downward),
                    ),
                    IconButton(
                      tooltip: 'Убрать',
                      visualDensity: VisualDensity.compact,
                      onPressed: () {
                        final next = [...selected]..removeAt(i);
                        update(next);
                      },
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ],
              ),
          if (editable && available.isNotEmpty) ...[
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              key: ValueKey(
                'catalog-multiselect-add-${field.key}-${selected.length}',
              ),
              isExpanded: true,
              decoration: InputDecoration(
                hintText: field.hint ?? 'Добавить элемент',
                border: const OutlineInputBorder(),
                isDense: true,
              ),
              items: [
                for (final option in available)
                  DropdownMenuItem(
                    value: option.value,
                    child: Text(option.label, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (value) {
                if (value == null || value.isEmpty) return;
                update([...selected, value]);
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildExerciseList(CatalogFieldSpec field, bool editable) {
    final options = field.options?.call(ref) ?? const <CatalogOption>[];
    final optionsById = {for (final option in options) option.value: option};
    final raw = _values[field.key];
    final items = <Map<String, dynamic>>[
      if (raw is List)
        for (final item in raw)
          if (item is Map) Map<String, dynamic>.from(item),
    ];
    final selectedIds = {
      for (final item in items) item['exerciseId']?.toString() ?? '',
    };
    final available = options
        .where((option) => !selectedIds.contains(option.value))
        .toList();

    void update(List<Map<String, dynamic>> next) {
      setState(() {
        _values[field.key] = next;
        _dirty = true;
      });
    }

    final totals = _exerciseTotals(items, optionsById);
    final calorieMultiplier = _exerciseCalorieMultiplier();
    final input = InputDecorator(
      decoration: InputDecoration(
        labelText: field.label,
        border: const OutlineInputBorder(),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (items.isEmpty)
            const Text('Ничего не выбрано')
          else
            for (var i = 0; i < items.length; i++)
              _buildExerciseItem(
                items: items,
                index: i,
                optionsById: optionsById,
                editable: editable,
                lookup: field.lookup,
                update: update,
                calorieMultiplier: calorieMultiplier,
              ),
          if (editable && available.isNotEmpty) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => _openExercisePicker(
                available: available,
                onSelected: (option) {
                  update([
                    ...items,
                    <String, dynamic>{
                      'exerciseId': option.value,
                      'exerciseName': option.label,
                      'repeatQty': option.repeatQty,
                      'durationExec': option.durationExec,
                      'durationRest': option.durationRest,
                      'caloriesOut': option.caloriesOut,
                    },
                  ]);
                },
              ),
              icon: const Icon(Icons.add),
              label: const Text('Добавить упражнение'),
            ),
          ],
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        input,
        const SizedBox(height: 8),
        _buildExerciseTotals(
          durationExec: totals.durationExec,
          durationRest: totals.durationRest,
          caloriesOut: totals.caloriesOut,
          calorieMultiplier: calorieMultiplier,
        ),
      ],
    );
  }

  double _exerciseCalorieMultiplier() {
    final customText = _controllers['calorieMultiplier']?.text.trim() ?? '';
    if (customText.isNotEmpty) {
      final custom = double.tryParse(customText.replaceAll(',', '.'));
      if (custom != null && custom > 0) return custom;
    }
    CatalogFieldSpec? levelField;
    for (final field in widget.config.fields) {
      if (field.key == 'levelTrainingId') {
        levelField = field;
        break;
      }
    }
    if (levelField == null) return 1.0;
    final selected = _values['levelTrainingId']?.toString();
    if (selected == null || selected.isEmpty) return 1.0;
    final options = levelField.options?.call(ref) ?? const <CatalogOption>[];
    for (final option in options) {
      if (option.value == selected) return option.calorieMultiplier ?? 1.0;
    }
    return 1.0;
  }

  ({double durationExec, double durationRest, double caloriesOut})
  _exerciseTotals(
    List<Map<String, dynamic>> items,
    Map<String, CatalogOption> optionsById,
  ) {
    double sum(String key) {
      var total = 0.0;
      for (final item in items) {
        final option = optionsById[item['exerciseId']?.toString()];
        final value = _effectiveExerciseValue(item, option, key);
        if (value is num) {
          total += value.toDouble();
        } else if (value != null) {
          final parsed = double.tryParse(value.toString().replaceAll(',', '.'));
          if (parsed != null) total += parsed;
        }
      }
      return total;
    }

    return (
      durationExec: sum('durationExec'),
      durationRest: sum('durationRest'),
      caloriesOut: sum('caloriesOut'),
    );
  }

  Widget _buildExerciseTotals({
    required double durationExec,
    required double durationRest,
    required double caloriesOut,
    required double calorieMultiplier,
  }) {
    final theme = Theme.of(context);
    final style = theme.textTheme.bodyMedium;
    return Container(
      key: const ValueKey('exercise-params-totals'),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Wrap(
        spacing: 16,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text('Всего:', style: style?.copyWith(fontWeight: FontWeight.w600)),
          Text(
            'Время: ${_formatExerciseValue(durationExec, 'мин')}',
            style: style,
          ),
          Text(
            'Отдых: ${_formatExerciseValue(durationRest, 'мин')}',
            style: style,
          ),
          Text(
            _formatExerciseValue(caloriesOut * calorieMultiplier, 'ккал'),
            style: style,
          ),
        ],
      ),
    );
  }

  Widget _buildExerciseItem({
    required List<Map<String, dynamic>> items,
    required int index,
    required Map<String, CatalogOption> optionsById,
    required bool editable,
    required CatalogLookupAction? lookup,
    required void Function(List<Map<String, dynamic>>) update,
    required double calorieMultiplier,
  }) {
    final item = items[index];
    final option = optionsById[item['exerciseId']?.toString()];
    final name = _exerciseName(item, option);
    final theme = Theme.of(context);
    final borderColor = theme.colorScheme.outlineVariant;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(10, 8, 4, 4),
      decoration: BoxDecoration(
        border: Border.all(color: borderColor),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _exerciseParamsSummary(
                        item,
                        option,
                        calorieMultiplier: calorieMultiplier,
                      ),
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              if (lookup != null)
                IconButton(
                  tooltip: 'Открыть карточку упражнения',
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 36,
                    minHeight: 36,
                  ),
                  onPressed: () => lookup(
                    context,
                    ref,
                    item['exerciseId']?.toString() ?? '',
                    name,
                  ),
                  icon: const Icon(Icons.search, size: 18),
                ),
              if (editable)
                IconButton(
                  tooltip: 'Изменить параметры',
                  onPressed: () => _editExerciseParams(
                    items: items,
                    index: index,
                    option: option,
                    onChanged: update,
                    calorieMultiplier: calorieMultiplier,
                  ),
                  icon: const Icon(Icons.edit_outlined),
                ),
            ],
          ),
          if (editable)
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                IconButton(
                  tooltip: 'Выше',
                  visualDensity: VisualDensity.compact,
                  onPressed: index == 0
                      ? null
                      : () {
                          final next = [...items];
                          final moved = next.removeAt(index);
                          next.insert(index - 1, moved);
                          update(next);
                        },
                  icon: const Icon(Icons.arrow_upward),
                ),
                IconButton(
                  tooltip: 'Ниже',
                  visualDensity: VisualDensity.compact,
                  onPressed: index == items.length - 1
                      ? null
                      : () {
                          final next = [...items];
                          final moved = next.removeAt(index);
                          next.insert(index + 1, moved);
                          update(next);
                        },
                  icon: const Icon(Icons.arrow_downward),
                ),
                IconButton(
                  tooltip: 'Убрать',
                  visualDensity: VisualDensity.compact,
                  onPressed: () {
                    final next = [...items]..removeAt(index);
                    update(next);
                  },
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
        ],
      ),
    );
  }

  String _exerciseName(Map<String, dynamic> item, CatalogOption? option) {
    final name = item['exerciseName']?.toString().trim() ?? '';
    if (name.isNotEmpty) return name;
    return option?.label ?? 'Недоступный элемент';
  }

  Object? _effectiveExerciseValue(
    Map<String, dynamic> item,
    CatalogOption? option,
    String key,
  ) {
    final value = item[key];
    if (value != null) return value;
    return switch (key) {
      'repeatQty' => option?.repeatQty,
      'durationExec' => option?.durationExec,
      'durationRest' => option?.durationRest,
      'caloriesOut' => option?.caloriesOut,
      _ => null,
    };
  }

  String _exerciseParamsSummary(
    Map<String, dynamic> item,
    CatalogOption? option, {
    double calorieMultiplier = 1.0,
  }) {
    final repeats = _effectiveExerciseValue(item, option, 'repeatQty');
    final exec = _formatExerciseValue(
      _effectiveExerciseValue(item, option, 'durationExec'),
      'мин',
    );
    final rest = _formatExerciseValue(
      _effectiveExerciseValue(item, option, 'durationRest'),
      'мин',
    );
    final calories = _formatExerciseValue(
      _scaledExerciseValue(
        _effectiveExerciseValue(item, option, 'caloriesOut'),
        calorieMultiplier,
      ),
      'ккал',
    );
    return 'Повторы: ${repeats ?? '—'} · Время: $exec · '
        'Отдых: $rest · $calories';
  }

  String _formatExerciseValue(Object? value, String unit) {
    if (value == null) return '—';
    final number = value is num
        ? value.toDouble()
        : double.tryParse(value.toString().replaceAll(',', '.'));
    if (number == null) return '${value.toString()} $unit';
    final text = number == number.roundToDouble()
        ? number.toInt().toString()
        : number.toStringAsFixed(1).replaceAll('.', ',');
    return '$text $unit';
  }

  Object? _scaledExerciseValue(Object? value, double multiplier) {
    if (value == null) return null;
    final number = value is num
        ? value.toDouble()
        : double.tryParse(value.toString().replaceAll(',', '.'));
    if (number == null) return value;
    return double.parse((number * multiplier).toStringAsFixed(1));
  }

  Future<void> _openExercisePicker({
    required List<CatalogOption> available,
    required void Function(CatalogOption option) onSelected,
  }) async {
    final selectedId = await showDialog<String>(
      context: context,
      builder: (dialogContext) => _ExercisePickerDialog(options: available),
    );
    if (selectedId == null || !mounted) return;
    CatalogOption? selected;
    for (final option in available) {
      if (option.value == selectedId) {
        selected = option;
        break;
      }
    }
    if (selected == null) return;
    onSelected(selected);
  }

  Future<void> _editExerciseParams({
    required List<Map<String, dynamic>> items,
    required int index,
    required CatalogOption? option,
    required void Function(List<Map<String, dynamic>>) onChanged,
    required double calorieMultiplier,
  }) async {
    final item = items[index];
    final name = _exerciseName(item, option);
    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (dialogContext) => _ExerciseParamsDialog(
        title: 'Параметры: $name',
        repeatQty: _formatInputValue(
          _effectiveExerciseValue(item, option, 'repeatQty'),
        ),
        durationExec: _formatInputValue(
          _effectiveExerciseValue(item, option, 'durationExec'),
        ),
        durationRest: _formatInputValue(
          _effectiveExerciseValue(item, option, 'durationRest'),
        ),
        caloriesOut: _formatInputValue(
          _effectiveExerciseValue(item, option, 'caloriesOut'),
        ),
        caloriesPerMinute: _caloriesRateForItem(item, option),
        calorieMultiplier: calorieMultiplier,
      ),
    );
    if (result == null || !mounted) return;
    final next = [...items];
    next[index] = {
      ...item,
      'repeatQty': _parseIntValue(result['repeatQty']),
      'durationExec': _parseDoubleValue(result['durationExec']),
      'durationRest': _parseDoubleValue(result['durationRest']),
      'caloriesOut': _parseDoubleValue(result['caloriesOut']),
    };
    onChanged(next);
  }

  String _formatInputValue(Object? value) {
    if (value == null) return '';
    if (value is num) {
      if (value == value.roundToDouble()) return value.toInt().toString();
      return value.toString();
    }
    return value.toString();
  }

  int? _parseIntValue(String? value) {
    final text = value?.trim() ?? '';
    return text.isEmpty ? null : int.tryParse(text);
  }

  double? _parseDoubleValue(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return null;
    return double.tryParse(text.replaceAll(',', '.'));
  }

  double? _caloriesRateForItem(
    Map<String, dynamic> item,
    CatalogOption? option,
  ) {
    final optionRate = option?.caloriesPerMinute;
    if (optionRate != null) return optionRate;
    final duration = _effectiveExerciseValue(item, option, 'durationExec');
    final calories = _effectiveExerciseValue(item, option, 'caloriesOut');
    final durationValue = duration is num
        ? duration.toDouble()
        : double.tryParse(duration?.toString().replaceAll(',', '.') ?? '');
    final caloriesValue = calories is num
        ? calories.toDouble()
        : double.tryParse(calories?.toString().replaceAll(',', '.') ?? '');
    if (durationValue == null || durationValue <= 0 || caloriesValue == null) {
      return null;
    }
    return caloriesValue / durationValue;
  }

  Future<void> _pickDate(CatalogFieldSpec field) async {
    final current = DateTime.tryParse(
      _values[field.key]?.toString() ?? '',
    )?.toLocal();
    final base = current ?? DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: base,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (date == null || !mounted) return;

    var selected = DateTime(
      date.year,
      date.month,
      date.day,
      base.hour,
      base.minute,
    );
    if (field.kind == CatalogFieldKind.dateTime) {
      final time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(base),
      );
      if (time == null || !mounted) return;
      selected = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
    }

    final controller = _controllers[field.key];
    controller?.text = _formatDateTime(field.kind, selected);
    _values[field.key] = selected.toUtc().toIso8601String();
    setState(() => _dirty = true);
  }

  String? _validateText(CatalogFieldSpec field, String? value) {
    final text = value?.trim() ?? '';
    if (field.required && text.isEmpty) {
      return 'Заполните поле «${field.label}»';
    }
    if (text.isEmpty) return null;
    if (field.kind == CatalogFieldKind.integer && int.tryParse(text) == null) {
      return 'Введите целое число';
    }
    if (field.kind == CatalogFieldKind.decimal &&
        double.tryParse(text) == null) {
      return 'Введите число';
    }
    return null;
  }

  Object? _readField(CatalogFieldSpec field) {
    switch (field.kind) {
      case CatalogFieldKind.text:
      case CatalogFieldKind.multiline:
        final text = _controllers[field.key]?.text.trim() ?? '';
        return text.isEmpty ? null : text;
      case CatalogFieldKind.integer:
        final text = _controllers[field.key]?.text.trim() ?? '';
        return text.isEmpty ? null : int.tryParse(text);
      case CatalogFieldKind.decimal:
        final text = _controllers[field.key]?.text.trim() ?? '';
        return text.isEmpty ? null : double.tryParse(text);
      case CatalogFieldKind.boolean:
        return _values[field.key] == true;
      case CatalogFieldKind.select:
        final value = _values[field.key]?.toString();
        return value == null || value.isEmpty ? null : value;
      case CatalogFieldKind.multiSelect:
        final value = _values[field.key];
        if (value is List) return value.map((item) => item.toString()).toList();
        return <String>[];
      case CatalogFieldKind.exerciseList:
        final value = _values[field.key];
        if (value is List) {
          return [
            for (final item in value)
              if (item is Map) Map<String, dynamic>.from(item),
          ];
        }
        return <Map<String, dynamic>>[];
      case CatalogFieldKind.date:
      case CatalogFieldKind.dateTime:
        return _values[field.key];
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    try {
      final config = widget.config;
      final data = <String, dynamic>{
        if (widget.item != null) ...config.toJson(widget.item as T),
        for (final field in config.fields) field.key: _readField(field),
      };
      final api = ref.read(catalogAdminApiProvider);
      if (_isCreate || widget.item == null) {
        await api.create(config.path, data, config.parse);
      } else {
        final id = config.toJson(widget.item as T)['id']?.toString() ?? '';
        await api.update(config.path, id, data, config.parse);
      }
      ref.invalidate(config.provider);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Сохранено')));
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Не удалось сохранить: $error')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _openEdit() async {
    final item = widget.item;
    if (item == null) return;
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (context) => CatalogFormScreen<T>(
          config: widget.config,
          item: item,
          mode: CatalogFormMode.edit,
        ),
      ),
    );
    if (saved == true && mounted) {
      Navigator.of(context).pop(true);
    }
  }
}

/// Диалог выбора упражнения для добавления в набор с поиском по названию.
class _ExercisePickerDialog extends StatefulWidget {
  const _ExercisePickerDialog({required this.options});

  final List<CatalogOption> options;

  @override
  State<_ExercisePickerDialog> createState() => _ExercisePickerDialogState();
}

class _ExercisePickerDialogState extends State<_ExercisePickerDialog> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.trim().toLowerCase();
    final filtered = query.isEmpty
        ? widget.options
        : widget.options
              .where((option) => option.label.toLowerCase().contains(query))
              .toList();
    final media = MediaQuery.sizeOf(context);
    return Dialog(
      insetPadding: const EdgeInsets.all(12),
      child: SizedBox(
        key: const ValueKey('exercise-picker-dialog'),
        width: media.width * 0.9,
        height: media.height * 0.85,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Выбор упражнения',
                      style: Theme.of(context).textTheme.titleMedium,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Закрыть',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              TextField(
                controller: _searchController,
                autofocus: true,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Поиск по названию',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchController.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Очистить',
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            setState(() {});
                          },
                        ),
                  border: const OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: filtered.isEmpty
                    ? const Center(child: Text('Ничего не найдено'))
                    : ListView.builder(
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final option = filtered[index];
                          return ListTile(
                            title: Text(
                              option.label,
                              overflow: TextOverflow.ellipsis,
                            ),
                            onTap: () =>
                                Navigator.of(context).pop(option.value),
                          );
                        },
                      ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Отмена'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Диалог параметров упражнения в наборе.
///
/// Контроллеры и форма живут вместе с диалогом: при закрытии они
/// освобождаются после его удаления из дерева, а не сразу после `pop`.
class _ExerciseParamsDialog extends StatefulWidget {
  const _ExerciseParamsDialog({
    required this.title,
    required this.repeatQty,
    required this.durationExec,
    required this.durationRest,
    required this.caloriesOut,
    required this.caloriesPerMinute,
    required this.calorieMultiplier,
  });

  final String title;
  final String repeatQty;
  final String durationExec;
  final String durationRest;
  final String caloriesOut;
  final double? caloriesPerMinute;
  final double calorieMultiplier;

  @override
  State<_ExerciseParamsDialog> createState() => _ExerciseParamsDialogState();
}

class _ExerciseParamsDialogState extends State<_ExerciseParamsDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _repeatController;
  late final TextEditingController _execController;
  late final TextEditingController _restController;
  late final TextEditingController _caloriesController;
  double? _caloriesBase;

  @override
  void initState() {
    super.initState();
    _repeatController = TextEditingController(text: widget.repeatQty);
    _execController = TextEditingController(text: widget.durationExec);
    _restController = TextEditingController(text: widget.durationRest);
    _caloriesBase = _parseDouble(widget.caloriesOut);
    _caloriesController = TextEditingController(
      text: _caloriesBase == null
          ? ''
          : _formatNumber(_caloriesBase! * widget.calorieMultiplier),
    );
    _execController.addListener(_recalculateCalories);
  }

  @override
  void dispose() {
    _repeatController.dispose();
    _execController.dispose();
    _restController.dispose();
    _caloriesController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.of(context).pop(<String, String>{
      'repeatQty': _repeatController.text.trim(),
      'durationExec': _execController.text.trim(),
      'durationRest': _restController.text.trim(),
      'caloriesOut': _caloriesBase == null ? '' : _formatNumber(_caloriesBase!),
    });
  }

  void _recalculateCalories() {
    final duration = _parseDouble(_execController.text);
    if (duration == null) {
      _caloriesBase = null;
      _caloriesController.text = '';
      return;
    }
    final rate = widget.caloriesPerMinute;
    if (rate == null) return;
    _caloriesBase = double.parse((rate * duration).toStringAsFixed(1));
    final text = _formatNumber(_caloriesBase! * widget.calorieMultiplier);
    if (_caloriesController.text != text) {
      _caloriesController.text = text;
    }
  }

  double? _parseDouble(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return null;
    return double.tryParse(text.replaceAll(',', '.'));
  }

  String _formatNumber(double value) {
    final rounded = double.parse(value.toStringAsFixed(1));
    if (rounded == rounded.roundToDouble()) {
      return rounded.toInt().toString();
    }
    return rounded.toString();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: 380,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _repeatController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Количество повторов',
                  ),
                  validator: _validateNonNegativeInt,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _execController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Время выполнения, мин',
                  ),
                  validator: _validateNonNegativeDouble,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _restController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Время отдыха, мин',
                  ),
                  validator: _validateNonNegativeDouble,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _caloriesController,
                  readOnly: true,
                  decoration: const InputDecoration(
                    labelText: 'Расход, ккал',
                    helperText: 'Рассчитывается автоматически с учётом уровня',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Отмена'),
        ),
        FilledButton(onPressed: _submit, child: const Text('ОК')),
      ],
    );
  }
}

String? _validateNonNegativeInt(String? value) {
  final text = value?.trim() ?? '';
  if (text.isEmpty) return null;
  final parsed = int.tryParse(text);
  if (parsed == null || parsed < 0) return 'Целое число не меньше 0';
  return null;
}

String? _validateNonNegativeDouble(String? value) {
  final text = value?.trim() ?? '';
  if (text.isEmpty) return null;
  final parsed = double.tryParse(text.replaceAll(',', '.'));
  if (parsed == null || parsed < 0) return 'Число не меньше 0';
  return null;
}
