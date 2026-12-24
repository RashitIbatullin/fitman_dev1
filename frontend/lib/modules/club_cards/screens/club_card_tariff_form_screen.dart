import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../permissions/providers/permissions_provider.dart';
import '../../services/providers/catalog_provider.dart';
import '../providers/club_card_providers.dart';
import '../utils/club_card_ui.dart';

/// Форма тарифа (вида) клубной карты.
///
/// Просмотр и редактирование — на одном экране: в режиме просмотра
/// доступна иконка «Изменить», в режиме редактирования — дискета в AppBar.
class ClubCardTariffFormScreen extends ConsumerStatefulWidget {
  const ClubCardTariffFormScreen({
    super.key,
    this.tariff,
    this.startEditing = false,
  });

  final ClubCardTariff? tariff;
  final bool startEditing;

  @override
  ConsumerState<ClubCardTariffFormScreen> createState() =>
      _ClubCardTariffFormScreenState();
}

class _ClubCardTariffFormScreenState
    extends ConsumerState<ClubCardTariffFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _priceController;
  late final TextEditingController _validityController;
  late final TextEditingController _visitLimitController;
  late final TextEditingController _freezeMinController;
  late final TextEditingController _freezeMaxController;
  final List<_TariffServiceField> _services = [];
  final List<_TariffWindowField> _windows = [];

  int _visitLimitMode = ClubCardLimitMode.unlimited;
  bool _freezeAllowed = false;
  bool _isActive = true;
  bool _editing = false;
  bool _dirty = false;
  bool _saving = false;

  bool get _isNew => widget.tariff == null;

  @override
  void initState() {
    super.initState();
    final tariff = widget.tariff;
    _nameController = TextEditingController(text: tariff?.name ?? '');
    _descriptionController = TextEditingController(
      text: tariff?.description ?? '',
    );
    _priceController = TextEditingController(
      text: tariff == null ? '' : _numberText(tariff.price),
    );
    _validityController = TextEditingController(
      text: tariff?.validityDays.toString() ?? '',
    );
    _visitLimitController = TextEditingController(
      text: tariff?.visitLimit?.toString() ?? '',
    );
    _freezeMinController = TextEditingController(
      text: tariff?.freezeMinDays.toString() ?? '1',
    );
    _freezeMaxController = TextEditingController(
      text: tariff?.freezeMaxDays.toString() ?? '30',
    );
    _visitLimitMode = tariff?.visitLimitMode ?? ClubCardLimitMode.unlimited;
    _freezeAllowed = tariff?.freezeAllowed ?? false;
    _isActive = tariff?.isActive ?? true;
    _editing = _isNew || widget.startEditing;

    for (final service
        in tariff?.services ?? const <ClubCardIncludedService>[]) {
      _services.add(
        _TariffServiceField(
          serviceId: service.serviceId,
          serviceName: service.serviceName,
          typeTitle: service.serviceTypeTitle ?? '',
          mode: service.usageLimitMode,
          visitLimit: service.visitLimit,
        ),
      );
    }
    for (final service in _services) {
      service.limitController.addListener(_markDirty);
    }
    for (final window in tariff?.schedules ?? const <ClubCardAccessWindow>[]) {
      _windows.add(
        _TariffWindowField(
          weekday: window.weekday,
          from: _parseTime(window.timeFrom),
          to: _parseTime(window.timeTo),
          isActive: window.isActive,
        ),
      );
    }
    for (final controller in _textControllers) {
      controller.addListener(_markDirty);
    }
  }

  List<TextEditingController> get _textControllers => [
    _nameController,
    _descriptionController,
    _priceController,
    _validityController,
    _visitLimitController,
    _freezeMinController,
    _freezeMaxController,
  ];

  @override
  void dispose() {
    for (final controller in _textControllers) {
      controller.dispose();
    }
    for (final service in _services) {
      service.dispose();
    }
    super.dispose();
  }

  void _markDirty() {
    if (!_dirty && _editing && mounted) {
      setState(() => _dirty = true);
    }
  }

  void _touch(VoidCallback change) {
    setState(() {
      _dirty = true;
      change();
    });
  }

  String _numberText(double value) {
    return value == value.truncateToDouble()
        ? value.toStringAsFixed(0)
        : value.toString();
  }

  TimeOfDay _parseTime(String value) {
    final minutes = ClubCardRules.parseTimeToMinutes(value) ?? 0;
    return TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60);
  }

  String _timeText(TimeOfDay value) {
    return '${value.hour.toString().padLeft(2, '0')}:'
        '${value.minute.toString().padLeft(2, '0')}';
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  String? _validate() {
    if (_nameController.text.trim().isEmpty) {
      return 'Укажите название вида карты';
    }
    if (_nameController.text.trim().length > 200) {
      return 'Название вида карты — не более 200 символов';
    }
    final price = double.tryParse(_priceController.text.trim());
    if (price == null || price < 0) return 'Укажите корректную цену';
    final validity = int.tryParse(_validityController.text.trim());
    if (validity == null || validity < 1 || validity > 3650) {
      return 'Срок действия — от 1 до 3650 дней';
    }
    if (_visitLimitMode == ClubCardLimitMode.total) {
      final limit = int.tryParse(_visitLimitController.text.trim());
      if (limit == null || limit < 1) {
        return 'Укажите общий лимит посещений';
      }
    }
    if (_freezeAllowed) {
      final minDays = int.tryParse(_freezeMinController.text.trim());
      final maxDays = int.tryParse(_freezeMaxController.text.trim());
      if (minDays == null ||
          maxDays == null ||
          minDays < 1 ||
          maxDays < minDays ||
          maxDays > 365) {
        return 'Проверьте сроки заморозки';
      }
    }
    if (_services.isEmpty) return 'Добавьте хотя бы одну услугу';
    for (final service in _services) {
      if (service.mode == ClubCardServiceLimitMode.limited) {
        final limit = int.tryParse(service.limitController.text.trim());
        if (limit == null || limit < 1) {
          return 'Укажите лимит для услуги «${service.serviceName}»';
        }
      }
    }
    if (_visitLimitMode == ClubCardLimitMode.perService &&
        !_services.any(
          (service) => service.mode == ClubCardServiceLimitMode.limited,
        )) {
      return 'В режиме «по услугам» задайте лимит хотя бы одной услуге';
    }
    if (_visitLimitMode == ClubCardLimitMode.unlimited &&
        _services.any(
          (service) => service.mode == ClubCardServiceLimitMode.limited,
        )) {
      return 'В безлимитном тарифе услуги не могут иметь лимит';
    }
    return null;
  }

  Map<String, dynamic> _buildBody() {
    final freezeAllowed = _freezeAllowed;
    final minDays = freezeAllowed
        ? int.parse(_freezeMinController.text.trim())
        : 0;
    final maxDays = freezeAllowed
        ? int.parse(_freezeMaxController.text.trim())
        : 0;
    final totalLimit = _visitLimitMode == ClubCardLimitMode.total
        ? int.parse(_visitLimitController.text.trim())
        : null;
    return {
      'name': _nameController.text.trim(),
      'description': _descriptionController.text.trim().isEmpty
          ? null
          : _descriptionController.text.trim(),
      'price': double.parse(_priceController.text.trim()),
      'validityDays': int.parse(_validityController.text.trim()),
      'visitLimitMode': _visitLimitMode,
      'visitLimit': totalLimit,
      'freezeAllowed': freezeAllowed,
      'freezeMinDays': minDays,
      'freezeMaxDays': maxDays,
      'isActive': _isActive,
      'services': [
        for (final service in _services)
          {
            'serviceId': service.serviceId,
            'usageLimitMode': service.mode,
            'visitLimit': service.mode == ClubCardServiceLimitMode.limited
                ? int.parse(service.limitController.text.trim())
                : null,
          },
      ],
      'schedules': [
        for (final window in _windows)
          {
            'weekday': window.weekday,
            'timeFrom': _timeText(window.from),
            'timeTo': _timeText(window.to),
            'isActive': window.isActive,
          },
      ],
    };
  }

  Future<void> _save() async {
    if (!_editing || _saving || !_dirty) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final validation = _validate();
    if (validation != null) {
      _showMessage(validation);
      return;
    }
    setState(() => _saving = true);
    try {
      final api = ref.read(clubCardsApiProvider);
      if (widget.tariff == null) {
        await api.createTariff(_buildBody());
      } else {
        await api.updateTariff(widget.tariff!.id, _buildBody());
      }
      if (!mounted) return;
      _showMessage('Сохранено');
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      _showMessage('Не удалось сохранить: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final permissions =
        ref.watch(myPermissionsProvider).valueOrNull ?? const <String>{};
    final canModify = _isNew
        ? permissions.contains('catalog.club_cards.create')
        : permissions.contains('catalog.club_cards.edit');
    final editing = _editing && canModify;
    final title = _isNew ? 'Новый вид карты' : widget.tariff!.name;
    final canSave = editing && !_saving && _dirty;

    return Scaffold(
      appBar: AppBar(
        title: Text(title, overflow: TextOverflow.ellipsis),
        actions: [
          if (!editing && canModify)
            IconButton(
              tooltip: 'Изменить',
              icon: const Icon(Icons.edit),
              onPressed: () => setState(() => _editing = true),
            ),
          if (editing)
            IconButton(
              tooltip: 'Сохранить',
              icon: const Icon(Icons.save),
              onPressed: canSave ? _save : null,
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            TextFormField(
              controller: _nameController,
              enabled: editing,
              maxLength: 200,
              decoration: const InputDecoration(
                labelText: 'Название',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _descriptionController,
              enabled: editing,
              maxLines: 3,
              maxLength: 4000,
              decoration: const InputDecoration(
                labelText: 'Описание',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _priceController,
                    enabled: editing,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Цена, ₽',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _validityController,
                    enabled: editing,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Срок, дней',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              isExpanded: true,
              key: ValueKey('club-card-limit-mode-$_visitLimitMode'),
              initialValue: _visitLimitMode,
              decoration: const InputDecoration(
                labelText: 'Лимит посещений',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(
                  value: ClubCardLimitMode.unlimited,
                  child: Text('Безлимит'),
                ),
                DropdownMenuItem(
                  value: ClubCardLimitMode.total,
                  child: Text('Общий лимит на карту'),
                ),
                DropdownMenuItem(
                  value: ClubCardLimitMode.perService,
                  child: Text('Лимиты по услугам'),
                ),
              ],
              onChanged: editing
                  ? (value) {
                      if (value == null) return;
                      _touch(() {
                        _visitLimitMode = value;
                        if (value == ClubCardLimitMode.unlimited) {
                          for (final service in _services) {
                            service.mode = ClubCardServiceLimitMode.unlimited;
                            service.limitController.clear();
                          }
                        } else if (value == ClubCardLimitMode.total) {
                          for (final service in _services) {
                            service.mode = ClubCardServiceLimitMode.unlimited;
                            service.limitController.clear();
                          }
                        } else {
                          _visitLimitController.clear();
                        }
                      });
                    }
                  : null,
            ),
            if (_visitLimitMode == ClubCardLimitMode.total) ...[
              const SizedBox(height: 12),
              TextFormField(
                controller: _visitLimitController,
                enabled: editing,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Количество посещений на карту',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Заморозка разрешена'),
              value: _freezeAllowed,
              onChanged: editing
                  ? (value) => _touch(() => _freezeAllowed = value)
                  : null,
            ),
            if (_freezeAllowed)
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _freezeMinController,
                      enabled: editing,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Минимум, дней',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _freezeMaxController,
                      enabled: editing,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Максимум, дней',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              )
            else
              Text(
                'Заморозка по тарифу запрещена.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Доступен для продажи'),
              value: _isActive,
              onChanged: editing
                  ? (value) => _touch(() => _isActive = value)
                  : null,
            ),
            const Divider(height: 28),
            _SectionHeader(
              title: 'Включённые услуги',
              editing: editing,
              actionLabel: 'Добавить',
              onAction: _addServices,
            ),
            if (_services.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text('Услуги не выбраны'),
              )
            else
              for (var i = 0; i < _services.length; i++)
                _buildServiceRow(i, editing),
            const Divider(height: 28),
            _SectionHeader(
              title: 'Временные окна доступа',
              editing: editing,
              actionLabel: 'Добавить окно',
              onAction: _addWindow,
            ),
            Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 8),
              child: Text(
                _windows.isEmpty
                    ? 'Окна не заданы — доступ в часы работы центра.'
                    : 'Доступ только в указанные дни и время (по центру).',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            for (var i = 0; i < _windows.length; i++)
              _buildWindowRow(i, editing),
          ],
        ),
      ),
    );
  }

  Widget _buildServiceRow(int index, bool editing) {
    final service = _services[index];
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 8, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        service.serviceName,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      if (service.typeTitle.isNotEmpty)
                        Text(
                          service.typeTitle,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                    ],
                  ),
                ),
                if (editing)
                  IconButton(
                    tooltip: 'Убрать услугу',
                    icon: const Icon(Icons.remove_circle_outline),
                    onPressed: () => _touch(() {
                      _services.removeAt(index).dispose();
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            if (_visitLimitMode == ClubCardLimitMode.unlimited)
              Text('Безлимит', style: Theme.of(context).textTheme.bodyMedium)
            else
              Row(
                children: [
                  Expanded(
                    child: DropdownButton<int>(
                      value: service.mode,
                      isExpanded: true,
                      onChanged: editing
                          ? (value) {
                              if (value == null) return;
                              _touch(() {
                                service.mode = value;
                                if (value ==
                                    ClubCardServiceLimitMode.unlimited) {
                                  service.limitController.clear();
                                }
                              });
                            }
                          : null,
                      items: const [
                        DropdownMenuItem(
                          value: ClubCardServiceLimitMode.unlimited,
                          child: Text('Безлимит'),
                        ),
                        DropdownMenuItem(
                          value: ClubCardServiceLimitMode.limited,
                          child: Text('Лимит посещений'),
                        ),
                      ],
                    ),
                  ),
                  if (service.mode == ClubCardServiceLimitMode.limited) ...[
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 110,
                      child: TextField(
                        controller: service.limitController,
                        enabled: editing,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Кол-во',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildWindowRow(int index, bool editing) {
    final window = _windows[index];
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: DropdownButton<int>(
                    value: window.weekday,
                    isExpanded: true,
                    onChanged: editing
                        ? (value) {
                            if (value == null) return;
                            _touch(() => window.weekday = value);
                          }
                        : null,
                    items: [
                      for (var day = 1; day <= 7; day++)
                        DropdownMenuItem(
                          value: day,
                          child: Text(clubCardWeekdayLabel(day)),
                        ),
                    ],
                  ),
                ),
                if (editing)
                  IconButton(
                    tooltip: 'Удалить окно',
                    icon: const Icon(Icons.remove_circle_outline),
                    onPressed: () => _touch(() {
                      _windows.removeAt(index);
                    }),
                  ),
              ],
            ),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: editing
                        ? () async {
                            final value = await showTimePicker(
                              context: context,
                              initialTime: window.from,
                            );
                            if (value != null) {
                              _touch(() => window.from = value);
                            }
                          }
                        : null,
                    icon: const Icon(Icons.schedule),
                    label: Text(_timeText(window.from)),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8),
                  child: Text('—'),
                ),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: editing
                        ? () async {
                            final value = await showTimePicker(
                              context: context,
                              initialTime: window.to,
                            );
                            if (value != null) {
                              _touch(() => window.to = value);
                            }
                          }
                        : null,
                    icon: const Icon(Icons.schedule),
                    label: Text(_timeText(window.to)),
                  ),
                ),
              ],
            ),
            SwitchListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: const Text('Окно активно'),
              value: window.isActive,
              onChanged: editing
                  ? (value) => _touch(() => window.isActive = value)
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _addServices() async {
    final selected = await showDialog<List<Service>>(
      context: context,
      builder: (context) => _ServicePickerDialog(
        excludeIds: _services.map((service) => service.serviceId).toSet(),
      ),
    );
    if (selected == null || selected.isEmpty) return;
    _touch(() {
      for (final service in selected) {
        final field = _TariffServiceField(
          serviceId: service.id,
          serviceName: service.name,
          typeTitle: service.serviceTypeTitle,
          mode: ClubCardServiceLimitMode.unlimited,
        );
        field.limitController.addListener(_markDirty);
        _services.add(field);
      }
    });
  }

  void _addWindow() {
    _touch(() {
      _windows.add(
        _TariffWindowField(
          weekday: 1,
          from: TimeOfDay(hour: 9, minute: 0),
          to: TimeOfDay(hour: 18, minute: 0),
          isActive: true,
        ),
      );
    });
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.editing,
    required this.actionLabel,
    required this.onAction,
  });

  final String title;
  final bool editing;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(title, style: Theme.of(context).textTheme.titleMedium),
        ),
        if (editing)
          TextButton.icon(
            onPressed: onAction,
            icon: const Icon(Icons.add),
            label: Text(actionLabel),
          ),
      ],
    );
  }
}

