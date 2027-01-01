import 'package:fitman_app/modules/groups/providers/group_providers.dart';
import 'package:fitman_app/modules/notifications/models/notification_admin_models.dart';
import 'package:fitman_app/services/api/notification_settings_api.dart';
import 'package:fitman_common/modules/groups/analytic_group.model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Открывает диалог массовой рассылки участникам аналитической группы.
///
/// in-app уведомления создаются как раньше; Email/SMS/Push ставятся в
/// асинхронную очередь и учитывают согласия, контакты и тихие часы.
/// Возвращает `true`, если рассылка создана.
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
  final NotificationSettingsApi _api = NotificationSettingsApi();
  final _titleController = TextEditingController();
  final _bodyController = TextEditingController();
  final Set<String> _channels = {'in_app'};
  bool _isSending = false;
  bool _loadingPreview = false;
  bool _scheduled = false;
  DateTime? _scheduledAt;
  CampaignPreview? _preview;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadPreview());
  }

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  Future<void> _loadPreview() async {
    if (widget.group.id == null) return;
    setState(() => _loadingPreview = true);
    try {
      final preview = await _api.previewCampaign(
        groupId: widget.group.id!,
        channels: _channels.toList(),
      );
      if (!mounted) return;
      setState(() {
        _preview = preview;
        _loadingPreview = false;
        _error = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadingPreview = false;
        _error = 'Не удалось рассчитать получателей: $error';
      });
    }
  }

  Future<void> _toggleChannel(String channel, bool selected) async {
    final preview = _preview;
    if (selected &&
        channel != 'in_app' &&
        preview != null &&
        preview.channels[channel]?.enabled == false) {
      setState(() => _error = 'Канал не включён администратором');
      return;
    }
    setState(() {
      if (selected) {
        _channels.add(channel);
      } else {
        _channels.remove(channel);
      }
      _error = null;
    });
    await _loadPreview();
  }

  Future<void> _pickSchedule() async {
    final now = DateTime.now();
    final base = _scheduledAt ?? now.add(const Duration(hours: 1));
    final date = await showDatePicker(
      context: context,
      initialDate: base,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(base),
    );
    if (time == null || !mounted) return;
    final value = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    setState(() {
      _scheduledAt = value;
      _scheduled = value.isAfter(now);
    });
  }

  Future<void> _send() async {
    if (_isSending || !_formKey.currentState!.validate()) return;
    if (_channels.isEmpty) {
      setState(() => _error = 'Выберите хотя бы один канал');
      return;
    }
    if (_scheduled && (_scheduledAt == null || !_scheduledAt!.isAfter(DateTime.now()))) {
      setState(() => _error = 'Выберите время отправки в будущем');
      return;
    }
    final preview = _preview;
    if (preview != null) {
      final anyRecipients = _channels.any(
        (channel) => (preview.channels[channel]?.eligible ?? 0) > 0,
      );
      if (!anyRecipients) {
        setState(() => _error = 'Для выбранных каналов нет получателей');
        return;
      }
    }
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _isSending = true;
      _error = null;
    });
    try {
      await _api.createCampaign(
        groupId: widget.group.id!,
        title: _titleController.text.trim(),
        body: _bodyController.text.trim(),
        channels: _channels.toList(),
        scheduledAt: _scheduled ? _scheduledAt : null,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            _scheduled
                ? 'Рассылка запланирована. Состав автоматической группы будет пересчитан при отправке'
                : 'Рассылка поставлена в очередь. Статистика доступна в журнале рассылок',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isSending = false;
        _error = 'Не удалось создать рассылку: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final preview = _preview;
    final channelData = preview?.channels ?? const {};
    return AlertDialog(
      title: Text('Рассылка: ${widget.group.name}'),
      content: SizedBox(
        width: 560,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'В группе ${preview?.audienceCount ?? widget.group.clientIds.length} '
                  'получателей (без автора рассылки). '
                  '${widget.group.isAutoUpdate ? 'Автоматическая группа: состав пересчитывается на момент отправки.' : 'Состав группы фиксирован.'}',
                ),
                const SizedBox(height: 10),
                Text('Каналы', style: Theme.of(context).textTheme.titleSmall),
                for (final channel in notificationChannelCodes)
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    value: _channels.contains(channel),
                    onChanged: _loadingPreview
                        ? null
                        : (value) => _toggleChannel(channel, value == true),
                    title: Row(
                      children: [
                        Expanded(
                          child: Text(
                            notificationChannelLabels[channel] ?? channel,
                          ),
                        ),
                        if (channel != 'in_app' &&
                            channelData[channel]?.enabled == false)
                          const Chip(label: Text('выключен')),
                        if (preview != null && _channels.contains(channel))
                          Text(
                            'получателей: ${channelData[channel]?.eligible ?? 0}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                      ],
                    ),
                    subtitle: preview == null || !_channels.contains(channel)
                        ? null
                        : _skippedText(channelData[channel]),
                  ),
                if (_loadingPreview)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 6),
                    child: LinearProgressIndicator(),
                  ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _titleController,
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
                const Text(
                  'Email/SMS для массовых рассылок отправляются только при '
                  'явном согласии получателя (opt-in). Без email, телефона '
                  'или Push-токена канал пропускается и отражается в '
                  'статистике. SMS может быть платным.',
                  style: TextStyle(fontSize: 12),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Отложенная отправка'),
                  subtitle: Text(
                    _scheduled && _scheduledAt != null
                        ? 'Будет отправлено: ${_scheduledAt!.toLocal().toString().substring(0, 16)}'
                        : 'Запланированную рассылку можно отменить до начала отправки',
                  ),
                  value: _scheduled,
                  onChanged: (value) async {
                    if (value) {
                      await _pickSchedule();
                    } else {
                      setState(() {
                        _scheduled = false;
                        _scheduledAt = null;
                      });
                    }
                  },
                ),
                if (_scheduled)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: _pickSchedule,
                      icon: const Icon(Icons.schedule),
                      label: const Text('Изменить дату и время'),
                    ),
                  ),
                if (_error != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _error!,
                    style: TextStyle(color: Theme.of(context).colorScheme.error),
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
          onPressed: _isSending || _loadingPreview ? null : _send,
          icon: _isSending
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.send),
          label: Text(_scheduled ? 'Запланировать' : 'Отправить'),
        ),
      ],
    );
  }

  Widget? _skippedText(CampaignChannelPreview? preview) {
    if (preview == null || preview.skipped.isEmpty) return null;
    const labels = {
      'disabled': 'отключено пользователем',
      'no_consent': 'нет согласия',
      'no_contact': 'нет контакта',
      'no_email': 'нет email',
      'no_phone': 'нет телефона',
      'no_token': 'нет токена',
      'channel_disabled': 'канал выключен',
    };
    final text = preview.skipped.entries
        .map((entry) => '${labels[entry.key] ?? entry.key}: ${entry.value}')
        .join(', ');
    return Text('Пропущено — $text', style: const TextStyle(fontSize: 11));
  }
}
