import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../../screens/shared/profile_screen.dart';
import '../../../services/api_service.dart';
import '../../../utils/center_time.dart';
import '../../clients/providers/dashboard_provider.dart';
import '../../catalogs/configs/catalog_configs.dart';
import '../../catalogs/providers/catalog_providers.dart';
import '../../catalogs/ui/catalog_form_screen.dart';
import '../../groups/screens/training/training_group_detail_screen.dart';
import '../../rooms/screens/room/room_detail_screen.dart';
import '../../rooms/screens/room/room_zone_detail_screen.dart';
import '../../services/providers/services_provider.dart';
import '../utils/training_slot_status_ui.dart';

/// Карточка слота с вкладками «Слот» и «Занятия».
class SlotLessonsScreen extends ConsumerStatefulWidget {
  const SlotLessonsScreen({
    super.key,
    required this.slot,
    this.trainerName,
    this.roomName,
    this.groupName,
    this.planName,
    this.equipmentNames = const {},
    this.seriesLabel,
    this.initialTabIndex = 0,
  });

  final Map<String, dynamic> slot;
  final String? trainerName;
  final String? roomName;
  final String? groupName;
  final String? planName;
  final Map<String, String> equipmentNames;
  final String? seriesLabel;
  final int initialTabIndex;

  @override
  ConsumerState<SlotLessonsScreen> createState() => _SlotLessonsScreenState();
}

class _SlotLessonsScreenState extends ConsumerState<SlotLessonsScreen> {
  List<Map<String, dynamic>> _lessons = [];
  late Map<String, dynamic> _slot;
  bool _isLoading = true;
  String? _error;

  String get _slotId => widget.slot['id'].toString();
  String? get _trainerName =>
      widget.trainerName ?? _slot['trainer_name']?.toString();
  String? get _roomName =>
      widget.roomName ?? _slot['room_name']?.toString();

  /// Сбрасывает кэш карточки клиента после завершения его занятия.
  void _invalidateClientProgress(Map<String, dynamic> lesson) {
    final clientIds = (lesson['participants'] as List? ?? const [])
        .whereType<Map>()
        .map((participant) => participant['client_id']?.toString())
        .whereType<String>()
        .where((id) => id.isNotEmpty)
        .toSet();
    for (final clientId in clientIds) {
      ref.invalidate(dashboardDataProvider(clientId));
      ref.invalidate(clientServicesProvider(clientId));
    }
  }

