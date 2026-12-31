import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';

import '../../../services/api/integration_1c_api.dart';
import '../integration_1c_format.dart';

/// Экран сопоставлений сущностей и справочников с объектами 1С.
class Integration1CMappingsTab extends StatefulWidget {
  const Integration1CMappingsTab({
    super.key,
    required this.api,
    required this.profileId,
    required this.refreshToken,
  });

  final Integration1CApiService api;
  final String? profileId;
  final int refreshToken;

  @override
  State<Integration1CMappingsTab> createState() =>
      _Integration1CMappingsTabState();
}

class _Integration1CMappingsTabState extends State<Integration1CMappingsTab> {
  List<Integration1CMapping> _items = const [];
  bool _loading = true;
  String? _error;
  int _requestToken = 0;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  void didUpdateWidget(covariant Integration1CMappingsTab oldWidget) {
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
      final items = await widget.api.getMappings(profileId: widget.profileId);
      if (!mounted || request != _requestToken) return;
      setState(() {
        _items = items;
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

  Future<void> _openDialog([Integration1CMapping? mapping]) async {
    final profileId = widget.profileId;
    if (profileId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Сначала сохраните профиль интеграции')),
      );
      return;
    }
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => _MappingDialog(
        api: widget.api,
        profileId: profileId,
        existing: mapping,
      ),
    );
    if (saved == true) await _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'Сопоставления задают соответствие локальных услуг, способов '
                  'оплаты и сущностей объектам 1С. Они используются в payload '
                  'и помогают разрешать конфликты входящих событий.',
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                onPressed: () => _openDialog(),
                icon: const Icon(Icons.add_link),
                label: const Text('Добавить'),
              ),
            ],
          ),
        ),
        Expanded(child: _body()),
      ],
    );
  }

  Widget _body() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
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
          child: Text(
            'Сопоставлений пока нет. Добавьте номенклатуру услуг, виды карт и '
            'способы оплаты, чтобы 1С получала стабильные внешние коды.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _reload,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(8, 4, 8, 24),
        itemCount: _items.length,
        itemBuilder: (context, index) {
          final item = _items[index];
          return Card(
            margin: const EdgeInsets.symmetric(vertical: 4),
            child: ListTile(
              leading: const Icon(Icons.link),
              title: Text(
                '${integrationMappingTypeLabel(item.entityType)} · '
                '${item.externalTitle ?? item.externalCode ?? item.externalId ?? '—'}',
              ),
              subtitle: Text(
                'Локально: ${item.localId}\n'
                '1С: ${item.externalId ?? '—'}'
                '${item.externalCode == null ? '' : ' · код ${item.externalCode}'}'
                '${item.externalVersion == null ? '' : ' · версия ${item.externalVersion}'}'
                '${item.lastSource == null ? '' : ' · источник ${item.lastSource}'}',
              ),
              isThreeLine: true,
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _openDialog(item),
            ),
          );
        },
      ),
    );
  }
}

class _MappingDialog extends StatefulWidget {
  const _MappingDialog({
    required this.api,
    required this.profileId,
    this.existing,
  });

  final Integration1CApiService api;
  final String profileId;
  final Integration1CMapping? existing;

  @override
  State<_MappingDialog> createState() => _MappingDialogState();
}

class _MappingDialogState extends State<_MappingDialog> {
  late final TextEditingController _localId;
  late final TextEditingController _externalId;
  late final TextEditingController _externalCode;
  late final TextEditingController _externalTitle;
  late final TextEditingController _externalVersion;
  late Integration1CMappingEntityType _entityType;
  bool _saving = false;
  String? _error;

  bool get _editing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _entityType = existing?.entityType ?? Integration1CMappingEntityType.service;
    _localId = TextEditingController(text: existing?.localId ?? '');
    _externalId = TextEditingController(text: existing?.externalId ?? '');
    _externalCode = TextEditingController(text: existing?.externalCode ?? '');
    _externalTitle = TextEditingController(text: existing?.externalTitle ?? '');
    _externalVersion =
        TextEditingController(text: existing?.externalVersion ?? '');
  }

  @override
  void dispose() {
    _localId.dispose();
    _externalId.dispose();
    _externalCode.dispose();
    _externalTitle.dispose();
    _externalVersion.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_localId.text.trim().isEmpty || _externalId.text.trim().isEmpty) {
      setState(() => _error = 'Заполните локальный и внешний идентификаторы');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.api.saveMapping({
        'profileId': widget.profileId,
        'entityType': _entityType.wire,
        'localId': _localId.text.trim(),
        'externalId': _externalId.text.trim(),
        if (_externalCode.text.trim().isNotEmpty)
          'externalCode': _externalCode.text.trim(),
        if (_externalTitle.text.trim().isNotEmpty)
          'externalTitle': _externalTitle.text.trim(),
        if (_externalVersion.text.trim().isNotEmpty)
          'externalVersion': _externalVersion.text.trim(),
      });
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = '$error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_editing ? 'Изменить сопоставление' : 'Новое сопоставление'),
      content: SizedBox(
        width: 560,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<Integration1CMappingEntityType>(
                initialValue: _entityType,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Тип сущности',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final type in Integration1CMappingEntityType.values)
                    DropdownMenuItem(
                      value: type,
                      child: Text(integrationMappingTypeLabel(type)),
                    ),
                ],
                onChanged: _editing
                    ? null
                    : (value) {
                        if (value != null) setState(() => _entityType = value);
                      },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _localId,
                enabled: !_editing,
                decoration: const InputDecoration(
                  labelText: 'Локальный идентификатор',
                  helperText: 'UUID сущности или код: cash, terminal, sbp…',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _externalId,
                decoration: const InputDecoration(
                  labelText: 'Внешний идентификатор / GUID 1С',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _externalCode,
                decoration: const InputDecoration(
                  labelText: 'Код в 1С',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _externalTitle,
                decoration: const InputDecoration(
                  labelText: 'Представление в 1С',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _externalVersion,
                decoration: const InputDecoration(
                  labelText: 'Версия синхронизации (необязательно)',
                  border: OutlineInputBorder(),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context, false),
          child: const Text('Отмена'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: _saving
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
}
