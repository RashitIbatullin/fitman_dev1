import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../services/api_service.dart';
import '../../../utils/center_time.dart';

/// Список переносов занятий — чтобы автор мог собрать все изменения
/// и уведомить группы/клиентов одним сообщением.
class LessonReschedulesScreen extends StatefulWidget {
  const LessonReschedulesScreen({super.key});

  @override
  State<LessonReschedulesScreen> createState() =>
      _LessonReschedulesScreenState();
}

class _LessonReschedulesScreenState extends State<LessonReschedulesScreen> {
  List<Map<String, dynamic>> _items = const [];
  bool _loading = true;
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
      final rows = await ApiService.getLessonReschedules();
      if (!mounted) return;
      setState(() {
        _items = [
          for (final row in rows) (row as Map).cast<String, dynamic>(),
        ];
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = '$error';
      });
    }
  }

  String _formatItem(Map<String, dynamic> item) {
    final oldStart = DateTime.tryParse(item['old_start_at']?.toString() ?? '');
    final newStart = DateTime.tryParse(item['new_start_at']?.toString() ?? '');
    final group = item['group_name']?.toString();
    final client = item['client_name']?.toString();
    final count = (item['participants_count'] as num?)?.toInt() ?? 0;
    final title = group != null && group.isNotEmpty
        ? '$group${count > 0 ? ' ($count чел.)' : ''}'
        : (client ?? item['participants']?.toString() ?? 'Занятие');
    final reason = item['reason']?.toString();
    final author = item['changed_by_name']?.toString();
    return [
      '${oldStart == null ? '—' : CenterTime.format(oldStart, 'dd.MM.yyyy HH:mm')}'
          ' → '
          '${newStart == null ? '—' : CenterTime.format(newStart, 'dd.MM.yyyy HH:mm')}',
      title,
      if (reason != null && reason.isNotEmpty) 'Причина: $reason',
      if (author != null && author.isNotEmpty) 'Перенёс: $author',
    ].join('\n');
  }

  Future<void> _copyAll() async {
    if (_items.isEmpty) return;
    final text = [
      'Переносы занятий',
      '',
      for (final item in _items) ...[_formatItem(item), ''],
    ].join('\n');
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Список переносов скопирован')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Переносы занятий'),
        actions: [
          IconButton(
            tooltip: 'Скопировать список',
            icon: const Icon(Icons.copy_all_outlined),
            onPressed: _items.isEmpty ? null : _copyAll,
          ),
          IconButton(icon: const Icon(Icons.refresh), onPressed: _load),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(onPressed: _load, child: const Text('Повторить')),
          ],
        ),
      );
    }
    if (_items.isEmpty) {
      return const Center(child: Text('Переносов занятий пока нет'));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _items.length,
      itemBuilder: (context, index) {
        final item = _items[index];
        final oldStart =
            DateTime.tryParse(item['old_start_at']?.toString() ?? '');
        final newStart =
            DateTime.tryParse(item['new_start_at']?.toString() ?? '');
        final changedAt =
            DateTime.tryParse(item['changed_at']?.toString() ?? '');
        final group = item['group_name']?.toString();
        final client = item['client_name']?.toString();
        final count = (item['participants_count'] as num?)?.toInt() ?? 0;
        final title = group != null && group.isNotEmpty
            ? '$group${count > 0 ? ' · $count чел.' : ''}'
            : (client ?? 'Занятие');
        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.swap_horiz, color: Colors.orange),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${oldStart == null ? '—' : CenterTime.format(oldStart, 'dd.MM.yyyy HH:mm')}'
                        ' → '
                        '${newStart == null ? '—' : CenterTime.format(newStart, 'dd.MM.yyyy HH:mm')}',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(title),
                if (item['room_name'] != null)
                  Text(
                    'Помещение: ${item['room_name']}',
                    style: TextStyle(color: Colors.grey.shade700),
                  ),
                if (item['reason'] != null &&
                    item['reason'].toString().isNotEmpty)
                  Text(
                    'Причина: ${item['reason']}',
                    style: TextStyle(color: Colors.grey.shade700),
                  ),
                const SizedBox(height: 4),
                Text(
                  [
                    if (item['changed_by_name'] != null)
                      'Перенёс: ${item['changed_by_name']}',
                    if (changedAt != null)
                      CenterTime.format(changedAt, 'dd.MM.yyyy HH:mm'),
                  ].join(' · '),
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
