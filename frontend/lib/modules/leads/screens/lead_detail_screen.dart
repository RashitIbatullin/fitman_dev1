import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/api_service.dart';
import '../../../utils/center_time.dart';
import '../../users/providers/auth_provider.dart';
import '../providers/leads_providers.dart';
import '../utils/lead_status_ui.dart';

/// Карточка заявки: данные, ответственный, история и действия.
class LeadDetailScreen extends ConsumerWidget {
  const LeadDetailScreen({super.key, required this.leadId});

  final String leadId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(leadDetailProvider(leadId));
    return detail.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (error, stackTrace) => Scaffold(
        appBar: AppBar(title: const Text('Заявка')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Не удалось загрузить заявку: $error',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () => ref.invalidate(leadDetailProvider(leadId)),
                  child: const Text('Повторить'),
                ),
              ],
            ),
          ),
        ),
      ),
      data: (value) => _LeadDetailView(detail: value),
    );
  }
}

class _LeadDetailView extends ConsumerStatefulWidget {
  const _LeadDetailView({required this.detail});

  final LoginLeadDetail detail;

  @override
  ConsumerState<_LeadDetailView> createState() => _LeadDetailViewState();
}

class _LeadDetailViewState extends ConsumerState<_LeadDetailView> {
  final _commentController = TextEditingController();
  final _commentFocus = FocusNode();

  late int _status;
  String? _assigneeId;
  DateTime? _nextContactAt;
  bool _saving = false;
  bool _addingComment = false;

  LoginLead get _lead => widget.detail.lead;

  @override
  void initState() {
    super.initState();
    _syncFromLead();
  }

  @override
  void didUpdateWidget(covariant _LeadDetailView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldUpdated = oldWidget.detail.lead.updatedAt;
    final newUpdated = widget.detail.lead.updatedAt;
    if (oldUpdated != newUpdated && !_saving && !_hasLocalChanges) {
      _syncFromLead();
    }
  }

  void _syncFromLead() {
    _status = _lead.status;
    _assigneeId = _lead.assigneeId;
    _nextContactAt = _lead.nextContactAt;
  }

  bool get _isAdmin {
    final user = ref.read(authProvider).valueOrNull?.user;
    return user?.roles.any((role) => role.name == 'admin') ?? false;
  }

  /// Есть ли в форме изменения, которых ещё нет на сервере.
  bool get _hasLocalChanges {
    if (_status != _lead.status) return true;
    if (!_sameInstant(_nextContactAt, _lead.nextContactAt)) return true;
    // Ответственного меняет только администратор; у менеджера это поле
    // не редактируется и не должно считаться несохранённым изменением.
    if (_isAdmin && _assigneeId != _lead.assigneeId) return true;
    return false;
  }

  bool _sameInstant(DateTime? a, DateTime? b) {
    if (a == null && b == null) return true;
    if (a == null || b == null) return false;
    return a.toUtc().isAtSameMomentAs(b.toUtc());
  }

