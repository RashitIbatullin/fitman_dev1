import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../services/api/integration_1c_api.dart';
import '../integration_1c_format.dart';

/// Журнал синхронизации: фильтры, детали и экспорт CSV.
class Integration1CLogsTab extends StatefulWidget {
  const Integration1CLogsTab({
    super.key,
    required this.api,
    required this.profileId,
    required this.refreshToken,
  });

  final Integration1CApiService api;
  final String? profileId;
  final int refreshToken;

  @override
  State<Integration1CLogsTab> createState() => _Integration1CLogsTabState();
}

class _Integration1CLogsTabState extends State<Integration1CLogsTab> {
  static const int _pageSize = 40;

  final List<Integration1CLogRecord> _items = [];
  int _total = 0;
  bool _loading = true;
  bool _loadingMore = false;
  bool _exporting = false;
  String? _error;
  int _requestToken = 0;
  int _filterRevision = 0;
  String? _level;
  Integration1CEntityType? _entityType;
  DateTime? _fromDate;
  DateTime? _toDate;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  void didUpdateWidget(covariant Integration1CLogsTab oldWidget) {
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
      final page = await widget.api.getLogs(
        profileId: widget.profileId,
        level: _level,
        entityType: _entityType?.wire,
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
      final page = await widget.api.getLogs(
        profileId: widget.profileId,
        level: _level,
        entityType: _entityType?.wire,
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
      _level = null;
      _entityType = null;
      _fromDate = null;
      _toDate = null;
      _filterRevision++;
    });
    _reload();
  }

  Future<void> _export() async {
    setState(() => _exporting = true);
    try {
      final csv = await widget.api.exportLogs(
        profileId: widget.profileId,
        level: _level,
        entityType: _entityType?.wire,
        from: _fromDate,
        to: _toDate?.add(const Duration(days: 1)),
      );
      final uri = await FilePicker.saveFile(
        fileName: 'integration_1c_logs.csv',
        bytes: utf8.encode(csv),
        mimeType: 'text/csv',
        dialogTitle: 'Экспорт журнала интеграции с 1С',
      );
      if (!mounted) return;
      if (kIsWeb || uri != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Журнал сохранён в CSV')),
        );
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось экспортировать журнал: $error')),
      );
    } finally {
      if (mounted) setState(() => _exporting = false);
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
                  width: 180,
                  child: DropdownButtonFormField<String>(
                    key: ValueKey('l-level-$_filterRevision'),
                    initialValue: _level,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Уровень',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      const DropdownMenuItem(
                        value: null,
                        child: Text('Все уровни'),
                      ),
                      DropdownMenuItem(
                        value: 'info',
                        child: Text(integrationLogLevelLabel('info')),
                      ),
                      DropdownMenuItem(
                        value: 'warning',
                        child: Text(integrationLogLevelLabel('warning')),
                      ),
                      DropdownMenuItem(
                        value: 'error',
                        child: Text(integrationLogLevelLabel('error')),
                      ),
                    ],
                    onChanged: (value) {
                      setState(() => _level = value);
                      _reload();
                    },
                  ),
                ),
                SizedBox(
                  width: 200,
                  child: DropdownButtonFormField<Integration1CEntityType>(
                    key: ValueKey('l-type-$_filterRevision'),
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
                OutlinedButton.icon(
                  onPressed: _exporting ? null : _export,
                  icon: _exporting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.download_outlined, size: 18),
                  label: const Text('Экспорт CSV'),
                ),
                Text(
                  'Записей: $_total',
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
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 40),
              const SizedBox(height: 8),
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: _reload,
                child: const Text('Повторить'),
              ),
            ],
          ),
        ),
      );
    }
    if (_items.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('Записей журнала пока нет.', textAlign: TextAlign.center),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _reload,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(8, 4, 8, 24),
        itemCount: _items.length + 1,
        itemBuilder: (context, index) {
          if (index == _items.length) return _footer();
          return _logCard(_items[index]);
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

  Widget _logCard(Integration1CLogRecord item) {
    final color = switch (item.level) {
      'error' => Theme.of(context).colorScheme.error,
      'warning' => Colors.orange.shade800,
      _ => Theme.of(context).colorScheme.primary,
    };
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: ListTile(
        onTap: () => _showDetails(item),
        leading: Icon(
          switch (item.level) {
            'error' => Icons.error_outline,
            'warning' => Icons.warning_amber_outlined,
            _ => Icons.info_outline,
          },
          color: color,
        ),
        title: Text(
          '${integrationLogLevelLabel(item.level)} · ${item.event}',
        ),
        subtitle: Text(
          '${item.message}'
          '${item.createdAt == null ? '' : '\n${_dateTime(item.createdAt!.toLocal())}'}',
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }

  Future<void> _showDetails(Integration1CLogRecord item) async {
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Запись журнала'),
        content: SizedBox(
          width: 680,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SelectableText(
                  'Событие: ${item.event}\n'
                  'Уровень: ${integrationLogLevelLabel(item.level)}\n'
                  'Сущность: ${item.entityType ?? '—'} ${item.entityId ?? ''}\n'
                  'Correlation ID: ${item.correlationId ?? '—'}\n'
                  'Время: ${item.createdAt == null ? '—' : _dateTime(item.createdAt!.toLocal())}',
                ),
                const SizedBox(height: 12),
                SelectableText(item.message),
                if (item.details != null) ...[
                  const SizedBox(height: 12),
                  const Text(
                    'Детали',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  SelectableText(
                    integrationPrettyJson(item.details),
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