  @override
  void initState() {
    super.initState();
    _slot = Map<String, dynamic>.from(widget.slot);
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final rows = await ApiService.getTrainingSlotLessons(_slotId);
      // Экран могут открыть из карточки группы с краткой картой слота:
      // догружаем даты создания, расписание и зону отдельным запросом.
      try {
        final details = await ApiService.getTrainingSlot(_slotId);
        final merged = {..._slot, ...details};
        // В карточке слота нет имён тренера и помещения — догружаем их по id.
        if ((merged['trainer_name'] == null ||
                merged['trainer_name'].toString().isEmpty) &&
            merged['trainer_id'] != null) {
          try {
            final trainer = await ApiService.getUserById(
              merged['trainer_id'].toString(),
            );
            merged['trainer_name'] = trainer.fullName;
          } catch (_) {
            // Имя не критично: карточка слота откроется без него.
          }
        }
        if ((merged['room_name'] == null ||
                merged['room_name'].toString().isEmpty) &&
            merged['room_id'] != null) {
          try {
            final room = await ApiService.getRoomById(
              merged['room_id'].toString(),
            );
            merged['room_name'] = room.name;
          } catch (_) {
            // Имя помещения не критично: карточка слота откроется без него.
          }
        }
        _slot = merged;
      } catch (_) {
        // Слот мог быть архивирован — показываем то, что передали.
      }
      if (!mounted) return;
      setState(() {
        _lessons = [
          for (final row in rows) (row as Map).cast<String, dynamic>(),
        ];
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _openDetails(Map<String, dynamic> lesson) async {
    try {
      final full = await ApiService.getTrainingLesson(lesson['id'].toString());
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => _LessonDetailsDialog(
          lesson: full,
          trainerName: _trainerName,
          roomName: _roomName,
          showParticipants: (widget.slot['format'] as int? ?? 1) != 3,
        ),
      );
      if (!mounted) return;
      await _load();
      _invalidateClientProgress(full);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось загрузить занятие: $error')),
      );
    }
  }

  Future<void> _cancel(Map<String, dynamic> lesson) async {
    final isDraft = lesson['published_at'] == null;
    final reason = await showDialog<({String code, String? comment})>(
      context: context,
      builder: (context) => _CancelLessonDialog(isDraft: isDraft),
    );
    if (reason == null || !mounted) return;
    try {
      await ApiService.cancelTrainingLesson(
        lesson['id'].toString(),
        reasonCode: reason.code,
        comment: reason.comment,
      );
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isDraft ? 'Занятие удалено из черновика' : 'Занятие отменено',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isDraft
                ? 'Не удалось удалить занятие: $error'
                : 'Не удалось отменить занятие: $error',
          ),
        ),
      );
    }
  }

  Future<void> _reschedule(Map<String, dynamic> lesson) async {
    final changed = await showDialog<bool>(
      context: context,
      builder: (context) => RescheduleLessonDialog(lesson: lesson),
    );
    if (changed != true || !mounted) return;
    await _load();
  }

  Future<void> _completeLesson(Map<String, dynamic> lesson) async {
    final participants = (lesson['participants'] as List? ?? const [])
        .whereType<Map>()
        .toList();
    if (participants.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('В занятии нет участников')),
      );
      return;
    }
    final attendance = await showDialog<Map<String, int>>(
      context: context,
      builder: (context) => _CompleteLessonDialog(participants: participants),
    );
    if (attendance == null || !mounted) return;
    try {
      await ApiService.completeTrainingLesson(
        lesson['id'].toString(),
        attendance: attendance,
      );
      if (!mounted) return;
      await _load();
      if (!mounted) return;
      _invalidateClientProgress(lesson);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Занятие завершено')));
    } catch (error) {
      if (!mounted) return;
      final colors = Theme.of(context).colorScheme;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: colors.error,
          content: Text(
            'Не удалось завершить занятие: $error',
            style: TextStyle(color: colors.onError),
          ),
        ),
      );
    }
  }

  void _showLookupError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _openTrainerCard() async {
    final trainerId = _slot['trainer_id']?.toString();
    if (trainerId == null || trainerId.isEmpty) return;
    try {
      final users = await ApiService.getUsers(role: 'trainer');
      User? found;
      for (final user in users) {
        if (user.id == trainerId) {
          found = user;
          break;
        }
      }
      if (!mounted) return;
      final trainer = found;
      if (trainer == null) {
        _showLookupError('Тренер не найден');
        return;
      }
      await Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => ProfileScreen(user: trainer)),
      );
    } catch (error) {
      _showLookupError('Не удалось открыть карточку тренера: $error');
    }
  }

  Future<void> _openRoomCard() async {
    final roomId = _slot['room_id']?.toString();
    if (roomId == null || roomId.isEmpty) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => RoomDetailScreen(roomId: roomId)),
    );
  }

  Future<void> _openZoneCard() async {
    final roomId = _slot['room_id']?.toString();
    final zoneId = _slot['room_zone_id']?.toString();
    if (roomId == null || roomId.isEmpty || zoneId == null || zoneId.isEmpty) {
      return;
    }
    try {
      final zones = await ApiService.getRoomZones(roomId);
      RoomZone? found;
      for (final zone in zones) {
        if (zone.id == zoneId) {
          found = zone;
          break;
        }
      }
      if (!mounted) return;
      final zone = found;
      if (zone == null) {
        _showLookupError('Зона не найдена');
        return;
      }
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => RoomZoneDetailScreen(
            roomId: roomId,
            zone: zone,
            roomName: _roomName,
          ),
        ),
      );
    } catch (error) {
      _showLookupError('Не удалось открыть карточку зоны: $error');
    }
  }

  Future<void> _openGroupCard() async {
    final groupId = _slot['group_id']?.toString();
    if (groupId == null || groupId.isEmpty) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TrainingGroupDetailScreen(groupId: groupId),
      ),
    );
  }

  Future<void> _openPlanCard() async {
    final planId = _slot['plan_id']?.toString();
    if (planId == null || planId.isEmpty) return;
    try {
      ref.invalidate(trainingPlansCatalogProvider(false));
      final plans = await ref.read(trainingPlansCatalogProvider(false).future);
      TrainingPlanTemplate? found;
      for (final plan in plans) {
        if (plan.id == planId) {
          found = plan;
          break;
        }
      }
      if (!mounted) return;
      final plan = found;
      if (plan == null) {
        _showLookupError('План тренировок не найден');
        return;
      }
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => CatalogFormScreen<TrainingPlanTemplate>(
            config: trainingPlansCatalogConfig,
            item: plan,
            mode: CatalogFormMode.view,
          ),
        ),
      );
    } catch (error) {
      _showLookupError('Не удалось открыть карточку плана: $error');
    }
  }

  Future<void> _openClientCard() async {
    final names = (_slot['client_names'] as List? ?? const [])
        .map((value) => value.toString())
        .where((value) => value.trim().isNotEmpty)
        .toList();
    final ids = (_slot['client_ids'] as List? ?? const [])
        .map((value) => value.toString())
        .where((value) => value.isNotEmpty)
        .toList();
    if (ids.isEmpty) return;

    String? clientId;
    if (ids.length == 1) {
      clientId = ids.first;
    } else {
      final options = <({String id, String name})>[
        for (var i = 0; i < ids.length; i++)
          (id: ids[i], name: i < names.length ? names[i] : ids[i]),
      ];
      if (!mounted) return;
      clientId = await showDialog<String>(
        context: context,
        builder: (context) => SimpleDialog(
          title: const Text('Выберите клиента'),
          children: [
            for (final option in options)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, option.id),
                child: Text(option.name),
              ),
          ],
        ),
      );
    }
    if (clientId == null || !mounted) return;
    try {
      final client = await ApiService.getUserById(clientId);
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => ProfileScreen(user: client)),
      );
    } catch (error) {
      _showLookupError('Не удалось открыть карточку клиента: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      initialIndex: widget.initialTabIndex,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Слот расписания', overflow: TextOverflow.ellipsis),
          actions: [
            IconButton(icon: const Icon(Icons.refresh), onPressed: _load),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Слот'),
              Tab(text: 'Занятия'),
            ],
          ),
        ),
        body: TabBarView(children: [_buildSlotTab(), _buildBody()]),
      ),
    );
  }

  Widget _buildSlotTab() {
    final format = _slot['format'] as int? ?? 1;
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          _SlotSummary(
            slot: _slot,
            trainerName: _trainerName,
            roomName: _roomName,
            format: format,
            seriesLabel: widget.seriesLabel,
            groupName: widget.groupName ?? _slot['group_name']?.toString(),
            planName: widget.planName ?? _slot['plan_name']?.toString(),
            equipmentNames: widget.equipmentNames,
            onTrainerLookup:
                (_slot['trainer_id']?.toString().isNotEmpty ?? false)
                ? _openTrainerCard
                : null,
            onRoomLookup: (_slot['room_id']?.toString().isNotEmpty ?? false)
                ? _openRoomCard
                : null,
            onZoneLookup:
                (_slot['room_zone_id']?.toString().isNotEmpty ?? false)
                ? _openZoneCard
                : null,
            onGroupLookup: (_slot['group_id']?.toString().isNotEmpty ?? false)
                ? _openGroupCard
                : null,
            onPlanLookup: (_slot['plan_id']?.toString().isNotEmpty ?? false)
                ? _openPlanCard
                : null,
            onClientLookup: format == 1 ? _openClientCard : null,
          ),
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.only(top: 16),
              child: LinearProgressIndicator(),
            ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Row(
                children: [
                  Icon(
                    Icons.error_outline,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text('Не удалось обновить данные слота'),
                  ),
                  TextButton(onPressed: _load, child: const Text('Повторить')),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(onPressed: _load, child: const Text('Повторить')),
            ],
          ),
        ),
      );
    }
    if (_lessons.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.event_busy, size: 56, color: Colors.grey),
              const SizedBox(height: 12),
              const Text('По слоту ещё нет занятий'),
              const SizedBox(height: 4),
              Text(
                'Вернитесь к списку слотов и нажмите «Запланировать»',
                style: const TextStyle(color: Colors.grey),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
        itemCount: _lessons.length,
        itemBuilder: (context, index) {
          final lesson = _lessons[index];
          return _LessonCard(
            lesson: lesson,
            trainerName: _trainerName,
            roomName: _roomName,
            showParticipants: (widget.slot['format'] as int? ?? 1) != 3,
            onOpen: () => _openDetails(lesson),
            onComplete: lesson['status'] == 'scheduled' &&
                    lesson['published_at'] != null &&
                    (lesson['participants'] as List? ?? const []).isNotEmpty
                ? () => _completeLesson(lesson)
                : null,
            onCancel: () => _cancel(lesson),
            onReschedule: () => _reschedule(lesson),
          );
        },
      ),
    );
  }
}