class _TariffServiceField {
  _TariffServiceField({
    required this.serviceId,
    required this.serviceName,
    required this.typeTitle,
    required this.mode,
    int? visitLimit,
  }) : limitController = TextEditingController(
         text: visitLimit?.toString() ?? '',
       );

  final String serviceId;
  final String serviceName;
  final String typeTitle;
  int mode;
  final TextEditingController limitController;

  void dispose() {
    limitController.dispose();
  }
}

class _TariffWindowField {
  _TariffWindowField({
    required this.weekday,
    required this.from,
    required this.to,
    required this.isActive,
  });

  int weekday;
  TimeOfDay from;
  TimeOfDay to;
  bool isActive;
}

class _ServicePickerDialog extends ConsumerStatefulWidget {
  const _ServicePickerDialog({required this.excludeIds});

  final Set<String> excludeIds;

  @override
  ConsumerState<_ServicePickerDialog> createState() =>
      _ServicePickerDialogState();
}

class _ServicePickerDialogState extends ConsumerState<_ServicePickerDialog> {
  final TextEditingController _searchController = TextEditingController();
  final Set<String> _selectedIds = {};
  List<Service> _services = const [];

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(serviceCatalogProvider(false));
    return AlertDialog(
      title: const Text('Выбор услуг'),
      content: SizedBox(
        width: 520,
        height: 460,
        child: async.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) =>
              Center(child: Text('Не удалось загрузить услуги: $error')),
          data: (services) {
            _services =
                [
                  for (final service in services)
                    if (!widget.excludeIds.contains(service.id)) service,
                ]..sort((a, b) {
                  final typeCompare = a.serviceTypeTitle.compareTo(
                    b.serviceTypeTitle,
                  );
                  return typeCompare != 0
                      ? typeCompare
                      : a.name.compareTo(b.name);
                });
            final query = _searchController.text.trim().toLowerCase();
            final filtered = _services.where((service) {
              if (query.isEmpty) return true;
              return service.name.toLowerCase().contains(query) ||
                  service.serviceTypeTitle.toLowerCase().contains(query);
            }).toList();
            return Column(
              children: [
                TextField(
                  controller: _searchController,
                  autofocus: false,
                  decoration: const InputDecoration(
                    hintText: 'Поиск услуги',
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: filtered.isEmpty
                      ? const Center(child: Text('Услуги не найдены'))
                      : ListView.builder(
                          itemCount: filtered.length,
                          itemBuilder: (context, index) {
                            final service = filtered[index];
                            return CheckboxListTile(
                              value: _selectedIds.contains(service.id),
                              title: Text(service.name),
                              subtitle: Text(service.serviceTypeTitle),
                              dense: true,
                              controlAffinity: ListTileControlAffinity.leading,
                              onChanged: (value) {
                                setState(() {
                                  if (value == true) {
                                    _selectedIds.add(service.id);
                                  } else {
                                    _selectedIds.remove(service.id);
                                  }
                                });
                              },
                            );
                          },
                        ),
                ),
              ],
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Отмена'),
        ),
        FilledButton(
          onPressed: () {
            final result = [
              for (final service in _services)
                if (_selectedIds.contains(service.id)) service,
            ];
            Navigator.pop(context, result);
          },
          child: Text('Добавить (${_selectedIds.length})'),
        ),
      ],
    );
  }
}
