import 'dart:convert';

import 'package:fitman_app/modules/notifications/models/notification_admin_models.dart';
import 'package:fitman_app/services/api/notification_settings_api.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Администрирование внешних каналов: настройки, шаблоны, журнал и роли.
class NotificationChannelsAdminScreen extends StatefulWidget {
  const NotificationChannelsAdminScreen({super.key});

  @override
  State<NotificationChannelsAdminScreen> createState() =>
      _NotificationChannelsAdminScreenState();
}

class _NotificationChannelsAdminScreenState
    extends State<NotificationChannelsAdminScreen> {
  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Каналы уведомлений'),
          bottom: const TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: 'Каналы'),
              Tab(text: 'Шаблоны'),
              Tab(text: 'Журнал'),
              Tab(text: 'Роли'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _ChannelsTab(),
            _TemplatesTab(),
            _DeliveriesTab(),
            _RoleDefaultsTab(),
          ],
        ),
      ),
    );
  }
}

class _ChannelsTab extends StatefulWidget {
  const _ChannelsTab();

  @override
  State<_ChannelsTab> createState() => _ChannelsTabState();
}

class _ChannelsTabState extends State<_ChannelsTab> {
  final NotificationSettingsApi _api = NotificationSettingsApi();
  List<NotificationChannelSettingsItem> _items = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (mounted) setState(() => _loading = true);
    try {
      final items = await _api.getChannelSettings();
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

  Future<void> _edit(NotificationChannelSettingsItem item) async {
    final configController = TextEditingController(
      text: const JsonEncoder.withIndent('  ').convert(item.config),
    );
    final secretsController = TextEditingController();
    final envController = TextEditingController(
      text: item.credentialEnvVar ?? '',
    );
    final timeoutController = TextEditingController(
      text: '${item.timeoutSeconds}',
    );
    final attemptsController = TextEditingController(
      text: '${item.maxAttempts}',
    );
    final batchController = TextEditingController(text: '${item.batchSize}');
    final retryBaseController = TextEditingController(
      text: '${item.retryBaseSeconds}',
    );
    final retryMaxController = TextEditingController(
      text: '${item.retryMaxSeconds}',
    );
    final rateController = TextEditingController(
      text: '${item.rateLimitPerMinute}',
    );
    final dailyController = TextEditingController(
      text: item.dailyLimit?.toString() ?? '',
    );
    var enabled = item.enabled;
    var testMode = item.testMode;
    var clearCredentials = false;
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(
            'Канал ${notificationChannelLabels[item.channel] ?? item.channel}',
          ),
          content: SizedBox(
            width: 560,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Канал включён'),
                    subtitle: const Text(
                      'Пока канал выключен, задания Email/SMS/Push не '
                      'отправляются. События в приложении работают как раньше.',
                    ),
                    value: enabled,
                    onChanged: (value) => setDialogState(() => enabled = value),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Тестовый режим'),
                    subtitle: const Text(
                      'Метка режима для администратора; реальная отправка '
                      'выполняется только при включённом канале.',
                    ),
                    value: testMode,
                    onChanged: (value) =>
                        setDialogState(() => testMode = value),
                  ),
                  TextField(
                    controller: configController,
                    maxLines: 9,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Конфигурация провайдера (JSON)',
                      helperText:
                          'SMTP: host, port, ssl, starttls, from, reply_to, from_name. '
                          'SMS: url, method, headers, body, auth, success_path, '
                          'success_values, external_id_path. Push: project_id.',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: secretsController,
                    obscureText: true,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText:
                          'Секреты (JSON, записываются только при вводе)',
                      helperText: item.hasCredentials
                          ? 'Секреты уже сохранены в зашифрованном виде. '
                                'Оставьте поле пустым, чтобы не менять.'
                          : 'SMTP: username/password. SMS: token/password. '
                                'FCM: service_account_json.',
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Очистить сохранённые секреты'),
                    value: clearCredentials,
                    onChanged: (value) =>
                        setDialogState(() => clearCredentials = value == true),
                  ),
                  TextField(
                    controller: envController,
                    decoration: const InputDecoration(
                      labelText: 'Имя переменной окружения с секретами',
                      hintText: 'NOTIFICATION_SMTP_SECRETS',
                      helperText:
                          'Альтернатива БД: JSON-секреты в env. Секреты не '
                          'возвращаются через API и не пишутся в аудит.',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      SizedBox(
                        width: 150,
                        child: TextField(
                          controller: timeoutController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Таймаут, с',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 150,
                        child: TextField(
                          controller: attemptsController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Попыток',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 150,
                        child: TextField(
                          controller: batchController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Батч',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 150,
                        child: TextField(
                          controller: rateController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Лимит в минуту',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 150,
                        child: TextField(
                          controller: retryBaseController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Повтор, база с',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 150,
                        child: TextField(
                          controller: retryMaxController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Повтор, максимум с',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 150,
                        child: TextField(
                          controller: dailyController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Суточный лимит',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Отмена'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Сохранить'),
            ),
          ],
        ),
      ),
    );
    if (saved != true) {
      configController.dispose();
      secretsController.dispose();
      envController.dispose();
      timeoutController.dispose();
      attemptsController.dispose();
      batchController.dispose();
      retryBaseController.dispose();
      retryMaxController.dispose();
      rateController.dispose();
      dailyController.dispose();
      return;
    }
    try {
      final config = jsonDecode(configController.text.trim());
      if (config is! Map) {
        throw const FormatException('Конфигурация должна быть JSON-объектом');
      }
      Map<String, dynamic>? secrets;
      if (secretsController.text.trim().isNotEmpty) {
        final parsed = jsonDecode(secretsController.text.trim());
        if (parsed is! Map) {
          throw const FormatException('Секреты должны быть JSON-объектом');
        }
        secrets = Map<String, dynamic>.from(parsed);
      }
      int? intOrNull(TextEditingController controller) {
        final raw = controller.text.trim();
        return raw.isEmpty ? null : int.parse(raw);
      }

      await _api.saveChannelSettings(item.channel, {
        'enabled': enabled,
        'test_mode': testMode,
        'config': Map<String, dynamic>.from(config),
        'credential_env_var': envController.text.trim(),
        'clear_credentials': clearCredentials,
        'credentials': ?secrets,
        'timeout_seconds': int.parse(timeoutController.text.trim()),
        'max_attempts': int.parse(attemptsController.text.trim()),
        'batch_size': int.parse(batchController.text.trim()),
        'retry_base_seconds': int.parse(retryBaseController.text.trim()),
        'retry_max_seconds': int.parse(retryMaxController.text.trim()),
        'rate_limit_per_minute': int.parse(rateController.text.trim()),
        'daily_limit': intOrNull(dailyController),
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Настройки канала сохранены')),
      );
      await _load();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Не удалось сохранить: $error')));
    } finally {
      configController.dispose();
      secretsController.dispose();
      envController.dispose();
      timeoutController.dispose();
      attemptsController.dispose();
      batchController.dispose();
      retryBaseController.dispose();
      retryMaxController.dispose();
      rateController.dispose();
      dailyController.dispose();
    }
  }

  Future<void> _test(NotificationChannelSettingsItem item) async {
    final recipientController = TextEditingController();
    final titleController = TextEditingController();
    final bodyController = TextEditingController();
    final send = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Тест канала ${item.channel}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: recipientController,
              decoration: const InputDecoration(
                labelText: 'Email / телефон / FCM-токен',
                border: OutlineInputBorder(),
              ),
            ),
            if (item.channel == 'email') ...[
              const SizedBox(height: 8),
              TextField(
                controller: titleController,
                decoration: const InputDecoration(labelText: 'Тема'),
              ),
              TextField(
                controller: bodyController,
                decoration: const InputDecoration(labelText: 'Текст'),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Отправить тест'),
          ),
        ],
      ),
    );
    if (send != true) {
      recipientController.dispose();
      titleController.dispose();
      bodyController.dispose();
      return;
    }
    try {
      final result = await _api.testChannel(
        item.channel,
        recipient: recipientController.text.trim(),
        title: titleController.text.trim().isEmpty
            ? null
            : titleController.text.trim(),
        body: bodyController.text.trim().isEmpty
            ? null
            : bodyController.text.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result['ok'] == true
                ? 'Тестовое сообщение принято провайдером'
                : 'Ошибка теста: ${result['error'] ?? 'неизвестно'}',
          ),
        ),
      );
      await _load();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Ошибка теста: $error')));
    } finally {
      recipientController.dispose();
      titleController.dispose();
      bodyController.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Не удалось загрузить каналы: $_error',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: _load, child: const Text('Повторить')),
          ],
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        const Card(
          child: Padding(
            padding: EdgeInsets.all(12),
            child: Text(
              'Секреты SMTP/SMS/FCM хранятся только зашифрованными или в '
              'переменных окружения. В интерфейсе и журнале они не '
              'показываются. Для реальной отправки укажите настройки '
              'провайдера и включите канал.',
            ),
          ),
        ),
        for (final item in _items)
          Card(
            child: ListTile(
              leading: Icon(switch (item.channel) {
                'email' => Icons.email_outlined,
                'sms' => Icons.sms_outlined,
                _ => Icons.notifications_active_outlined,
              }),
              title: Text(
                '${notificationChannelLabels[item.channel] ?? item.channel} · '
                '${item.enabled ? 'включён' : 'выключен'}',
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Провайдер: ${item.provider}'),
                  Text(
                    'Повторы: ${item.maxAttempts}, таймаут ${item.timeoutSeconds} с, '
                    'лимит ${item.rateLimitPerMinute}/мин, батч ${item.batchSize}',
                  ),
                  if (item.lastTestAt != null)
                    Text(
                      'Последний тест: ${item.lastTestOk == true ? 'успешно' : 'ошибка'}'
                      '${item.lastTestMessage != null ? ' — ${item.lastTestMessage}' : ''}',
                    ),
                ],
              ),
              isThreeLine: true,
              trailing: Wrap(
                spacing: 4,
                children: [
                  IconButton(
                    tooltip: 'Настроить',
                    onPressed: () => _edit(item),
                    icon: const Icon(Icons.edit_outlined),
                  ),
                  IconButton(
                    tooltip: 'Тестовая отправка',
                    onPressed: () => _test(item),
                    icon: const Icon(Icons.send_outlined),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _TemplatesTab extends StatefulWidget {
  const _TemplatesTab();

  @override
  State<_TemplatesTab> createState() => _TemplatesTabState();
}

class _TemplatesTabState extends State<_TemplatesTab> {
  final NotificationSettingsApi _api = NotificationSettingsApi();
  List<NotificationTemplateItem> _items = const [];
  String? _eventFilter;
  String? _channelFilter;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (mounted) setState(() => _loading = true);
    try {
      final items = await _api.getTemplates(
        eventType: _eventFilter,
        channel: _channelFilter,
      );
      if (!mounted) return;
      setState(() {
        _items = items;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось загрузить шаблоны: $error')),
      );
    }
  }

  Future<void> _edit([NotificationTemplateItem? existing]) async {
    final subjectController = TextEditingController(
      text: existing?.subject ?? '{{title}}',
    );
    final bodyController = TextEditingController(
      text: existing?.body ?? '{{body}}',
    );
    final htmlController = TextEditingController(
      text: existing?.htmlBody ?? '',
    );
    var eventType = existing?.eventType ?? 'lesson_reminder';
    var channel = existing?.channel ?? 'email';
    var locale = existing?.locale ?? 'ru';
    var active = existing?.isActive ?? true;
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(
            existing == null
                ? 'Новый шаблон'
                : 'Шаблон ${existing.eventType} / ${existing.channel}',
          ),
          content: SizedBox(
            width: 600,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (existing == null) ...[
                    DropdownButtonFormField<String>(
                      initialValue: eventType,
                      decoration: const InputDecoration(labelText: 'Событие'),
                      items: [
                        for (final event in notificationEventCodes)
                          DropdownMenuItem(
                            value: event,
                            child: Text(
                              notificationEventLabels[event] ?? event,
                            ),
                          ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() => eventType = value);
                        }
                      },
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: channel,
                            decoration: const InputDecoration(
                              labelText: 'Канал',
                            ),
                            items: [
                              for (final item in notificationChannelCodes)
                                DropdownMenuItem(
                                  value: item,
                                  child: Text(
                                    notificationChannelLabels[item] ?? item,
                                  ),
                                ),
                            ],
                            onChanged: (value) {
                              if (value != null) {
                                setDialogState(() => channel = value);
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextFormField(
                            initialValue: locale,
                            decoration: const InputDecoration(
                              labelText: 'Локаль',
                            ),
                            onChanged: (value) => locale = value.trim().isEmpty
                                ? 'ru'
                                : value.trim(),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                  ],
                  TextField(
                    controller: subjectController,
                    decoration: const InputDecoration(
                      labelText: 'Тема (Email/Push)',
                      helperText: 'Например: {{title}}',
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: bodyController,
                    maxLines: 7,
                    decoration: const InputDecoration(
                      labelText: 'Текст',
                      helperText:
                          'Переменные: {{client_name}}, {{training_time}}, '
                          '{{lesson_title}}, {{sender_name}}, {{chat_fragment}}, '
                          '{{title}}, {{body}}, {{deep_link}}. Неизвестная '
                          'переменная или незакрытая скобка — ошибка сохранения.',
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: htmlController,
                    maxLines: 5,
                    decoration: const InputDecoration(
                      labelText: 'HTML (только Email, необязательно)',
                    ),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Шаблон активен'),
                    value: active,
                    onChanged: (value) => setDialogState(() => active = value),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Отмена'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Сохранить'),
            ),
          ],
        ),
      ),
    );
    if (saved == true) {
      try {
        await _api.saveTemplate(
          NotificationTemplateItem(
            id: existing?.id ?? '',
            eventType: eventType,
            channel: channel,
            locale: locale,
            subject: subjectController.text.trim(),
            body: bodyController.text.trim(),
            htmlBody: htmlController.text.trim().isEmpty
                ? null
                : htmlController.text.trim(),
            isActive: active,
            isDefault: existing?.isDefault ?? false,
            version: existing?.version ?? 1,
          ),
        );
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('Шаблон сохранён')));
        }
        await _load();
      } catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Не удалось сохранить шаблон: $error')),
          );
        }
      }
    }
    subjectController.dispose();
    bodyController.dispose();
    htmlController.dispose();
  }

  Future<void> _test(NotificationTemplateItem item) async {
    final recipientController = TextEditingController();
    final send = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Тестовая отправка шаблона'),
        content: TextField(
          controller: recipientController,
          decoration: const InputDecoration(
            labelText: 'Получатель (email, телефон или FCM-токен)',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Отправить'),
          ),
        ],
      ),
    );
    if (send == true) {
      try {
        final result = await _api.testTemplate(
          item.id,
          recipient: recipientController.text.trim(),
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                result['ok'] == true
                    ? 'Тестовое сообщение принято провайдером'
                    : 'Ошибка: ${result['error'] ?? 'неизвестно'}',
              ),
            ),
          );
        }
      } catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Ошибка теста: $error')));
        }
      }
    }
    recipientController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(8),
          child: Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String?>(
                  initialValue: _eventFilter,
                  decoration: const InputDecoration(labelText: 'Событие'),
                  items: [
                    const DropdownMenuItem(
                      value: null,
                      child: Text('Все события'),
                    ),
                    for (final event in notificationEventCodes)
                      DropdownMenuItem(
                        value: event,
                        child: Text(notificationEventLabels[event] ?? event),
                      ),
                  ],
                  onChanged: (value) {
                    setState(() => _eventFilter = value);
                    _load();
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButtonFormField<String?>(
                  initialValue: _channelFilter,
                  decoration: const InputDecoration(labelText: 'Канал'),
                  items: [
                    const DropdownMenuItem(
                      value: null,
                      child: Text('Все каналы'),
                    ),
                    for (final channel in notificationChannelCodes)
                      DropdownMenuItem(
                        value: channel,
                        child: Text(
                          notificationChannelLabels[channel] ?? channel,
                        ),
                      ),
                  ],
                  onChanged: (value) {
                    setState(() => _channelFilter = value);
                    _load();
                  },
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: 'Новый шаблон',
                onPressed: () => _edit(),
                icon: const Icon(Icons.add),
              ),
            ],
          ),
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _items.isEmpty
              ? const Center(child: Text('Шаблонов нет'))
              : ListView.builder(
                  padding: const EdgeInsets.all(8),
                  itemCount: _items.length,
                  itemBuilder: (context, index) {
                    final item = _items[index];
                    return Card(
                      child: ListTile(
                        title: Text(
                          '${notificationEventLabels[item.eventType] ?? item.eventType} · '
                          '${notificationChannelLabels[item.channel] ?? item.channel} · ${item.locale}',
                        ),
                        subtitle: Text(
                          '${item.subject.isEmpty ? '' : '${item.subject}\n'}${item.body}',
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ),
                        isThreeLine: true,
                        trailing: Wrap(
                          spacing: 4,
                          children: [
                            Chip(
                              label: Text(
                                item.isActive ? 'v${item.version}' : 'выкл',
                              ),
                            ),
                            PopupMenuButton<String>(
                              onSelected: (value) {
                                if (value == 'edit') _edit(item);
                                if (value == 'test') _test(item);
                              },
                              itemBuilder: (_) => const [
                                PopupMenuItem(
                                  value: 'edit',
                                  child: Text('Редактировать'),
                                ),
                                PopupMenuItem(
                                  value: 'test',
                                  child: Text('Тестовая отправка'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _DeliveriesTab extends StatefulWidget {
  const _DeliveriesTab();

  @override
  State<_DeliveriesTab> createState() => _DeliveriesTabState();
}

class _DeliveriesTabState extends State<_DeliveriesTab> {
  final NotificationSettingsApi _api = NotificationSettingsApi();
  List<NotificationDeliveryItem> _items = const [];
  String? _channel;
  String? _status;
  String? _eventType;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (mounted) setState(() => _loading = true);
    try {
      final items = await _api.getDeliveries(
        channel: _channel,
        status: _status,
        eventType: _eventType,
        limit: 200,
      );
      if (!mounted) return;
      setState(() {
        _items = items;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось загрузить журнал: $error')),
      );
    }
  }

  Future<void> _act(NotificationDeliveryItem item, String action) async {
    try {
      if (action == 'retry') await _api.retryDelivery(item.id);
      if (action == 'cancel') await _api.cancelDelivery(item.id);
      await _load();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Действие не выполнено: $error')),
        );
      }
    }
  }

  Future<void> _export() async {
    try {
      final csv = await _api.exportDeliveries(
        channel: _channel,
        status: _status,
        eventType: _eventType,
      );
      await Clipboard.setData(ClipboardData(text: csv));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Журнал CSV скопирован в буфер обмена')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Не удалось экспортировать журнал: $error')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(8),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              DropdownButton<String?>(
                value: _channel,
                hint: const Text('Все каналы'),
                items: [
                  const DropdownMenuItem(
                    value: null,
                    child: Text('Все каналы'),
                  ),
                  for (final channel in const ['email', 'sms', 'push'])
                    DropdownMenuItem(
                      value: channel,
                      child: Text(
                        notificationChannelLabels[channel] ?? channel,
                      ),
                    ),
                ],
                onChanged: (value) {
                  setState(() => _channel = value);
                  _load();
                },
              ),
              DropdownButton<String?>(
                value: _status,
                hint: const Text('Все статусы'),
                items: [
                  const DropdownMenuItem(
                    value: null,
                    child: Text('Все статусы'),
                  ),
                  for (final status in const [
                    'pending',
                    'processing',
                    'sent',
                    'delivered',
                    'failed',
                    'dead_letter',
                    'cancelled',
                    'suppressed',
                  ])
                    DropdownMenuItem(
                      value: status,
                      child: Text(_deliveryStatusLabel(status)),
                    ),
                ],
                onChanged: (value) {
                  setState(() => _status = value);
                  _load();
                },
              ),
              DropdownButton<String?>(
                value: _eventType,
                hint: const Text('Все события'),
                items: [
                  const DropdownMenuItem(
                    value: null,
                    child: Text('Все события'),
                  ),
                  for (final event in notificationEventCodes)
                    DropdownMenuItem(
                      value: event,
                      child: Text(notificationEventLabels[event] ?? event),
                    ),
                ],
                onChanged: (value) {
                  setState(() => _eventType = value);
                  _load();
                },
              ),
              OutlinedButton.icon(
                onPressed: _export,
                icon: const Icon(Icons.download_outlined),
                label: const Text('Экспорт CSV'),
              ),
              IconButton(
                tooltip: 'Обновить',
                onPressed: _load,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _items.isEmpty
              ? const Center(child: Text('Доставок нет'))
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(8),
                    itemCount: _items.length,
                    itemBuilder: (context, index) {
                      final item = _items[index];
                      return Card(
                        child: ListTile(
                          title: Text(
                            '${notificationEventLabels[item.eventType] ?? item.eventType} · '
                            '${notificationChannelLabels[item.channel] ?? item.channel} · '
                            '${_deliveryStatusLabel(item.status)}',
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${item.recipientMasked.isEmpty ? 'получатель скрыт' : item.recipientMasked}'
                                '${item.createdAt == null ? '' : ' · ${_formatDate(item.createdAt!)}'} · попыток: ${item.attemptCount}',
                              ),
                              if (item.error != null && item.error!.isNotEmpty)
                                Text(
                                  item.error!,
                                  style: TextStyle(
                                    color: Theme.of(context).colorScheme.error,
                                  ),
                                ),
                            ],
                          ),
                          trailing: PopupMenuButton<String>(
                            onSelected: (value) => _act(item, value),
                            itemBuilder: (_) => [
                              if (const [
                                'dead_letter',
                                'failed',
                                'cancelled',
                                'suppressed',
                              ].contains(item.status))
                                const PopupMenuItem(
                                  value: 'retry',
                                  child: Text('Повторить'),
                                ),
                              if (const [
                                'pending',
                                'failed',
                              ].contains(item.status))
                                const PopupMenuItem(
                                  value: 'cancel',
                                  child: Text('Отменить'),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }

  String _deliveryStatusLabel(String status) => switch (status) {
    'pending' => 'ожидает',
    'processing' => 'в обработке',
    'sent' => 'отправлено',
    'delivered' => 'доставлено',
    'failed' => 'ошибка, будет повтор',
    'dead_letter' => 'dead-letter',
    'cancelled' => 'отменено',
    'suppressed' => 'пропущено',
    _ => status,
  };

  String _formatDate(DateTime date) {
    final local = date.toLocal();
    String two(int value) => value.toString().padLeft(2, '0');
    return '${two(local.day)}.${two(local.month)} ${two(local.hour)}:${two(local.minute)}';
  }
}

class _RoleDefaultsTab extends StatefulWidget {
  const _RoleDefaultsTab();

  @override
  State<_RoleDefaultsTab> createState() => _RoleDefaultsTabState();
}

class _RoleDefaultsTabState extends State<_RoleDefaultsTab> {
  final NotificationSettingsApi _api = NotificationSettingsApi();
  final Map<String, bool> _values = {};
  late String _role = 'client';
  bool _loading = true;
  bool _saving = false;

  static const roles = ['admin', 'manager', 'trainer', 'instructor', 'client'];
  static const roleLabels = {
    'admin': 'Администратор',
    'manager': 'Менеджер',
    'trainer': 'Тренер',
    'instructor': 'Инструктор',
    'client': 'Клиент',
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    try {
      final items = await _api.getRoleDefaults();
      if (!mounted) return;
      setState(() {
        _values
          ..clear()
          ..addAll({
            for (final item in items)
              '${item.roleName}|${item.eventType}|${item.channel}':
                  item.enabled,
          });
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось загрузить значения ролей: $error')),
      );
    }
  }

  bool _value(String event, String channel) {
    return _values['$_role|$event|$channel'] ??
        (channel == 'in_app' ||
            (channel == 'push' && event == 'lesson_reminder'));
  }

  Future<void> _toggle(String event, String channel, bool value) async {
    if (_saving) return;
    _saving = true;
    try {
      await _api.saveRoleDefault(
        roleName: _role,
        eventType: event,
        channel: channel,
        enabled: value,
      );
      if (mounted) {
        setState(() => _values['$_role|$event|$channel'] = value);
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Не удалось сохранить значение роли: $error')),
        );
      }
    } finally {
      _saving = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(8),
          child: DropdownButtonFormField<String>(
            initialValue: _role,
            decoration: const InputDecoration(labelText: 'Роль'),
            items: [
              for (final role in roles)
                DropdownMenuItem(
                  value: role,
                  child: Text(roleLabels[role] ?? role),
                ),
            ],
            onChanged: (value) {
              if (value != null) setState(() => _role = value);
            },
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            'Значения по умолчанию для новых пользователей. Пользователь '
            'может переопределить их на своём экране настроек. Изменения '
            'записываются в аудит.',
          ),
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(8),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      columnSpacing: 8,
                      columns: [
                        const DataColumn(label: Text('Событие')),
                        for (final channel in notificationChannelCodes)
                          DataColumn(
                            label: Text(
                              notificationChannelLabels[channel] ?? channel,
                            ),
                          ),
                      ],
                      rows: [
                        for (final event in notificationEventCodes)
                          DataRow(
                            cells: [
                              DataCell(
                                SizedBox(
                                  width: 190,
                                  child: Text(
                                    notificationEventLabels[event] ?? event,
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ),
                              ),
                              for (final channel in notificationChannelCodes)
                                DataCell(
                                  Checkbox(
                                    value: _value(event, channel),
                                    onChanged: (value) =>
                                        _toggle(event, channel, value == true),
                                  ),
                                ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}