class _SlotSummary extends StatelessWidget {
  const _SlotSummary({
    required this.slot,
    required this.trainerName,
    required this.roomName,
    required this.format,
    required this.seriesLabel,
    required this.groupName,
    required this.planName,
    required this.equipmentNames,
    required this.onTrainerLookup,
    required this.onRoomLookup,
    required this.onZoneLookup,
    required this.onGroupLookup,
    required this.onPlanLookup,
    required this.onClientLookup,
  });

  final Map<String, dynamic> slot;
  final String? trainerName;
  final String? roomName;
  final int format;
  final String? seriesLabel;
  final String? groupName;
  final String? planName;
  final Map<String, String> equipmentNames;
  final VoidCallback? onTrainerLookup;
  final VoidCallback? onRoomLookup;
  final VoidCallback? onZoneLookup;
  final VoidCallback? onGroupLookup;
  final VoidCallback? onPlanLookup;
  final VoidCallback? onClientLookup;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final schedule = (slot['schedule'] as List? ?? const []).whereType<Map>();
    const days = ['', 'Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс'];
    String timeText(Object? value) {
      final text = value?.toString() ?? '';
      return text.length >= 5 ? text.substring(0, 5) : text;
    }

    final weekdayText = schedule
        .map((item) => days[item['day_of_week'] as int? ?? 0])
        .where((day) => day.isNotEmpty)
        .toSet()
        .join(', ');
    final scheduleDetails = schedule
        .map(
          (item) =>
              '${days[item['day_of_week'] as int? ?? 0]} '
              '${timeText(item['start_time'])}–'
              '${timeText(item['end_time'])}',
        )
        .join(', ');
    final zoneName = slot['room_zone_name']?.toString();
    final status = TrainingSlotStatus.fromValue(
      (slot['status'] as num?)?.toInt() ?? 1,
    );
    final formatLabel = switch (format) {
      2 => 'Мини-группа',
      3 => 'Групповой',
      _ => 'Индивидуальный',
    };
    final capacityMin = (slot['capacity_min'] as num?)?.toInt();
    final capacityMax = (slot['capacity_max'] as num?)?.toInt();
    final capacityText = capacityMin != null && capacityMax != null
        ? (capacityMin == capacityMax
              ? '$capacityMin'
              : '$capacityMin–$capacityMax')
        : null;
    final programMode = (slot['program_mode'] as num?)?.toInt();
    final subgroupCount = (slot['subgroup_count'] as num?)?.toInt();
    final isTrial = slot['is_trial'] == true;
    final equipment = [
      for (final id in (slot['equipment_type_ids'] as List? ?? const []))
        if (equipmentNames[id.toString()] != null)
          equipmentNames[id.toString()]!,
    ];
    final clients = (slot['client_names'] as List? ?? const [])
        .whereType<String>()
        .where((name) => name.trim().isNotEmpty)
        .toList();
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  backgroundColor: scheme.primaryContainer,
                  child: Icon(
                    _formatIcon(format),
                    color: scheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    formatLabel,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: status.color.withAlpha(30),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(status.icon, size: 14, color: status.color),
                      const SizedBox(width: 4),
                      Text(
                        status.displayName,
                        style: TextStyle(
                          color: status.color,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            _SlotInfoRow(
              icon: Icons.person_outline,
              label: 'Тренер',
              value: trainerName ?? 'Тренер не назначен',
              onLookup: onTrainerLookup,
            ),
            _SlotInfoRow(
              icon: Icons.place_outlined,
              label: 'Помещение',
              value: roomName ?? 'Место не указано',
              onLookup: onRoomLookup,
            ),
            if (zoneName != null && zoneName.isNotEmpty)
              _SlotInfoRow(
                icon: Icons.crop_free,
                label: 'Зона',
                value: zoneName,
                onLookup: onZoneLookup,
              ),
            if (groupName != null && groupName!.isNotEmpty)
              _SlotInfoRow(
                icon: Icons.groups_outlined,
                label: 'Группа',
                value: groupName!,
                onLookup: onGroupLookup,
              ),
            if (planName != null && planName!.isNotEmpty)
              _SlotInfoRow(
                icon: Icons.library_books_outlined,
                label: 'План тренировок',
                value: planName!,
                onLookup: onPlanLookup,
              ),
            if (seriesLabel != null && seriesLabel!.isNotEmpty)
              _SlotInfoRow(
                icon: Icons.repeat,
                label: 'Серия',
                value: seriesLabel!,
              ),
            if (weekdayText.isNotEmpty && seriesLabel != null)
              _SlotInfoRow(
                icon: Icons.calendar_today_outlined,
                label: 'Дни недели',
                value: weekdayText,
              ),
            _SlotInfoRow(
              icon: Icons.event_repeat,
              label: 'Расписание',
              value: schedule.isEmpty ? 'Разовая серия' : scheduleDetails,
            ),
            _SlotInfoRow(
              icon: Icons.timer_outlined,
              label: 'Длительность',
              value: '${slot['duration_minutes'] ?? 60} мин',
            ),
            if (capacityText != null)
              _SlotInfoRow(
                icon: Icons.people_outline,
                label: 'Вместимость',
                value: capacityText,
              ),
            if (format == 2 && programMode != null)
              _SlotInfoRow(
                icon: Icons.tune,
                label: 'Программа',
                value: programMode == 2
                    ? 'Общая для мини-группы'
                    : 'У каждого своя',
              ),
            if (format == 2 && subgroupCount != null)
              _SlotInfoRow(
                icon: Icons.view_module_outlined,
                label: 'Подгруппы',
                value: subgroupCount <= 1
                    ? 'Без деления'
                    : '$subgroupCount подгруппы',
              ),
            if (equipment.isNotEmpty)
              _SlotInfoRow(
                icon: Icons.fitness_center,
                label: 'Оборудование',
                value: equipment.join(', '),
              ),
            if (clients.isNotEmpty)
              _SlotInfoRow(
                icon: Icons.person_search_outlined,
                label: format == 1 && clients.length == 1
                    ? 'Клиент'
                    : 'Клиенты',
                value: clients.join(', '),
                onLookup: format == 1 ? onClientLookup : null,
              ),
            if (isTrial)
              const _SlotInfoRow(
                icon: Icons.star_border,
                label: 'Занятие',
                value: 'Пробное',
              ),
            _SlotInfoRow(
              icon: Icons.event,
              label: 'Создан',
              value: _slotDate(slot['created_at']),
            ),
            _SlotInfoRow(
              icon: Icons.edit_outlined,
              label: 'Изменён',
              value: _slotDate(slot['updated_at']),
            ),
          ],
        ),
      ),
    );
  }

  String _slotDate(Object? value) {
    final parsed = DateTime.tryParse(value?.toString() ?? '');
    return parsed == null ? '—' : CenterTime.format(parsed, 'dd.MM.yyyy HH:mm');
  }
}

