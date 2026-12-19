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
        : catalogItemToCamelCase(widget.config.toJson(widget.item as T));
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
              ? null
              : raw.toString();
        case CatalogFieldKind.multiSelect:
          _values[field.key] = raw is List
              ? raw.map((item) => item.toString()).toList()
              : <String>[];
      }
    }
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
      CatalogFormMode.create => 'Создание',
      CatalogFormMode.edit => 'Редактирование',
      CatalogFormMode.view =>
        widget.item == null ? config.title : config.titleOf(widget.item as T),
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
    return DropdownButtonFormField<String?>(
      key: ValueKey('catalog-select-${field.key}'),
      value: selected,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: field.label,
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
            })
          : null,
      validator: (value) {
        if (field.required && (value == null || value.isEmpty)) {
          return 'Выберите значение';
        }
        return null;
      },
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
              decoration: const InputDecoration(
                hintText: 'Добавить элемент',
                border: OutlineInputBorder(),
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
