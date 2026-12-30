import 'package:fitman_app/modules/groups/providers/group_providers.dart';
import 'package:fitman_app/modules/groups/screens/analytic/corporate_bookings_screen.dart';
import 'package:fitman_app/modules/users/screens/assign_clients_screen.dart';
import 'package:fitman_app/services/api_service.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

/// Справочник компаний-партнёров и их клиентов.
class PartnerCompaniesScreen extends ConsumerWidget {
  const PartnerCompaniesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final companiesAsync = ref.watch(partnerCompaniesProvider(false));
    return Scaffold(
      appBar: AppBar(title: const Text('Компании-партнёры')),
      body: companiesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'Не удалось загрузить компании: $error',
              textAlign: TextAlign.center,
            ),
          ),
        ),
        data: (companies) {
          if (companies.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Компаний-партнёров пока нет. Добавьте компанию и '
                  'закрепите за ней клиентов.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.only(bottom: 88),
            itemCount: companies.length,
            itemBuilder: (context, index) {
              final company = companies[index];
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                child: ListTile(
                  title: Text(company.name),
                  subtitle: Text(
                    [
                      if (company.description != null &&
                          company.description!.isNotEmpty)
                        company.description!,
                      if (company.contractNumber != null &&
                          company.contractNumber!.isNotEmpty)
                        'Договор: ${company.contractNumber}',
                      'Клиентов: ${company.clientCount}',
                    ].join('\n'),
                  ),
                  isThreeLine:
                      company.description != null &&
                      company.description!.isNotEmpty,
                  onTap: () => _openEdit(context, ref, company),
                  trailing: PopupMenuButton<String>(
                    tooltip: 'Действия',
                    onSelected: (value) async {
                      if (value == 'edit') {
                        await _openEdit(context, ref, company);
                      } else if (value == 'bookings') {
                        await _openBookings(context, company);
                      } else if (value == 'archive') {
                        await _archive(context, ref, company);
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'edit', child: Text('Изменить')),
                      PopupMenuItem(
                        value: 'bookings',
                        child: Text('Брони слотов'),
                      ),
                      PopupMenuItem(
                        value: 'archive',
                        child: Text(
                          'Архивировать',
                          style: TextStyle(color: Colors.red),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'partner_companies_fab',
        onPressed: () => _openEdit(context, ref, null),
        child: const Icon(Icons.add),
      ),
    );
  }

  Future<void> _openEdit(
    BuildContext context,
    WidgetRef ref,
    PartnerCompany? company,
  ) async {
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _PartnerCompanyFormDialog(company: company),
    );
    if (saved == true) {
      ref.invalidate(partnerCompaniesProvider(false));
    }
  }

  Future<void> _archive(
    BuildContext context,
    WidgetRef ref,
    PartnerCompany company,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Архивировать компанию?'),
        content: Text(
          'Компания «${company.name}» перестанет быть доступна в условиях '
          'аналитических групп.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Отмена'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Архивировать'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ApiService.archivePartnerCompany(company.id!);
      ref.invalidate(partnerCompaniesProvider(false));
      messenger.showSnackBar(
        const SnackBar(content: Text('Компания-партнёр архивирована')),
      );
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text('Не удалось архивировать компанию: $error')),
      );
    }
  }

  Future<void> _openBookings(
    BuildContext context,
    PartnerCompany company,
  ) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CorporateBookingsScreen(company: company),
      ),
    );
  }
}

class _PartnerCompanyFormDialog extends ConsumerStatefulWidget {
  const _PartnerCompanyFormDialog({this.company});

  final PartnerCompany? company;

  @override
  ConsumerState<_PartnerCompanyFormDialog> createState() =>
      _PartnerCompanyFormDialogState();
}