class _SlotInfoRow extends StatelessWidget {
  const _SlotInfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.onLookup,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback? onLookup;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: theme.colorScheme.outline),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.outline,
                  ),
                ),
                const SizedBox(height: 2),
                Text(value, style: theme.textTheme.bodyMedium),
              ],
            ),
          ),
          if (onLookup != null)
            IconButton(
              tooltip: 'Открыть карточку значения',
              icon: const Icon(Icons.search, size: 18),
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              onPressed: onLookup,
            ),
        ],
      ),
    );
  }
}

IconData _formatIcon(int format) {
  switch (format) {
    case 2:
      return Icons.people_outline;
    case 3:
      return Icons.groups;
    default:
      return Icons.person_outline;
  }
}

class _LessonCard extends StatelessWidget {
  const _LessonCard({
    required this.lesson,
    required this.trainerName,
    required this.roomName,
    required this.showParticipants,
    required this.onOpen,
    required this.onComplete,
    required this.onCancel,
    required this.onReschedule,
  });

  final Map<String, dynamic> lesson;
  final String? trainerName;
  final String? roomName;
  final bool showParticipants;
  final VoidCallback onOpen;
  final VoidCallback? onComplete;
  final VoidCallback onCancel;
  final VoidCallback onReschedule;

  @override
  Widget build(BuildContext context) {
    final start = DateTime.tryParse(lesson['start_plan_at']?.toString() ?? '');
    final finish = DateTime.tryParse(
      lesson['finish_plan_at']?.toString() ?? '',
    );
    final status = lesson['status']?.toString() ?? 'scheduled';
    final style = _statusStyle(status);
    final participants = (lesson['participants'] as List? ?? const [])
        .whereType<Map>()
        .map((item) => item['full_name']?.toString() ?? '')
        .where((name) => name.isNotEmpty)
        .toList();
    final canceled = status == 'canceled';
    final rescheduledFrom = DateTime.tryParse(
      lesson['rescheduled_from']?.toString() ?? '',
    );
    final rescheduleReason = [
      if (lesson['reschedule_reason_code'] != null)
        LessonRescheduleReasons.label(
          lesson['reschedule_reason_code'].toString(),
        ),
      if (lesson['reschedule_reason'] != null)
        lesson['reschedule_reason'].toString(),
    ].join(': ');
    final lessonTrainer = lesson['trainer_name']?.toString() ?? trainerName;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 8, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(style.icon, color: style.color, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      start == null
                          ? 'Время не указано'
                          : '${CenterTime.format(start, 'dd.MM.yyyy HH:mm')}'
                                '${finish == null ? '' : '–${CenterTime.format(finish, 'HH:mm')}'}',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        decoration: canceled
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                  ),
                  if (lesson['published_at'] == null) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.orange.withAlpha(28),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        'Черновик',
                        style: TextStyle(color: Colors.orange, fontSize: 12),
                      ),
                    ),
                    const SizedBox(width: 6),
                  ],
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: style.color.withAlpha(28),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      lesson['status_title']?.toString() ?? style.label,
                      style: TextStyle(color: style.color, fontSize: 12),
                    ),
                  ),
                  if (!canceled && status != 'completed')
                    PopupMenuButton<String>(
                      tooltip: 'Действия',
                      onSelected: (value) {
                        if (value == 'complete') onComplete?.call();
                        if (value == 'cancel') onCancel();
                        if (value == 'reschedule') onReschedule();
                      },
                      itemBuilder: (context) => [
                        if (onComplete != null)
                          const PopupMenuItem(
                            value: 'complete',
                            child: Text('Завершить занятие'),
                          ),
                        const PopupMenuItem(
                          value: 'reschedule',
                          child: Text('Перенести'),
                        ),
                        PopupMenuItem(
                          value: 'cancel',
                          child: Text(
                            lesson['published_at'] == null
                                ? 'Удалить из черновика'
                                : 'Отменить',
                          ),
                        ),
                      ],
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                [
                  roomName,
                  lessonTrainer,
                  if (showParticipants && participants.isNotEmpty)
                    participants.join(', '),
                ].whereType<String>().join(' · '),
                style: TextStyle(color: Colors.grey.shade700),
              ),
              if (rescheduledFrom != null) ...[
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(
                      Icons.history,
                      size: 14,
                      color: Colors.orange.shade800,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Перенесено с '
                      '${CenterTime.format(rescheduledFrom, 'dd.MM.yyyy HH:mm')}'
                      '${rescheduleReason.isEmpty ? '' : '\nПричина: $rescheduleReason'}',
                      style: TextStyle(
                        color: Colors.orange.shade900,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ],
              if (canceled &&
                  (lesson['cancel_reason_title'] != null ||
                      lesson['cancel_reason'] != null)) ...[
                const SizedBox(height: 4),
                Text(
                  [
                    if (lesson['cancel_reason_title'] != null)
                      'Причина: ${lesson['cancel_reason_title']}',
                    if (lesson['cancel_reason'] != null)
                      lesson['cancel_reason'].toString(),
                  ].join('. '),
                  style: TextStyle(color: Colors.grey.shade700, fontSize: 12),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _LessonDetailsDialog extends StatelessWidget {
  const _LessonDetailsDialog({
    required this.lesson,
    this.trainerName,
    this.roomName,
    this.showParticipants = true,
  });

  final Map<String, dynamic> lesson;
  final String? trainerName;
  final String? roomName;
  final bool showParticipants;

  @override
  Widget build(BuildContext context) {
    final start = DateTime.tryParse(lesson['start_plan_at']?.toString() ?? '');
    final finish = DateTime.tryParse(
      lesson['finish_plan_at']?.toString() ?? '',
    );
    final participants = (lesson['participants'] as List? ?? const [])
        .whereType<Map>()
        .toList();
    final events = (lesson['events'] as List? ?? const [])
        .whereType<Map>()
        .toList();

    return AlertDialog(
      title: Text(lesson['status_title']?.toString() ?? 'Занятие'),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Field(
                label: 'Время',
                value: start == null
                    ? '—'
                    : '${CenterTime.format(start, 'dd.MM.yyyy HH:mm')}'
                          '${finish == null ? '' : '–${CenterTime.format(finish, 'HH:mm')}'}',
              ),
              _Field(label: 'Помещение', value: roomName ?? '—'),
              _Field(
                label: 'Тренер',
                value: lesson['trainer_name']?.toString() ?? trainerName ?? '—',
              ),
              if (showParticipants) ...[
                const Divider(height: 24),
                Text(
                  'Участники (${participants.length})',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 4),
                if (participants.isEmpty)
                  const Text('Участников нет')
                else
                  for (final participant in participants)
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.person_outline),
                      title: Text(participant['full_name']?.toString() ?? ''),
                      subtitle: Text(
                        [
                          _attendanceLabel(participant['status']),
                          if (participant['subgroup'] != null)
                            'Подгруппа ${participant['subgroup']}',
                          if (participant['service_purchase_id'] != null)
                            'Услуга привязана',
                        ].join(' · '),
                      ),
                    ),
              ],
              if (events.isNotEmpty) ...[
                const Divider(height: 24),
                Text('История', style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 4),
                for (final event in events)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.history, size: 18),
                    title: Text(_eventLabel(event)),
                    subtitle: Text(
                      [
                        CenterTime.format(
                          DateTime.tryParse(
                                event['changed_at']?.toString() ?? '',
                              ) ??
                              DateTime.now(),
                          'dd.MM.yyyy HH:mm',
                        ),
                        if (event['reason_title'] != null &&
                            event['reason_title'].toString().isNotEmpty)
                          event['reason_title'].toString(),
                        if (event['reason'] != null &&
                            event['reason'].toString().isNotEmpty)
                          event['reason'].toString(),
                      ].join(' · '),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        if (lesson['status'] == 'scheduled' && participants.isNotEmpty)
          FilledButton(
            onPressed: () => _complete(context, participants),
            child: const Text('Завершить занятие'),
          ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Закрыть'),
        ),
      ],
    );
  }

  Future<void> _complete(BuildContext context, List<Map> participants) async {
    final attendance = await showDialog<Map<String, int>>(
      context: context,
      builder: (context) => _CompleteLessonDialog(participants: participants),
    );
    if (attendance == null || !context.mounted) return;
    try {
      await ApiService.completeTrainingLesson(
        lesson['id'].toString(),
        attendance: attendance,
      );
      if (context.mounted) Navigator.pop(context);
    } catch (error) {
      if (!context.mounted) return;
      final colors = Theme.of(context).colorScheme;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: colors.error,
          content: Text(
            'Не удалось завершить занятие: $error',
            style: TextStyle(color: colors.onError),
          ),
        ),
      );
    }
  }

  static String _attendanceLabel(Object? value) {
    return switch ((value as num?)?.toInt() ?? 0) {
      1 => 'Пришёл',
      2 => 'Не пришёл',
      3 => 'Отменён',
      4 => 'Пробный',
      _ => 'Не отмечен',
    };
  }

  static String _eventLabel(Map event) {
    return switch (event['event_type']?.toString()) {
      'created' => 'Занятие создано',
      'cancel' => 'Занятие отменено',
      'complete' => 'Занятие завершено',
      'reschedule' => 'Занятие перенесено',
      'room_change' => 'Изменено помещение',
      _ => event['event_type']?.toString() ?? 'Событие',
    };
  }
}