  @override
  void dispose() {
    _commentController.dispose();
    _commentFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).valueOrNull?.user;
    final isAdmin = user?.roles.any((role) => role.name == 'admin') ?? false;
    final canEdit =
        isAdmin ||
        _lead.assigneeId == null ||
        _lead.assigneeId == user?.id;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Заявка'),
        actions: [
          IconButton(
            tooltip: 'Сохранить',
            onPressed: canEdit && !_saving ? () => _save() : null,
            icon: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.save_outlined),
          ),
          PopupMenuButton<String>(
            tooltip: 'Действия',
            onSelected: (value) => _onAction(value, canEdit, user?.id),
            itemBuilder: (context) => [
              if (_lead.assigneeId == null)
                const PopupMenuItem(
                  value: 'take',
                  child: Text('Взять в работу'),
                ),
              if (_lead.assigneeId != null && _lead.assigneeId == user?.id)
                const PopupMenuItem(
                  value: 'release',
                  child: Text('Снять с себя'),
                ),
              if (canEdit && _lead.clientId == null)
                const PopupMenuItem(
                  value: 'convert',
                  child: Text('Конвертировать в клиента'),
                ),
              if (canEdit && _lead.clientId != null)
                const PopupMenuItem(
                  value: 'book',
                  child: Text('Записать на пробное'),
                ),
              const PopupMenuItem(
                value: 'refresh',
                child: Text('Обновить'),
              ),
            ],
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 900;
          final info = _buildInfo(canEdit, isAdmin);
          final history = _buildHistory(canEdit);
          if (wide) {
            return SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 3, child: info),
                  const SizedBox(width: 16),
                  Expanded(flex: 2, child: history),
                ],
              ),
            );
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [info, const SizedBox(height: 12), history],
          );
        },
      ),
    );
  }

  Widget _buildInfo(bool canEdit, bool isAdmin) {
    final status = LoginLeadStatus.fromValue(_status);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    _lead.name,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                _StatusChip(status: status),
              ],
            ),
            const SizedBox(height: 8),
            SelectableText(
              _lead.phone,
              style: TextStyle(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.w700,
                fontSize: 16,
              ),
            ),
            if (_lead.direction.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text('Направление: ${_lead.direction}'),
            ],
            if (_lead.createdAt != null) ...[
              const SizedBox(height: 4),
              Text(
                'Создана: ${CenterTime.format(_lead.createdAt!, 'dd.MM.yyyy HH:mm')}',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.outline,
                  fontSize: 12,
                ),
              ),
            ],
            if (_lead.comment.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                'Комментарий клиента',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: 4),
              Text(_lead.comment, style: const TextStyle(height: 1.4)),
            ],
            const Divider(height: 28),
            _buildStatusSelector(canEdit),
            const SizedBox(height: 14),
            _buildAssignee(canEdit, isAdmin),
            const SizedBox(height: 6),
            _buildNextContact(canEdit),
            const Divider(height: 28),
            _buildClientBlock(canEdit),
            const SizedBox(height: 8),
            _buildTrialBlock(canEdit),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusSelector(bool canEdit) {
    return InputDecorator(
      decoration: const InputDecoration(
        labelText: 'Статус',
        border: OutlineInputBorder(),
        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          isExpanded: true,
          value: _status,
          onChanged: canEdit && !_saving
              ? (value) {
                  if (value != null) {
                    setState(() => _status = value);
                    _save(message: 'Статус сохранён');
                  }
                }
              : null,
          items: [
            for (final status in LoginLeadStatus.values)
              DropdownMenuItem(
                value: status.value,
                child: Row(
                  children: [
                    Icon(
                      leadStatusIcon(status),
                      size: 18,
                      color: leadStatusColor(status),
                    ),
                    const SizedBox(width: 8),
                    Text(leadStatusLabel(status)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildAssignee(bool canEdit, bool isAdmin) {
    if (isAdmin) {
      final managers = ref.watch(leadManagersProvider);
      return managers.when(
        loading: () => const LinearProgressIndicator(),
        error: (error, stackTrace) => Text('Ответственный: ${_lead.assigneeName ?? 'не назначен'}'),
        data: (items) {
          final hasCurrent = _assigneeId == null ||
              items.any((manager) => manager.id == _assigneeId);
          return InputDecorator(
            decoration: const InputDecoration(
              labelText: 'Ответственный',
              border: OutlineInputBorder(),
              contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                isExpanded: true,
                value: _assigneeId ?? '',
                onChanged: canEdit && !_saving
                    ? (value) {
                        setState(
                          () => _assigneeId =
                              value == null || value.isEmpty ? null : value,
                        );
                        _save(message: 'Ответственный сохранён');
                      }
                    : null,
                items: [
                  const DropdownMenuItem(value: '', child: Text('Не назначен')),
                  for (final manager in items)
                    DropdownMenuItem(
                      value: manager.id,
                      child: Text(manager.fullName),
                    ),
                  if (!hasCurrent && _assigneeId != null)
                    DropdownMenuItem(
                      value: _assigneeId,
                      child: Text(_lead.assigneeName ?? 'Ответственный'),
                    ),
                ],
              ),
            ),
          );
        },
      );
    }

    return ListTile(
      contentPadding: EdgeInsets.zero,
      dense: true,
      leading: const Icon(Icons.assignment_ind_outlined),
      title: const Text('Ответственный'),
      subtitle: Text(_lead.assigneeName ?? 'Не назначен'),
      trailing: _lead.assigneeId == null && canEdit
          ? TextButton(
              onPressed: () => _takeInWork(),
              child: const Text('Взять'),
            )
          : _lead.assigneeId != null && canEdit
          ? IconButton(
              tooltip: 'Снять с себя',
              onPressed: () => _release(),
              icon: const Icon(Icons.person_remove_outlined),
            )
          : null,
    );
  }

  Widget _buildNextContact(bool canEdit) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      dense: true,
      leading: const Icon(Icons.schedule_outlined),
      title: const Text('Следующий контакт'),
      subtitle: Text(
        _nextContactAt == null
            ? 'Не назначен'
            : CenterTime.format(_nextContactAt!, 'dd.MM.yyyy HH:mm'),
        style: _nextContactAt != null &&
                _nextContactAt!.isBefore(DateTime.now().toUtc())
            ? TextStyle(color: Theme.of(context).colorScheme.error)
            : null,
      ),
      trailing: canEdit && !_saving
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Выбрать дату',
                  onPressed: _pickNextContact,
                  icon: const Icon(Icons.edit_calendar_outlined),
                ),
                if (_nextContactAt != null)
                  IconButton(
                    tooltip: 'Очистить',
                    onPressed: () {
                      setState(() => _nextContactAt = null);
                      _save(message: 'Дата контакта сохранена');
                    },
                    icon: const Icon(Icons.clear),
                  ),
              ],
            )
          : null,
    );
  }

  Widget _buildClientBlock(bool canEdit) {
    if (_lead.clientId != null) {
      return ListTile(
        contentPadding: EdgeInsets.zero,
        dense: true,
        leading: const Icon(Icons.badge_outlined),
        title: const Text('Клиент'),
        subtitle: Text(_lead.clientName ?? 'Связан с клиентом'),
        trailing: const Icon(Icons.check_circle, color: Colors.green),
      );
    }
    if (!canEdit) {
      return const ListTile(
        contentPadding: EdgeInsets.zero,
        dense: true,
        leading: Icon(Icons.lock_outline),
        title: Text('Конверсия недоступна'),
        subtitle: Text('Заявка закреплена за другим менеджером'),
      );
    }
    return Align(
      alignment: Alignment.centerLeft,
      child: OutlinedButton.icon(
        onPressed: _convertToClient,
        icon: const Icon(Icons.person_add_alt_1_outlined),
        label: const Text('Конвертировать в клиента'),
      ),
    );
  }

  Widget _buildTrialBlock(bool canEdit) {
    if (_lead.trialStartAt != null) {
      return ListTile(
        contentPadding: EdgeInsets.zero,
        dense: true,
        leading: const Icon(Icons.event_available_outlined),
        title: const Text('Пробное занятие'),
        subtitle: Text(
          CenterTime.format(_lead.trialStartAt!, 'dd.MM.yyyy HH:mm'),
        ),
        trailing: canEdit
            ? TextButton(
                onPressed: _bookTrial,
                child: const Text('Изменить'),
              )
            : null,
      );
    }
    // До конверсии в клиента запись на пробное недоступна. Не показываем
    // неактивную кнопку-подсказку: менеджеру достаточно кнопки конверсии.
    if (_lead.clientId == null) {
      return const SizedBox.shrink();
    }
    if (!canEdit) {
      return const SizedBox.shrink();
    }
    return Align(
      alignment: Alignment.centerLeft,
      child: OutlinedButton.icon(
        onPressed: _bookTrial,
        icon: const Icon(Icons.event_available_outlined),
        label: const Text('Записать на пробное'),
      ),
    );
  }

  Widget _buildHistory(bool canEdit) {
    final events = widget.detail.events;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'История',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _commentController,
              focusNode: _commentFocus,
              enabled: canEdit,
              minLines: 2,
              maxLines: 4,
              maxLength: 2000,
              decoration: const InputDecoration(
                labelText: 'Комментарий',
                hintText: 'Итог звонка, договорённости',
                border: OutlineInputBorder(),
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.tonalIcon(
                onPressed: canEdit && !_addingComment ? _addComment : null,
                icon: _addingComment
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.add_comment_outlined),
                label: const Text('Добавить'),
              ),
            ),
            const Divider(height: 24),
            if (events.isEmpty)
              Text(
                'Действий пока нет',
                style: TextStyle(color: Theme.of(context).colorScheme.outline),
              )
            else
              for (final event in events) _HistoryTile(event: event),
          ],
        ),
      ),
    );
  }

  Future<void> _save({String message = 'Заявка сохранена'}) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final user = ref.read(authProvider).valueOrNull?.user;
      final isAdmin = user?.roles.any((role) => role.name == 'admin') ?? false;
      await ApiService.updateAdminLead(
        _lead.id!,
        status: _status,
        assigneeProvided: isAdmin,
        assigneeId: _assigneeId,
        nextContactProvided: true,
        nextContactAt: _nextContactAt,
      );
      ref.invalidate(leadDetailProvider(_lead.id!));
      ref.invalidate(adminLeadsProvider);
      _showMessage(message);
    } catch (error) {
      _showError('Не удалось сохранить: $error');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _takeInWork() async {
    final userId = ref.read(authProvider).valueOrNull?.user?.id;
    if (userId == null) return;
    try {
      await ApiService.updateAdminLead(
        _lead.id!,
        assigneeProvided: true,
        assigneeId: userId,
      );
      ref.invalidate(leadDetailProvider(_lead.id!));
      ref.invalidate(adminLeadsProvider);
      _showMessage('Заявка взята в работу');
    } catch (error) {
      _showError('Не удалось взять заявку: $error');
    }
  }

  Future<void> _release() async {
    try {
      await ApiService.updateAdminLead(
        _lead.id!,
        assigneeProvided: true,
        assigneeId: null,
      );
      ref.invalidate(leadDetailProvider(_lead.id!));
      ref.invalidate(adminLeadsProvider);
      _showMessage('Ответственный снят');
    } catch (error) {
      _showError('Не удалось снять ответственного: $error');
    }
  }

  Future<void> _pickNextContact() async {
    final initial = _nextContactAt == null
        ? DateTime.now()
        : CenterTime.from(_nextContactAt!).toLocal();
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (time == null || !mounted) return;
    setState(() {
      _nextContactAt = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      ).toUtc();
    });
    _save(message: 'Дата контакта сохранена');
  }

  Future<void> _addComment() async {
    final body = _commentController.text.trim();
    if (body.isEmpty) return;
    setState(() => _addingComment = true);
    try {
      await ApiService.addLeadComment(_lead.id!, body);
      _commentController.clear();
      ref.invalidate(leadDetailProvider(_lead.id!));
      ref.invalidate(adminLeadsProvider);
      _showMessage('Комментарий добавлен');
    } catch (error) {
      _showError('Не удалось добавить комментарий: $error');
    } finally {
      if (mounted) setState(() => _addingComment = false);
    }
  }

  Future<void> _onAction(String action, bool canEdit, String? userId) async {
    switch (action) {
      case 'take':
        await _takeInWork();
      case 'release':
        await _release();
      case 'convert':
        if (canEdit) await _convertToClient();
      case 'book':
        if (canEdit) await _bookTrial();
      case 'refresh':
        ref.invalidate(leadDetailProvider(_lead.id!));
    }
  }

  Future<void> _bookTrial() async {
    final lessonId = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (context) => _TrialBookingSheet(leadId: _lead.id!),
    );
    if (lessonId == null || !mounted) return;
    try {
      await ApiService.bookLeadTrial(_lead.id!, lessonId);
      ref.invalidate(leadDetailProvider(_lead.id!));
      ref.invalidate(adminLeadsProvider);
      _showMessage('Заявка записана на пробное');
    } catch (error) {
      _showError('Не удалось записать на пробное: $error');
    }
  }

  Future<void> _convertToClient() async {
    final result = await showModalBottomSheet<_ConvertResult>(
      context: context,
      isScrollControlled: true,
      builder: (context) => _ConvertLeadSheet(lead: _lead),
    );
    if (result == null || !mounted) return;
    try {
      await ApiService.convertLead(
        _lead.id!,
        userId: result.userId,
        password: result.password,
        email: result.email,
        firstName: result.firstName,
        lastName: result.lastName,
      );
      ref.invalidate(leadDetailProvider(_lead.id!));
      ref.invalidate(adminLeadsProvider);
      _showMessage('Заявка связана с клиентом');
    } catch (error) {
      _showError('Не удалось конвертировать заявку: $error');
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

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final LoginLeadStatus status;

  @override
  Widget build(BuildContext context) {
    final color = leadStatusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withAlpha(22),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        leadStatusLabel(status),
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({required this.event});

  final LoginLeadEvent event;

  @override
  Widget build(BuildContext context) {
    final created = event.createdAt;
    final statusChange =
        event.oldStatus != null &&
        event.newStatus != null &&
        event.oldStatus != event.newStatus;
    final body = event.body;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 15,
            backgroundColor: Theme.of(
              context,
            ).colorScheme.primary.withAlpha(20),
            child: Icon(
              leadEventIcon(event.type),
              size: 16,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  leadEventLabel(event.type),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                if (statusChange) ...[
                  const SizedBox(height: 2),
                  Text(
                    '${leadStatusLabel(LoginLeadStatus.fromValue(event.oldStatus!))} → '
                    '${leadStatusLabel(LoginLeadStatus.fromValue(event.newStatus!))}',
                    style: const TextStyle(fontSize: 12),
                  ),
                ],
                if (body.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(body, style: const TextStyle(fontSize: 13)),
                ],
                const SizedBox(height: 2),
                Text(
                  [
                    if (event.actorName != null) event.actorName!,
                    if (created != null)
                      CenterTime.format(created, 'dd.MM.yyyy HH:mm'),
                  ].join(' · '),
                  style: TextStyle(
                    fontSize: 11,
                    color: Theme.of(context).colorScheme.outline,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TrialBookingSheet extends ConsumerWidget {
  const _TrialBookingSheet({required this.leadId});

  final String leadId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final options = ref.watch(leadTrialOptionsProvider(leadId));
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Записать на пробное',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Выберите опубликованное индивидуальное занятие. '
              'Запись создаётся через существующий механизм слотов.',
              style: TextStyle(
                color: Theme.of(context).colorScheme.outline,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 12),
            Flexible(
              child: options.when(
                loading: () => const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (error, stackTrace) => Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text('Не удалось загрузить занятия: $error'),
                ),
                data: (items) {
                  if (items.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.all(16),
                      child: Text(
                        'Нет доступных индивидуальных занятий. '
                        'Создайте и опубликуйте слот в расписании.',
                      ),
                    );
                  }
                  return ListView.separated(
                    shrinkWrap: true,
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final option = items[index];
                      final free = option.hasFreePlace;
                      return ListTile(
                        enabled: free,
                        leading: Icon(
                          option.isTrial
                              ? Icons.star_outline
                              : Icons.fitness_center,
                          color: option.isTrial
                              ? Colors.amber.shade700
                              : Theme.of(context).colorScheme.primary,
                        ),
                        title: Text(
                          option.startAt == null
                              ? 'Занятие'
                              : CenterTime.format(
                                  option.startAt!,
                                  'dd.MM.yyyy HH:mm',
                                ),
                        ),
                        subtitle: Text(
                          [
                            if (option.trainerName.isNotEmpty)
                              option.trainerName,
                            if (option.roomName.isNotEmpty) option.roomName,
                            option.isTrial ? 'пробное' : 'индивидуальное',
                            'свободно ${option.capacity - option.bookedCount} '
                                'из ${option.capacity}',
                          ].join(' · '),
                        ),
                        trailing: free
                            ? const Icon(Icons.chevron_right)
                            : const Text('Мест нет'),
                        onTap: free
                            ? () => Navigator.pop(context, option.lessonId)
                            : null,
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ConvertResult {
  const _ConvertResult({
    this.userId,
    this.password,
    this.email,
    this.firstName,
    this.lastName,
  });

  final String? userId;
  final String? password;
  final String? email;
  final String? firstName;
  final String? lastName;
}

class _ConvertLeadSheet extends ConsumerStatefulWidget {
  const _ConvertLeadSheet({required this.lead});

  final LoginLead lead;

  @override
  ConsumerState<_ConvertLeadSheet> createState() => _ConvertLeadSheetState();
}

class _ConvertLeadSheetState extends ConsumerState<_ConvertLeadSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _firstName;
  late final TextEditingController _lastName;
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;
  User? _candidate;
  bool _candidateLoaded = false;

  @override
  void initState() {
    super.initState();
    final parts = widget.lead.name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    _firstName = TextEditingController(
      text: parts.isEmpty ? '' : parts.first,
    );
    _lastName = TextEditingController(
      text: parts.length > 1 ? parts.skip(1).join(' ') : '',
    );
    _loadCandidate();
  }

  Future<void> _loadCandidate() async {
    try {
      final candidate = await ApiService.getLeadClientCandidate(
        widget.lead.id!,
      );
      if (!mounted) return;
      setState(() {
        _candidate = candidate;
        _candidateLoaded = true;
      });
    } catch (_) {
      if (mounted) setState(() => _candidateLoaded = true);
    }
  }

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          16,
          20,
          MediaQuery.viewInsetsOf(context).bottom + 24,
        ),
        child: SingleChildScrollView(
          child: _candidate != null
              ? _buildCandidate(context)
              : _buildCreateForm(context),
        ),
      ),
    );
  }

  Widget _buildCandidate(BuildContext context) {
    final candidate = _candidate!;
    final isClient = candidate.roles.any((role) => role.name == 'client');
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Конверсия в клиента',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 12),
        if (isClient)
          Text(
            'С телефоном заявки уже есть клиент: ${candidate.fullName}. '
            'Привяжите его, чтобы не создавать дубль.',
          )
        else
          Text(
            'Пользователь с телефоном заявки уже существует, но не является '
            'клиентом. Проверьте его роли в разделе «Пользователи».',
          ),
        const SizedBox(height: 16),
        if (isClient)
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _busy
                  ? null
                  : () => Navigator.pop(
                      context,
                      _ConvertResult(userId: candidate.id),
                    ),
              child: const Text('Привязать клиента'),
            ),
          ),
      ],
    );
  }

  Widget _buildCreateForm(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Конверсия в клиента',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _candidateLoaded
                ? 'Клиента с телефоном ${widget.lead.phone} нет. Создайте '
                      'учётную запись и передайте пароль клиенту.'
                : 'Проверяем, есть ли клиент с таким телефоном...',
            style: TextStyle(
              color: Theme.of(context).colorScheme.outline,
              fontSize: 12,
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _firstName,
                  decoration: const InputDecoration(labelText: 'Имя'),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Укажите имя'
                      : null,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: _lastName,
                  decoration: const InputDecoration(
                    labelText: 'Фамилия (необязательно)',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
              labelText: 'Email (необязательно)',
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _password,
            obscureText: true,
            decoration: const InputDecoration(
              labelText: 'Пароль для первого входа',
              helperText:
                  'Не короче 8 символов: строчные и заглавные буквы, цифра, спецсимвол',
            ),
            validator: (value) => value == null || value.trim().isEmpty
                ? 'Задайте пароль'
                : null,
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _busy ? null : _submit,
              icon: const Icon(Icons.person_add_alt_1),
              label: const Text('Создать клиента'),
            ),
          ),
        ],
      ),
    );
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _busy = true);
    Navigator.pop(
      context,
      _ConvertResult(
        firstName: _firstName.text.trim(),
        lastName: _lastName.text.trim(),
        email: _email.text.trim().isEmpty ? null : _email.text.trim(),
        password: _password.text.trim(),
      ),
    );
  }
}
