import 'package:file_picker/file_picker.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../services/api/data_exchange_api.dart';

/// Администрирование → Импорт и экспорт данных.
///
/// Экран работает с XLSX-файлами: экспорт текущих таблиц и импорт с
/// обязательным предпросмотром. Реальное применение выполняется только
/// после подтверждения и проходит на сервере одной транзакцией.
class DataExchangeScreen extends StatefulWidget {
  const DataExchangeScreen({super.key, this.api});

  final DataExchangeApiService? api;

  @override
  State<DataExchangeScreen> createState() => _DataExchangeScreenState();
}

class _DataExchangeScreenState extends State<DataExchangeScreen> {
  late final DataExchangeApiService _api =
      widget.api ?? DataExchangeApiService();

  List<DataExchangeEntityInfo> _entities = const [];
  DataExchangeEntityCode _selected = DataExchangeEntityCode.clients;
  DataExchangeImportResult? _result;
  Uint8List? _pendingBytes;
  String? _pendingFileName;
  bool _loading = true;
  bool _exporting = false;
  bool _importing = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final entities = await _api.getEntities();
      if (!mounted) return;
      setState(() {
        _entities = entities;
        if (entities.isNotEmpty &&
            !entities.any((item) => item.entity == _selected)) {
          _selected = entities.first.entity;
        }
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = 'Не удалось загрузить описание таблиц: $error';
        _loading = false;
      });
    }
  }

  DataExchangeEntityInfo? get _current {
    for (final entity in _entities) {
      if (entity.entity == _selected) return entity;
    }
    return null;
  }

  void _selectEntity(DataExchangeEntityCode? value) {
    if (value == null) return;
    setState(() {
      _selected = value;
      _result = null;
      _pendingBytes = null;
      _pendingFileName = null;
    });
  }

  Future<void> _export() async {
    if (_exporting) return;
    final entity = _current;
    if (entity == null) return;
    setState(() => _exporting = true);
    try {
      final bytes = await _api.exportXlsx(entity.entity);
      if (!mounted) return;
      final uri = await FilePicker.saveFile(
        fileName: '${entity.entity.wire}_${_stamp()}.xlsx',
        bytes: bytes,
        mimeType:
            'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
        dialogTitle: 'Экспорт: ${entity.title}',
      );
      if (!mounted) return;
      if (kIsWeb || uri != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Файл «${entity.title}» сохранён')),
        );
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось экспортировать: $error')),
      );
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _importPreview() async {
    if (_importing) return;
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['xlsx'],
      dialogTitle: 'Выберите XLSX для импорта',
    );
    if (files.isEmpty || !mounted) return;
    final file = files.first;
    try {
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      if (bytes.length > 10 * 1024 * 1024) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Файл больше 10 МБ')),
        );
        return;
      }
      setState(() {
        _pendingBytes = bytes;
        _pendingFileName = file.name;
        _result = null;
        _importing = true;
      });
      final result = await _api.importXlsx(
        entity: _selected,
        bytes: bytes,
        fileName: file.name,
        dryRun: true,
      );
      if (!mounted) return;
      setState(() => _result = result);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось проверить файл: $error')),
      );
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  Future<void> _applyImport() async {
    if (_importing) return;
    final bytes = _pendingBytes;
    final fileName = _pendingFileName;
    final result = _result;
    if (bytes == null || fileName == null || result == null) return;
    if (result.errors.isNotEmpty || result.totalRows == 0) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Применить импорт?'),
        content: Text(
          'Файл «$fileName»: будет создано ${result.created}, '
          'обновлено ${result.updated} строк. Изменения выполняются одной '
          'транзакцией; при ошибке любой строки данные не изменятся.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Импортировать'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _importing = true);
    try {
      final applied = await _api.importXlsx(
        entity: result.entity,
        bytes: bytes,
        fileName: fileName,
        dryRun: false,
      );
      if (!mounted) return;
      setState(() {
        _result = applied;
        if (applied.errors.isEmpty) {
          _pendingBytes = null;
          _pendingFileName = null;
        }
      });
      if (applied.errors.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Импорт выполнен: создано ${applied.created}, '
              'обновлено ${applied.updated}',
            ),
          ),
        );
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось применить импорт: $error')),
      );
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final entity = _current;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Импорт и экспорт данных'),
        actions: [
          IconButton(
            tooltip: 'Обновить описание таблиц',
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _body(entity),
    );
  }

  Widget _body(DataExchangeEntityInfo? entity) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 48),
              const SizedBox(height: 12),
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(onPressed: _load, child: const Text('Повторить')),
            ],
          ),
        ),
      );
    }
    if (entity == null) {
      return const Center(child: Text('Нет доступных таблиц для обмена'));
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1000),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _selectionCard(entity),
                const SizedBox(height: 12),
                _actionsCard(entity),
                if (_result != null) ...[
                  const SizedBox(height: 12),
                  _resultCard(_result!),
                ],
                const SizedBox(height: 12),
                _helpCard(),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _selectionCard(DataExchangeEntityInfo entity) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DropdownButtonFormField<DataExchangeEntityCode>(
              value: _selected,
              decoration: const InputDecoration(
                labelText: 'Таблица',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final item in _entities)
                  DropdownMenuItem(
                    value: item.entity,
                    child: Text(item.title),
                  ),
              ],
              onChanged: _importing || _exporting ? null : _selectEntity,
            ),
            const SizedBox(height: 12),
            Text(
              entity.description,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 8),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              childrenPadding: const EdgeInsets.only(bottom: 8),
              title: Text(
                'Колонки шаблона (${entity.columns.length})',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              children: [
                for (final column in entity.columns)
                  _columnRow(column),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _columnRow(DataExchangeColumnInfo column) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 32,
            child: column.required
                ? Text(
                    '*',
                    style: TextStyle(
                      color: theme.colorScheme.error,
                      fontWeight: FontWeight.bold,
                    ),
                  )
                : const SizedBox.shrink(),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${column.label}  ·  ${column.key}',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (column.note != null)
                  Text(
                    column.note!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionsCard(DataExchangeEntityInfo entity) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Обмен XLSX',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(
              'Экспорт не содержит паролей. Импорт сначала проверяется '
              'предпросмотром, затем применяется после подтверждения.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (_pendingFileName != null) ...[
              const SizedBox(height: 12),
              InputChip(
                avatar: const Icon(Icons.description_outlined, size: 18),
                label: Text(
                  '${_pendingFileName!} · ${_formatBytes(_pendingBytes?.length ?? 0)}',
                ),
                onDeleted: _importing
                    ? null
                    : () => setState(() {
                          _pendingBytes = null;
                          _pendingFileName = null;
                          _result = null;
                        }),
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: _exporting ? null : _export,
                  icon: _exporting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.download_outlined),
                  label: const Text('Экспорт XLSX'),
                ),
                OutlinedButton.icon(
                  onPressed: _importing ? null : _importPreview,
                  icon: _importing
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.upload_file_outlined),
                  label: Text(
                    _pendingFileName == null
                        ? 'Импорт XLSX'
                        : 'Проверить другой файл',
                  ),
                ),
                if (_result != null &&
                    _result!.dryRun &&
                    _result!.errors.isEmpty &&
                    _result!.totalRows > 0)
                  FilledButton.icon(
                    onPressed: _importing ? null : _applyImport,
                    icon: const Icon(Icons.save_alt),
                    label: const Text('Применить импорт'),
                  ),
              ],
            ),
            if (_importing) ...[
              const SizedBox(height: 12),
              const LinearProgressIndicator(),
            ],
          ],
        ),
      ),
    );
  }

  Widget _resultCard(DataExchangeImportResult result) {
    final theme = Theme.of(context);
    final title = result.dryRun
        ? 'Предпросмотр импорта'
        : 'Импорт выполнен';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  result.errors.isEmpty
                      ? Icons.check_circle_outline
                      : Icons.error_outline,
                  color: result.errors.isEmpty
                      ? Colors.green.shade700
                      : theme.colorScheme.error,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 24,
              runSpacing: 8,
              children: [
                _stat('Строк', result.totalRows),
                _stat(
                  result.dryRun ? 'Будет создано' : 'Создано',
                  result.created,
                ),
                _stat(
                  result.dryRun ? 'Будет обновлено' : 'Обновлено',
                  result.updated,
                ),
                _stat('Пропущено', result.skipped),
                _stat('Ошибок', result.errors.length),
              ],
            ),
            if (result.dryRun && result.errors.isEmpty) ...[
              const SizedBox(height: 8),
              Text(
                result.totalRows == 0
                    ? 'В файле нет строк с данными.'
                    : 'Данные не изменены. Проверьте результат и нажмите '
                        '«Применить импорт».',
                style: theme.textTheme.bodySmall,
              ),
            ],
            if (result.importId != null) ...[
              const SizedBox(height: 8),
              SelectableText(
                'Идентификатор импорта: ${result.importId}',
                style: theme.textTheme.bodySmall,
              ),
            ],
            if (result.errors.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.errorContainer.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Импорт не применён. Исправьте ошибки и повторите:',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    for (final error in result.errors)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Text('Строка ${error.rowNumber}: ${error.message}'),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _stat(String label, int value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$value',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }

  Widget _helpCard() {
    return Card(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: const Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Как заполнять файл',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            SizedBox(height: 6),
            Text(
              'Скачайте шаблон экспортом, при необходимости измените строки. '
              'Не переименовывайте лист и строку заголовков. Пустая ячейка '
              'при обновлении означает «не изменять». Для новых клиентов и '
              'сотрудников обязательны телефон, фамилия и имя; сотруднику '
              'нужна хотя бы одна рабочая роль. Пароль не задаётся: после '
              'импорта администратор назначает его штатным способом.',
            ),
          ],
        ),
      ),
    );
  }

  static String _stamp() {
    final now = DateTime.now();
    String two(int value) => value.toString().padLeft(2, '0');
    return '${now.year}${two(now.month)}${two(now.day)}';
  }

  static String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes Б';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} КБ';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} МБ';
  }
}