class _Field extends StatelessWidget {
  const _Field({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(label, style: TextStyle(color: Colors.grey.shade600)),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}

class _CompleteLessonDialog extends StatefulWidget {
  const _CompleteLessonDialog({required this.participants});

  final List<Map> participants;

  @override
  State<_CompleteLessonDialog> createState() => _CompleteLessonDialogState();
}

class _CompleteLessonDialogState extends State<_CompleteLessonDialog> {
  late final Map<String, bool> _attended = {
    for (final participant in widget.participants)
      participant['id'].toString():
          ((participant['status'] as num?)?.toInt() ?? 0) != 2,
  };

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Завершить занятие'),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Отметьте, кто пришёл. Услуги пришедших будут списаны, '
                'резервы отсутствовавших — освобождены.',
              ),
              const SizedBox(height: 8),
              for (final participant in widget.participants)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: Text(participant['full_name']?.toString() ?? ''),
                  value: _attended[participant['id'].toString()] ?? true,
                  onChanged: (value) => setState(() {
                    _attended[participant['id'].toString()] = value ?? false;
                  }),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Отмена'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, {
            for (final entry in _attended.entries)
              entry.key: entry.value ? 1 : 2,
          }),
          child: const Text('Завершить'),
        ),
      ],
    );
  }
}

