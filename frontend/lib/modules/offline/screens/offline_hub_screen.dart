import 'dart:async';

import 'package:fitman_app/modules/offline/data/offline_database.dart';
import 'package:fitman_app/modules/offline/data/offline_models.dart';
import 'package:fitman_app/modules/offline/providers/offline_sync_provider.dart';
import 'package:fitman_app/modules/offline/screens/offline_operations_screen.dart';
import 'package:fitman_app/modules/offline/services/offline_repository.dart';
import 'package:fitman_app/modules/users/providers/auth_provider.dart';
import 'package:fitman_app/utils/center_time.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Офлайн-центр: кэшированные расписание, клиенты, дневник и уведомления.
///
/// Действия доступны только разрешённым ролям и сразу сохраняются локально.
/// Для тренера/инструктора — занятие, вес и калории клиента; для клиента —
/// свои вес и калории. Остальные роли работают только с кэшем на чтение.
class OfflineHubScreen extends ConsumerStatefulWidget {
  const OfflineHubScreen({super.key});

  @override
  ConsumerState<OfflineHubScreen> createState() => _OfflineHubScreenState();
}

class _OfflineHubScreenState extends ConsumerState<OfflineHubScreen> {
  final OfflineRepository _repository = OfflineRepository();
  int _reloadTick = 0;
  bool _actionBusy = false;

  Future<void> _afterLocalChange() async {
    if (!mounted) return;
    setState(() => _reloadTick++);
    unawaited(ref.read(offlineSyncProvider.notifier).syncNow(manual: false));
  }

