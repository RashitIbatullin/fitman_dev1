import 'package:fitman_app/services/api_service.dart';
import 'package:fitman_app/modules/groups/providers/group_providers.dart';
import 'package:fitman_common/modules/groups/analytic_group.model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Открывает диалог массовой рассылки участникам аналитической группы.
///
/// Возвращает `true`, если рассылка отправлена.
Future<bool> showAnalyticGroupMailingDialog(
  BuildContext context,
  WidgetRef ref,
  AnalyticGroup group,
) async {
  if (group.id == null) return false;
  final sent = await showDialog<bool>(
    context: context,
    builder: (_) => _AnalyticGroupMailingDialog(group: group),
  );
  if (sent == true) {
    ref.invalidate(analyticGroupMailingsProvider(group.id!));
  }
  return sent == true;
}

class _AnalyticGroupMailingDialog extends StatefulWidget {
  const _AnalyticGroupMailingDialog({required this.group});

  final AnalyticGroup group;

  @override
  State<_AnalyticGroupMailingDialog> createState() =>
      _AnalyticGroupMailingDialogState();
}

class _AnalyticGroupMailingDialogState
    extends State<_AnalyticGroupMailingDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _bodyController = TextEditingController();
  bool _isSending = false;
  String? _error;

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_isSending || !_formKey.currentState!.validate()) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _isSending = true;
      _error = null;
    });
    try {
      await ApiService.sendAnalyticGroupMailing(
        widget.group.id!,
        title: _titleController.text.trim(),
        body: _bodyController.text.trim(),
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
      messenger.showSnackBar(
        const SnackBar(content: Text('Рассылка отправлена участникам группы')),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isSending = false;
        _error = 'Не удалось отправить рассылку: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Рассылка: ${widget.group.name}'),
      content: SizedBox(
        width: 480,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Уведомление получат ${widget.group.clientIds.length} '
                  'участников группы. Сообщение появится в их уведомлениях '
                  'в приложении.',
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _titleController,
                  autofocus: true,
                  maxLength: 255,
                  decoration: const InputDecoration(
                    labelText: 'Тема',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Укажите тему рассылки'
                      : null,
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _bodyController,
                  minLines: 3,
                  maxLines: 6,
                  maxLength: 2000,
                  decoration: const InputDecoration(
                    labelText: 'Текст сообщения',
                    border: OutlineInputBorder(),
                    alignLabelWithHint: true,
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Укажите текст сообщения'
                      : null,
                ),
                if (_error != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSending ? null : () => Navigator.of(context).pop(false),
          child: const Text('Отмена'),
        ),
        FilledButton.icon(
          onPressed: _isSending ? null : _send,
          icon: _isSending
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.send),
          label: const Text('Отправить'),
        ),
      ],
    );
  }
}