class _CancelLessonDialog extends StatefulWidget {
  const _CancelLessonDialog({required this.isDraft});

  final bool isDraft;

  @override
  State<_CancelLessonDialog> createState() => _CancelLessonDialogState();
}

class _CancelLessonDialogState extends State<_CancelLessonDialog> {
  String _reasonCode = LessonCancelReasons.clientRequest;
  final _commentController = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  void _submit() {
    final comment = _commentController.text.trim();
    if (LessonReasons.requiresComment(_reasonCode) && comment.isEmpty) {
      setState(() => _error = 'Для причины «Другое» укажите комментарий');
      return;
    }
    Navigator.pop(context, (
      code: _reasonCode,
      comment: comment.isEmpty ? null : comment,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.isDraft ? 'Удалить занятие из черновика?' : 'Отменить занятие?',
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.isDraft
                ? 'Занятие будет удалено. Резерв услуги и брони оборудования '
                      'освободятся, уведомлений не будет.'
                : 'Отменяется только это занятие, серия не меняется.',
          ),
          if (!widget.isDraft) ...[
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _reasonCode,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Причина отмены',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final option in LessonCancelReasons.options)
                  DropdownMenuItem<String>(
                    value: option.code,
                    child: Text(option.label),
                  ),
              ],
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    _reasonCode = value;
                    _error = null;
                  });
                }
              },
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _commentController,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: 'Комментарий',
                hintText: LessonReasons.requiresComment(_reasonCode)
                    ? 'Обязательно для причины «Другое»'
                    : 'Необязательно',
                errorText: _error,
                border: const OutlineInputBorder(),
              ),
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Назад'),
        ),
        FilledButton(
          onPressed: widget.isDraft
              ? () => Navigator.pop(context, (
                  code: LessonCancelReasons.admin,
                  comment: null,
                ))
              : _submit,
          child: Text(widget.isDraft ? 'Удалить' : 'Отменить занятие'),
        ),
      ],
    );
  }
}

