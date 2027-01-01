import 'package:fitman_app/modules/club_cards/providers/club_card_providers.dart';
import 'package:fitman_app/modules/groups/providers/group_providers.dart';
import 'package:fitman_app/modules/groups/widgets/analytic/analytic_group_mailing_dialog.dart';
import 'analytic_group_campaigns_screen.dart';
import 'package:fitman_app/modules/users/screens/assign_clients_screen.dart';
import 'package:fitman_app/screens/shared/profile_screen.dart';
import 'package:fitman_app/services/api_service.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:fitman_common/modules/groups/analytic_group.model.dart';
import 'package:fitman_common/modules/groups/group_condition.model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

Future<void> _openClientCard(BuildContext context, User client) {
  return Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => ProfileScreen(user: client)));
}

class AnalyticGroupEditScreen extends ConsumerStatefulWidget {
  final String? groupId;
  const AnalyticGroupEditScreen({super.key, this.groupId});

  @override
  ConsumerState<AnalyticGroupEditScreen> createState() =>
      _AnalyticGroupEditScreenState();
}

class _AnalyticGroupEditScreenState
    extends ConsumerState<AnalyticGroupEditScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();

  late final String? _groupId;
  AnalyticGroupType? _selectedType;
  bool _isAutoUpdate = false;
  bool _isArchived = false;
  bool _isLoading = false;
  bool _isSaving = false;
  List<GroupCondition> _conditions = [];
  List<String> _clientIds = [];
  String _conditionLogic = 'all';
  AnalyticGroup? _initialGroup;

  @override
  void initState() {
    super.initState();
    _groupId = widget.groupId;
    if (_groupId != null) {
      _loadGroupData();
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _loadGroupData() async {
    setState(() => _isLoading = true);
    try {
      final group = await ApiService.getAnalyticGroupById(_groupId!);
      if (!mounted) return;
      setState(() {
        _initialGroup = group;
        _nameController.text = group.name;
        _descriptionController.text = group.description ?? '';
        _selectedType = group.type;
        _isAutoUpdate = group.isAutoUpdate;
        _conditions = List.from(group.conditions);
        _conditionLogic = group.conditionLogic;
        _clientIds = List.from(group.clientIds);
        _isArchived = group.archivedAt != null;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось загрузить группу: $e')),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _saveForm() async {
    if (_isSaving || !_formKey.currentState!.validate()) return;
    final selectedType = _selectedType;
    if (selectedType == null) return;

    if (_isAutoUpdate) {
      if (_conditions.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Добавьте хотя бы одно условие для автообновления'),
          ),
        );
        return;
      }
    }

    final description = _descriptionController.text.trim();
    final newGroup = AnalyticGroup(
      id: _groupId,
      name: _nameController.text.trim(),
      description: description.isEmpty ? null : description,
      type: selectedType,
      isAutoUpdate: _isAutoUpdate,
      conditions: _isAutoUpdate ? List.from(_conditions) : const [],
      conditionLogic: _conditionLogic,
      clientIds: _isAutoUpdate ? const [] : List.from(_clientIds),
      lastUpdatedAt: _initialGroup?.lastUpdatedAt,
      metadata: _initialGroup?.metadata,
      archivedAt: _isArchived
          ? (_initialGroup?.archivedAt ?? DateTime.now())
          : null,
    );

    setState(() => _isSaving = true);
    try {
      if (_groupId == null) {
        await ApiService.createAnalyticGroup(newGroup);
      } else {
        await ApiService.updateAnalyticGroup(newGroup);
      }
      ref.invalidate(analyticGroupsProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Группа сохранена')));
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Ошибка сохранения группы: $e')));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  String _analyticGroupTypeToString(AnalyticGroupType type) {
    switch (type) {
      case AnalyticGroupType.corporate:
        return 'Корпоративная';
      case AnalyticGroupType.demographic:
        return 'Демографическая';
      case AnalyticGroupType.financial:
        return 'Финансовая';
      case AnalyticGroupType.behavioral:
        return 'Поведенческая';
      case AnalyticGroupType.custom:
        return 'Произвольная';
    }
  }

  List<DropdownMenuItem<String>> _operatorsForField(String field) {
    switch (field) {
      case 'age':
      case 'last_visit_date':
      case 'visits_count':
        return const [
          DropdownMenuItem(value: 'equals', child: Text('=')),
          DropdownMenuItem(value: 'greater_than', child: Text('>')),
          DropdownMenuItem(value: 'less_than', child: Text('<')),
        ];
      case 'gender':
      case 'payment_status':
      case 'partner_company':
        return const [DropdownMenuItem(value: 'equals', child: Text('='))];
      default:
        return const [
          DropdownMenuItem(value: 'equals', child: Text('=')),
          DropdownMenuItem(value: 'contains', child: Text('содержит')),
        ];
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.groupId == null
              ? 'Новая аналитическая группа'
              : 'Редактировать группу',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Сохранить',
            onPressed: _isSaving ? null : _saveForm,
            icon: _isSaving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.save),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: _nameController,
                      decoration: const InputDecoration(
                        labelText: 'Название группы',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Пожалуйста, введите название';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _descriptionController,
                      decoration: const InputDecoration(
                        labelText: 'Описание',
                        border: OutlineInputBorder(),
                      ),
                      maxLines: 3,
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<AnalyticGroupType>(
                      isExpanded: true,
                      initialValue: _selectedType,
                      decoration: const InputDecoration(
                        labelText: 'Тип группы',
                        border: OutlineInputBorder(),
                      ),
                      items: AnalyticGroupType.values.map((type) {
                        return DropdownMenuItem(
                          value: type,
                          child: Text(_analyticGroupTypeToString(type)),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value == null) return;
                        setState(() {
                          _selectedType = value;
                          _isAutoUpdate = value != AnalyticGroupType.custom;
                        });
                      },
                      validator: (value) => value == null
                          ? 'Пожалуйста, выберите тип группы'
                          : null,
                    ),
                    if (_selectedType != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          _selectedType == AnalyticGroupType.custom
                              ? 'Произвольная группа — ручной состав: выберите '
                                    'клиентов в списке ниже. Условия и '
                                    'автообновление для неё не используются.'
                              : _isAutoUpdate
                              ? 'Состав подбирается автоматически по условиям ниже.'
                              : 'Ручной состав: выберите клиентов в списке ниже.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    const SizedBox(height: 4),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Автоматическое обновление'),
                      subtitle: const Text(
                        'Состав пересчитывается по условиям',
                      ),
                      value: _isAutoUpdate,
                      onChanged: _selectedType == AnalyticGroupType.custom
                          ? null
                          : (value) {
                              setState(() => _isAutoUpdate = value);
                            },
                    ),
                    if (_groupId != null)
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('В архиве'),
                        value: _isArchived,
                        onChanged: (value) {
                          setState(() => _isArchived = value);
                        },
                      ),
                    if (_isAutoUpdate) ..._buildConditionsSection(theme),
                    if (!_isAutoUpdate) _buildMembersSection(theme),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
    );
  }

  List<Widget> _buildConditionsSection(ThemeData theme) {
    return [
      const Divider(),
      Text(
        'Условия автоматического обновления',
        style: theme.textTheme.titleMedium,
      ),
      const SizedBox(height: 4),
      Text(
        'Выберите, как объединять условия. Нужен хотя бы один подходящий '
        'клиент.',
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
      const SizedBox(height: 8),
      DropdownButtonFormField<String>(
        key: ValueKey('condition-logic-$_conditionLogic'),
        initialValue: _conditionLogic,
        isExpanded: true,
        decoration: const InputDecoration(
          labelText: 'Объединение условий',
          border: OutlineInputBorder(),
        ),
        items: const [
          DropdownMenuItem(value: 'all', child: Text('Все условия (И)')),
          DropdownMenuItem(value: 'any', child: Text('Любое условие (ИЛИ)')),
        ],
        onChanged: (value) {
          if (value == null) return;
          setState(() => _conditionLogic = value);
        },
      ),
      const SizedBox(height: 8),
      for (var i = 0; i < _conditions.length; i++) _buildConditionRow(i),
      Align(
        alignment: Alignment.centerRight,
        child: TextButton.icon(
          icon: const Icon(Icons.add),
          label: const Text('Добавить условие'),
          onPressed: () {
            setState(() {
              _conditions.add(
                const GroupCondition(
                  field: 'age',
                  operator: 'equals',
                  value: '',
                ),
              );
            });
          },
        ),
      ),
    ];
  }

  Widget _buildConditionRow(int index) {
    final condition = _conditions[index];
    final operatorItems = _operatorsForField(condition.field);
    final fieldDropdown = DropdownButtonFormField<String>(
      key: ValueKey('condition-field-$index'),
      isExpanded: true,
      initialValue: condition.field.isEmpty ? null : condition.field,
      decoration: const InputDecoration(labelText: 'Поле'),
      items: const [
        DropdownMenuItem(value: 'age', child: Text('Возраст')),
        DropdownMenuItem(value: 'gender', child: Text('Пол')),
        DropdownMenuItem(
          value: 'subscription_type',
          child: Text('Тип абонемента'),
        ),
        DropdownMenuItem(
          value: 'last_visit_date',
          child: Text('Дата посл. визита'),
        ),
        DropdownMenuItem(value: 'payment_status', child: Text('Статус оплаты')),
        DropdownMenuItem(
          value: 'partner_company',
          child: Text('Компания-партнёр'),
        ),
        DropdownMenuItem(
          value: 'visits_count',
          child: Text('Посещений за период'),
        ),
      ],
      onChanged: (value) {
        if (value == null) return;
        setState(() {
          final newOperator = _operatorsForField(value).first.value!;
          _conditions[index] = _conditions[index].copyWith(
            field: value,
            value: '',
            operator: newOperator,
          );
        });
      },
      validator: (value) {
        if (value == null || value.isEmpty) return 'Выберите поле';
        return null;
      },
    );
    final operatorDropdown = DropdownButtonFormField<String>(
      key: ValueKey('condition-operator-$index-${condition.field}'),
      isExpanded: true,
      initialValue: condition.operator,
      decoration: const InputDecoration(labelText: 'Оператор'),
      items: operatorItems,
      onChanged: (value) {
        if (value == null) return;
        setState(() {
          _conditions[index] = _conditions[index].copyWith(operator: value);
        });
      },
    );
    final valueWidget = _buildValueWidget(condition, index);
    final removeButton = IconButton(
      tooltip: 'Удалить условие',
      icon: const Icon(Icons.remove_circle_outline, color: Colors.red),
      onPressed: () => setState(() => _conditions.removeAt(index)),
    );

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < 520) {
              return Column(
                children: [
                  Row(
                    children: [
                      Expanded(child: fieldDropdown),
                      const SizedBox(width: 8),
                      Expanded(child: operatorDropdown),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(child: valueWidget),
                      removeButton,
                    ],
                  ),
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 2, child: fieldDropdown),
                const SizedBox(width: 8),
                Expanded(flex: 2, child: operatorDropdown),
                const SizedBox(width: 8),
                Expanded(flex: 3, child: valueWidget),
                removeButton,
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildValueWidget(GroupCondition condition, int index) {
    switch (condition.field) {
      case 'gender':
        return DropdownButtonFormField<String>(
          key: ValueKey('condition-value-$index-gender'),
          isExpanded: true,
          initialValue: condition.value.isEmpty ? null : condition.value,
          decoration: const InputDecoration(labelText: 'Значение'),
          items: const [
            DropdownMenuItem(value: 'мужской', child: Text('Мужской')),
            DropdownMenuItem(value: 'женский', child: Text('Женский')),
          ],
          onChanged: (value) {
            if (value == null) return;
            setState(() {
              _conditions[index] = _conditions[index].copyWith(value: value);
            });
          },
          validator: (value) =>
              value == null || value.isEmpty ? 'Выберите значение' : null,
        );
      case 'subscription_type':
        final tariffsAsync = ref.watch(clubCardTariffsProvider(false));
        if (tariffsAsync.isLoading && !tariffsAsync.hasValue) {
          return const LinearProgressIndicator();
        }
        final names =
            (tariffsAsync.valueOrNull ?? const [])
                .map((tariff) => tariff.name)
                .where((name) => name.isNotEmpty)
                .toSet()
                .toList()
              ..sort();
        if (condition.value.isNotEmpty && !names.contains(condition.value)) {
          names.add(condition.value);
        }
        if (names.isEmpty) {
          return TextFormField(
            key: ValueKey('condition-value-$index-subscription'),
            initialValue: condition.value,
            decoration: const InputDecoration(labelText: 'Значение'),
            onChanged: (value) {
              _conditions[index] = _conditions[index].copyWith(value: value);
            },
          );
        }
        return DropdownButtonFormField<String>(
          key: ValueKey('condition-value-$index-subscription'),
          isExpanded: true,
          initialValue: condition.value.isEmpty ? null : condition.value,
          decoration: const InputDecoration(labelText: 'Значение'),
          items: names
              .map((name) => DropdownMenuItem(value: name, child: Text(name)))
              .toList(),
          onChanged: (value) {
            if (value == null) return;
            setState(() {
              _conditions[index] = _conditions[index].copyWith(value: value);
            });
          },
          validator: (value) =>
              value == null || value.isEmpty ? 'Выберите значение' : null,
        );
      case 'last_visit_date':
        final picked = DateTime.tryParse(condition.value);
        return InkWell(
          onTap: () async {
            final now = DateTime.now();
            final pickedDate = await showDatePicker(
              context: context,
              initialDate: picked ?? now,
              firstDate: DateTime(2000),
              lastDate: DateTime(2100),
            );
            if (pickedDate != null) {
              setState(() {
                _conditions[index] = _conditions[index].copyWith(
                  value: pickedDate.toIso8601String().substring(0, 10),
                );
              });
            }
          },
          child: InputDecorator(
            decoration: const InputDecoration(labelText: 'Значение'),
            child: Text(
              picked == null
                  ? 'Выберите дату'
                  : DateFormat('dd.MM.yyyy').format(picked),
            ),
          ),
        );
      case 'payment_status':
        return DropdownButtonFormField<String>(
          key: ValueKey('condition-value-$index-payment'),
          isExpanded: true,
          initialValue: condition.value.isEmpty ? null : condition.value,
          decoration: const InputDecoration(labelText: 'Значение'),
          items: const [
            DropdownMenuItem(value: 'debt', child: Text('Есть задолженность')),
            DropdownMenuItem(
              value: 'paid',
              child: Text('Оплачено, задолженности нет'),
            ),
            DropdownMenuItem(value: 'none', child: Text('Нет оплат')),
          ],
          onChanged: (value) {
            if (value == null) return;
            setState(() {
              _conditions[index] = _conditions[index].copyWith(value: value);
            });
          },
          validator: (value) =>
              value == null || value.isEmpty ? 'Выберите значение' : null,
        );
      case 'partner_company':
        final companiesAsync = ref.watch(partnerCompaniesProvider(false));
        if (companiesAsync.isLoading && !companiesAsync.hasValue) {
          return const LinearProgressIndicator();
        }
        final companies =
            companiesAsync.valueOrNull ?? const <PartnerCompany>[];
        final items = <DropdownMenuItem<String>>[
          const DropdownMenuItem(
            value: 'any',
            child: Text('Любая компания-партнёр'),
          ),
          for (final company in companies)
            DropdownMenuItem(value: company.id!, child: Text(company.name)),
        ];
        final selected = condition.value.isEmpty ? null : condition.value;
        if (selected != null && !items.any((item) => item.value == selected)) {
          items.add(
            DropdownMenuItem(
              value: selected,
              child: const Text('Компания недоступна'),
            ),
          );
        }
        return DropdownButtonFormField<String>(
          key: ValueKey('condition-value-$index-partner'),
          isExpanded: true,
          initialValue: selected,
          decoration: const InputDecoration(labelText: 'Значение'),
          items: items,
          onChanged: (value) {
            if (value == null) return;
            setState(() {
              _conditions[index] = _conditions[index].copyWith(value: value);
            });
          },
          validator: (value) =>
              value == null || value.isEmpty ? 'Выберите компанию' : null,
        );
      case 'visits_count':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              key: ValueKey('condition-value-$index-visits'),
              initialValue: condition.value,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Посещений'),
              onChanged: (value) {
                _conditions[index] = _conditions[index].copyWith(value: value);
              },
              validator: (value) {
                final parsed = int.tryParse(value?.trim() ?? '');
                if (parsed == null || parsed < 0) {
                  return 'Укажите целое число';
                }
                return null;
              },
            ),
            const SizedBox(height: 6),
            TextFormField(
              key: ValueKey('condition-period-$index'),
              initialValue: condition.periodDays.toString(),
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'За последние, дней',
              ),
              onChanged: (value) {
                final parsed = int.tryParse(value.trim());
                if (parsed != null) {
                  _conditions[index] = _conditions[index].copyWith(
                    periodDays: parsed,
                  );
                }
              },
              validator: (value) {
                final parsed = int.tryParse(value?.trim() ?? '');
                if (parsed == null || parsed < 1 || parsed > 3650) {
                  return 'От 1 до 3650 дней';
                }
                return null;
              },
            ),
          ],
        );
      default:
        return TextFormField(
          key: ValueKey('condition-value-$index-${condition.field}'),
          initialValue: condition.value,
          keyboardType: condition.field == 'age'
              ? TextInputType.number
              : TextInputType.text,
          decoration: const InputDecoration(labelText: 'Значение'),
          onChanged: (value) {
            _conditions[index] = _conditions[index].copyWith(value: value);
          },
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Укажите значение';
            }
            if (condition.field == 'age' &&
                int.tryParse(value.trim()) == null) {
              return 'Укажите целое число';
            }
            return null;
          },
        );
    }
  }

  Widget _buildMembersSection(ThemeData theme) {
    final clientsAsync = ref.watch(allClientsProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(),
        Text('Участники группы', style: theme.textTheme.titleMedium),
        const SizedBox(height: 4),
        Text(
          'Ручной состав: отметьте клиентов, которые входят в группу.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 8),
        clientsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stack) =>
              Text('Не удалось загрузить клиентов: $error'),
          data: (clients) {
            final selected = clients
                .where((client) => _clientIds.contains(client.id))
                .toList();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (selected.isEmpty)
                  const Text('Клиенты не выбраны')
                else
                  Card(
                    margin: EdgeInsets.zero,
                    child: ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: selected.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final client = selected[index];
                        return ListTile(
                          contentPadding: const EdgeInsets.only(left: 8),
                          dense: true,
                          onTap: () => _openClientCard(context, client),
                          title: Text(client.fullName),
                          subtitle: client.phone == null
                              ? null
                              : Text(client.phone!),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: 'Карточка клиента',
                                visualDensity: VisualDensity.compact,
                                icon: const Icon(Icons.search, size: 20),
                                onPressed: () =>
                                    _openClientCard(context, client),
                              ),
                              IconButton(
                                tooltip: 'Убрать из группы',
                                visualDensity: VisualDensity.compact,
                                icon: const Icon(
                                  Icons.remove_circle_outline,
                                  size: 20,
                                ),
                                onPressed: () {
                                  setState(() => _clientIds.remove(client.id));
                                },
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () => _pickClients(clients),
                  icon: const Icon(Icons.group_add_outlined),
                  label: Text(
                    selected.isEmpty
                        ? 'Выбрать клиентов'
                        : 'Изменить состав (${selected.length})',
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  Future<void> _pickClients(List<User> clients) async {
    final result = await showModalBottomSheet<Set<String>>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _AnalyticClientPickerSheet(
        clients: clients,
        initialSelected: _clientIds.toSet(),
      ),
    );
    if (result == null || !mounted) return;
    setState(() => _clientIds = result.toList());
  }
}

class _AnalyticClientPickerSheet extends StatefulWidget {
  const _AnalyticClientPickerSheet({
    required this.clients,
    required this.initialSelected,
  });

  final List<User> clients;
  final Set<String> initialSelected;

  @override
  State<_AnalyticClientPickerSheet> createState() =>
      _AnalyticClientPickerSheetState();
}

class _AnalyticClientPickerSheetState
    extends State<_AnalyticClientPickerSheet> {
  final _searchController = TextEditingController();
  late final Set<String> _selected;

  @override
  void initState() {
    super.initState();
    _selected = Set.from(widget.initialSelected);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.trim().toLowerCase();
    final filtered = widget.clients.where((client) {
      if (query.isEmpty) return true;
      return [
        client.fullName,
        client.phone ?? '',
        client.email ?? '',
      ].join(' ').toLowerCase().contains(query);
    }).toList();

    return SafeArea(
      child: FractionallySizedBox(
        heightFactor: 0.86,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Участники группы',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _searchController,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  isDense: true,
                  hintText: 'Поиск клиента',
                  prefixIcon: Icon(Icons.search),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: filtered.isEmpty
                    ? const Center(child: Text('Клиенты не найдены'))
                    : ListView.builder(
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final client = filtered[index];
                          return CheckboxListTile(
                            value: _selected.contains(client.id),
                            onChanged: (value) {
                              setState(() {
                                if (value == true) {
                                  _selected.add(client.id);
                                } else {
                                  _selected.remove(client.id);
                                }
                              });
                            },
                            title: Text(client.fullName),
                            subtitle: client.phone == null
                                ? null
                                : Text(client.phone!),
                            controlAffinity: ListTileControlAffinity.leading,
                            contentPadding: EdgeInsets.zero,
                            dense: true,
                          );
                        },
                      ),
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(_selected),
                child: Text('Применить (${_selected.length})'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Карточка просмотра аналитической группы.
class AnalyticGroupViewScreen extends ConsumerStatefulWidget {
  const AnalyticGroupViewScreen({super.key, required this.groupId});

  final String groupId;

  @override
  ConsumerState<AnalyticGroupViewScreen> createState() =>
      _AnalyticGroupViewScreenState();
}

class _AnalyticGroupViewScreenState
    extends ConsumerState<AnalyticGroupViewScreen> {
  AnalyticGroup? _group;
  String? _error;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadGroup();
  }

  Future<void> _loadGroup() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final group = await ApiService.getAnalyticGroupById(widget.groupId);
      if (!mounted) return;
      setState(() => _group = group);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _openEdit() async {
    final group = _group;
    if (group == null) return;
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AnalyticGroupEditScreen(groupId: group.id),
      ),
    );
    if (changed == true && mounted) {
      await _loadGroup();
    }
  }

  @override
  Widget build(BuildContext context) {
    final group = _group;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          group?.name ?? 'Аналитическая группа',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
        actions: [
          if (group != null && group.archivedAt == null && group.id != null)
            IconButton(
              tooltip: 'Рассылка участникам',
              icon: const Icon(Icons.campaign_outlined),
              onPressed: () =>
                  showAnalyticGroupMailingDialog(context, ref, group),
            ),
          if (group != null)
            IconButton(
              tooltip: 'Редактировать',
              icon: const Icon(Icons.edit_outlined),
              onPressed: _openEdit,
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Не удалось загрузить группу: $_error',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: _loadGroup,
                      child: const Text('Повторить'),
                    ),
                  ],
                ),
              ),
            )
          : _buildContent(group!),
    );
  }

  Widget _buildContent(AnalyticGroup group) {
    final theme = Theme.of(context);
    final clientsAsync = ref.watch(allClientsProvider);
    final partnerNames = {
      for (final company
          in ref.watch(partnerCompaniesProvider(false)).valueOrNull ??
              const <PartnerCompany>[])
        if (company.id != null) company.id!: company.name,
    };
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            group.name,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          if (group.description != null && group.description!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(group.description!, style: theme.textTheme.bodyMedium),
          ],
          if (group.type == AnalyticGroupType.custom) ...[
            const SizedBox(height: 6),
            Text(
              'Произвольная группа — ручной состав: клиенты добавляются '
              'вручную, условия и автообновление не используются.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: 12),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  _buildDetailRow(
                    'Тип',
                    _analyticGroupTypeToString(group.type),
                  ),
                  _buildDetailRow(
                    'Автообновление',
                    group.isAutoUpdate ? 'Да' : 'Нет',
                  ),
                  _buildDetailRow('Участников', '${group.clientIds.length}'),
                  if (group.lastUpdatedAt != null)
                    _buildDetailRow(
                      'Последнее обновление',
                      DateFormat(
                        'dd.MM.yyyy HH:mm',
                      ).format(group.lastUpdatedAt!),
                    ),
                  if (group.archivedAt != null)
                    _buildDetailRow(
                      'В архиве с',
                      DateFormat('dd.MM.yyyy HH:mm').format(group.archivedAt!),
                    ),
                ],
              ),
            ),
          ),
          if (group.isAutoUpdate) ...[
            const SizedBox(height: 16),
            Text('Условия', style: theme.textTheme.titleMedium),
            const SizedBox(height: 6),
            if (group.conditions.isEmpty)
              const Text('Условия не заданы')
            else
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Text(
                          group.conditionLogic == 'any'
                              ? 'Условия объединены по «ИЛИ»'
                              : 'Условия объединены по «И»',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      for (final condition in group.conditions)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 3),
                          child: Text(
                            '• ${_conditionText(condition, partnerNames)}',
                          ),
                        ),
                    ],
                  ),
                ),
              ),
          ],
          if (group.id != null) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Text('Рассылки', style: theme.textTheme.titleMedium),
                ),
                TextButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => AnalyticGroupCampaignsScreen(
                        groupId: group.id!,
                        groupName: group.name,
                      ),
                    ),
                  ),
                  icon: const Icon(Icons.campaign_outlined, size: 18),
                  label: const Text('Кампании и статистика'),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ref
                .watch(analyticGroupMailingsProvider(group.id!))
                .when(
                  loading: () => const Text('Загрузка рассылок...'),
                  error: (error, stack) =>
                      Text('Не удалось загрузить рассылки: $error'),
                  data: (mailings) {
                    if (mailings.isEmpty) {
                      return const Text('Рассылок ещё не было');
                    }
                    return Card(
                      margin: EdgeInsets.zero,
                      child: ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: mailings.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final mailing = mailings[index];
                          final date = mailing.createdAt == null
                              ? ''
                              : DateFormat(
                                  'dd.MM.yyyy HH:mm',
                                ).format(mailing.createdAt!.toLocal());
                          return ListTile(
                            dense: true,
                            title: Text(mailing.title),
                            subtitle: Text(
                              [
                                if (date.isNotEmpty) date,
                                'получателей: ${mailing.recipientsCount}',
                                mailing.body,
                              ].join(' · '),
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
          ],
          const SizedBox(height: 16),
          Text('Состав группы', style: theme.textTheme.titleMedium),
          const SizedBox(height: 6),
          clientsAsync.when(
            loading: () => const Text('Загрузка участников...'),
            error: (error, stack) => Text(
              'Не удалось загрузить имена участников '
              '(в группе ${group.clientIds.length})',
            ),
            data: (clients) {
              final byId = {for (final client in clients) client.id: client};
              if (group.clientIds.isEmpty) {
                return const Text('Участников нет');
              }
              return Card(
                margin: EdgeInsets.zero,
                child: ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: group.clientIds.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final id = group.clientIds[index];
                    final client = byId[id];
                    return ListTile(
                      contentPadding: const EdgeInsets.only(left: 8),
                      dense: true,
                      title: Text(client?.fullName ?? id),
                      subtitle: client?.phone == null
                          ? null
                          : Text(client!.phone!),
                      trailing: IconButton(
                        tooltip: 'Карточка клиента',
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.search, size: 20),
                        onPressed: client == null
                            ? () => _openClientCardById(id)
                            : () => _openClientCard(context, client),
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 150,
            child: Text(
              '$label:',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  Future<void> _openClientCardById(String id) async {
    try {
      final client = await ApiService.getUserById(id);
      if (!mounted) return;
      await _openClientCard(context, client);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось открыть карточку клиента: $error')),
      );
    }
  }

  String _analyticGroupTypeToString(AnalyticGroupType type) {
    switch (type) {
      case AnalyticGroupType.corporate:
        return 'Корпоративная';
      case AnalyticGroupType.demographic:
        return 'Демографическая';
      case AnalyticGroupType.financial:
        return 'Финансовая';
      case AnalyticGroupType.behavioral:
        return 'Поведенческая';
      case AnalyticGroupType.custom:
        return 'Произвольная';
    }
  }

  String _conditionText(
    GroupCondition condition,
    Map<String, String> partnerNames,
  ) {
    final field =
        const {
          'age': 'Возраст',
          'gender': 'Пол',
          'subscription_type': 'Тип абонемента',
          'last_visit_date': 'Дата последнего визита',
          'payment_status': 'Статус оплаты',
          'partner_company': 'Компания-партнёр',
          'visits_count': 'Посещений за период',
        }[condition.field] ??
        condition.field;
    final operator =
        const {
          'equals': '=',
          'greater_than': '>',
          'less_than': '<',
          'contains': 'содержит',
        }[condition.operator] ??
        condition.operator;
    var value = condition.value;
    if (condition.field == 'last_visit_date') {
      final date = DateTime.tryParse(condition.value);
      if (date != null) value = DateFormat('dd.MM.yyyy').format(date);
    }
    if (condition.field == 'payment_status') {
      value =
          const {
            'debt': 'есть задолженность',
            'paid': 'оплачено, задолженности нет',
            'none': 'нет оплат',
          }[condition.value] ??
          condition.value;
    }
    if (condition.field == 'visits_count') {
      value = '${condition.value} за ${condition.periodDays} дн.';
    }
    if (condition.field == 'partner_company') {
      value = condition.value == 'any'
          ? 'любая компания-партнёр'
          : partnerNames[condition.value] ?? condition.value;
    }
    return '$field $operator $value';
  }
}
