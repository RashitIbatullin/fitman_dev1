import 'package:fitman_app/modules/notifications/models/notification_admin_models.dart';
import 'package:fitman_app/services/api/notification_settings_api.dart';
import 'package:flutter/material.dart';

/// Кампании аналитической группы: статусы, статистика, отмена и повтор.
class AnalyticGroupCampaignsScreen extends StatefulWidget {
  const AnalyticGroupCampaignsScreen({
    super.key,
    required this.groupId,
    required this.groupName,
  });

  final String groupId;
  final String groupName;

  @override
  State<AnalyticGroupCampaignsScreen> createState() =>
      _AnalyticGroupCampaignsScreenState();
}

class _AnalyticGroupCampaignsScreenState
    extends State<AnalyticGroupCampaignsScreen> {
  final NotificationSettingsApi _api = NotificationSettingsApi();
  List<NotificationCampaignItem> _items = const [];
  bool _loading = true;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (mounted) setState(() => _loading = true);
    try {
      final items = await _api.getCampaigns(widget.groupId);
      if (!mounted) return;
      setState(() {
        _items = items;
        _loading = false;
        _error = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = '$error';
      });
    }
  }

  Future<void> _run(Future<void> Function() action, String success) async {
    if (_busy) return;
    _busy = true;
    try {
      await action();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(success)),
        );
      }
      await _load();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Действие не выполнено: $error')),
        );
      }
    } finally {
      _busy = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Рассылки: ${widget.groupName}'),
        actions: [
          IconButton(
            tooltip: 'Обновить',
            onPressed: _running ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Не удалось загрузить рассылки: $_error', textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  OutlinedButton(onPressed: _load, child: const Text('Повторить')),
                ],
              ),
            )
          : _items.isEmpty
          ? const Center(child: Text('Кампаний пока нет'))
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: _items.length,
                itemBuilder: (context, index) => _card(context, _items[index]),
              ),
            ),
    );
  }

  bool get _running => _busy;

  Widget _card(BuildContext context, NotificationCampaignItem item) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(item.title, style: Theme.of(context).textTheme.titleMedium),
                ),
                Chip(label: Text(_statusLabel(item.status))),
              ],
            ),
            const SizedBox(height: 4),
            Text(item.body, maxLines: 3, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              runSpacing: 4,
              children: [
                Text('Получателей: ${item.recipientsCount}'),
                Text('In-app: ${item.inAppCount}'),
                Text('Email: ${item.emailCount}'),
                Text('SMS: ${item.smsCount}'),
                Text('Push: ${item.pushCount}'),
              ],
            ),
            Wrap(
              spacing: 12,
              runSpacing: 4,
              children: [
                Text('Отправлено: ${item.sentCount}'),
                Text('Доставлено: ${item.deliveredCount}'),
                Text('Ошибок: ${item.failedCount}'),
                Text('Пропущено: ${item.suppressedCount}'),
              ],
            ),
            if (item.scheduledAt != null)
              Text('Запланировано: ${_formatDate(item.scheduledAt!)}'),
            if (item.createdAt != null)
              Text('Создано: ${_formatDate(item.createdAt!)}'),
            if (item.scheduledAt != null && item.status == 'scheduled') ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _busy
                    ? null
                    : () => _run(
                        () => _api.cancelCampaign(item.id),
                        'Запланированная рассылка отменена',
                      ),
                icon: const Icon(Icons.cancel_outlined),
                label: const Text('Отменить рассылку'),
              ),
            ],
            if (item.failedCount > 0) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _busy
                    ? null
                    : () => _run(() async {
                        await _api.retryCampaign(item.id);
                      }, 'Неудачные доставки возвращены в очередь'),
                icon: const Icon(Icons.replay),
                label: const Text('Повторить неудачные доставки'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _statusLabel(String status) => switch (status) {
    'draft' => 'черновик',
    'scheduled' => 'запланирована',
    'sending' => 'отправляется',
    'completed' => 'в очереди/завершена',
    'cancelled' => 'отменена',
    'failed' => 'ошибка',
    _ => status,
  };

  String _formatDate(DateTime date) {
    final local = date.toLocal();
    String two(int value) => value.toString().padLeft(2, '0');
    return '${two(local.day)}.${two(local.month)}.${local.year} '
        '${two(local.hour)}:${two(local.minute)}';
  }
}