class RescheduleLessonDialog extends StatefulWidget {
  const RescheduleLessonDialog({super.key, required this.lesson});

  final Map<String, dynamic> lesson;

  @override
  State<RescheduleLessonDialog> createState() => RescheduleLessonDialogState();
}

class RescheduleLessonDialogState extends State<RescheduleLessonDialog> {
  late DateTime _date;
  late TimeOfDay _time;
  late final TextEditingController _durationController;
  bool _isSubmitting = false;
  String? _error;
  List<Map<String, dynamic>> _conflicts = [];
  String _reasonCode = LessonRescheduleReasons.clientRequest;
  final _commentController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final start =
        DateTime.tryParse(widget.lesson['start_plan_at']?.toString() ?? '') ??
        CenterTime.now();
    final center = CenterTime.from(start);
    _date = DateTime(center.year, center.month, center.day);
    _time = TimeOfDay(hour: center.hour, minute: center.minute);
    final finish = DateTime.tryParse(
      widget.lesson['finish_plan_at']?.toString() ?? '',
    );
    final minutes = finish == null ? 60 : finish.difference(start).inMinutes;
    _durationController = TextEditingController(
      text: '${minutes <= 0 ? 60 : minutes}',
    );
  }

  @override
  void dispose() {
    _durationController.dispose();
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 2)),
      locale: const Locale('ru'),
    );
    if (date != null) setState(() => _date = date);
  }

  Future<void> _pickTime() async {
    final time = await showTimePicker(context: context, initialTime: _time);
    if (time != null) setState(() => _time = time);
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    if (LessonReasons.requiresComment(_reasonCode) &&
        _commentController.text.trim().isEmpty) {
      setState(() => _error = 'Для причины «Другое» укажите комментарий');
      return;
    }
    final duration = int.tryParse(_durationController.text.trim());
    if (duration == null || duration < 5 || duration > 480) {
      setState(() => _error = 'Длительность должна быть от 5 до 480 минут');
      return;
    }
    final start = tz.TZDateTime(
      CenterTime.location,
      _date.year,
      _date.month,
      _date.day,
      _time.hour,
      _time.minute,
    );
    setState(() {
      _isSubmitting = true;
      _error = null;
      _conflicts = [];
    });
    try {
      await ApiService.rescheduleTrainingLesson(
        widget.lesson['id'].toString(),
        startAt: start.toUtc().toIso8601String(),
        durationMinutes: duration,
        reasonCode: _reasonCode,
        comment: _commentController.text.trim().isEmpty
            ? null
            : _commentController.text.trim(),
      );
      if (!mounted) return;
      Navigator.pop(context, true);
    } on ApiException catch (error) {
      if (!mounted) return;
      final data = error.data;
      final conflicts = data is Map && data['conflicts'] is List
          ? (data['conflicts'] as List)
                .map((item) => (item as Map).cast<String, dynamic>())
                .toList()
          : <Map<String, dynamic>>[];
      setState(() {
        _isSubmitting = false;
        _conflicts = conflicts;
        _error = conflicts.isEmpty ? error.message : null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _error = 'Не удалось перенести занятие: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Перенести занятие'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pickDate,
                      icon: const Icon(Icons.calendar_today, size: 18),
                      label: Text(
                        '${_date.day.toString().padLeft(2, '0')}.'
                        '${_date.month.toString().padLeft(2, '0')}.'
                        '${_date.year}',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pickTime,
                      icon: const Icon(Icons.schedule, size: 18),
                      label: Text(
                        '${_time.hour.toString().padLeft(2, '0')}:'
                        '${_time.minute.toString().padLeft(2, '0')}',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _durationController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  labelText: 'Длительность',
                  suffixText: 'мин',
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _reasonCode,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Причина переноса',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final option in LessonRescheduleReasons.options)
                    DropdownMenuItem<String>(
                      value: option.code,
                      child: Text(option.label),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _reasonCode = value;
                      _error = null;
                    });
                  }
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _commentController,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: 'Комментарий',
                  hintText: LessonReasons.requiresComment(_reasonCode)
                      ? 'Обязательно для причины «Другое»'
                      : 'Необязательно',
                  border: const OutlineInputBorder(),
                ),
                onChanged: (_) {
                  if (_error != null) setState(() => _error = null);
                },
              ),
              if (_conflicts.isNotEmpty) ...[
                const Divider(height: 24),
                Row(
                  children: [
                    const Icon(
                      Icons.warning_amber_rounded,
                      color: Colors.redAccent,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Новое время занято',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                for (final conflict in _conflicts)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      '• ${_conflictLabel(conflict)}',
                      style: const TextStyle(fontSize: 12),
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
          child: const Text('Отмена'),
        ),
        FilledButton(
          onPressed: _isSubmitting ? null : _submit,
          child: Text(_isSubmitting ? 'Проверяем…' : 'Перенести'),
        ),
      ],
    );
  }

  static String _conflictLabel(Map<String, dynamic> conflict) {
    final message = conflict['message']?.toString();
    if (message != null && message.isNotEmpty) return message;
    return switch (conflict['kind']?.toString()) {
      'trainer' => 'Тренер занят',
      'instructor' => 'Инструктор занят',
      'room' => 'Помещение занято',
      'client' => 'У клиента другое занятие',
      'center' =>
        conflict['reason'] == 'day_off'
            ? 'Центр не работает'
            : 'Вне часов работы центра',
      'group' => 'Пересечение с групповым занятием',
      'equipment' => 'Оборудование занято',
      'closure' => 'Центр закрыт в это время',
      'room_closure' => 'Помещение закрыто в это время',
      _ => 'Конфликт расписания',
    };
  }
}

class _StatusStyle {
  const _StatusStyle(this.label, this.icon, this.color);

  final String label;
  final IconData icon;
  final Color color;
}

_StatusStyle _statusStyle(String status) {
  return switch (status) {
    'completed' => const _StatusStyle(
      'Завершено',
      Icons.check_circle_outline,
      Colors.green,
    ),
    'canceled' => const _StatusStyle(
      'Отменено',
      Icons.cancel_outlined,
      Colors.redAccent,
    ),
    _ => const _StatusStyle('Запланировано', Icons.schedule, Colors.blue),
  };
}