class _PartnerCompanyFormDialogState
    extends ConsumerState<_PartnerCompanyFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _innController;
  late final TextEditingController _contactNameController;
  late final TextEditingController _contactPhoneController;
  late final TextEditingController _contactEmailController;
  late final TextEditingController _contractNumberController;
  DateTime? _contractStartsOn;
  DateTime? _contractEndsOn;
  late Set<String> _clientIds;
  bool _isSaving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.company?.name ?? '');
    _descriptionController = TextEditingController(
      text: widget.company?.description ?? '',
    );
    _innController = TextEditingController(text: widget.company?.inn ?? '');
    _contactNameController = TextEditingController(
      text: widget.company?.contactName ?? '',
    );
    _contactPhoneController = TextEditingController(
      text: widget.company?.contactPhone ?? '',
    );
    _contactEmailController = TextEditingController(
      text: widget.company?.contactEmail ?? '',
    );
    _contractNumberController = TextEditingController(
      text: widget.company?.contractNumber ?? '',
    );
    _contractStartsOn = widget.company?.contractStartsOn;
    _contractEndsOn = widget.company?.contractEndsOn;
    _clientIds = {...?widget.company?.clientIds};
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _innController.dispose();
    _contactNameController.dispose();
    _contactPhoneController.dispose();
    _contactEmailController.dispose();
    _contractNumberController.dispose();
    super.dispose();
  }

  Future<void> _pickClients() async {
    final clients = ref.read(allClientsProvider).valueOrNull;
    if (clients == null) {
      setState(() => _error = 'Список клиентов ещё загружается, повторите');
      return;
    }
    final picked = await showModalBottomSheet<Set<String>>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _PartnerClientPickerSheet(
        clients: clients,
        initialSelected: _clientIds,
      ),
    );
    if (picked == null || !mounted) return;
    setState(() => _clientIds = picked);
  }

  Future<void> _save() async {
    if (_isSaving || !_formKey.currentState!.validate()) return;
    setState(() {
      _isSaving = true;
      _error = null;
    });
    try {
      final description = _descriptionController.text.trim();
      if (_contractStartsOn != null &&
          _contractEndsOn != null &&
          _contractEndsOn!.isBefore(_contractStartsOn!)) {
        setState(() {
          _isSaving = false;
          _error = 'Дата окончания договора не может быть раньше даты начала';
        });
        return;
      }
      String? optional(TextEditingController controller) {
        final value = controller.text.trim();
        return value.isEmpty ? null : value;
      }

      final company = PartnerCompany(
        id: widget.company?.id,
        name: _nameController.text.trim(),
        description: description.isEmpty ? null : description,
        inn: optional(_innController),
        contactName: optional(_contactNameController),
        contactPhone: optional(_contactPhoneController),
        contactEmail: optional(_contactEmailController),
        contractNumber: optional(_contractNumberController),
        contractStartsOn: _contractStartsOn,
        contractEndsOn: _contractEndsOn,
        isActive: widget.company?.isActive ?? true,
        clientIds: _clientIds.toList(),
        clientCount: _clientIds.length,
      );
      if (company.id == null) {
        await ApiService.createPartnerCompany(company);
      } else {
        await ApiService.updatePartnerCompany(company);
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _error = 'Не удалось сохранить компанию: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.company == null ? 'Новая компания-партнёр' : 'Компания-партнёр',
      ),
      content: SizedBox(
        width: 480,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _nameController,
                  autofocus: true,
                  maxLength: 255,
                  decoration: const InputDecoration(
                    labelText: 'Название',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Укажите название компании'
                      : null,
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _descriptionController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Описание',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _innController,
                  decoration: const InputDecoration(
                    labelText: 'ИНН',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _contactNameController,
                  decoration: const InputDecoration(
                    labelText: 'Контактное лицо',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _contactPhoneController,
                        decoration: const InputDecoration(
                          labelText: 'Телефон контакта',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextFormField(
                        controller: _contactEmailController,
                        decoration: const InputDecoration(
                          labelText: 'E-mail контакта',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _contractNumberController,
                  decoration: const InputDecoration(
                    labelText: 'Номер договора',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _dateButton(
                        label: 'Начало договора',
                        value: _contractStartsOn,
                        onPick: () => _pickContractDate(starts: true),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _dateButton(
                        label: 'Окончание договора',
                        value: _contractEndsOn,
                        onPick: () => _pickContractDate(starts: false),
                      ),
                    ),
                  ],
                ),
                if (_contractStartsOn != null || _contractEndsOn != null)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () {
                        setState(() {
                          _contractStartsOn = null;
                          _contractEndsOn = null;
                        });
                      },
                      child: const Text('Очистить даты договора'),
                    ),
                  ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _pickClients,
                  icon: const Icon(Icons.group_add_outlined),
                  label: Text('Клиенты компании (${_clientIds.length})'),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(false),
          child: const Text('Отмена'),
        ),
        FilledButton(
          onPressed: _isSaving ? null : _save,
          child: _isSaving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Сохранить'),
        ),
      ],
    );
  }

  Future<void> _pickContractDate({required bool starts}) async {
    final picked = await showDatePicker(
      context: context,
      initialDate:
          (starts ? _contractStartsOn : _contractEndsOn) ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    setState(() {
      if (starts) {
        _contractStartsOn = picked;
      } else {
        _contractEndsOn = picked;
      }
    });
  }

  Widget _dateButton({
    required String label,
    required DateTime? value,
    required VoidCallback onPick,
  }) {
    return OutlinedButton(
      onPressed: onPick,
      child: Text(
        value == null
            ? label
            : '$label: ${DateFormat('dd.MM.yyyy').format(value)}',
        maxLines: 2,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 12),
      ),
    );
  }
}

class _PartnerClientPickerSheet extends StatefulWidget {
  const _PartnerClientPickerSheet({
    required this.clients,
    required this.initialSelected,
  });

  final List<User> clients;
  final Set<String> initialSelected;

  @override
  State<_PartnerClientPickerSheet> createState() =>
      _PartnerClientPickerSheetState();
}

class _PartnerClientPickerSheetState extends State<_PartnerClientPickerSheet> {
  final _searchController = TextEditingController();
  late final Set<String> _selected;

  @override
  void initState() {
    super.initState();
    _selected = {...widget.initialSelected};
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
                'Клиенты компании',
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
