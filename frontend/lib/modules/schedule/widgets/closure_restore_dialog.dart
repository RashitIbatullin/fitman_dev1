import 'package:flutter/material.dart';

import '../../../services/api_service.dart';
import '../../../utils/center_time.dart';

/// Диалог восстановления занятий после снятия разового закрытия.
///
/// Показывает отменённые закрытием будущие занятия и конфликты на текущий
/// момент. Восстанавливаются только занятия без конфликтов; остальные
/// попадают в отчёт как пропущенные — их можно создать заново.
class ClosureRestoreDialog extends StatefulWidget {
  const ClosureRestoreDialog({
    super.key,
    required this.closureId,
    required this.isRoomClosure,
  });

  final String closureId;
  final bool isRoomClosure;

  @override
  State<ClosureRestoreDialog> createState() => _ClosureRestoreDialogState();
}

class _ClosureRestoreDialogState extends State<ClosureRestoreDialog> {
  final _commentController = TextEditingController();
  final _selected = <String>{};
  List<Map<String, dynamic>> _lessons = const [];
  bool _isLoading = true;
  bool _isSubmitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final rows = widget.isRoomClosure
          ? await ApiService.previewRoomClosureRestore(widget.closureId)
          : await ApiService.previewCenterClosureRestore(widget.closureId);
      if (!mounted) return;
      final lessons = [
        for (final row in rows) (row as Map).cast<String, dynamic>(),
      ];
      setState(() {
        _lessons = lessons;
        _selected
          ..clear()
          ..addAll([
            for (final lesson in lessons)
              if (lesson['can_restore'] == true) lesson['id'].toString(),
          ]);
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = 'Не удалось проверить занятия: $error';
      });
    }
  }

  bool _isSelectable(Map<String, dynamic> lesson) =>
      lesson['can_restore'] == true;

  Future<void> _submit() async {
    if (_isSubmitting || _selected.isEmpty) return;
    setState(() {
      _isSubmitting = true;
      _error = null;
    });
    try {
      final result = widget.isRoomClosure
          ? await ApiService.restoreRoomClosureLessons(
              widget.closureId,
              lessonIds: _selected.toList(),
              comment: _commentController.text,
            )
          : await ApiService.restoreCenterClosureLessons(
              widget.closureId,
              lessonIds: _selected.toList(),
              comment: _commentController.text,
            );
      if (!mounted) return;
      Navigator.pop(context, {
        'restored': (result['restored'] as List?)?.length ?? 0,
        'skipped': (result['skipped'] as List?)?.length ?? 0,
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _error = 'Не удалось восстановить занятия: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 24),
      title: const Text('Восстановить занятия'),
      content: SizedBox(
        width: width > 720 ? 640 : width - 48,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Закрытие снято, центр снова работает по обычному расписанию. '
                'Занятия из списка можно вернуть в расписание. Если ресурсы '
                'заняты, занятие пропускается: его нужно создать заново.',
              ),
              const Divider(height: 24),
              if (_isLoading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: LinearProgressIndicator(),
                )
              else if (_lessons.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    'Будущих отменённых занятий нет — восстанавливать нечего.',
                  ),
                )
              else
                _buildLessons(),
              if (_lessons.isNotEmpty) ...[
                const Divider(height: 24),
                TextField(
                  controller: _commentController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Комментарий',
                    helperText: 'Необязательно: попадёт в историю занятий',
                  ),
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(
                  _error!,
                  style: const TextStyle(color: Colors.red, fontSize: 12),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSubmitting ? null : () => Navigator.pop(context),
          child: const Text('Назад'),
        ),
        FilledButton(
          onPressed: _isSubmitting || _selected.isEmpty ? null : _submit,
          child: Text(
            _isSubmitting
                ? 'Восстанавливаем…'
                : 'Восстановить (${_selected.length})',
          ),
        ),
      ],
    );
  }

  Widget _buildLessons() {
    final available = _lessons.where(_isSelectable).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Можно восстановить: $available из ${_lessons.length}',
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 4),
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 280),
          child: ListView.separated(
            shrinkWrap: true,
            itemCount: _lessons.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final lesson = _lessons[index];
              final selectable = _isSelectable(lesson);
              final id = lesson['id'].toString();
              final conflicts = [
                for (final item in (lesson['conflicts'] as List? ?? const []))
                  item.toString(),
              ];
              return CheckboxListTile(
                value: selectable && _selected.contains(id),
                onChanged: selectable
                    ? (value) => setState(() {
                        if (value == true) {
                          _selected.add(id);
                        } else {
                          _selected.remove(id);
                        }
                      })
                    : null,
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
                secondary: Icon(
                  selectable ? Icons.event_available : Icons.event_busy,
                  color: selectable ? Colors.green : Colors.orange,
                ),
                title: Text(_lessonTitle(lesson)),
                subtitle: Text(
                  selectable
                      ? _lessonWho(lesson)
                      : 'Нельзя восстановить: ${conflicts.join('; ')}',
                  style: TextStyle(
                    color: selectable ? Colors.grey.shade700 : Colors.orange,
                    fontSize: 12,
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  static String _lessonTitle(Map<String, dynamic> lesson) {
    final start = DateTime.tryParse(lesson['start_plan_at']?.toString() ?? '');
    final finish = DateTime.tryParse(
      lesson['finish_plan_at']?.toString() ?? '',
    );
    if (start == null) return 'Занятие';
    final time = CenterTime.format(start, 'dd.MM.yyyy HH:mm');
    final end = finish == null ? '' : '–${CenterTime.format(finish, 'HH:mm')}';
    return '$time$end';
  }

  static String _lessonWho(Map<String, dynamic> lesson) {
    final parts =
        [
              lesson['client_name'],
              lesson['group_name'],
              lesson['trainer_name'],
              lesson['room_name'],
            ]
            .whereType<String>()
            .map((part) => part.trim())
            .where((part) => part.isNotEmpty)
            .toList();
    return parts.join(' · ');
  }
}

/// Открывает диалог восстановления и возвращает число восстановленных
/// и пропущенных занятий.
Future<Map<String, dynamic>?> showClosureRestoreDialog(
  BuildContext context, {
  required String closureId,
  required bool isRoomClosure,
}) {
  return showDialog<Map<String, dynamic>>(
    context: context,
    builder: (context) => ClosureRestoreDialog(
      closureId: closureId,
      isRoomClosure: isRoomClosure,
    ),
  );
}
