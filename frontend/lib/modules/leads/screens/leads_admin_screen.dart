import 'dart:async';

import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/api_service.dart';
import '../../../utils/center_time.dart';
import '../../users/providers/auth_provider.dart';
import '../providers/leads_providers.dart';
import '../utils/lead_status_ui.dart';
import 'lead_detail_screen.dart';

/// Список заявок на пробное занятие: фильтры, поиск и переход в карточку.
class LeadsAdminScreen extends ConsumerStatefulWidget {
  const LeadsAdminScreen({super.key});

  @override
  ConsumerState<LeadsAdminScreen> createState() => _LeadsAdminScreenState();
}

class _LeadsAdminScreenState extends ConsumerState<LeadsAdminScreen> {
  final _searchController = TextEditingController();
  Timer? _debounce;
  LeadsFilter _filter = const LeadsFilter();

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final leads = ref.watch(adminLeadsProvider(_filter));
    final user = ref.watch(authProvider).valueOrNull?.user;
    final isAdmin = user?.roles.any((role) => role.name == 'admin') ?? false;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Заявки на пробное'),
        actions: [
          IconButton(
            tooltip: 'Обновить',
            onPressed: () => ref.invalidate(adminLeadsProvider),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: [
          _buildSearchAndFilters(context),
          Expanded(
            child: leads.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stackTrace) => _ErrorState(
                message: 'Не удалось загрузить заявки: $error',
                onRetry: () => ref.invalidate(adminLeadsProvider),
              ),
              data: (items) {
                if (items.isEmpty) {
                  return _EmptyState(filtered: _filter.status != null);
                }
                return RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(adminLeadsProvider);
                    await ref.read(adminLeadsProvider(_filter).future);
                  },
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 900),
                      child: ListView.separated(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        itemCount: items.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final lead = items[index];
                          return _LeadListCard(
                            lead: lead,
                            currentUserId: user?.id,
                            isAdmin: isAdmin,
                            onOpen: () => _openCard(lead),
                            onTake: () => _takeLead(lead, user?.id),
                            onChangeStatus: () => _changeStatus(lead),
                          );
                        },
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchAndFilters(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _searchController,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Поиск по имени или телефону',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _searchController.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Очистить',
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _searchController.clear();
                        _onSearchChanged('');
                      },
                    ),
              border: const OutlineInputBorder(),
              isDense: true,
            ),
            onChanged: _onSearchChanged,
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _StatusFilterChip(
                  label: 'Все',
                  selected: _filter.status == null,
                  onSelected: () => _setStatus(null),
                ),
                for (final status in LoginLeadStatus.values) ...[
                  const SizedBox(width: 8),
                  _StatusFilterChip(
                    label: leadStatusLabel(status),
                    selected: _filter.status == status.value,
                    color: leadStatusColor(status),
                    onSelected: () => _setStatus(status.value),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      setState(() => _filter = LeadsFilter(status: _filter.status, search: value));
    });
  }

  void _setStatus(int? status) {
    setState(
      () => _filter = LeadsFilter(
        status: status,
        search: _searchController.text,
      ),
    );
  }

  Future<void> _openCard(LoginLead lead) async {
    final id = lead.id;
    if (id == null) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => LeadDetailScreen(leadId: id),
      ),
    );
    if (mounted) ref.invalidate(adminLeadsProvider);
  }

  Future<void> _takeLead(LoginLead lead, String? userId) async {
    final id = lead.id;
    if (id == null || userId == null) return;
    try {
      await ApiService.updateAdminLead(
        id,
        assigneeProvided: true,
        assigneeId: userId,
      );
      ref.invalidate(adminLeadsProvider);
      _showMessage('Заявка взята в работу');
    } catch (error) {
      _showError('Не удалось взять заявку: $error');
    }
  }

  Future<void> _changeStatus(LoginLead lead) async {
    final id = lead.id;
    if (id == null) return;
    final selected = await showDialog<LoginLeadStatus>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Статус заявки'),
        children: [
          for (final status in LoginLeadStatus.values)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, status),
              child: Row(
                children: [
                  Icon(
                    leadStatusIcon(status),
                    size: 20,
                    color: leadStatusColor(status),
                  ),
                  const SizedBox(width: 10),
                  Text(leadStatusLabel(status)),
                ],
              ),
            ),
        ],
      ),
    );
    if (selected == null) return;
    try {
      await ApiService.updateAdminLead(id, status: selected.value);
      ref.invalidate(adminLeadsProvider);
      _showMessage('Статус изменён: ${leadStatusLabel(selected)}');
    } catch (error) {
      _showError('Не удалось изменить статус: $error');
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }
}