  void _showSavedLocally() {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text(
            'Сохранено локально. Отправится при подключении к сети',
          ),
        ),
      );
  }

  Future<void> _runAction(Future<void> Function() action) async {
    if (_actionBusy) return;
    _actionBusy = true;
    try {
      await action();
      _showSavedLocally();
      await _afterLocalChange();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось сохранить локально: $error')),
      );
    } finally {
      _actionBusy = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider).value;
    final user = auth?.user;
    final sync = ref.watch(offlineSyncProvider);
    if (user == null) {
      return const Scaffold(body: Center(child: Text('Требуется авторизация')));
    }
    final capabilities = OfflineCapabilities.forRoles(
      user.roles.map((role) => role.name),
    );
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Офлайн-режим'),
          actions: [
            IconButton(
              tooltip: 'Синхронизировать',
              onPressed: sync.isSyncing
                  ? null
                  : () => ref.read(offlineSyncProvider.notifier).syncNow(),
              icon: const Icon(Icons.sync),
            ),
            IconButton(
              tooltip: 'Очередь и конфликты',
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const OfflineOperationsScreen(),
                ),
              ),
              icon: Badge(
                isLabelVisible: sync.manualCount > 0,
                label: Text('${sync.manualCount}'),
                child: const Icon(Icons.pending_actions),
              ),
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Расписание'),
              Tab(text: 'Клиенты и дневник'),
              Tab(text: 'Уведомления'),
            ],
          ),
        ),
        body: FutureBuilder<Map<String, OfflineCacheEntry>>(
          key: ValueKey('${sync.dataVersion}-$_reloadTick'),
          future: OfflineDatabase.instance.loadAllDatasets(user.id),
          builder: (context, snapshot) {
            final datasets = snapshot.data ?? const {};
            return RefreshIndicator(
              onRefresh: () => ref.read(offlineSyncProvider.notifier).syncNow(),
              child: ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  _statusCard(context, sync, datasets),
                  const SizedBox(height: 8),
                  _capabilitiesCard(capabilities),
                  const SizedBox(height: 8),
                  if (snapshot.connectionState == ConnectionState.waiting &&
                      datasets.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else
                    SizedBox(
                      height: 560,
                      child: TabBarView(
                        children: [
                          _buildScheduleTab(context, user, datasets, sync),
                          _buildMetricsTab(context, user, datasets, sync),
                          _buildNotificationsTab(context, datasets, sync),
                        ],
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _statusCard(
    BuildContext context,
    OfflineSyncState sync,
    Map<String, OfflineCacheEntry> datasets,
  ) {
    final hasAnyData = datasets.values.any((entry) => entry.payload.isNotEmpty);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(switch (sync.status) {
                  OfflineNetworkStatus.online => 'Online',
                  OfflineNetworkStatus.syncing => 'Синхронизация…',
                  OfflineNetworkStatus.offline => 'Офлайн',
                  OfflineNetworkStatus.error => 'Ошибка синхронизации',
                }, style: Theme.of(context).textTheme.titleMedium),
                Text('Ожидают отправки: ${sync.pendingCount}'),
                if (sync.manualCount > 0)
                  Text(
                    'Требуют решения: ${sync.manualCount}',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
              ],
            ),
            if (sync.lastSyncedAt != null) ...[
              const SizedBox(height: 4),
              Text(
                'Последняя успешная синхронизация: '
                '${CenterTime.format(sync.lastSyncedAt!, 'dd.MM.yyyy HH:mm')}',
              ),
            ],
            if (sync.error != null) ...[
              const SizedBox(height: 4),
              Text(
                sync.error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            if (sync.cacheStale && hasAnyData) ...[
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.warning_amber_rounded, size: 18),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Кэшу больше 24 часов: данные могут быть устаревшими. '
                      'Подключитесь к сети и обновите.',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            if (!hasAnyData)
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text(
                  'Локального кэша пока нет. Откройте экран при наличии сети, '
                  'чтобы загрузить расписание и данные для работы офлайн.',
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _capabilitiesCard(OfflineCapabilities capabilities) {
    return Card(
      child: ExpansionTile(
        title: const Text('Что можно и нельзя делать офлайн'),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        children: [
          const Text(
            'Можно: просматривать расписание и карточки клиентов, планы и '
            'замеры, отмечать начало/окончание занятия, вводить посещаемость, '
            'примечания и упражнения, вносить вес и калории, смотреть историю '
            'чата и отправлять сообщения (уйдут при сети), читать уведомления.',
          ),
          const Text(
            'Нельзя: регистрация и вход, составление нового расписания, '
            'сложные отчёты, ИИ-рекомендации, каталоги и шаблоны, платежи, '
            'бронирование, отмена занятия, вложения в чат, управление '
            'пользователями и настройками центра.',
          ),
          if (capabilities.canReadOnly)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                'Для вашей роли офлайн доступны только просмотр кэша и чат; '
                'изменение занятия и метрик клиентов не предусмотрено.',
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildScheduleTab(
    BuildContext context,
    User user,
    Map<String, OfflineCacheEntry> datasets,
    OfflineSyncState sync,
  ) {
    final entry = datasets['schedule'];
    final lessons = entry?.payload ?? const <Map<String, dynamic>>[];
    if (lessons.isEmpty) {
      return _emptyState(
        'Расписание не загружено',
        'При наличии сети обновите экран. Кэш хранит занятия на 7 дней.',
      );
    }
    final capabilities = OfflineCapabilities.forRoles(
      user.roles.map((role) => role.name),
    );
    return ListView(
      padding: const EdgeInsets.only(top: 8),
      children: [
        if (entry?.isStale(DateTime.now().toUtc()) == true)
          const _StaleInlineWarning(),
        for (final lesson in lessons)
          _lessonCard(context, user, lesson, capabilities, sync),
      ],
    );
  }

  Widget _lessonCard(
    BuildContext context,
    User user,
    Map<String, dynamic> lesson,
    OfflineCapabilities capabilities,
    OfflineSyncState sync,
  ) {
    final lessonId = lesson['id']?.toString() ?? '';
    final start = DateTime.tryParse(lesson['start_plan_at']?.toString() ?? '');
    final participants = [
      for (final item in (lesson['participants'] as List? ?? const []))
        if (item is Map) Map<String, dynamic>.from(item),
    ];
    final complete = (lesson['complete'] as num?)?.toInt() ?? 0;
    final started = lesson['start_fact_at'] != null;
    final canEdit =
        capabilities.canManageLessons &&
        _repository.canEditLesson(user, lesson);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    lesson['training_plan_name']?.toString().isNotEmpty == true
                        ? lesson['training_plan_name'].toString()
                        : 'Тренировка',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                Chip(
                  label: Text(switch (complete) {
                    1 => 'Завершено',
                    2 => 'Отменено',
                    _ => started ? 'Идёт' : 'Запланировано',
                  }),
                ),
              ],
            ),
            if (start != null)
              Text(CenterTime.format(start, 'dd.MM.yyyy HH:mm')),
            if (lesson['trainer_name'] != null)
              Text('Тренер: ${lesson['trainer_name']}'),
            if (lesson['room_id'] != null)
              Text('Помещение: ${lesson['room_id']}'),
            const SizedBox(height: 6),
            if (participants.isEmpty)
              const Text('Участники не указаны')
            else
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  for (final participant in participants)
                    Chip(
                      visualDensity: VisualDensity.compact,
                      label: Text(
                        '${participant['full_name'] ?? 'Клиент'} · '
                        '${_attendanceLabel(participant['status'])}',
                      ),
                    ),
                ],
              ),
            if (lesson['note'] != null &&
                lesson['note'].toString().isNotEmpty) ...[
              const SizedBox(height: 4),
              Text('Примечание: ${lesson['note']}'),
            ],
            if ((lesson['exercise_overrides'] as List? ?? const []).isNotEmpty)
              Text(
                'Упражнения: ${(lesson['exercise_overrides'] as List).map((e) => e is Map ? (e['name'] ?? e['title'] ?? e) : e).join(', ')}',
              ),
            if (canEdit && complete == 0) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  if (!started)
                    OutlinedButton.icon(
                      onPressed: sync.isSyncing
                          ? null
                          : () => _runAction(
                              () => _repository.startLesson(
                                userId: user.id,
                                lessonId: lessonId,
                              ),
                            ),
                      icon: const Icon(Icons.play_arrow),
                      label: const Text('Начать'),
                    ),
                  if (started)
                    FilledButton.icon(
                      onPressed: () =>
                          _finishLesson(user, lessonId, participants),
                      icon: const Icon(Icons.flag_outlined),
                      label: const Text('Завершить'),
                    ),
                  TextButton(
                    onPressed: () => _editFacts(user, lessonId, lesson),
                    child: const Text('Примечание/упражнения'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _finishLesson(
    User user,
    String lessonId,
    List<Map<String, dynamic>> participants,
  ) async {
    if (participants.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('В занятии нет участников')));
      return;
    }
    final attendance = <String, int>{
      for (final participant in participants)
        participant['id']
            .toString(): ((participant['status'] as num?)?.toInt() ?? 0) == 0
            ? 1
            : (participant['status'] as num).toInt(),
    };
    final noteController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Завершение занятия'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final participant in participants)
                  DropdownButtonFormField<int>(
                    initialValue: attendance[participant['id'].toString()],
                    decoration: InputDecoration(
                      labelText:
                          participant['full_name']?.toString() ?? 'Клиент',
                    ),
                    items: const [
                      DropdownMenuItem(value: 1, child: Text('Пришёл')),
                      DropdownMenuItem(value: 2, child: Text('Не пришёл')),
                      DropdownMenuItem(value: 3, child: Text('Отменён')),
                      DropdownMenuItem(value: 4, child: Text('Пробный')),
                    ],
                    onChanged: (value) {
                      if (value == null) return;
                      setDialogState(
                        () => attendance[participant['id'].toString()] = value,
                      );
                    },
                  ),
                const SizedBox(height: 8),
                TextField(
                  controller: noteController,
                  maxLength: 255,
                  decoration: const InputDecoration(
                    labelText: 'Примечание (необязательно)',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Отмена'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Завершить офлайн'),
            ),
          ],
        ),
      ),
    );
    final note = noteController.text.trim();
    noteController.dispose();
    if (confirmed != true) return;
    await _runAction(
      () => _repository.finishLesson(
        userId: user.id,
        lessonId: lessonId,
        attendance: attendance,
        note: note.isEmpty ? null : note,
      ),
    );
  }

  Future<void> _editFacts(
    User user,
    String lessonId,
    Map<String, dynamic> lesson,
  ) async {
    final noteController = TextEditingController(
      text: lesson['note']?.toString() ?? '',
    );
    final exercisesController = TextEditingController(
      text: [
        for (final item in (lesson['exercise_overrides'] as List? ?? const []))
          if (item is Map) (item['name'] ?? item['title'] ?? '').toString(),
      ].where((text) => text.isNotEmpty).join('\n'),
    );
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Фактические параметры занятия'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: noteController,
                maxLength: 255,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Примечание'),
              ),
              TextField(
                controller: exercisesController,
                maxLines: 6,
                decoration: const InputDecoration(
                  labelText: 'Упражнения (по одному в строке)',
                  hintText: 'Например: Жим лёжа\nПриседания',
                ),
              ),
            ],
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
    );
    final note = noteController.text.trim();
    final exercises = [
      for (final line in exercisesController.text.split('\n'))
        if (line.trim().isNotEmpty) {'name': line.trim()},
    ];
    noteController.dispose();
    exercisesController.dispose();
    if (saved != true) return;
    await _runAction(
      () => _repository.updateLessonFacts(
        userId: user.id,
        lessonId: lessonId,
        note: note,
        exercises: exercises,
      ),
    );
  }

  Widget _buildMetricsTab(
    BuildContext context,
    User user,
    Map<String, OfflineCacheEntry> datasets,
    OfflineSyncState sync,
  ) {
    final clients =
        datasets['clients']?.payload ?? const <Map<String, dynamic>>[];
    final measurements =
        datasets['measurements']?.payload ?? const <Map<String, dynamic>>[];
    final calories =
        datasets['calorie_entries']?.payload ?? const <Map<String, dynamic>>[];
    final plans =
        datasets['training_plans']?.payload ?? const <Map<String, dynamic>>[];
    final capabilities = OfflineCapabilities.forRoles(
      user.roles.map((role) => role.name),
    );
    return ListView(
      padding: const EdgeInsets.only(top: 8),
      children: [
        if (datasets.values.any(
          (entry) =>
              entry.payload.isNotEmpty && entry.isStale(DateTime.now().toUtc()),
        ))
          const _StaleInlineWarning(),
        if (clients.isEmpty)
          _emptyState(
            'Нет клиентов в кэше',
            'Для тренера/инструктора загружаются закреплённые клиенты, '
                'активные планы, последние замеры и дневник.',
          ),
        for (final client in clients)
          _clientCard(
            context,
            user,
            client,
            capabilities,
            measurements.where((m) => m['user_id'] == client['id']).toList(),
            calories.where((c) => c['user_id'] == client['id']).toList(),
            plans.where((p) => p['user_id'] == client['id']).toList(),
            sync,
          ),
      ],
    );
  }

  Widget _clientCard(
    BuildContext context,
    User user,
    Map<String, dynamic> client,
    OfflineCapabilities capabilities,
    List<Map<String, dynamic>> measurements,
    List<Map<String, dynamic>> calories,
    List<Map<String, dynamic>> plans,
    OfflineSyncState sync,
  ) {
    final clientId = client['id']?.toString() ?? '';
    final canWrite = clientId == user.id
        ? capabilities.canManageOwnMetrics
        : capabilities.canManageClientsMetrics;
    final lastWeight = measurements.isEmpty ? null : measurements.first;
    final lastCalorie = calories.isEmpty ? null : calories.first;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              client['full_name']?.toString() ?? 'Клиент',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            if (plans.isNotEmpty)
              Text(
                'План: ${plans.first['plan_name'] ?? 'без названия'}'
                '${plans.first['goal'] != null ? ' · ${plans.first['goal']}' : ''}',
              ),
            if (lastWeight != null)
              Text(
                'Последний вес: ${lastWeight['weight']} кг '
                '(${_formatDate(lastWeight['date_time'])})',
              ),
            if (lastCalorie != null)
              Text(
                'Дневник: ${lastCalorie['consumed']} ккал принято, '
                '${lastCalorie['burned'] ?? 0} ккал расход '
                '(${_formatDate(lastCalorie['date'])})',
              ),
            if (canWrite) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: sync.isSyncing
                        ? null
                        : () => _enterMetrics(user, clientId),
                    icon: const Icon(Icons.monitor_weight_outlined),
                    label: const Text('Вес и калории'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _enterMetrics(User user, String clientId) async {
    final weightController = TextEditingController();
    final caloriesController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Внести показатели'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: weightController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Вес, кг',
                  hintText: 'Например, 72.5',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) return null;
                  final parsed = double.tryParse(value.replaceAll(',', '.'));
                  if (parsed == null || parsed < 20 || parsed > 500) {
                    return 'Вес должен быть от 20 до 500 кг';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: caloriesController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Потреблено калорий, ккал',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) return null;
                  final parsed = int.tryParse(value.trim());
                  if (parsed == null || parsed < 0) {
                    return 'Введите целое число';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 8),
              const Text(
                'Записи сохранятся локально и отправятся при появлении сети.',
                style: TextStyle(fontSize: 12),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () {
              if (!(formKey.currentState?.validate() ?? false)) return;
              if (weightController.text.trim().isEmpty &&
                  caloriesController.text.trim().isEmpty) {
                return;
              }
              Navigator.pop(context, true);
            },
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
    final weight = double.tryParse(weightController.text.replaceAll(',', '.'));
    final calories = int.tryParse(caloriesController.text.trim());
    weightController.dispose();
    caloriesController.dispose();
    if (saved != true) return;
    await _runAction(() async {
      if (weight != null) {
        await _repository.saveWeight(
          userId: user.id,
          clientId: clientId,
          weight: weight,
        );
      }
      if (calories != null) {
        await _repository.saveCalorieEntry(
          userId: user.id,
          clientId: clientId,
          consumed: calories,
        );
      }
    });
  }

  Widget _buildNotificationsTab(
    BuildContext context,
    Map<String, OfflineCacheEntry> datasets,
    OfflineSyncState sync,
  ) {
    final entry = datasets['notifications'];
    final items = entry?.payload ?? const <Map<String, dynamic>>[];
    if (items.isEmpty) {
      return _emptyState(
        'Уведомлений в кэше нет',
        'In-app уведомления загружаются при синхронизации и доступны офлайн.',
      );
    }
    return ListView(
      padding: const EdgeInsets.only(top: 8),
      children: [
        if (entry?.isStale(DateTime.now().toUtc()) == true)
          const _StaleInlineWarning(),
        for (final item in items)
          Card(
            child: ListTile(
              leading: Icon(
                item['read_at'] == null
                    ? Icons.notifications_active_outlined
                    : Icons.notifications_none,
              ),
              title: Text(item['title']?.toString() ?? 'Уведомление'),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item['body']?.toString() ?? ''),
                  Text(
                    _formatDate(item['created_at']),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _emptyState(String title, String subtitle) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_outlined, size: 42),
            const SizedBox(height: 8),
            Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            Text(subtitle, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }

  String _attendanceLabel(Object? value) {
    return switch ((value as num?)?.toInt() ?? 0) {
      1 => 'пришёл',
      2 => 'не пришёл',
      3 => 'отменён',
      4 => 'пробный',
      _ => 'не отмечен',
    };
  }

  String _formatDate(Object? value) {
    final date = DateTime.tryParse(value?.toString() ?? '');
    return date == null ? '' : CenterTime.format(date, 'dd.MM.yyyy HH:mm');
  }
}

class _StaleInlineWarning extends StatelessWidget {
  const _StaleInlineWarning();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Row(
        children: [
          Icon(Icons.warning_amber_rounded, size: 18),
          SizedBox(width: 6),
          Expanded(
            child: Text('Данные кэша старше 24 часов и могут быть устаревшими'),
          ),
        ],
      ),
    );
  }
}
