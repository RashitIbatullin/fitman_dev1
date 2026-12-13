import 'dart:convert';

import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../../services/api/audit_api.dart';
import '../../../utils/audit_value_labels.dart';
import '../../../utils/entity_labels.dart';

import '../../../utils/center_time.dart';

/// Журнал аудита для администратора.
class AuditLogScreen extends StatefulWidget {
  const AuditLogScreen({super.key});

  @override
  State<AuditLogScreen> createState() => _AuditLogScreenState();
}

class _AuditLogScreenState extends State<AuditLogScreen> {
  static const int _pageSize = 50;
  static const List<String> _actions = [
    'INSERT',
    'UPDATE',
    'DELETE',
    'ARCHIVE',
    'RESTORE',
    'RESET',
  ];

  final AuditApiService _api = AuditApiService();
  final DateFormat _dateFormat = DateFormat('dd.MM.yyyy HH:mm');
  final DateFormat _filterDateFormat = DateFormat('dd.MM.yyyy');

  String? _tableName;
  String? _action;
  late DateTime? _from;
  late DateTime? _to;

  List<AuditRecord> _items = const [];
  Map<String, String> _userLabels = const {};
  int _total = 0;
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;
  int _requestToken = 0;

  @override
  void initState() {
    super.initState();
    _resetDateRange();
    _reload();
  }

  void _resetDateRange() {
    final now = DateTime.now();
    _from = _monthAgo(now);
    _to = DateTime(now.year, now.month, now.day).add(const Duration(days: 1));
  }

  DateTime _monthAgo(DateTime value) {
    final firstPreviousMonth = DateTime(value.year, value.month - 1, 1);
    final lastDayOfPreviousMonth =
        DateTime(value.year, value.month, 0).day;
    final day =
        value.day > lastDayOfPreviousMonth ? lastDayOfPreviousMonth : value.day;
    return DateTime(
      firstPreviousMonth.year,
      firstPreviousMonth.month,
      day,
    );
  }

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> _reload() async {
    final token = ++_requestToken;
    setState(() {
      _loading = true;
      _loadingMore = false;
      _error = null;
    });
    try {
      final page = await _api.getRecords(
        tableName: _tableName,
        action: _action,
        from: _from,
        to: _to,
        limit: _pageSize,
      );
      if (!mounted || token != _requestToken) return;
      setState(() {
        _items = page.items;
        _userLabels = page.userLabels;
        _total = page.total;
        _loading = false;
      });
    } catch (error) {
      if (!mounted || token != _requestToken) return;
      setState(() {
        _loading = false;
        _error = '$error';
      });
    }
  }

  Future<void> _loadMore() async {
    if (_loadingMore || _items.length >= _total) {
      return;
    }
    final token = _requestToken;
    setState(() => _loadingMore = true);
    try {
      final page = await _api.getRecords(
        tableName: _tableName,
        action: _action,
        from: _from,
        to: _to,
        limit: _pageSize,
        offset: _items.length,
      );
      if (!mounted || token != _requestToken) return;
      setState(() {
        _items = [..._items, ...page.items];
        _userLabels = {..._userLabels, ...page.userLabels};
        _total = page.total;
        _loadingMore = false;
      });
    } catch (error) {
      if (!mounted || token != _requestToken) return;
      setState(() => _loadingMore = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось загрузить ещё: $error')),
      );
    }
  }

  Future<void> _pickDate({required bool isFrom}) async {
    final initial = isFrom
        ? (_from ?? DateTime.now())
        : (_to?.subtract(const Duration(days: 1)) ?? DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2024),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (picked == null) {
      return;
    }
    setState(() {
      if (isFrom) {
        _from = picked;
      } else {
        _to = picked.add(const Duration(days: 1));
      }
    });
    _reload();
  }

