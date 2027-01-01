import 'dart:convert';

import 'package:fitman_app/modules/offline/data/offline_database.dart';
import 'package:fitman_app/modules/offline/data/offline_models.dart';
import 'package:fitman_app/modules/offline/providers/offline_sync_provider.dart';
import 'package:fitman_app/modules/users/providers/auth_provider.dart';
import 'package:fitman_app/utils/center_time.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Очередь синхронизации, «застрявшие» операции и конфликты.
class OfflineOperationsScreen extends ConsumerStatefulWidget {
  const OfflineOperationsScreen({super.key});

  @override
  ConsumerState<OfflineOperationsScreen> createState() =>
      _OfflineOperationsScreenState();
}

class _OfflineOperationsScreenState
    extends ConsumerState<OfflineOperationsScreen> {
  List<PendingSyncOperation> _operations = const [];
  List<Map<String, dynamic>> _serverConflicts = const [];
  bool _loading = true;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _reload());
  }

  Future<void> _reload() async {
    final user = ref.read(authProvider).value?.user;
    if (user == null) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    if (mounted) setState(() => _loading = true);
    final operations = await OfflineDatabase.instance.allOperations(user.id);
    final roles = user.roles.map((role) => role.name).toSet();
    var serverConflicts = const <Map<String, dynamic>>[];
    if (roles.contains('admin') || roles.contains('manager')) {
      try {
        serverConflicts = await ref
            .read(offlineSyncProvider.notifier)
            .loadServerConflicts();
      } catch (_) {
        serverConflicts = const [];
      }
    }
    if (!mounted) return;
    setState(() {
      _operations = operations;
      _serverConflicts = serverConflicts;
      _loading = false;
    });
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    _busy = true;
    try {
      await action();
      await _reload();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось выполнить действие: $error')),
      );
    } finally {
      _busy = false;
    }
  }

  Future<void> _resolve(
    String conflictId,
    String action, {
    String? localOperationId,
  }) async {
    await _run(
      () => ref
          .read(offlineSyncProvider.notifier)
          .resolveConflict(
            conflictId: conflictId,
            action: action,
            localOperationId: localOperationId,
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).value?.user;
    final roles = user?.roles.map((role) => role.name).toSet() ?? <String>{};
    final canSeeAll = roles.contains('admin') || roles.contains('manager');
    ref.listen<OfflineSyncState>(offlineSyncProvider, (previous, next) {
      if (previous?.dataVersion != next.dataVersion) {
        Future<void>.microtask(_reload);
      }
    });

    final isSyncing = ref.watch(offlineSyncProvider).isSyncing;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Очередь и конфликты'),
        actions: [
          IconButton(
            tooltip: 'Обновить',
            onPressed: _loading || isSyncing
                ? null
                : () async {
                    await ref.read(offlineSyncProvider.notifier).syncNow();
                    await _reload();
                  },
            icon: const Icon(Icons.sync),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _reload,
              child: ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  Text(
                    'Локальная очередь (${_operations.length})',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 6),
                  if (_operations.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Text('Несинхронизированных операций нет'),
                      ),
                    )
                  else
                    for (final operation in _operations)
                      _operationCard(context, operation),
                  if (canSeeAll) ...[
                    const SizedBox(height: 16),
                    Text(
                      'Все конфликты общих данных (${_serverConflicts.length})',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 6),
                    if (_serverConflicts.isEmpty)
                      const Card(
                        child: Padding(
                          padding: EdgeInsets.all(16),
                          child: Text('Конфликтов нет'),
                        ),
                      )
                    else
                      for (final conflict in _serverConflicts)
                        _serverConflictCard(context, conflict),
                  ],
                ],
              ),
            ),
    );
  }

  Widget _operationCard(BuildContext context, PendingSyncOperation operation) {
    final conflict = operation.status == PendingSyncOperation.statusConflict;
    final serverId = operation.serverOperationId;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${_entityLabel(operation.entityType)} · '
                    '${_operationLabel(operation.operation)}',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
                Chip(label: Text(_statusLabel(operation.status))),
              ],
            ),
            Text('Создано: ${_formatDate(operation.createdAt)}'),
            if (operation.attempts > 0) Text('Попыток: ${operation.attempts}'),
            if (operation.nextRetryAt != null && !operation.needsManualAction)
              Text('Следующая попытка: ${_formatDate(operation.nextRetryAt!)}'),
            if (operation.error != null && operation.error!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                operation.error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            if (conflict) ...[
              const SizedBox(height: 8),
              _PayloadComparison(
                localPayload: operation.payload,
                serverPayload: operation.serverPayload,
              ),
            ],
            const SizedBox(height: 8),
            if (conflict && serverId != null)
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  FilledButton(
                    onPressed: _busy
                        ? null
                        : () => _resolve(
                            serverId,
                            'accept_server',
                            localOperationId: operation.id,
                          ),
                    child: const Text('Принять серверное'),
                  ),
                  OutlinedButton(
                    onPressed: _busy
                        ? null
                        : () => _resolve(
                            serverId,
                            'accept_local',
                            localOperationId: operation.id,
                          ),
                    child: const Text('Принять локальное'),
                  ),
                  TextButton(
                    onPressed: _busy
                        ? null
                        : () => _resolve(
                            serverId,
                            'delete_local',
                            localOperationId: operation.id,
                          ),
                    child: const Text('Удалить локальную'),
                  ),
                ],
              ),
            if (!conflict)
              Wrap(
                spacing: 8,
                children: [
                  OutlinedButton(
                    onPressed: _busy
                        ? null
                        : () => _run(
                            () => ref
                                .read(offlineSyncProvider.notifier)
                                .retryOperation(operation.id),
                          ),
                    child: const Text('Повторить сейчас'),
                  ),
                  TextButton(
                    onPressed: _busy || operation.status == 'syncing'
                        ? null
                        : () => _confirmDelete(operation.id),
                    child: const Text('Удалить'),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _serverConflictCard(
    BuildContext context,
    Map<String, dynamic> conflict,
  ) {
    final id = conflict['id']?.toString() ?? '';
    final owner = conflict['owner_name']?.toString() ?? '';
    final local = conflict['local_payload'];
    final server = conflict['server_payload'];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${_entityLabel(conflict['entity_type']?.toString() ?? '')} · '
              '${_operationLabel(conflict['operation']?.toString() ?? '')}',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            if (owner.isNotEmpty) Text('Автор операции: $owner'),
            Text('Создано: ${_formatDate(conflict['created_at'])}'),
            const SizedBox(height: 8),
            _PayloadComparison(
              localPayload: local is Map
                  ? Map<String, dynamic>.from(local)
                  : null,
              serverPayload: server is Map
                  ? Map<String, dynamic>.from(server)
                  : null,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                FilledButton(
                  onPressed: _busy ? null : () => _resolve(id, 'accept_server'),
                  child: const Text('Принять серверное'),
                ),
                OutlinedButton(
                  onPressed: _busy ? null : () => _resolve(id, 'accept_local'),
                  child: const Text('Принять локальное'),
                ),
                TextButton(
                  onPressed: _busy ? null : () => _resolve(id, 'delete_local'),
                  child: const Text('Удалить локальную'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(String id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Удалить операцию?'),
        content: const Text(
          'Локальная операция будет удалена без отправки на сервер. '
          'Внесённые в кэш изменения останутся до следующей синхронизации.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await _run(
      () => ref.read(offlineSyncProvider.notifier).deleteOperation(id),
    );
  }

  String _entityLabel(String type) => switch (type) {
    'lesson' => 'Занятие',
    'calorie_entry' => 'Дневник калорий',
    'anthropometry' => 'Вес/замер',
    'chat_message' => 'Сообщение чата',
    _ => type,
  };

  String _operationLabel(String operation) => switch (operation) {
    'create' => 'создание',
    'update' => 'изменение',
    'delete' => 'удаление',
    'start' => 'начало занятия',
    'finish' => 'завершение занятия',
    'cancel' => 'отмена',
    _ => operation,
  };

  String _statusLabel(String status) => switch (status) {
    PendingSyncOperation.statusQueued => 'ожидает отправки',
    PendingSyncOperation.statusSyncing => 'отправляется',
    PendingSyncOperation.statusConflict => 'конфликт',
    PendingSyncOperation.statusDeadLetter => 'исчерпаны попытки',
    PendingSyncOperation.statusRejected => 'отклонено сервером',
    _ => status,
  };

  String _formatDate(Object? value) {
    final date = value is DateTime
        ? value
        : DateTime.tryParse(value?.toString() ?? '');
    return date == null ? '—' : CenterTime.format(date, 'dd.MM.yyyy HH:mm');
  }
}

class _PayloadComparison extends StatelessWidget {
  const _PayloadComparison({this.localPayload, this.serverPayload});

  final Map<String, dynamic>? localPayload;
  final Map<String, dynamic>? serverPayload;

  @override
  Widget build(BuildContext context) {
    const encoder = JsonEncoder.withIndent('  ');
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      title: const Text('Сравнить локальный и серверный варианты'),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Text(
            'Локальный вариант',
            style: Theme.of(context).textTheme.labelLarge,
          ),
        ),
        SelectableText(
          localPayload == null ? '—' : encoder.convert(localPayload),
          style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: Text(
            'Серверный вариант',
            style: Theme.of(context).textTheme.labelLarge,
          ),
        ),
        SelectableText(
          serverPayload == null ? '—' : encoder.convert(serverPayload),
          style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
        ),
      ],
    );
  }
}
