import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';

import '../../../services/api/integration_1c_api.dart';
import '../integration_1c_format.dart';

/// Очередь обмена с фильтрами, пагинацией и безопасным просмотром payload.
class Integration1CQueueTab extends StatefulWidget {
  const Integration1CQueueTab({
    super.key,
    required this.api,
    required this.profileId,
    required this.refreshToken,
  });

  final Integration1CApiService api;
  final String? profileId;
  final int refreshToken;

  @override
  State<Integration1CQueueTab> createState() => _Integration1CQueueTabState();
}

class _Integration1CQueueTabState extends State<Integration1CQueueTab> {
  static const int _pageSize = 30;

  final List<Integration1CQueueItem> _items = [];
  int _total = 0;
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;
  int _requestToken = 0;
  int _filterRevision = 0;

  Integration1CQueueStatus? _status;
  Integration1CEntityType? _entityType;
  Integration1CDirection? _direction;
  DateTime? _fromDate;
  DateTime? _toDate;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  void didUpdateWidget(covariant Integration1CQueueTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.profileId != widget.profileId ||
        oldWidget.refreshToken != widget.refreshToken) {
      _reload();
    }
  }

  Future<void> _reload() async {
    final request = ++_requestToken;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final page = await widget.api.getQueue(
        profileId: widget.profileId,
        status: _status,
        entityType: _entityType,
        direction: _direction,
        from: _fromDate,
        to: _toDate?.add(const Duration(days: 1)),
        limit: _pageSize,
        offset: 0,
      );
      if (!mounted || request != _requestToken) return;
      setState(() {
        _items
          ..clear()
          ..addAll(page.items);
        _total = page.total;
        _loading = false;
      });
    } catch (error) {
      if (!mounted || request != _requestToken) return;
      setState(() {
        _loading = false;
        _error = '$error';
      });
    }
  }

  Future<void> _loadMore() async {
    if (_loadingMore || _items.length >= _total) return;
    final request = _requestToken;
    setState(() => _loadingMore = true);
    try {
      final page = await widget.api.getQueue(
        profileId: widget.profileId,
        status: _status,
        entityType: _entityType,
        direction: _direction,
        from: _fromDate,
        to: _toDate?.add(const Duration(days: 1)),
        limit: _pageSize,
        offset: _items.length,
      );
      if (!mounted || request != _requestToken) return;
      setState(() {
        _items.addAll(page.items);
        _total = page.total;
        _loadingMore = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _loadingMore = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось загрузить ещё: $error')),
      );
    }
  }

  Future<void> _pickDate({required bool from}) async {
    final initial = (from ? _fromDate : _toDate) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2024),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked == null) return;
    setState(() {
      if (from) {
        _fromDate = picked;
      } else {
        _toDate = picked;
      }
    });
    _reload();
  }

  void _resetFilters() {
    setState(() {
      _status = null;
      _entityType = null;
      _direction = null;
      _fromDate = null;
      _toDate = null;
      _filterRevision++;
    });
    _reload();
  }

  bool _canRetry(Integration1CQueueItem item) {
    return const {
      Integration1CQueueStatus.deadLetter,
      Integration1CQueueStatus.conflict,
      Integration1CQueueStatus.failed,
      Integration1CQueueStatus.cancelled,
    }.contains(item.status);
  }

  bool _canCancel(Integration1CQueueItem item) {
    return const {
      Integration1CQueueStatus.pending,
      Integration1CQueueStatus.failed,
      Integration1CQueueStatus.deadLetter,
      Integration1CQueueStatus.conflict,
    }.contains(item.status);
  }

  Future<void> _runAction(
    Integration1CQueueItem item,
    String action,
  ) async {
    final isRetry = action == 'retry';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(isRetry ? 'Повторить задачу?' : 'Отменить задачу?'),
        content: Text(
          isRetry
              ? 'Задача будет поставлена в очередь с тем же ключом идемпотентности. '
                    '1С не должна создать дубль.'
              : 'Задача не будет отправлена в 1С. Уже отправленные документы '
                    'это действие не удаляет.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Назад'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(isRetry ? 'Повторить' : 'Отменить'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      if (isRetry) {
        await widget.api.retryQueueItem(item.id);
      } else {
        await widget.api.cancelQueueItem(item.id);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isRetry ? 'Задача повторена' : 'Задача отменена'),
        ),
      );
      await _reload();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Операция не выполнена: $error')),
      );
      await _reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _filterBar(),
        Expanded(child: _body()),
      ],
    );
  }

  Widget _filterBar() {
    return Card(
      margin: const EdgeInsets.fromLTRB(8, 8, 8, 4),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                SizedBox(
                  width: 170,
                  child: DropdownButtonFormField<Integration1CQueueStatus>(
                    key: ValueKey('q-status-$_filterRevision'),
                    initialValue: _status,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Статус',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      const DropdownMenuItem(
                        value: null,
                        child: Text('Все статусы'),
                      ),
                      ...Integration1CQueueStatus.values.map(
                        (value) => DropdownMenuItem(
                          value: value,
                          child: Text(
                            integrationQueueStatusLabel(value),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                    onChanged: (value) {
                      setState(() => _status = value);
                      _reload();
                    },
                  ),
                ),
                SizedBox(
                  width: 180,
                  child: DropdownButtonFormField<Integration1CEntityType>(
                    key: ValueKey('q-type-$_filterRevision'),
                    initialValue: _entityType,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Сущность',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      const DropdownMenuItem(
                        value: null,
                        child: Text('Все сущности'),
                      ),
                      ...Integration1CEntityType.values.map(
                        (value) => DropdownMenuItem(
                          value: value,
                          child: Text(
                            integrationEntityTypeLabel(value),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                    onChanged: (value) {
                      setState(() => _entityType = value);
                      _reload();
                    },
                  ),
                ),
                SizedBox(
                  width: 150,
                  child: DropdownButtonFormField<Integration1CDirection>(
                    key: ValueKey('q-dir-$_filterRevision'),
                    initialValue: _direction,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Направление',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: null, child: Text('Все')),
                      DropdownMenuItem(
                        value: Integration1CDirection.outgoing,
                        child: Text('Исходящие'),
                      ),
                      DropdownMenuItem(
                        value: Integration1CDirection.incoming,
                        child: Text('Входящие'),
                      ),
                    ],
                    onChanged: (value) {
                      setState(() => _direction = value);
                      _reload();
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                OutlinedButton.icon(
                  onPressed: () => _pickDate(from: true),
                  icon: const Icon(Icons.event_outlined, size: 18),
                  label: Text(
                    _fromDate == null ? 'Дата с' : 'С ${_date(_fromDate!)}',
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () => _pickDate(from: false),
                  icon: const Icon(Icons.event_outlined, size: 18),
                  label: Text(
                    _toDate == null ? 'Дата по' : 'По ${_date(_toDate!)}',
                  ),
                ),
                TextButton.icon(
                  onPressed: _resetFilters,
                  icon: const Icon(Icons.filter_alt_off_outlined, size: 18),
                  label: const Text('Сбросить'),
                ),
                Text(
                  'Найдено: $_total',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _body() {
    if (_loading && _items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _items.isEmpty) {
      return _ErrorState(message: _error!, onRetry: _reload);
    }
    if (_items.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Задач нет. Изменения клиентов, платежей, абонементов и оказанных '
            'услуг появятся здесь автоматически.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _reload,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(8, 4, 8, 24),
        itemCount: _items.length + 1,
        itemBuilder: (context, index) {
          if (index == _items.length) {
            return _footer();
          }
          return _queueCard(_items[index]);
        },
      ),
    );
  }

  Widget _footer() {
    if (_items.length >= _total) {
      return Padding(
        padding: const EdgeInsets.all(12),
        child: Center(
          child: Text(
            'Показано ${_items.length} из $_total',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Center(
        child: OutlinedButton.icon(
          onPressed: _loadingMore ? null : _loadMore,
          icon: _loadingMore
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.expand_more),
          label: Text('Загрузить ещё (${_total - _items.length})'),
        ),
      ),
    );
  }

  Widget _queueCard(Integration1CQueueItem item) {
    final color = integrationQueueStatusColor(context, item.status);
    final created = item.createdAt;
    final canRetry = _canRetry(item);
    final canCancel = _canCancel(item);
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: ListTile(
        onTap: () => _showDetails(item),
        leading: Icon(
          item.direction == Integration1CDirection.incoming
              ? Icons.south_west
              : Icons.north_east,
          color: color,
        ),
        title: Text(
          '${integrationEntityTypeLabel(item.entityType)} · '
          '${integrationOperationLabel(item.operation)}',
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    integrationQueueStatusLabel(item.status),
                    style: TextStyle(color: color, fontSize: 12),
                  ),
                ),
                Text(
                  'попыток: ${item.attemptCount}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                if (created != null)
                  Text(
                    _dateTime(created.toLocal()),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
              ],
            ),
            if (item.lastError != null && item.lastError!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                item.lastError!,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
        ),
        trailing: canRetry || canCancel
            ? PopupMenuButton<String>(
                tooltip: 'Действия',
                onSelected: (value) => _runAction(item, value),
                itemBuilder: (context) => [
                  if (canRetry)
                    const PopupMenuItem(
                      value: 'retry',
                      child: Text('Повторить'),
                    ),
                  if (canCancel)
                    const PopupMenuItem(
                      value: 'cancel',
                      child: Text('Отменить'),
                    ),
                ],
              )
            : null,
      ),
    );
  }

  Future<void> _showDetails(Integration1CQueueItem item) async {
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Задача очереди'),
        content: SizedBox(
          width: 720,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SelectableText(
                  'ID: ${item.id}\n'
                  'Ключ идемпотентности: ${item.idempotencyKey}\n'
                  'Сущность: ${integrationEntityTypeLabel(item.entityType)} '
                  '${item.entityId ?? item.externalId ?? ''}\n'
                  'Операция: ${integrationOperationLabel(item.operation)}\n'
                  'Статус: ${integrationQueueStatusLabel(item.status)}\n'
                  'Попыток: ${item.attemptCount}, опросов: ${item.pollAttemptCount}\n'
                  'HTTP: ${item.lastHttpStatus ?? '—'}\n'
                  'Correlation ID: ${item.correlationId ?? '—'}\n'
                  'Создано: ${item.createdAt == null ? '—' : _dateTime(item.createdAt!.toLocal())}',
                ),
                if (item.externalOperationId != null) ...[
                  const SizedBox(height: 8),
                  SelectableText(
                    'Асинхронная операция 1С: ${item.externalOperationId}',
                  ),
                ],
                if (item.lastError != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    item.lastError!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                const Text(
                  'Payload (секреты и контакты замаскированы)',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                SelectableText(
                  integrationPrettyJson(item.payload),
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                ),
                if (item.response != null) ...[
                  const SizedBox(height: 12),
                  const Text(
                    'Ответ 1С',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  SelectableText(
                    integrationPrettyJson(item.response),
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Закрыть'),
          ),
        ],
      ),
    );
  }

  static String _date(DateTime value) {
    final local = value.toLocal();
    return '${local.day.toString().padLeft(2, '0')}.'
        '${local.month.toString().padLeft(2, '0')}.${local.year}';
  }

  static String _dateTime(DateTime value) {
    return '${_date(value)} ${value.hour.toString().padLeft(2, '0')}:'
        '${value.minute.toString().padLeft(2, '0')}';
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
            const Icon(Icons.error_outline, size: 40),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: onRetry, child: const Text('Повторить')),
          ],
        ),
      ),
    );
  }
}