  void _resetFilters() {
    setState(() {
      _tableName = null;
      _action = null;
      _resetDateRange();
    });
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Аудит'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Обновить',
            onPressed: _loading ? null : _reload,
          ),
        ],
      ),
      body: Column(
        children: [
          _buildFilters(),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildFilters() {
    return Card(
      margin: const EdgeInsets.fromLTRB(8, 8, 8, 4),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          children: [
            DropdownButtonFormField<String>(
              initialValue: _tableName,
              isExpanded: true,
              decoration: const InputDecoration(
                isDense: true,
                labelText: 'Таблица',
                prefixIcon: Icon(Icons.table_chart_outlined),
                border: OutlineInputBorder(),
              ),
              items: [
                const DropdownMenuItem<String>(
                  value: null,
                  child: Text('Все таблицы'),
                ),
                ...EntityLabels.tableLabels.entries.map(
                  (entry) => DropdownMenuItem<String>(
                    value: entry.key,
                    child: Text(
                      EntityLabels.table(entry.key),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
              onChanged: (value) {
                setState(() => _tableName = value);
                _reload();
              },
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _action,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      isDense: true,
                      labelText: 'Действие',
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      const DropdownMenuItem<String>(
                        value: null,
                        child: Text('Все действия'),
                      ),
                      ..._actions.map(
                        (action) => DropdownMenuItem<String>(
                          value: action,
                          child: Text(_actionLabel(action)),
                        ),
                      ),
                    ],
                    onChanged: (value) {
                      setState(() => _action = value);
                      _reload();
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickDate(isFrom: true),
                    icon: const Icon(Icons.event, size: 18),
                    label: Text(
                      _from == null
                          ? 'С даты'
                          : _filterDateFormat.format(_from!),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickDate(isFrom: false),
                    icon: const Icon(Icons.event, size: 18),
                    label: Text(
                      _to == null
                          ? 'По дату'
                          : _filterDateFormat.format(
                              _to!.subtract(const Duration(days: 1)),
                            ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                TextButton(
                  onPressed: _loading ? null : _resetFilters,
                  child: const Text('Сбросить'),
                ),
                const Spacer(),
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

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 56, color: Colors.redAccent),
              const SizedBox(height: 12),
              Text('Не удалось загрузить аудит: $_error', textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(onPressed: _reload, child: const Text('Повторить')),
            ],
          ),
        ),
      );
    }
    if (_items.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Записей аудита не найдено',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey),
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _reload,
      child: ListView.builder(
        padding: const EdgeInsets.all(8),
        itemCount: _items.length + (_items.length < _total ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == _items.length) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Center(
                child: _loadingMore
                    ? const CircularProgressIndicator()
                    : OutlinedButton(
                        onPressed: _loadMore,
                        child: Text('Показать ещё (${_total - _items.length})'),
                      ),
              ),
            );
          }
          return _AuditCard(
            record: _items[index],
            dateFormat: _dateFormat,
            userLabels: _userLabels,
          );
        },
      ),
    );
  }

  String _actionLabel(String action) {
    switch (action) {
      case 'INSERT':
        return 'Создание';
      case 'UPDATE':
        return 'Изменение';
      case 'DELETE':
        return 'Удаление';
      case 'ARCHIVE':
        return 'Архивация';
      case 'RESTORE':
        return 'Восстановление';
      case 'RESET':
        return 'Сброс';
      default:
        return action;
    }
  }
}

class _AuditCard extends StatelessWidget {
  const _AuditCard({
    required this.record,
    required this.dateFormat,
    required this.userLabels,
  });

  final AuditRecord record;
  final DateFormat dateFormat;
  final Map<String, String> userLabels;

  @override
  Widget build(BuildContext context) {
    final color = _actionColor(record.action);
    final actor = record.changedByName ??
        (record.changedBy == null
            ? 'система'
            : record.changedBy!.substring(0, 8));
    final oldValues = record.oldValues;
    final newValues = record.newValues;
    final hasBothSnapshots = oldValues != null && newValues != null;
    final changedKeys = hasBothSnapshots
        ? _changedKeys(oldValues, newValues)
        : const <String>{};
    final showOnlyChanged = hasBothSnapshots;

    return Card(
      margin: const EdgeInsets.only(bottom: 6),
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundColor: color,
          child: Icon(_actionIcon(record.action), color: Colors.white, size: 20),
        ),
        title: Text(
          '${_actionLabel(record.action)} · ${EntityLabels.table(record.tableName)}',
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (record.rowLabel != null && record.rowLabel!.isNotEmpty)
              Text(
                'Объект: ${record.rowLabel}',
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w500),
              ),
            Text(dateFormat.format(record.changedAt.toCenter())),
            Text(
              '$actor'
              '${record.actorRole == null ? '' : ' (${_roleLabel(record.actorRole!)})'}'
              ' · ${_sourceLabel(record.source)}',
              overflow: TextOverflow.ellipsis,
            ),
            if (record.reason != null && record.reason!.isNotEmpty)
              Text(
                'Причина: ${record.reason}',
                overflow: TextOverflow.ellipsis,
              ),
          ],
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Запись: ${record.rowPk}'),
          if (showOnlyChanged && changedKeys.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'Значимых изменений нет',
                style: const TextStyle(fontStyle: FontStyle.italic),
              ),
            ),
          if (oldValues != null &&
              (!showOnlyChanged || changedKeys.isNotEmpty)) ...[
            const SizedBox(height: 8),
            _JsonBlock(
              title: 'Было',
              tableName: record.tableName,
              userLabels: userLabels,
              values: showOnlyChanged
                  ? _onlyChanged(oldValues, changedKeys)
                  : oldValues,
            ),
          ],
          if (newValues != null &&
              (!showOnlyChanged || changedKeys.isNotEmpty)) ...[
            const SizedBox(height: 8),
            _JsonBlock(
              title: 'Стало',
              tableName: record.tableName,
              userLabels: userLabels,
              values: showOnlyChanged
                  ? _onlyChanged(newValues, changedKeys)
                  : newValues,
            ),
          ],
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () => _copy(context),
              icon: const Icon(Icons.copy, size: 18),
              label: const Text('Копировать'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _copy(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: _copyText()));
    if (!context.mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Запись аудита скопирована')),
    );
  }

  String _copyText() {
    final buffer = StringBuffer()
      ..writeln(
        'Аудит: ${_actionLabel(record.action)} · ${EntityLabels.table(record.tableName)}',
      )
      ..writeln('Объект: ${record.rowLabel ?? record.rowPk}')
      ..writeln('Запись: ${record.rowPk}')
      ..writeln('Дата: ${dateFormat.format(record.changedAt.toCenter())}')
      ..writeln(
        'Актор: ${record.changedByName ?? record.changedBy ?? 'система'}'
        '${record.actorRole == null ? '' : ' (${_roleLabel(record.actorRole!)})'}',
      )
      ..writeln('Источник: ${_sourceLabel(record.source)}');
    if (record.reason != null && record.reason!.isNotEmpty) {
      buffer.writeln('Причина: ${record.reason}');
    }
    if (record.requestId != null) {
      buffer.writeln('Request ID: ${record.requestId}');
    }

    final oldValues = record.oldValues;
    final newValues = record.newValues;
    if (oldValues != null && newValues != null) {
      final changedKeys = _changedKeys(oldValues, newValues);
      if (changedKeys.isEmpty) {
        buffer.writeln('Значимых изменений нет');
      } else {
        buffer
          ..writeln()
          ..writeln('Было:')
          ..writeln(
            _formatSnapshot(
              record.tableName,
              _onlyChanged(oldValues, changedKeys),
              userLabels,
            ),
          )
          ..writeln()
          ..writeln('Стало:')
          ..writeln(
            _formatSnapshot(
              record.tableName,
              _onlyChanged(newValues, changedKeys),
              userLabels,
            ),
          );
      }
    } else {
      if (oldValues != null) {
        buffer
          ..writeln()
          ..writeln('Было:')
          ..writeln(_formatSnapshot(record.tableName, oldValues, userLabels));
      }
      if (newValues != null) {
        buffer
          ..writeln()
          ..writeln('Стало:')
          ..writeln(_formatSnapshot(record.tableName, newValues, userLabels));
      }
    }
    return buffer.toString().trimRight();
  }

  Set<String> _changedKeys(
    Map<String, dynamic> oldValues,
    Map<String, dynamic> newValues,
  ) {
    final keys = <String>{...oldValues.keys, ...newValues.keys};
    return keys
        .where(
          (key) => jsonEncode(oldValues[key]) != jsonEncode(newValues[key]),
        )
        .toSet();
  }

  Map<String, dynamic> _onlyChanged(
    Map<String, dynamic> values,
    Set<String> keys,
  ) {
    return {
      for (final key in keys)
        if (values.containsKey(key)) key: values[key],
    };
  }

  String _actionLabel(String action) {
    switch (action) {
      case 'INSERT':
        return 'Создание';
      case 'UPDATE':
        return 'Изменение';
      case 'DELETE':
        return 'Удаление';
      case 'ARCHIVE':
        return 'Архивация';
      case 'RESTORE':
        return 'Восстановление';
      case 'RESET':
        return 'Сброс';
      default:
        return action;
    }
  }

  IconData _actionIcon(String action) {
    switch (action) {
      case 'INSERT':
        return Icons.add;
      case 'UPDATE':
        return Icons.sync_alt;
      case 'DELETE':
        return Icons.delete_outline;
      case 'ARCHIVE':
        return Icons.archive_outlined;
      case 'RESTORE':
        return Icons.unarchive_outlined;
      case 'RESET':
        return Icons.restart_alt;
      default:
        return Icons.history;
    }
  }

  Color _actionColor(String action) {
    switch (action) {
      case 'INSERT':
        return Colors.green;
      case 'UPDATE':
        return Colors.blue;
      case 'DELETE':
        return Colors.red;
      case 'ARCHIVE':
        return Colors.brown;
      case 'RESTORE':
        return Colors.teal;
      default:
        return Colors.blueGrey;
    }
  }
}

class _JsonBlock extends StatelessWidget {
  const _JsonBlock({
    required this.title,
    required this.tableName,
    required this.userLabels,
    required this.values,
  });

  final String title;
  final String tableName;
  final Map<String, String> userLabels;
  final Map<String, dynamic> values;

  @override
  Widget build(BuildContext context) {
    final text = _formatSnapshot(tableName, values, userLabels);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Container(
          width: double.infinity,
          constraints: const BoxConstraints(maxHeight: 240),
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(6),
          ),
          child: SingleChildScrollView(
            child: SelectableText(
              text,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            ),
          ),
        ),
      ],
    );
  }
}