class _LeadListCard extends StatelessWidget {
  const _LeadListCard({
    required this.lead,
    required this.currentUserId,
    required this.isAdmin,
    required this.onOpen,
    required this.onTake,
    required this.onChangeStatus,
  });

  final LoginLead lead;
  final String? currentUserId;
  final bool isAdmin;
  final VoidCallback onOpen;
  final VoidCallback onTake;
  final VoidCallback onChangeStatus;

  bool get _canEdit =>
      isAdmin ||
      lead.assigneeId == null ||
      lead.assigneeId == currentUserId;

  bool get _canTake => lead.assigneeId == null && currentUserId != null;

  @override
  Widget build(BuildContext context) {
    final status = LoginLeadStatus.fromValue(lead.status);
    final statusColor = leadStatusColor(status);
    final nextContactOverdue =
        lead.nextContactAt != null &&
        lead.nextContactAt!.isBefore(DateTime.now().toUtc());

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 4, 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 4,
                height: 56,
                margin: const EdgeInsets.only(right: 12),
                decoration: BoxDecoration(
                  color: statusColor,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            lead.name,
                            style: Theme.of(context).textTheme.titleSmall
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                        ),
                        _StatusChip(status: status),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      lead.phone,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (lead.direction.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text('Направление: ${lead.direction}'),
                    ],
                    if (lead.comment.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        lead.comment,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.outline,
                          fontSize: 13,
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 12,
                      runSpacing: 4,
                      children: [
                        _MetaLine(
                          icon: Icons.assignment_ind_outlined,
                          text: lead.assigneeName == null
                              ? 'Не назначен'
                              : lead.assigneeName!,
                        ),
                        if (lead.nextContactAt != null)
                          _MetaLine(
                            icon: Icons.schedule_outlined,
                            text:
                                'Контакт: ${CenterTime.format(lead.nextContactAt!, 'dd.MM.yyyy HH:mm')}',
                            color: nextContactOverdue
                                ? Theme.of(context).colorScheme.error
                                : null,
                          ),
                        if (lead.trialStartAt != null)
                          _MetaLine(
                            icon: Icons.event_available_outlined,
                            text:
                                'Пробное: ${CenterTime.format(lead.trialStartAt!, 'dd.MM.yyyy HH:mm')}',
                          ),
                        if (lead.createdAt != null)
                          _MetaLine(
                            icon: Icons.schedule,
                            text: CenterTime.format(
                              lead.createdAt!,
                              'dd.MM.yyyy HH:mm',
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Действия',
                onSelected: (value) {
                  switch (value) {
                    case 'open':
                      onOpen();
                    case 'take':
                      onTake();
                    case 'status':
                      onChangeStatus();
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'open',
                    child: Text('Открыть карточку'),
                  ),
                  if (_canTake)
                    const PopupMenuItem(
                      value: 'take',
                      child: Text('Взять в работу'),
                    ),
                  if (_canEdit)
                    const PopupMenuItem(
                      value: 'status',
                      child: Text('Сменить статус'),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusFilterChip extends StatelessWidget {
  const _StatusFilterChip({
    required this.label,
    required this.selected,
    required this.onSelected,
    this.color,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onSelected(),
      avatar: color == null
          ? null
          : Icon(Icons.circle, size: 10, color: color),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final LoginLeadStatus status;

  @override
  Widget build(BuildContext context) {
    final color = leadStatusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withAlpha(22),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        leadStatusLabel(status),
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _MetaLine extends StatelessWidget {
  const _MetaLine({required this.icon, required this.text, this.color});

  final IconData icon;
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final effective =
        color ?? Theme.of(context).colorScheme.outline;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: effective),
        const SizedBox(width: 3),
        Text(text, style: TextStyle(fontSize: 11, color: effective)),
      ],
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.filtered});

  final bool filtered;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.mark_email_read_outlined,
            size: 44,
            color: Theme.of(context).colorScheme.outline,
          ),
          const SizedBox(height: 12),
          Text(filtered ? 'Заявок с таким статусом нет' : 'Заявок нет'),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: onRetry, child: const Text('Повторить')),
          ],
        ),
      ),
    );
  }
}
