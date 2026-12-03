import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/center_config_provider.dart';
import '../../services/api_service.dart';
import '../../utils/center_time.dart';

/// Настройки центра: часовой пояс, в котором показывается расписание.
class CenterSettingsScreen extends ConsumerStatefulWidget {
  const CenterSettingsScreen({super.key});

  @override
  ConsumerState<CenterSettingsScreen> createState() =>
      _CenterSettingsScreenState();
}

class _CenterSettingsScreenState extends ConsumerState<CenterSettingsScreen> {
  String? _selected;
  bool _saving = false;

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(centerSettingsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Настройки центра')),
      body: settings.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Text('Не удалось загрузить настройки: $error'),
          ),
        ),
        data: (config) => _buildForm(config),
      ),
    );
  }

  Widget _buildForm(CenterConfig config) {
    final selected = _selected ?? config.timezone;
    final changed = selected != config.timezone;
    final zones = CenterTime.availableTimezones;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Часовой пояс центра',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                const Text(
                  'В этом поясе показываются занятия, работа центра и '
                  'уведомления. Время хранится в UTC, поэтому смена пояса '
                  'не меняет сами моменты времени.',
                ),
                const SizedBox(height: 16),
                DropdownMenu<String>(
                  initialSelection: selected,
                  enableFilter: true,
                  requestFocusOnTap: true,
                  expandedInsets: EdgeInsets.zero,
                  menuHeight: 400,
                  label: const Text('Пояс IANA'),
                  dropdownMenuEntries: [
                    for (final zone in zones)
                      DropdownMenuEntry<String>(value: zone, label: zone),
                  ],
                  onSelected: _saving
                      ? null
                      : (value) {
                          if (value != null) {
                            setState(() => _selected = value);
                          }
                        },
                ),
                const SizedBox(height: 12),
                Text(
                  'Сейчас в центре: '
                  '${CenterTime.format(CenterTime.now(), 'dd.MM.yyyy HH:mm')}',
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _saving || !changed ? null : _save,
                    icon: const Icon(Icons.save),
                    label: Text(_saving ? 'Сохранение…' : 'Сохранить'),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Всего доступно ${zones.length} зон. Начните вводить название, '
          'чтобы отфильтровать список.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }

  Future<void> _save() async {
    final timezone = _selected;
    if (timezone == null || _saving) return;

    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ApiService.updateCenterSettings(timezone);
      CenterTime.configure(timezone);
      ref.invalidate(centerSettingsProvider);
      ref.invalidate(centerConfigProvider);
      if (mounted) {
        setState(() {
          _saving = false;
          _selected = null;
        });
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Часовой пояс сохранён'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        setState(() => _saving = false);
        messenger.showSnackBar(
          SnackBar(
            content: Text('Ошибка сохранения: $error'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}