/// Источник изменения: код из `audit_log.source`.
String _sourceLabel(String source) => switch (source) {
      'api' => 'API',
      'system' => 'Система',
      'offline' => 'Офлайн',
      'job' => 'Задача',
      _ => source,
    };

/// Роль актора: код из `audit_log.actor_role`.
String _roleLabel(String role) => switch (role) {
      'admin' => 'Администратор',
      'manager' => 'Менеджер',
      'trainer' => 'Тренер',
      'instructor' => 'Инструктор',
      'executor' => 'Исполнитель услуг',
      'client' => 'Клиент',
      _ => role,
    };

/// Поля построчно без внешних фигурных скобок — для компактности.
String _formatSnapshot(
  String tableName,
  Map<String, dynamic> values,
  Map<String, String> userLabels,
) {
  if (values.isEmpty) {
    return '—';
  }
  return values.entries.map((entry) {
    final label = EntityLabels.field(tableName, entry.key);
    final key = label == entry.key
        ? jsonEncode(entry.key)
        : '${entry.key} ($label)';
    final value = _formatSnapshotValue(
      tableName,
      entry.key,
      entry.value,
      userLabels,
    );
    return '$key: $value';
  }).join('\n');
}

/// Значение поля для журнала: числа перечислений расшифровываются,
/// ссылки на пользователей заменяются ФИО.
String _formatSnapshotValue(
  String tableName,
  String fieldName,
  Object? value,
  Map<String, String> userLabels,
) {
  final enumLabel = AuditValueLabels.label(tableName, fieldName, value);
  if (enumLabel != null) {
    return jsonEncode('$value ($enumLabel)');
  }
  if (value is String && EntityLabels.isUserReferenceField(fieldName)) {
    final label = userLabels[value];
    if (label != null && label.isNotEmpty) {
      return jsonEncode(label);
    }
  }
  return jsonEncode(value);
}
