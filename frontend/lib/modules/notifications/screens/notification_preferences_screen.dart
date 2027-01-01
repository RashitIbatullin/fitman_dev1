import 'package:fitman_app/modules/notifications/models/notification_admin_models.dart';
import 'package:fitman_app/modules/notifications/screens/notifications_screen.dart';
import 'package:fitman_app/services/api/notification_settings_api.dart';
import 'package:flutter/material.dart';

/// Пользовательские настройки каналов, событий, напоминаний и согласий.
class NotificationPreferencesScreen extends StatefulWidget {
  const NotificationPreferencesScreen({super.key});

  @override
  State<NotificationPreferencesScreen> createState() =>
      _NotificationPreferencesScreenState();
}

class _NotificationPreferencesScreenState
    extends State<NotificationPreferencesScreen> {
  final NotificationSettingsApi _api = NotificationSettingsApi();
  NotificationPreferences? _preferences;
  late bool _enabled;
  late bool _serviceEmail;
  late bool _serviceSms;
  late bool _marketingEmail;
  late bool _marketingSms;
  late int? _reminderMinutes;
  late int? _quietStart;
  late int? _quietEnd;
  late TextEditingController _timezoneController;
  final Map<String, Map<String, bool>> _matrix = {};
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _timezoneController = TextEditingController(text: 'Asia/Yekaterinburg');
    _enabled = true;
    _serviceEmail = true;
    _serviceSms = true;
    _marketingEmail = false;
    _marketingSms = false;
    _reminderMinutes = null;
    _quietStart = null;
    _quietEnd = null;
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _timezoneController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await _api.getPreferences();
      if (!mounted) return;
      setState(() {
        _apply(data);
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

  void _apply(NotificationPreferences data) {
    _preferences = data;
    _enabled = data.notificationsEnabled;
    _serviceEmail = data.serviceEmailConsent;
    _serviceSms = data.serviceSmsConsent;
    _marketingEmail = data.marketingEmailConsent;
    _marketingSms = data.marketingSmsConsent;
    _reminderMinutes = data.lessonReminderMinutes;
    _quietStart = data.quietHoursStart;
    _quietEnd = data.quietHoursEnd;
    _timezoneController.text = data.timezone;
    _matrix
      ..clear()
      ..addAll({
        for (final event in notificationEventCodes)
          event: {
            for (final channel in notificationChannelCodes)
              channel: data.enabledFor(event, channel),
          },
      });
  }

  Future<void> _save() async {
    if (_saving) return;
    final timezone = _timezoneController.text.trim();
    if (timezone.isEmpty) {
      setState(
        () => _error = 'Укажите часовой пояс, например Asia/Yekaterinburg',
      );
      return;
    }
    if ((_quietStart == null) != (_quietEnd == null)) {
      setState(
        () => _error = 'Укажите оба часа тихого режима или отключите его',
      );
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final saved = await _api.updatePreferences({
        'notifications_enabled': _enabled,
        'service_email_consent': _serviceEmail,
        'service_sms_consent': _serviceSms,
        'marketing_email_consent': _marketingEmail,
        'marketing_sms_consent': _marketingSms,
        'lesson_reminder_minutes': _reminderMinutes,
        'quiet_hours_start': _quietStart,
        'quiet_hours_end': _quietEnd,
        'timezone': timezone,
        'matrix': _matrix,
      });
      if (!mounted) return;
      setState(() {
        _apply(saved);
        _saving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Настройки уведомлений сохранены')),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Не удалось сохранить: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Настройки уведомлений'),
        actions: [
          IconButton(
            tooltip: 'Сохранить',
            onPressed: _loading || _saving ? null : _save,
            icon: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.save),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _preferences == null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _error ?? 'Не удалось загрузить настройки',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: _load,
                      child: const Text('Повторить'),
                    ),
                  ],
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(12),
              children: [
                SwitchListTile(
                  title: const Text('Все уведомления'),
                  subtitle: const Text(
                    'Общий переключатель. Если выключен, уведомления не '
                    'создаются и внешние каналы не отправляются.',
                  ),
                  value: _enabled,
                  onChanged: (value) => setState(() => _enabled = value),
                ),
                const Divider(),
                _sectionTitle(context, 'Напоминание о занятии'),
                DropdownButtonFormField<int?>(
                  initialValue: _reminderMinutes,
                  decoration: const InputDecoration(
                    labelText: 'Когда напоминать',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: null,
                      child: Text('По правилам сервера (24 ч / 2 ч / 15 мин)'),
                    ),
                    DropdownMenuItem(value: 15, child: Text('За 15 минут')),
                    DropdownMenuItem(value: 30, child: Text('За 30 минут')),
                    DropdownMenuItem(value: 60, child: Text('За 1 час')),
                    DropdownMenuItem(value: 120, child: Text('За 2 часа')),
                    DropdownMenuItem(value: 1440, child: Text('За 24 часа')),
                  ],
                  onChanged: (value) =>
                      setState(() => _reminderMinutes = value),
                ),
                const SizedBox(height: 8),
                Text(
                  'Если выбрано своё время, напоминания за 24 ч / 2 ч / 15 мин '
                  'для вас заменяются одним напоминанием в выбранный момент. '
                  'По умолчанию поведение не меняется.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const Divider(),
                _sectionTitle(context, 'Согласия на рассылки'),
                SwitchListTile(
                  title: const Text('Сервисные Email'),
                  subtitle: const Text(
                    'Напоминания, изменения занятий, объявления. Отказ '
                    'пропускает канал, не ломая уведомление в приложении.',
                  ),
                  value: _serviceEmail,
                  onChanged: (value) => setState(() => _serviceEmail = value),
                ),
                SwitchListTile(
                  title: const Text('Сервисные SMS'),
                  subtitle: const Text(
                    'SMS может быть платной услугой оператора связи.',
                  ),
                  value: _serviceSms,
                  onChanged: (value) => setState(() => _serviceSms = value),
                ),
                SwitchListTile(
                  title: const Text('Маркетинговые Email'),
                  subtitle: const Text(
                    'Массовые рассылки по аналитическим группам. Нужен явный '
                    'opt-in; при отказе канал пропускается.',
                  ),
                  value: _marketingEmail,
                  onChanged: (value) => setState(() => _marketingEmail = value),
                ),
                SwitchListTile(
                  title: const Text('Маркетинговые SMS'),
                  subtitle: const Text(
                    'Массовые SMS могут быть платными. Нужен явный opt-in.',
                  ),
                  value: _marketingSms,
                  onChanged: (value) => setState(() => _marketingSms = value),
                ),
                const Divider(),
                _sectionTitle(context, 'Тихие часы и часовой пояс'),
                SwitchListTile(
                  title: const Text('Тихие часы'),
                  subtitle: const Text(
                    'Внешние доставки в это время переносятся на окончание '
                    'тихого периода; in-app остаются доступны.',
                  ),
                  value: _quietStart != null && _quietEnd != null,
                  onChanged: (value) {
                    setState(() {
                      if (value) {
                        _quietStart = 22;
                        _quietEnd = 8;
                      } else {
                        _quietStart = null;
                        _quietEnd = null;
                      }
                    });
                  },
                ),
                if (_quietStart != null && _quietEnd != null)
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<int>(
                          initialValue: _quietStart,
                          decoration: const InputDecoration(
                            labelText: 'Начало',
                            border: OutlineInputBorder(),
                          ),
                          items: [
                            for (var hour = 0; hour < 24; hour++)
                              DropdownMenuItem(
                                value: hour,
                                child: Text(
                                  '${hour.toString().padLeft(2, '0')}:00',
                                ),
                              ),
                          ],
                          onChanged: (value) =>
                              setState(() => _quietStart = value),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: DropdownButtonFormField<int>(
                          initialValue: _quietEnd,
                          decoration: const InputDecoration(
                            labelText: 'Конец',
                            border: OutlineInputBorder(),
                          ),
                          items: [
                            for (var hour = 0; hour < 24; hour++)
                              DropdownMenuItem(
                                value: hour,
                                child: Text(
                                  '${hour.toString().padLeft(2, '0')}:00',
                                ),
                              ),
                          ],
                          onChanged: (value) =>
                              setState(() => _quietEnd = value),
                        ),
                      ),
                    ],
                  ),
                const SizedBox(height: 8),
                TextField(
                  controller: _timezoneController,
                  decoration: const InputDecoration(
                    labelText: 'Часовой пояс (IANA)',
                    hintText: 'Asia/Yekaterinburg',
                    border: OutlineInputBorder(),
                  ),
                ),
                const Divider(),
                _sectionTitle(context, 'События и каналы'),
                Text(
                  'In-app обычно включён для всех событий. Email/SMS/Push '
                  'работают только при включённом канале администратором, '
                  'вашем согласии и наличии контакта/токена. Значения по '
                  'умолчанию задаёт администратор для роли.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    columnSpacing: 8,
                    headingRowHeight: 40,
                    dataRowMinHeight: 42,
                    dataRowMaxHeight: 54,
                    columns: [
                      const DataColumn(label: Text('Событие')),
                      for (final channel in notificationChannelCodes)
                        DataColumn(
                          label: Text(
                            notificationChannelLabels[channel] ?? channel,
                            style: const TextStyle(fontSize: 12),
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
                                  value: _matrix[event]?[channel] ?? false,
                                  onChanged: (value) {
                                    setState(() {
                                      _matrix[event] ??= {};
                                      _matrix[event]![channel] = value == true;
                                    });
                                  },
                                ),
                              ),
                          ],
                        ),
                    ],
                  ),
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
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const NotificationsScreen(),
                      ),
                    ),
                    icon: const Icon(Icons.notifications_outlined),
                    label: const Text('Открыть уведомления'),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _sectionTitle(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(title, style: Theme.of(context).textTheme.titleMedium),
    );
  }
}
