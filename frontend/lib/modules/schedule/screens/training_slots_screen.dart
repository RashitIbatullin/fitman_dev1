import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../../modules/users/access_policy.dart';
import '../../../modules/users/providers/auth_provider.dart';
import '../../../screens/shared/profile_screen.dart';
import '../../../services/api/services_api.dart';
import '../../../services/api_service.dart';
import '../../../utils/center_time.dart';
import '../../catalogs/configs/catalog_configs.dart';
import '../../catalogs/providers/catalog_providers.dart';
import '../../catalogs/ui/catalog_form_screen.dart';
import '../../equipment/screens/type/equipment_type_detail_screen.dart';
import '../../groups/screens/training/training_group_detail_screen.dart';
import '../../rooms/screens/room/room_detail_screen.dart';
import '../../rooms/screens/room/room_zone_detail_screen.dart';
import '../../services/utils/purchase_ui.dart';
import 'slot_lessons_screen.dart';
import 'lesson_reschedules_screen.dart';
import '../../groups/screens/training/lesson_conflicts_screen.dart';
import '../utils/training_slot_status_ui.dart';

/// Список обобщённых слотов расписания.
class TrainingSlotsScreen extends ConsumerStatefulWidget {
  const TrainingSlotsScreen({
    super.key,
    this.initialFormat,
    this.initialRoomId,
    this.initialTrainerId,
    this.openCreateOnStart = false,
    this.pickSlotForLessonOnStart = false,
  });

  /// Начальный фильтр по формату: 1 — индивидуальные, 2 — мини-группы,
  /// 3 — групповые. `null` — все форматы.
  final int? initialFormat;

  /// Начальный фильтр по помещению.
  final String? initialRoomId;

  /// Начальный фильтр по тренеру.
  final String? initialTrainerId;

  /// Сразу открыть диалог создания слота после загрузки данных.
  final bool openCreateOnStart;

  /// Сразу предложить выбрать слот и запланировать занятие.
  final bool pickSlotForLessonOnStart;

  @override
  ConsumerState<TrainingSlotsScreen> createState() =>
      _TrainingSlotsScreenState();
}

class _TrainingSlotsScreenState extends ConsumerState<TrainingSlotsScreen> {
  List<Map<String, dynamic>> _slots = [];
  int? _formatFilter;
  String? _trainerFilter;
  String? _roomFilter;
  bool _onlyEmpty = false;
  bool _showArchived = false;
  Map<String, String> _trainerNames = {};
  Map<String, String> _groupNames = {};
  Map<String, int> _groupCapacities = {};
  Map<String, String> _roomNames = {};
  Map<String, String> _equipmentNames = {};
  Map<String, String> _planNames = {};
  bool _isLoading = true;
  String? _error;
  bool _startActionHandled = false;

  @override
  void initState() {
    super.initState();
    _formatFilter = widget.initialFormat;
    _roomFilter = widget.initialRoomId;
    _trainerFilter = widget.initialTrainerId;
    _load();
  }

  int _compareSlots(Map<String, dynamic> a, Map<String, dynamic> b) {
    final aCreated = DateTime.tryParse(a['created_at']?.toString() ?? '');
    final bCreated = DateTime.tryParse(b['created_at']?.toString() ?? '');
    if (aCreated != null && bCreated != null) {
      final byDate = bCreated.compareTo(aCreated);
      if (byDate != 0) return byDate;
    }
    final aId = a['id']?.toString() ?? '';
    final bId = b['id']?.toString() ?? '';
    return bId.compareTo(aId);
  }

  Future<void> _load() async {
    setState(() {
      // При обновлении не прячем уже загруженный список: иначе экран
      // мигает и теряет позицию прокрутки после каждого действия.
      if (_slots.isEmpty) _isLoading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        ApiService.getTrainingSlots(includeArchived: true),
        ApiService.getUsers(role: 'trainer'),
        ApiService.getTrainingSlotRooms(),
        ApiService.getTrainingSlotEquipmentTypes(),
        ApiService.getAllTrainingGroups(isArchived: false),
      ]);
      final slots =
          results[0].map((e) => (e as Map).cast<String, dynamic>()).toList()
            ..sort(_compareSlots);
      final trainers = results[1];
      final rooms = results[2];
      final equipment = results[3];
      final groups = results[4];
      var planNames = <String, String>{};
      try {
        final plans = await ref.read(
          trainingPlansCatalogProvider(false).future,
        );
        planNames = {for (final plan in plans) plan.id: plan.name};
      } catch (_) {
        planNames = <String, String>{};
      }
      await _enrichMissingSlotData(slots);
      if (!mounted) return;
      setState(() {
        _slots = slots;
        _planNames = planNames;
        _trainerNames = {
          for (final trainer in trainers) trainer.id: trainer.fullName,
        };
        _groupNames = {
          for (final group in groups)
            if (group.id != null) group.id!: group.name,
        };
        _groupCapacities = {
          for (final group in groups)
            if (group.id != null) group.id!: group.maxParticipants,
        };
        _roomNames = {
          for (final room in rooms)
            room['id'].toString(): room['name'].toString(),
        };
        _equipmentNames = {
          for (final type in equipment)
            type['id'].toString(): type['name'].toString(),
        };
        _isLoading = false;
      });
      if (!_startActionHandled) {
        _startActionHandled = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          if (widget.openCreateOnStart) {
            _openSlotDialog();
          } else if (widget.pickSlotForLessonOnStart) {
            _startLessonCreation();
          }
        });
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _openSlotDialog({Map<String, dynamic>? slot}) async {
    if (_trainerNames.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Сначала добавьте тренеров')),
      );
      return;
    }
    if (_roomNames.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Сначала добавьте помещения')),
      );
      return;
    }

    final planNames = _planNames;
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => _TrainingSlotDialog(
        trainerNames: _trainerNames,
        roomNames: _roomNames,
        groupNames: _groupNames,
        groupCapacities: _groupCapacities,
        equipmentNames: _equipmentNames,
        planNames: planNames,
        initialSlot: slot,
        initialFormat: slot == null ? _formatFilter : null,
        initialTrainerId: slot == null ? widget.initialTrainerId : null,
      ),
    );
    if (result == null || !mounted) return;

    try {
      if (slot == null) {
        await ApiService.createTrainingSlot(result);
      } else {
        await ApiService.updateTrainingSlot(slot['id'].toString(), result);
        final hasActive =
            (slot['lessons_active'] as int? ??
                slot['lessons_total'] as int? ??
                0) >
            0;
        if (hasActive) {
          if (!mounted) return;
          final apply = await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Применить расписание?'),
              content: const Text(
                'Перенести будущие занятия на новое расписание слота? '
                'Отменённые и завершённые занятия не изменятся.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Оставить как есть'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Перенести занятия'),
                ),
              ],
            ),
          );
          if (apply == true && mounted) {
            final data = await ApiService.applyTrainingSlotSchedule(
              slot['id'].toString(),
            );
            final moved = (data['moved'] as num?)?.toInt() ?? 0;
            final conflicts = (data['conflicts'] as List? ?? const []).length;
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'Перенесено занятий: $moved'
                  '${conflicts > 0 ? ', конфликтов: $conflicts' : ''}',
                ),
              ),
            );
          }
        }
      }
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(slot == null ? 'Слот создан' : 'Слот сохранён')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось сохранить слот: $error')),
      );
    }
  }

  Future<void> _cancelAllLessons(Map<String, dynamic> slot) async {
    final comment = await showDialog<String>(
      context: context,
      builder: (context) => _CancelAllLessonsDialog(
        lessonsTotal: slot['lessons_total'] as int? ?? 0,
      ),
    );
    if (comment == null || !mounted) return;
    try {
      final count = await ApiService.cancelAllTrainingSlotLessons(
        slot['id'].toString(),
        comment: comment,
      );
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Удалено занятий: $count')));
    } catch (error) {
      if (!mounted) return;
      final colors = Theme.of(context).colorScheme;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: colors.error,
          content: Text(
            'Не удалось удалить занятия: $error',
            style: TextStyle(color: colors.onError),
          ),
        ),
      );
    }
  }

  Future<void> _publishSlot(Map<String, dynamic> slot) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Опубликовать слот?'),
        content: const Text(
          'После публикации клиенты увидят занятия, '
          'а отмены и переносы начнут приходить в уведомлениях.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Отмена'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Опубликовать'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await ApiService.publishTrainingSlot(slot['id'].toString());
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Слот опубликован')));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось опубликовать слот: $error')),
      );
    }
  }

  Future<void> _unpublishSlot(Map<String, dynamic> slot) async {
    try {
      await ApiService.unpublishTrainingSlot(slot['id'].toString());
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Слот снят с публикации')));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось снять с публикации: $error')),
      );
    }
  }

  Future<void> _archiveSlot(Map<String, dynamic> slot) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (context) => const _ArchiveSlotDialog(),
    );
    if (reason == null || !mounted) return;
    try {
      await ApiService.archiveTrainingSlot(
        slot['id'].toString(),
        reason: reason.isEmpty ? null : reason,
      );
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Слот перенесён в архив')));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось архивировать слот: $error')),
      );
    }
  }

  Future<void> _restoreSlot(Map<String, dynamic> slot) async {
    try {
      await ApiService.restoreTrainingSlot(slot['id'].toString());
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Слот восстановлен')));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось восстановить слот: $error')),
      );
    }
  }

  Future<void> _openScheduleDialog(Map<String, dynamic> slot) async {
    final status = TrainingSlotStatus.fromValue(
      (slot['status'] as num?)?.toInt() ?? 1,
    );
    if (status == TrainingSlotStatus.published) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Слот опубликован'),
          content: const Text(
            'Новые занятия сразу будут опубликованы: клиенты увидят их, '
            'а отмены и переносы начнут приходить в уведомлениях.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Отмена'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Продолжить'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }

    final format = slot['format'] as int? ?? 1;
    GroupScheduleRule? groupRule;
    if (format == 3 && slot['group_id'] != null) {
      try {
        final data = await ApiService.getGroupScheduleRule(
          slot['group_id'].toString(),
        );
        final raw = data['rule'];
        if (raw is Map) {
          groupRule = GroupScheduleRule.fromJson(
            Map<String, dynamic>.from(raw),
          );
        }
      } catch (_) {
        // Старый групповой слот без правила: серия создаётся вручную.
      }
    }
    var clients = <dynamic>[];
    if (format != 3) {
      try {
        clients = await ApiService.getUsers(role: 'client');
      } catch (error) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Не удалось загрузить клиентов: $error')),
        );
        return;
      }
    }
    if (!mounted) return;

    final created = await showDialog<int>(
      context: context,
      builder: (context) => _ScheduleSeriesDialog(
        slot: slot,
        clients: clients,
        trainerName: _trainerNames[slot['trainer_id']?.toString()],
        roomName: _roomNames[slot['room_id']?.toString()],
        groupRule: groupRule,
      ),
    );
    if (created == null || !mounted) return;
    await _load();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          created < 0 ? 'Занятия группы созданы' : 'Создано занятий: $created',
        ),
      ),
    );
  }

  /// Выбор слота и переход к планированию занятий из быстрых действий.
  Future<void> _startLessonCreation() async {
    final slots = _slots.where((slot) {
      if (slot['archived'] == true) return false;
      final trainerId = slot['trainer_id']?.toString();
      if (_trainerFilter != null && trainerId != _trainerFilter) return false;
      return true;
    }).toList();
    if (slots.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Нет слотов для планирования занятий')),
      );
      return;
    }
    Map<String, dynamic>? selected;
    if (slots.length == 1) {
      selected = slots.first;
    } else {
      selected = await showDialog<Map<String, dynamic>>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Выберите слот для занятия'),
          content: SizedBox(
            width: 420,
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final slot in slots)
                  ListTile(
                    title: Text(_slotPickerTitle(slot)),
                    subtitle: Text(_slotPickerSubtitle(slot)),
                    onTap: () => Navigator.of(dialogContext).pop(slot),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Отмена'),
            ),
          ],
        ),
      );
    }
    if (selected == null || !mounted) return;
    await _openScheduleDialog(selected);
  }

  String _slotPickerTitle(Map<String, dynamic> slot) {
    final format = _formatStyle(slot['format'] as int? ?? 1);
    final trainer = _trainerNames[slot['trainer_id']?.toString()];
    return '${format.label} · ${trainer ?? 'Тренер не назначен'}';
  }

  String _slotPickerSubtitle(Map<String, dynamic> slot) {
    final room = _roomNames[slot['room_id']?.toString()];
    final duration = slot['duration_minutes'] ?? 60;
    return '${room ?? 'Место не указано'} · $duration мин';
  }

  Future<void> _openLessons(Map<String, dynamic> slot) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SlotLessonsScreen(
          slot: slot,
          trainerName: _trainerNames[slot['trainer_id']?.toString()],
          roomName: _roomNames[slot['room_id']?.toString()],
          groupName: _groupNames[slot['group_id']?.toString()],
          planName:
              slot['plan_name']?.toString() ??
              _planNames[slot['plan_id']?.toString()],
          equipmentNames: _equipmentNames,
        ),
      ),
    );
    if (mounted) {
      await _load();
    }
  }

  Future<void> _openTrainerFilterCard() async {
    final trainerId = _trainerFilter;
    if (trainerId == null || trainerId.isEmpty) return;
    await _openTrainerCardById(trainerId);
  }

  Future<void> _openTrainerCardById(String trainerId) async {
    if (trainerId.isEmpty) return;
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
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Тренер не найден')));
        return;
      }
      await Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => ProfileScreen(user: trainer)),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось открыть карточку тренера: $error')),
      );
    }
  }

  Future<void> _openRoomFilterCard() async {
    final roomId = _roomFilter;
    if (roomId == null || roomId.isEmpty) return;
    await _openRoomCardById(roomId);
  }

  Future<void> _openRoomCardById(String roomId) async {
    if (roomId.isEmpty) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => RoomDetailScreen(roomId: roomId)),
    );
  }

  int get _activeFilterCount {
    return [
      _formatFilter != null,
      _trainerFilter != null,
      _roomFilter != null,
      _onlyEmpty,
      _showArchived,
    ].where((active) => active).length;
  }

  Future<void> _showFiltersSheet() async {
    final result = await showModalBottomSheet<_SlotFiltersSelection>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => _SlotFiltersSheet(
        initialFormat: _formatFilter,
        initialTrainerId: _trainerFilter,
        initialRoomId: _roomFilter,
        initialOnlyEmpty: _onlyEmpty,
        initialShowArchived: _showArchived,
        trainerNames: _trainerNames,
        roomNames: _roomNames,
        onOpenTrainerCard: _openTrainerCardById,
        onOpenRoomCard: _openRoomCardById,
      ),
    );
    if (result == null || !mounted) return;
    setState(() {
      _formatFilter = result.format;
      _trainerFilter = result.trainerId;
      _roomFilter = result.roomId;
      _onlyEmpty = result.onlyEmpty;
      _showArchived = result.showArchived;
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).value?.user;
    final canArchive = AppAccess.isAdmin(user);
    final canEdit = AppAccess.isStaff(user);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Слоты расписания'),
        actions: [
          IconButton(
            tooltip: 'Переносы занятий',
            icon: const Icon(Icons.history),
            onPressed: () => Navigator.push<void>(
              context,
              MaterialPageRoute(
                builder: (context) => const LessonReschedulesScreen(),
              ),
            ),
          ),
          IconButton(icon: const Icon(Icons.refresh), onPressed: _load),
        ],
      ),
      floatingActionButton: canEdit
          ? FloatingActionButton.extended(
              onPressed: () => _openSlotDialog(),
              icon: const Icon(Icons.add),
              label: const Text('Слот'),
            )
          : null,
      body: _buildBody(canEdit: canEdit, canArchive: canArchive),
    );
  }

  /// Старый backend может не отдавать расписание и клиентов в карточке слота.
  /// Достраиваем их из созданных занятий, чтобы UI не зависел от перезапуска.
  Future<void> _enrichMissingSlotData(List<Map<String, dynamic>> slots) async {
    for (final slot in slots) {
      final format = slot['format'] as int? ?? 1;
      if (format == 3) continue;
      final lessonsTotal = slot['lessons_total'] as int? ?? 0;
      final countsMissing =
          slot['lessons_active'] == null || slot['lessons_cancelled'] == null;
      final scheduleMissing = (slot['schedule'] as List? ?? const []).isEmpty;
      final clientsMissing =
          (slot['client_names'] as List? ?? const []).isEmpty;
      if (lessonsTotal == 0 ||
          (!scheduleMissing && !clientsMissing && !countsMissing)) {
        continue;
      }
      try {
        final rows = await ApiService.getTrainingSlotLessons(
          slot['id'].toString(),
        );
        final schedule = <String, Map<String, dynamic>>{};
        final clients = <String>{};
        var active = 0;
        var cancelled = 0;
        for (final raw in rows.whereType<Map>()) {
          final status = raw['status']?.toString() ?? 'scheduled';
          if (status == 'canceled') {
            cancelled++;
          } else if (status != 'completed') {
            active++;
          }
          final start = DateTime.tryParse(
            raw['start_plan_at']?.toString() ?? '',
          );
          final finish = DateTime.tryParse(
            raw['finish_plan_at']?.toString() ?? '',
          );
          if (start != null && finish != null) {
            final centerStart = CenterTime.from(start);
            final centerFinish = CenterTime.from(finish);
            final key =
                '${centerStart.weekday}|'
                '${centerStart.hour}:${centerStart.minute}|'
                '${centerFinish.hour}:${centerFinish.minute}';
            schedule[key] = {
              'day_of_week': centerStart.weekday,
              'start_time':
                  '${centerStart.hour.toString().padLeft(2, '0')}:'
                  '${centerStart.minute.toString().padLeft(2, '0')}:00',
              'end_time':
                  '${centerFinish.hour.toString().padLeft(2, '0')}:'
                  '${centerFinish.minute.toString().padLeft(2, '0')}:00',
              'is_active': true,
            };
          }
          final participants = (raw['participants'] as List? ?? const []);
          for (final participant in participants.whereType<Map>()) {
            final name = participant['full_name']?.toString();
            if (name != null && name.isNotEmpty) clients.add(name);
          }
        }
        if (scheduleMissing && schedule.isNotEmpty) {
          slot['schedule'] = schedule.values.toList();
        }
        if (clientsMissing && clients.isNotEmpty) {
          slot['client_names'] = clients.toList();
        }
        if (countsMissing) {
          slot['lessons_active'] = active;
          slot['lessons_cancelled'] = cancelled;
        }
      } catch (_) {
        // Не критично: карточка покажется без дополнительных данных.
      }
    }
  }

  Widget _buildBody({required bool canEdit, required bool canArchive}) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return _ErrorState(message: _error!, onRetry: _load);
    }
    if (_slots.isEmpty) {
      return const _EmptyState();
    }
    final filtered = _slots
        .where(
          (slot) =>
              _formatFilter == null ||
              (slot['format'] as int? ?? 1) == _formatFilter,
        )
        .where(
          (slot) =>
              _trainerFilter == null ||
              slot['trainer_id']?.toString() == _trainerFilter,
        )
        .where(
          (slot) =>
              _roomFilter == null || slot['room_id']?.toString() == _roomFilter,
        )
        .where(
          (slot) =>
              !_onlyEmpty ||
              (slot['lessons_active'] as int? ??
                      slot['lessons_total'] as int? ??
                      0) ==
                  0,
        )
        .where(
          (slot) => _showArchived
              ? slot['archived'] == true
              : slot['archived'] != true,
        )
        .toList();
    final formatFilterField = DropdownButtonFormField<int?>(
      initialValue: _formatFilter,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Формат занятий',
        border: OutlineInputBorder(),
        isDense: true,
      ),
      items: const [
        DropdownMenuItem<int?>(value: null, child: Text('Все')),
        DropdownMenuItem<int?>(value: 1, child: Text('Индивидуальные')),
        DropdownMenuItem<int?>(value: 2, child: Text('Мини-группы')),
        DropdownMenuItem<int?>(value: 3, child: Text('Групповые')),
      ],
      onChanged: (value) => setState(() => _formatFilter = value),
    );
    final filterSwitches = Wrap(
      spacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Switch(
              value: _onlyEmpty,
              onChanged: (value) => setState(() => _onlyEmpty = value),
            ),
            const Text('Без занятий'),
          ],
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Switch(
              value: _showArchived,
              onChanged: (value) => setState(() => _showArchived = value),
            ),
            const Text('Архив'),
          ],
        ),
      ],
    );
    return Column(
      children: [
        if (_formatFilter == 2) const _MiniGroupHint(),
        LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < 600) {
              return Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                child: SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _showFiltersSheet,
                    icon: const Icon(Icons.tune),
                    label: Text(
                      _activeFilterCount == 0
                          ? 'Фильтры'
                          : 'Фильтры ($_activeFilterCount)',
                    ),
                  ),
                ),
              );
            }
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      if (constraints.maxWidth < 600) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            formatFilterField,
                            const SizedBox(height: 4),
                            filterSwitches,
                          ],
                        );
                      }
                      return Row(
                        children: [
                          Expanded(child: formatFilterField),
                          const SizedBox(width: 8),
                          filterSwitches,
                        ],
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String?>(
                          initialValue: _trainerFilter,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: 'Тренер',
                            border: const OutlineInputBorder(),
                            isDense: true,
                            suffixIcon: _trainerFilter == null
                                ? null
                                : IconButton(
                                    tooltip: 'Открыть карточку тренера',
                                    icon: const Icon(Icons.search, size: 18),
                                    onPressed: _openTrainerFilterCard,
                                  ),
                          ),
                          items: [
                            const DropdownMenuItem<String?>(
                              value: null,
                              child: Text('Все тренеры'),
                            ),
                            for (final entry
                                in _trainerNames.entries.toList()
                                  ..sort((a, b) => a.value.compareTo(b.value)))
                              DropdownMenuItem<String?>(
                                value: entry.key,
                                child: Text(
                                  entry.value,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                          onChanged: (value) =>
                              setState(() => _trainerFilter = value),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: DropdownButtonFormField<String?>(
                          initialValue: _roomFilter,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: 'Помещение',
                            border: const OutlineInputBorder(),
                            isDense: true,
                            suffixIcon: _roomFilter == null
                                ? null
                                : IconButton(
                                    tooltip: 'Открыть карточку помещения',
                                    icon: const Icon(Icons.search, size: 18),
                                    onPressed: _openRoomFilterCard,
                                  ),
                          ),
                          items: [
                            const DropdownMenuItem<String?>(
                              value: null,
                              child: Text('Все помещения'),
                            ),
                            for (final entry
                                in _roomNames.entries.toList()
                                  ..sort((a, b) => a.value.compareTo(b.value)))
                              DropdownMenuItem<String?>(
                                value: entry.key,
                                child: Text(
                                  entry.value,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                          onChanged: (value) =>
                              setState(() => _roomFilter = value),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
        Expanded(
          child: filtered.isEmpty
              ? const Center(child: Text('Нет слотов по выбранным условиям'))
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) => _SlotCard(
                      slot: filtered[index],
                      trainerName: _trainerNames[filtered[index]['trainer_id']],
                      groupName: _groupNames[filtered[index]['group_id']],
                      clientNames: [
                        for (final name
                            in (filtered[index]['client_names'] as List? ??
                                const []))
                          if (name is String && name.isNotEmpty) name,
                      ],
                      roomName: _roomNames[filtered[index]['room_id']],
                      zoneName: filtered[index]['room_zone_name']?.toString(),
                      equipmentNames: _equipmentNames,
                      planNames: _planNames,
                      canEdit: canEdit,
                      canArchive: canArchive,
                      onSchedule: () => _openScheduleDialog(filtered[index]),
                      onLessons: () => _openLessons(filtered[index]),
                      onEdit: () => _openSlotDialog(slot: filtered[index]),
                      onArchive: () => _archiveSlot(filtered[index]),
                      onRestore: () => _restoreSlot(filtered[index]),
                      onPublish: () => _publishSlot(filtered[index]),
                      onUnpublish: () => _unpublishSlot(filtered[index]),
                      onCancelAll: () => _cancelAllLessons(filtered[index]),
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}

class _SlotCard extends StatelessWidget {
  const _SlotCard({
    required this.slot,
    required this.trainerName,
    required this.groupName,
    required this.clientNames,
    required this.roomName,
    required this.zoneName,
    required this.equipmentNames,
    required this.planNames,
    required this.canEdit,
    required this.canArchive,
    required this.onSchedule,
    required this.onLessons,
    required this.onEdit,
    required this.onArchive,
    required this.onRestore,
    required this.onPublish,
    required this.onUnpublish,
    required this.onCancelAll,
  });

  final Map<String, dynamic> slot;
  final String? trainerName;
  final String? groupName;
  final List<String> clientNames;
  final String? roomName;
  final String? zoneName;
  final Map<String, String> equipmentNames;
  final Map<String, String> planNames;
  final bool canEdit;
  final bool canArchive;
  final VoidCallback onSchedule;
  final VoidCallback onLessons;
  final VoidCallback onEdit;
  final VoidCallback onArchive;
  final VoidCallback onRestore;
  final VoidCallback onPublish;
  final VoidCallback onUnpublish;
  final VoidCallback onCancelAll;

  String _slotDate(Object? value) {
    final parsed = DateTime.tryParse(value?.toString() ?? '');
    return parsed == null ? '—' : CenterTime.format(parsed, 'dd.MM.yyyy HH:mm');
  }

  @override
  Widget build(BuildContext context) {
    final format = slot['format'] as int? ?? 1;
    final isGroup = format == 3;
    final planId = slot['plan_id']?.toString();
    final planName = planId == null
        ? null
        : (slot['plan_name']?.toString() ?? planNames[planId]);
    final style = _formatStyle(format);
    final schedule = (slot['schedule'] as List? ?? const [])
        .whereType<Map>()
        .toList();
    final archived = slot['archived'] == true;
    final slotStatus = TrainingSlotStatus.fromValue(
      (slot['status'] as num?)?.toInt() ?? 1,
    );
    final intervalByType = <String, Map>{};
    for (final item in (slot['equipment_intervals'] as List? ?? const [])) {
      if (item is Map && item['equipment_type_id'] != null) {
        intervalByType[item['equipment_type_id'].toString()] = item;
      }
    }
    final equipment = (slot['equipment_type_ids'] as List? ?? const [])
        .map((id) {
          final name = equipmentNames[id.toString()];
          if (name == null) return null;
          final interval = intervalByType[id.toString()];
          if (interval == null) return name;
          final offset = (interval['offset_minutes'] as num?)?.toInt() ?? 0;
          final duration = (interval['duration_minutes'] as num?)?.toInt();
          if (duration == null) return name;
          return '$name ($offset–${offset + duration} мин)';
        })
        .whereType<String>()
        .toList();
    final lessonsTotal = slot['lessons_total'] as int? ?? 0;
    final lessonsActive = slot['lessons_active'] as int? ?? lessonsTotal;
    final lessonsCancelled = slot['lessons_cancelled'] as int? ?? 0;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: onLessons,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Opacity(
            opacity: archived ? 0.65 : 1,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: style.color.withAlpha(30),
                      child: Icon(style.icon, color: style.color),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                style.label,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              if (slot['is_trial'] == true) ...[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.orange.shade100,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: const Text(
                                    'Пробное',
                                    style: TextStyle(fontSize: 11),
                                  ),
                                ),
                              ],
                              if (archived) ...[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.grey.shade300,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: const Text(
                                    'Архив',
                                    style: TextStyle(fontSize: 11),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          Wrap(
                            spacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                'Изменён: ${_slotDate(slot['updated_at'])}',
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                              const Text('·'),
                              Text(
                                'Тренер: ${trainerName ?? 'не назначен'}',
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                              if (isGroup)
                                Text(
                                  '· Группа: ${groupName ?? 'Не указана'}',
                                  style: Theme.of(context).textTheme.bodyMedium,
                                )
                              else if (clientNames.isNotEmpty)
                                Text(
                                  '· Клиент: ${clientNames.take(2).join(', ')}'
                                  '${clientNames.length > 2 ? '…' : ''}',
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                              if (planId != null && planId.isNotEmpty)
                                Text(
                                  '· План: ${planName ?? 'не найден'}',
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (archived ? canArchive : (canEdit || canArchive))
                      PopupMenuButton<String>(
                        tooltip: 'Действия',
                        onSelected: (value) {
                          switch (value) {
                            case 'schedule':
                              onSchedule();
                            case 'lessons':
                              onLessons();
                            case 'edit':
                              onEdit();
                            case 'archive':
                              onArchive();
                            case 'restore':
                              onRestore();
                            case 'cancel_all':
                              onCancelAll();
                            case 'publish':
                              onPublish();
                            case 'unpublish':
                              onUnpublish();
                          }
                        },
                        itemBuilder: (context) => archived
                            ? [
                                const PopupMenuItem(
                                  value: 'restore',
                                  child: Text('Вернуть из архива'),
                                ),
                              ]
                            : [
                                if (canEdit)
                                  const PopupMenuItem(
                                    value: 'schedule',
                                    child: Text('Запланировать'),
                                  ),
                                const PopupMenuItem(
                                  value: 'lessons',
                                  child: Text('Занятия'),
                                ),
                                if (canEdit && !isGroup)
                                  const PopupMenuItem(
                                    value: 'edit',
                                    child: Text('Изменить'),
                                  ),
                                if (canEdit)
                                  PopupMenuItem(
                                    value:
                                        slotStatus == TrainingSlotStatus.draft
                                        ? 'publish'
                                        : 'unpublish',
                                    child: Text(
                                      slotStatus == TrainingSlotStatus.draft
                                          ? 'Опубликовать'
                                          : 'Снять с публикации',
                                    ),
                                  ),
                                if (canEdit && lessonsActive > 0)
                                  PopupMenuItem(
                                    value: 'cancel_all',
                                    enabled:
                                        slotStatus == TrainingSlotStatus.draft,
                                    child: const Text('Удалить все занятия'),
                                  ),
                                if (canArchive && !isGroup)
                                  const PopupMenuItem(
                                    value: 'archive',
                                    child: Text('Архивировать'),
                                  ),
                              ],
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 16,
                  runSpacing: 6,
                  children: [
                    _Meta(icon: slotStatus.icon, text: slotStatus.displayName),
                    _Meta(
                      icon: Icons.place_outlined,
                      text: roomName ?? 'Место не указано',
                    ),
                    if (zoneName != null && zoneName!.isNotEmpty)
                      _Meta(icon: Icons.crop_free, text: zoneName!),
                    if (equipment.isNotEmpty)
                      _Meta(
                        icon: Icons.fitness_center,
                        text: equipment.join(', '),
                      ),
                    _Meta(
                      icon: Icons.event_note_outlined,
                      text:
                          'Активных занятий: $lessonsActive · '
                          'Отменено: $lessonsCancelled',
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 16,
                  runSpacing: 4,
                  children: [
                    _Meta(
                      icon: Icons.timer_outlined,
                      text:
                          'Длительность: ${slot['duration_minutes'] ?? 60} мин',
                    ),
                    if (schedule.isNotEmpty)
                      _Meta(
                        icon: Icons.event_repeat,
                        text: _scheduleText(schedule),
                      )
                    else if (isGroup)
                      const _Meta(
                        icon: Icons.event_repeat_outlined,
                        text: 'Серия группы',
                      ),
                  ],
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _scheduleText(List<Map> schedule) {
    const days = ['', 'Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс'];
    return schedule
        .map((item) {
          final day = item['day_of_week'] as int? ?? 0;
          final start = item['start_time']?.toString().substring(0, 5) ?? '';
          final end = item['end_time']?.toString().substring(0, 5) ?? '';
          return '${day >= 1 && day <= 7 ? days[day] : '?'} $start–$end';
        })
        .join(', ');
  }
}

/// Создание и редактирование слота.
class _TrainingSlotDialog extends ConsumerStatefulWidget {
  const _TrainingSlotDialog({
    required this.trainerNames,
    required this.roomNames,
    required this.groupNames,
    required this.groupCapacities,
    required this.equipmentNames,
    required this.planNames,
    this.initialSlot,
    this.initialFormat,
    this.initialTrainerId,
  });

  final Map<String, String> trainerNames;
  final Map<String, String> roomNames;
  final Map<String, String> groupNames;
  final Map<String, int> groupCapacities;
  final Map<String, String> equipmentNames;
  final Map<String, String> planNames;
  final Map<String, dynamic>? initialSlot;
  final int? initialFormat;
  final String? initialTrainerId;

  @override
  ConsumerState<_TrainingSlotDialog> createState() =>
      _TrainingSlotDialogState();
}

class _TrainingSlotDialogState extends ConsumerState<_TrainingSlotDialog> {
  late int _format;
  late String _trainerId;
  late String _roomId;
  String? _groupId;
  String? _planId;
  String? _zoneId;
  int _programMode = 1;
  int _subgroupCount = 1;
  List<RoomZone> _zones = const [];
  bool _zonesLoading = false;
  late final TextEditingController _durationController;
  late final TextEditingController _capacityController;
  late Set<int> _weekdays;
  late TimeOfDay _startTime;
  String? _error;
  bool _isTrial = false;
  final Set<String> _equipmentIds = {};
  final Map<String, TextEditingController> _equipmentOffset = {};
  final Map<String, TextEditingController> _equipmentDuration = {};

  bool get _isEditing => widget.initialSlot != null;

  @override
  void initState() {
    super.initState();
    final slot = widget.initialSlot;
    _format = slot?['format'] as int? ?? widget.initialFormat ?? 1;
    _groupId = slot?['group_id']?.toString();
    if (_format == 3 && !widget.groupNames.containsKey(_groupId)) {
      _groupId = widget.groupNames.isEmpty
          ? null
          : widget.groupNames.keys.first;
    }
    final planId = slot?['plan_id']?.toString();
    _planId = planId == null || planId.isEmpty ? null : planId;
    final trainerId = slot?['trainer_id']?.toString();
    final preferredTrainerId = widget.initialTrainerId;
    _trainerId = widget.trainerNames.containsKey(trainerId)
        ? trainerId!
        : widget.trainerNames.containsKey(preferredTrainerId)
        ? preferredTrainerId!
        : widget.trainerNames.keys.first;
    final roomId = slot?['room_id']?.toString();
    _roomId = widget.roomNames.containsKey(roomId)
        ? roomId!
        : widget.roomNames.keys.first;
    _zoneId = slot?['room_zone_id']?.toString();
    _programMode = (slot?['program_mode'] as num?)?.toInt() ?? 1;
    _subgroupCount = (slot?['subgroup_count'] as num?)?.toInt() ?? 1;
    _loadZones();
    _durationController = TextEditingController(
      text: '${slot?['duration_minutes'] ?? 60}',
    );
    _capacityController = TextEditingController(
      text: '${slot?['capacity_max'] ?? (_format == 2 ? 4 : 1)}',
    );
    final lessonDuration = int.tryParse(_durationController.text.trim()) ?? 60;
    _isTrial = slot?['is_trial'] == true;
    _equipmentIds.addAll(
      (slot?['equipment_type_ids'] as List? ?? const []).map(
        (id) => id.toString(),
      ),
    );
    final intervals = <String, Map>{};
    for (final item in (slot?['equipment_intervals'] as List? ?? const [])) {
      if (item is Map && item['equipment_type_id'] != null) {
        intervals[item['equipment_type_id'].toString()] = item;
      }
    }
    for (final id in _equipmentIds) {
      final interval = intervals[id];
      _equipmentOffset[id] = TextEditingController(
        text: '${(interval?['offset_minutes'] as num?)?.toInt() ?? 0}',
      );
      _equipmentDuration[id] = TextEditingController(
        text:
            '${(interval?['duration_minutes'] as num?)?.toInt() ?? lessonDuration}',
      );
    }
    _weekdays = {};
    _startTime = const TimeOfDay(hour: 10, minute: 0);
    final schedule = (slot?['schedule'] as List? ?? const [])
        .whereType<Map>()
        .toList();
    for (final item in schedule) {
      final day = (item['day_of_week'] as num?)?.toInt();
      if (day != null) _weekdays.add(day);
    }
    if (schedule.isNotEmpty) {
      final parts = schedule.first['start_time']?.toString().split(':');
      if (parts != null && parts.length >= 2) {
        _startTime = TimeOfDay(
          hour: int.tryParse(parts[0]) ?? 10,
          minute: int.tryParse(parts[1]) ?? 0,
        );
      }
    }
    if (_format == 3 && _groupId != null) {
      _capacityController.text = '${widget.groupCapacities[_groupId] ?? 1}';
    }
  }

  Future<void> _loadZones() async {
    setState(() => _zonesLoading = true);
    try {
      final zones = await ApiService.getRoomZones(_roomId);
      if (!mounted) return;
      setState(() {
        _zones = zones;
        if (!_zones.any((zone) => zone.id == _zoneId)) {
          _zoneId = null;
        }
        _zonesLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _zones = const [];
        _zonesLoading = false;
      });
    }
  }

  void _setFormat(int? value) {
    final format = value ?? 1;
    setState(() {
      _format = format;
      if (format != 2) {
        _programMode = 1;
        _subgroupCount = 1;
      }
      if (format == 1) {
        _capacityController.text = '1';
      } else if (format == 2) {
        final current = int.tryParse(_capacityController.text) ?? 0;
        _capacityController.text = '${current < 2 ? 4 : current}';
      } else {
        _groupId ??= widget.groupNames.isEmpty
            ? null
            : widget.groupNames.keys.first;
        _capacityController.text = '${widget.groupCapacities[_groupId] ?? 1}';
      }
      _error = null;
    });
  }

  @override
  void dispose() {
    _durationController.dispose();
    _capacityController.dispose();
    for (final controller in _equipmentOffset.values) {
      controller.dispose();
    }
    for (final controller in _equipmentDuration.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _toggleEquipment(String id, bool selected) {
    setState(() {
      if (selected) {
        _equipmentIds.add(id);
        final duration = int.tryParse(_durationController.text.trim()) ?? 60;
        _equipmentOffset.putIfAbsent(
          id,
          () => TextEditingController(text: '0'),
        );
        _equipmentDuration.putIfAbsent(
          id,
          () => TextEditingController(text: '$duration'),
        );
      } else {
        _equipmentIds.remove(id);
        _equipmentOffset.remove(id)?.dispose();
        _equipmentDuration.remove(id)?.dispose();
      }
    });
  }

  Widget _buildEquipmentSection() {
    if (widget.equipmentNames.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 12),
        Text('Оборудование', style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 2),
        Text(
          'Для каждого типа можно задать начало и длительность интервала. '
          'Если не задавать — бронь на всё занятие.',
          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 2,
          children: [
            for (final entry in widget.equipmentNames.entries)
              FilterChip(
                label: Text(entry.value),
                selected: _equipmentIds.contains(entry.key),
                onSelected: (selected) => _toggleEquipment(entry.key, selected),
              ),
          ],
        ),
        for (final id in _equipmentIds)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 3,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            widget.equipmentNames[id] ?? 'Оборудование',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Открыть карточку типа оборудования',
                          icon: const Icon(Icons.search, size: 18),
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 32,
                            minHeight: 32,
                          ),
                          onPressed: () => _openEquipmentTypeCard(id),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: _equipmentOffset[id],
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(
                      labelText: 'Начало',
                      suffixText: 'мин',
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: _equipmentDuration[id],
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(
                      labelText: 'Длительность',
                      suffixText: 'мин',
                      isDense: true,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _withLookup(Widget field, VoidCallback? onLookup) {
    if (onLookup == null) return field;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: field),
        Padding(
          padding: const EdgeInsets.only(left: 4, top: 4),
          child: IconButton(
            tooltip: 'Открыть карточку значения',
            icon: const Icon(Icons.search),
            onPressed: onLookup,
          ),
        ),
      ],
    );
  }

  void _showLookupError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _openTrainerCard() async {
    try {
      final users = await ApiService.getUsers(role: 'trainer');
      User? found;
      for (final user in users) {
        if (user.id == _trainerId) {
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
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RoomDetailScreen(roomId: _roomId),
      ),
    );
  }

  Future<void> _openZoneCard() async {
    final zoneId = _zoneId;
    if (zoneId == null) return;
    RoomZone? found;
    for (final zone in _zones) {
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
          roomId: _roomId,
          zone: zone,
          roomName: widget.roomNames[_roomId],
        ),
      ),
    );
  }

  Future<void> _openGroupCard() async {
    final groupId = _groupId;
    if (groupId == null || groupId.isEmpty) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TrainingGroupDetailScreen(groupId: groupId),
      ),
    );
  }

  Future<void> _openPlanCard() async {
    final planId = _planId;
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

  Future<void> _openEquipmentTypeCard(String id) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EquipmentTypeDetailScreen(equipmentTypeId: id),
      ),
    );
  }

  void _toggleWeekday(int day) {
    setState(() {
      if (!_weekdays.add(day)) _weekdays.remove(day);
    });
  }

  Future<void> _pickStartTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _startTime,
    );
    if (picked != null) setState(() => _startTime = picked);
  }

  List<Map<String, dynamic>> _buildSchedule(int duration) {
    if (_weekdays.isEmpty) return const [];
    final startMinutes = _startTime.hour * 60 + _startTime.minute;
    final endMinutes = startMinutes + duration;
    String text(int total) {
      final normalized = total % (24 * 60);
      return '${(normalized ~/ 60).toString().padLeft(2, '0')}:'
          '${(normalized % 60).toString().padLeft(2, '0')}:00';
    }

    final days = _weekdays.toList()..sort();
    return [
      for (final day in days)
        {
          'day_of_week': day,
          'start_time': text(startMinutes),
          'end_time': text(endMinutes),
        },
    ];
  }

  void _submit() {
    final duration = int.tryParse(_durationController.text.trim());
    if (duration == null || duration < 5 || duration > 480) {
      setState(() {
        _error = 'Длительность должна быть от 5 до 480 минут';
      });
      return;
    }
    final equipmentIntervals = <Map<String, dynamic>>[];
    for (final id in _equipmentIds) {
      final offset = int.tryParse(_equipmentOffset[id]?.text.trim() ?? '');
      final intervalDuration = int.tryParse(
        _equipmentDuration[id]?.text.trim() ?? '',
      );
      if (offset == null ||
          offset < 0 ||
          intervalDuration == null ||
          intervalDuration < 1 ||
          offset + intervalDuration > duration) {
        setState(() {
          _error =
              'Интервал оборудования «${widget.equipmentNames[id] ?? id}» '
              'выходит за пределы занятия';
        });
        return;
      }
      // Полное занятие оставляем без явного интервала — прежнее поведение.
      if (offset == 0 && intervalDuration == duration) continue;
      equipmentIntervals.add({
        'equipment_type_id': id,
        'offset_minutes': offset,
        'duration_minutes': intervalDuration,
      });
    }
    if (_weekdays.isEmpty) {
      setState(() {
        _error = 'Выберите хотя бы один день недели';
      });
      return;
    }
    var capacityMax = 1;
    if (_format == 2) {
      final parsed = int.tryParse(_capacityController.text.trim());
      if (parsed == null || parsed < 2 || parsed > 6) {
        setState(() {
          _error = 'Вместимость мини-группы — от 2 до 6 человек';
        });
        return;
      }
      capacityMax = parsed;
    } else if (_format == 3) {
      if (_groupId == null || !widget.groupNames.containsKey(_groupId)) {
        setState(() {
          _error = 'Выберите группу для группового слота';
        });
        return;
      }
      if (_weekdays.isEmpty) {
        setState(() {
          _error = 'Выберите хотя бы один день недели';
        });
        return;
      }
      capacityMax = widget.groupCapacities[_groupId] ?? 1;
    }
    Navigator.pop(context, {
      'format': _format,
      'trainer_id': _trainerId,
      'venue_type': 1,
      'room_id': _roomId,
      'room_zone_id': _zoneId,
      'group_id': _format == 3 ? _groupId : null,
      'plan_id': _planId,
      'program_mode': _format == 2 ? _programMode : 1,
      'subgroup_count': _format == 2 ? _subgroupCount : 1,
      'capacity_min': _format == 2 ? 2 : 1,
      'capacity_max': capacityMax,
      'duration_minutes': duration,
      'is_trial': _isTrial,
      'equipment_type_ids': _equipmentIds.toList(),
      'equipment_intervals': equipmentIntervals,
      'schedule': _buildSchedule(duration),
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_isEditing ? 'Изменить занятия' : 'Новый слот'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DropdownButtonFormField<int>(
                initialValue: _format,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Формат тренировок',
                ),
                items: const [
                  DropdownMenuItem(value: 1, child: Text('Индивидуальный')),
                  DropdownMenuItem(value: 2, child: Text('Мини-группа')),
                  DropdownMenuItem(value: 3, child: Text('Групповой')),
                ],
                onChanged: _isEditing ? null : _setFormat,
              ),
              if (_format == 3) ...[
                const SizedBox(height: 12),
                _withLookup(
                  DropdownButtonFormField<String>(
                    initialValue: _groupId,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Группа'),
                    items: [
                      for (final entry in widget.groupNames.entries)
                        DropdownMenuItem(
                          value: entry.key,
                          child: Text(
                            entry.value,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (value) => setState(() {
                      _groupId = value;
                      if (value != null) {
                        _capacityController.text =
                            '${widget.groupCapacities[value] ?? 1}';
                      }
                    }),
                  ),
                  _groupId == null ? null : _openGroupCard,
                ),
              ],
              const SizedBox(height: 12),
              _withLookup(
                DropdownButtonFormField<String?>(
                  initialValue: _planId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'План тренировок',
                  ),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('Без плана'),
                    ),
                    if (_planId != null &&
                        !widget.planNames.containsKey(_planId))
                      DropdownMenuItem<String?>(
                        value: _planId,
                        child: const Text('Текущий план'),
                      ),
                    for (final entry in widget.planNames.entries)
                      DropdownMenuItem<String?>(
                        value: entry.key,
                        child: Text(
                          entry.value,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (value) => setState(() => _planId = value),
                ),
                _planId == null ? null : _openPlanCard,
              ),
              const SizedBox(height: 12),
              _withLookup(
                DropdownButtonFormField<String>(
                  initialValue: _trainerId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Тренер'),
                  items: [
                    for (final entry in widget.trainerNames.entries)
                      DropdownMenuItem(
                        value: entry.key,
                        child: Text(
                          entry.value,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (value) =>
                      setState(() => _trainerId = value ?? _trainerId),
                ),
                _openTrainerCard,
              ),
              const SizedBox(height: 12),
              _withLookup(
                DropdownButtonFormField<String>(
                  initialValue: _roomId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Помещение'),
                  items: [
                    for (final entry in widget.roomNames.entries)
                      DropdownMenuItem(
                        value: entry.key,
                        child: Text(
                          entry.value,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (value) {
                    if (value == null || value == _roomId) return;
                    setState(() {
                      _roomId = value;
                      _zoneId = null;
                    });
                    _loadZones();
                  },
                ),
                _openRoomCard,
              ),
              if (_zonesLoading)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: LinearProgressIndicator(),
                )
              else if (_zones.isNotEmpty) ...[
                const SizedBox(height: 12),
                _withLookup(
                  DropdownButtonFormField<String>(
                    initialValue: _zoneId ?? '',
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Зона',
                      helperText:
                          '«Весь зал» — занятие занимает помещение целиком',
                    ),
                    items: [
                      const DropdownMenuItem<String>(
                        value: '',
                        child: Text('Весь зал'),
                      ),
                      for (final zone in _zones)
                        DropdownMenuItem<String>(
                          value: zone.id,
                          child: Text(
                            zone.name,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (value) => setState(() {
                      _zoneId = (value == null || value.isEmpty) ? null : value;
                    }),
                  ),
                  _zoneId == null ? null : _openZoneCard,
                ),
              ],
              const SizedBox(height: 12),
              TextField(
                controller: _durationController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  labelText: 'Длительность',
                  suffixText: 'мин',
                  helperText: 'От 5 до 480 минут',
                ),
              ),
              const SizedBox(height: 12),
              _buildEquipmentSection(),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Пробное занятие'),
                subtitle: const Text(
                  'Одна дата, запись клиента по общим правилам',
                ),
                value: _isTrial,
                onChanged: (value) => setState(() => _isTrial = value),
              ),
              const SizedBox(height: 12),
              Text('Дни недели', style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 2,
                children: [
                  for (var day = 1; day <= 7; day++)
                    FilterChip(
                      label: Text(
                        const [
                          '',
                          'Пн',
                          'Вт',
                          'Ср',
                          'Чт',
                          'Пт',
                          'Сб',
                          'Вс',
                        ][day],
                      ),
                      selected: _weekdays.contains(day),
                      onSelected: (_) => _toggleWeekday(day),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _pickStartTime,
                icon: const Icon(Icons.schedule),
                label: Text('Начало: ${_startTime.format(context)}'),
              ),
              const SizedBox(height: 12),
              if (_format == 2)
                TextField(
                  controller: _capacityController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: 'Вместимость',
                    suffixText: 'чел.',
                    helperText: 'От 2 до 6 человек',
                  ),
                )
              else
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    _format == 3
                        ? 'Вместимость: ${_capacityController.text} '
                              'чел. (из настроек группы)'
                        : 'Вместимость: 1 клиент',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              if (_format == 2) ...[
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  initialValue: _programMode,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Программа'),
                  items: const [
                    DropdownMenuItem(value: 1, child: Text('У каждого своя')),
                    DropdownMenuItem(
                      value: 2,
                      child: Text('Общая для мини-группы'),
                    ),
                  ],
                  onChanged: (value) => setState(() {
                    _programMode = value ?? 1;
                  }),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  initialValue: _subgroupCount,
                  decoration: const InputDecoration(
                    labelText: 'Подгруппы (станции)',
                    helperText: 'Участники распределятся по кругу',
                  ),
                  items: const [
                    DropdownMenuItem(value: 1, child: Text('Без деления')),
                    DropdownMenuItem(value: 2, child: Text('2 подгруппы')),
                    DropdownMenuItem(value: 3, child: Text('3 подгруппы')),
                  ],
                  onChanged: (value) =>
                      setState(() => _subgroupCount = value ?? 1),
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
          onPressed: () => Navigator.pop(context),
          child: const Text('Отмена'),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(_isEditing ? 'Сохранить' : 'Создать'),
        ),
      ],
    );
  }
}

/// Причина архивации слота: необязательная, но сохраняется в аудите.
class _ArchiveSlotDialog extends StatefulWidget {
  const _ArchiveSlotDialog();

  @override
  State<_ArchiveSlotDialog> createState() => _ArchiveSlotDialogState();
}

class _ArchiveSlotDialogState extends State<_ArchiveSlotDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Архивировать слот?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Слот пропадёт из списка, будущие занятия по нему нужно отменить '
            'заранее.',
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            decoration: const InputDecoration(labelText: 'Причина'),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Отмена'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _controller.text.trim()),
          child: const Text('Архивировать'),
        ),
      ],
    );
  }
}

enum _RecurrenceMode { weekdays, interval }

class _ScheduleSeriesDialog extends StatefulWidget {
  const _ScheduleSeriesDialog({
    required this.slot,
    required this.clients,
    this.trainerName,
    this.roomName,
    this.groupRule,
  });

  final Map<String, dynamic> slot;
  final List<dynamic> clients;
  final String? trainerName;
  final String? roomName;
  final GroupScheduleRule? groupRule;

  @override
  State<_ScheduleSeriesDialog> createState() => _ScheduleSeriesDialogState();
}

class _ScheduleSeriesDialogState extends State<_ScheduleSeriesDialog> {
  late DateTime _startDate;
  late TimeOfDay _time;
  int _count = 8;
  late final TextEditingController _countController;
  _RecurrenceMode _mode = _RecurrenceMode.weekdays;
  int _intervalDays = 2;
  late final TextEditingController _intervalController;
  late Set<int> _weekdays;
  late int _duration;
  late final TextEditingController _durationController;
  late final FocusNode _editDataFocusNode;
  final Set<String> _selectedClients = {};
  final Map<String, List<ServicePurchase>> _clientServices = {};
  final Map<String, bool> _servicesLoading = {};
  final Map<String, String> _servicesError = {};
  final Map<String, String?> _selectedService = {};
  List<Map<String, dynamic>> _conflicts = [];
  bool _isSubmitting = false;
  String? _error;

  int get _format => widget.slot['format'] as int? ?? 1;
  int get _capacityMin => widget.slot['capacity_min'] as int? ?? 1;
  int get _capacityMax => widget.slot['capacity_max'] as int? ?? 1;

  @override
  void initState() {
    super.initState();
    final rule = widget.groupRule;
    final slotSchedule = (widget.slot['schedule'] as List? ?? const [])
        .whereType<Map>()
        .toList();
    final slotWeekdays = {
      for (final item in slotSchedule)
        if ((item['day_of_week'] as num?) != null)
          (item['day_of_week'] as num).toInt(),
    };
    TimeOfDay? time;
    if (rule != null) {
      if (GroupScheduleStep.usesWeekdays(rule.step)) {
        _mode = _RecurrenceMode.weekdays;
        _weekdays = rule.weekdays.toSet();
        _intervalDays = 2;
      } else {
        _mode = _RecurrenceMode.interval;
        _weekdays = {1};
        _intervalDays = switch (rule.step) {
          1 => 1,
          2 => 2,
          6 => 14,
          _ => 7,
        };
      }
      time = TimeOfDay(
        hour: rule.startTime.hour,
        minute: rule.startTime.minute,
      );
    } else {
      _mode = _RecurrenceMode.weekdays;
      _weekdays = slotWeekdays;
      _intervalDays = 2;
      if (slotSchedule.isNotEmpty) {
        time = _parseSlotTime(slotSchedule.first['start_time']);
      }
    }
    _intervalController = TextEditingController(text: '$_intervalDays');
    _time = time ?? const TimeOfDay(hour: 10, minute: 0);
    _duration =
        rule?.durationMinutes ?? widget.slot['duration_minutes'] as int? ?? 60;
    _durationController = TextEditingController(text: '$_duration');
    _countController = TextEditingController(text: '$_count');
    _editDataFocusNode = FocusNode(debugLabel: 'editSeriesData');
    final center = CenterTime.now();
    var startDate = DateTime(
      center.year,
      center.month,
      center.day,
    ).add(const Duration(days: 1));
    if (_mode == _RecurrenceMode.weekdays && _weekdays.isNotEmpty) {
      for (var i = 0; i < 7; i++) {
        if (_weekdays.contains(startDate.weekday)) break;
        startDate = startDate.add(const Duration(days: 1));
      }
    }
    _startDate = startDate;
  }

  TimeOfDay? _parseSlotTime(Object? value) {
    final parts = value?.toString().split(':');
    if (parts == null || parts.length < 2) return null;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return null;
    return TimeOfDay(hour: hour, minute: minute);
  }

  @override
  void dispose() {
    _durationController.dispose();
    _countController.dispose();
    _intervalController.dispose();
    _editDataFocusNode.dispose();
    super.dispose();
  }

  /// Сохраняет выбранную периодичность в слот, чтобы карточка показывала
  /// дни и время последней созданной серии.
  List<Map<String, dynamic>> _seriesSchedule() {
    if (_mode == _RecurrenceMode.interval) return const [];
    final days = _weekdays.toList();
    if (days.isEmpty) return const [];
    final startMinutes = _time.hour * 60 + _time.minute;
    final endMinutes = startMinutes + _duration;
    String text(int totalMinutes) {
      final normalized = totalMinutes % (24 * 60);
      final hour = normalized ~/ 60;
      final minute = normalized % 60;
      return '${hour.toString().padLeft(2, '0')}:'
          '${minute.toString().padLeft(2, '0')}:00';
    }

    return [
      for (final day in days)
        {
          'day_of_week': day,
          'start_time': text(startMinutes),
          'end_time': text(endMinutes),
        },
    ];
  }

  List<tz.TZDateTime> _buildDates() {
    final location = CenterTime.location;
    final first = tz.TZDateTime(
      location,
      _startDate.year,
      _startDate.month,
      _startDate.day,
      _time.hour,
      _time.minute,
    );

    if (_mode == _RecurrenceMode.interval) {
      return [
        for (var i = 0; i < _count; i++)
          first.add(Duration(days: i * _intervalDays)),
      ];
    }
    if (_weekdays.isEmpty) return const [];

    // Режим дней недели: идём по календарю и берём выбранные дни.
    final result = <tz.TZDateTime>[];
    var current = first;
    while (result.length < _count) {
      if (_weekdays.contains(current.weekday)) {
        result.add(current);
      }
      current = current.add(const Duration(days: 1));
    }
    return result;
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      locale: const Locale('ru'),
    );
    if (date != null) {
      setState(() => _startDate = date);
    }
  }

  Future<void> _pickTime() async {
    final time = await showTimePicker(context: context, initialTime: _time);
    if (time != null) {
      setState(() => _time = time);
    }
  }

  Future<void> _pickClients() async {
    final result = await showDialog<Set<String>>(
      context: context,
      builder: (context) => _ClientPickerDialog(
        clients: widget.clients,
        selected: _selectedClients,
        single: _format == 1,
        maxCount: _capacityMax,
      ),
    );
    if (result == null || !mounted) return;
    final added = result.difference(_selectedClients);
    setState(() {
      _selectedClients
        ..clear()
        ..addAll(result);
      _selectedService.removeWhere((clientId, _) => !result.contains(clientId));
      _error = null;
    });
    for (final clientId in added) {
      _loadClientServices(clientId);
    }
  }

  bool _isSuitablePurchase(ServicePurchase purchase) {
    if (purchase.status != ServicePurchaseStatus.active) return false;
    if (purchase.actualExpiryDate != null &&
        purchase.actualExpiryDate!.isBefore(DateTime.now())) {
      return false;
    }
    return purchase.remainingUses == null || purchase.remainingUses! > 0;
  }

  /// Лучшая услуга для автоподбора: сначала с ближайшим сроком действия,
  /// затем с меньшим остатком, затем по названию.
  ServicePurchase? _pickBestPurchase(List<ServicePurchase> purchases) {
    if (purchases.isEmpty) return null;
    final sorted = [...purchases]
      ..sort((a, b) {
        final aExpiry = a.actualExpiryDate ?? a.expiryDate;
        final bExpiry = b.actualExpiryDate ?? b.expiryDate;
        if (aExpiry != null && bExpiry != null) {
          final byExpiry = aExpiry.compareTo(bExpiry);
          if (byExpiry != 0) return byExpiry;
        } else if (aExpiry != null) {
          return -1;
        } else if (bExpiry != null) {
          return 1;
        }

        final aRemaining = a.remainingUses;
        final bRemaining = b.remainingUses;
        if (aRemaining != null && bRemaining != null) {
          final byRemaining = aRemaining.compareTo(bRemaining);
          if (byRemaining != 0) return byRemaining;
        } else if (aRemaining != null) {
          return -1;
        } else if (bRemaining != null) {
          return 1;
        }

        return a.serviceName.compareTo(b.serviceName);
      });
    return sorted.first;
  }

  Future<void> _loadClientServices(String clientId) async {
    if (_servicesLoading[clientId] == true ||
        _clientServices.containsKey(clientId)) {
      return;
    }
    setState(() => _servicesLoading[clientId] = true);
    try {
      final all = await ServicesApiService().getClientServices(clientId);
      final suitable = all.where(_isSuitablePurchase).toList();
      if (!mounted) return;
      setState(() {
        _clientServices[clientId] = suitable;
        _servicesLoading[clientId] = false;
        _servicesError.remove(clientId);
        final current = _selectedService[clientId];
        final currentValid = suitable.any((purchase) => purchase.id == current);
        if (!currentValid) {
          final preferred = _pickBestPurchase(suitable);
          if (preferred == null) {
            _selectedService.remove(clientId);
          } else {
            _selectedService[clientId] = preferred.id;
          }
        }
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _servicesLoading[clientId] = false;
        _servicesError[clientId] = 'Не удалось загрузить услуги: $error';
      });
    }
  }

  Widget _buildClientServices(String clientId) {
    if (_servicesLoading[clientId] == true) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 4),
        child: LinearProgressIndicator(),
      );
    }
    final error = _servicesError[clientId];
    if (error != null) {
      return Text(
        error,
        style: const TextStyle(color: Colors.red, fontSize: 12),
      );
    }
    final purchases = _clientServices[clientId] ?? const <ServicePurchase>[];
    if (purchases.isEmpty) {
      return Text(
        'Нет действующих услуг — занятие создастся без резерва услуги',
        style: TextStyle(color: Colors.orange.shade800, fontSize: 12),
      );
    }
    final selectedId =
        purchases.any((purchase) => purchase.id == _selectedService[clientId])
        ? _selectedService[clientId]
        : null;
    return DropdownButtonFormField<String?>(
      key: ValueKey('service-$clientId-$selectedId'),
      initialValue: selectedId,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Услуга',
        helperText: 'По умолчанию — с ближайшим сроком и меньшим остатком',
      ),
      items: [
        const DropdownMenuItem<String?>(value: null, child: Text('Без услуги')),
        for (final purchase in purchases)
          DropdownMenuItem<String?>(
            value: purchase.id,
            child: Text(
              '${purchase.serviceName} · ${purchaseRemainingLabel(purchase)}',
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
      onChanged: (value) => setState(() => _selectedService[clientId] = value),
    );
  }

  void _toggleWeekday(int weekday) {
    setState(() {
      if (_weekdays.contains(weekday)) {
        _weekdays.remove(weekday);
      } else {
        _weekdays.add(weekday);
      }
      _error = null;
    });
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    if (_mode == _RecurrenceMode.weekdays && _weekdays.isEmpty) {
      setState(() {
        _error = 'Выберите хотя бы один день недели';
      });
      return;
    }
    if (_mode == _RecurrenceMode.interval) {
      final parsedInterval = int.tryParse(_intervalController.text.trim());
      if (parsedInterval == null ||
          parsedInterval < 1 ||
          parsedInterval > 365) {
        setState(() {
          _error = 'Интервал должен быть от 1 до 365 дней';
        });
        return;
      }
      _intervalDays = parsedInterval;
    }
    final parsedCount = int.tryParse(_countController.text.trim());
    if (parsedCount == null || parsedCount < 1 || parsedCount > 60) {
      setState(() {
        _error = 'Количество занятий должно быть от 1 до 60';
      });
      return;
    }
    _count = parsedCount;

    final parsedDuration = int.tryParse(_durationController.text.trim());
    if (parsedDuration == null || parsedDuration < 5 || parsedDuration > 480) {
      setState(() {
        _error = 'Длительность должна быть от 5 до 480 минут';
      });
      return;
    }
    _duration = parsedDuration;

    if (_format != 3) {
      if (_selectedClients.length < _capacityMin ||
          _selectedClients.length > _capacityMax) {
        setState(() {
          _error = _format == 1
              ? 'Выберите одного клиента'
              : 'Выберите от $_capacityMin до $_capacityMax клиентов';
        });
        return;
      }
    }

    setState(() {
      _isSubmitting = true;
      _conflicts = [];
      _error = null;
    });

    final dates = _buildDates();
    final groupId = widget.slot['group_id']?.toString();
    final slotId = widget.slot['id']?.toString();
    if (_format == 3 && groupId != null && slotId != null) {
      final localDates = [
        for (final date in dates)
          DateTime(date.year, date.month, date.day, date.hour, date.minute),
      ];
      try {
        final result = await ApiService.generateGroupLessons(
          groupId,
          dates: localDates,
        );
        if (!mounted) return;
        final conflicts = (result['conflicts'] as List? ?? const [])
            .whereType<Map>()
            .map((item) => Map<String, dynamic>.from(item))
            .toList();
        if (conflicts.isEmpty) {
          final count = (result['lessons'] as List? ?? const []).length;
          Navigator.pop(context, count);
          return;
        }
        final resolved = await Navigator.push<bool>(
          context,
          MaterialPageRoute(
            builder: (context) => LessonConflictsScreen(
              groupId: groupId,
              slotId: slotId,
              dates: localDates,
              conflicts: conflicts,
              trainerName: widget.trainerName,
              roomName: widget.roomName,
            ),
          ),
        );
        if (!mounted) return;
        if (resolved == true) {
          Navigator.pop(context, -1);
        } else {
          setState(() {
            _isSubmitting = false;
            _error = 'Конфликты не разрешены';
          });
        }
      } catch (error) {
        if (!mounted) return;
        setState(() {
          _isSubmitting = false;
          _error = 'Не удалось создать занятия: $error';
        });
      }
      return;
    }
    try {
      final lessons = await ApiService.createTrainingLessons(
        widget.slot['id'].toString(),
        dates: dates.map((date) => date.toUtc().toIso8601String()).toList(),
        participants: [
          for (final clientId in _selectedClients)
            {
              'client_id': clientId,
              if (_selectedService[clientId] != null)
                'service_purchase_id': _selectedService[clientId],
            },
        ],
        durationMinutes: _duration,
        schedule: _seriesSchedule(),
      );
      if (!mounted) return;
      Navigator.pop(context, lessons.length);
    } on ApiException catch (error) {
      if (!mounted) return;
      final data = error.data;
      final conflicts = data is Map && data['conflicts'] is List
          ? (data['conflicts'] as List)
                .map((e) => (e as Map).cast<String, dynamic>())
                .toList()
          : <Map<String, dynamic>>[];
      setState(() {
        _isSubmitting = false;
        _conflicts = conflicts;
        _error = conflicts.isEmpty ? error.message : null;
      });
      if (conflicts.isNotEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) FocusScope.of(context).unfocus();
        });
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _error = 'Не удалось создать занятия: $error';
      });
    }
  }

  Widget _buildConflicts() {
    if (_conflicts.isEmpty) return const SizedBox.shrink();
    final clientNames = {
      for (final client in widget.clients)
        client.id.toString(): client.fullName,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.warning_amber_rounded, color: Colors.redAccent),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Конфликты расписания',
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
            TextButton(
              focusNode: _editDataFocusNode,
              onPressed: _isSubmitting
                  ? null
                  : () => setState(() => _conflicts = []),
              child: const Text('Изменить данные'),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text(
            'Занятий: $_count · Длительность: $_duration мин · '
            '${_format == 3 ? 'состав группы' : 'клиентов: ${_selectedClients.length}'}',
            style: TextStyle(color: Colors.grey.shade700, fontSize: 12),
          ),
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 220),
          child: ListView.separated(
            shrinkWrap: true,
            itemCount: _conflicts.length,
            separatorBuilder: (_, _) => const Divider(height: 12),
            itemBuilder: (context, index) {
              final conflict = _conflicts[index];
              final kind = conflict['kind']?.toString();
              final who = switch (kind) {
                'client' =>
                  clientNames[conflict['client_id']?.toString()] ?? 'клиент',
                'trainer' => widget.trainerName ?? 'тренер',
                'instructor' => 'инструктор',
                'room' =>
                  conflict['name']?.toString() ??
                      widget.roomName ??
                      'помещение',
                'zone' => 'Зона занята',
                'room_limit' => 'Лимит одновременных занятий',
                'room_capacity' => 'Вместимость зала',
                'zone_capacity' => 'Вместимость зоны',
                'center' => conflict['name']?.toString() ?? 'Центр',
                'group' =>
                  'Группа: ${conflict['name']?.toString() ?? 'Групповое занятие'}',
                'equipment' => conflict['name']?.toString() ?? 'Оборудование',
                'service' =>
                  clientNames[conflict['client_id']?.toString()] ?? 'клиент',
                'medical' =>
                  clientNames[conflict['client_id']?.toString()] ?? 'клиент',
                'capacity' => 'Вместимость',
                'closure' => conflict['name']?.toString() ?? 'Центр закрыт',
                'room_closure' =>
                  conflict['name']?.toString() ?? 'Помещение закрыто',
                _ => kind ?? 'занятие',
              };
              final start = _conflictMoment(conflict['start_at']);
              final finish = _conflictMoment(conflict['finish_at']);
              final message = conflict['message']?.toString();
              final reason = message != null && message.isNotEmpty
                  ? message
                  : _conflictReason(conflict['reason']);
              return ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Icon(switch (kind) {
                  'client' => Icons.person_outline,
                  'room' => Icons.meeting_room_outlined,
                  'zone' => Icons.crop_free,
                  'room_limit' => Icons.pause_circle_outline,
                  'room_capacity' => Icons.groups_2_outlined,
                  'zone_capacity' => Icons.groups_2_outlined,
                  'center' => Icons.storefront_outlined,
                  'group' => Icons.groups_outlined,
                  'equipment' => Icons.fitness_center,
                  'service' => Icons.card_membership,
                  'medical' => Icons.medical_information_outlined,
                  'closure' => Icons.event_busy,
                  'room_closure' => Icons.meeting_room_outlined,
                  _ => Icons.fitness_center,
                }, color: Colors.redAccent),
                title: Text(who),
                subtitle: Text(
                  reason.isEmpty ? '$start–$finish' : '$reason\n$start–$finish',
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  String _conflictReason(Object? value) {
    return switch (value?.toString()) {
      'day_off' => 'Выходной день',
      'outside_hours' => 'Вне часов работы',
      'group_slot' => 'Пересечение с групповым занятием',
      'whole_room' => 'Занятие занимает весь зал',
      'holiday' => 'Праздничный выходной центра',
      'suspension' => 'Деятельность центра приостановлена',
      'technical' => 'Центр закрыт по техническим причинам',
      _ => '',
    };
  }

  String _conflictMoment(Object? value) {
    final parsed = DateTime.tryParse(value?.toString() ?? '');
    if (parsed == null) return '';
    return CenterTime.format(parsed, 'dd.MM HH:mm');
  }

  String _weekdayLabel(int day) {
    const labels = ['', 'Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс'];
    return labels[day];
  }

  String _timeRange(tz.TZDateTime start) {
    final end = start.add(Duration(minutes: _duration));
    return '${CenterTime.format(start, 'HH:mm')}–'
        '${CenterTime.format(end, 'HH:mm')}';
  }

  @override
  Widget build(BuildContext context) {
    final dates = _buildDates();
    final isGroup = _format == 3;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final contentWidth = screenWidth > 720 ? 640.0 : screenWidth - 48;
    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 24),
      title: const Text('Запланировать занятия'),
      content: SizedBox(
        width: contentWidth,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isGroup
                    ? 'Состав группы подтянется автоматически'
                    : 'Клиентов: ${_selectedClients.length} из $_capacityMax',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pickDate,
                      icon: const Icon(Icons.calendar_today, size: 18),
                      label: Text(
                        '${_startDate.day.toString().padLeft(2, '0')}.'
                        '${_startDate.month.toString().padLeft(2, '0')}.'
                        '${_startDate.year}',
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
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _countController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        labelText: 'Занятий',
                        helperText: 'От 1 до 60',
                      ),
                      onChanged: (value) {
                        final parsed = int.tryParse(value);
                        if (parsed != null && parsed >= 1 && parsed <= 60) {
                          setState(() {
                            _count = parsed;
                            _error = null;
                          });
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DropdownButtonFormField<_RecurrenceMode>(
                      initialValue: _mode,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Повторение',
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: _RecurrenceMode.weekdays,
                          child: Text('По дням недели'),
                        ),
                        DropdownMenuItem(
                          value: _RecurrenceMode.interval,
                          child: Text('Интервал'),
                        ),
                      ],
                      onChanged: (value) => setState(() {
                        _mode = value ?? _RecurrenceMode.weekdays;
                        _error = null;
                      }),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _durationController,
                enabled: widget.groupRule == null,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Длительность занятия',
                  suffixText: 'мин',
                  helperText: widget.groupRule == null
                      ? 'От 5 до 480 минут'
                      : 'Длительность задаётся в карточке группы',
                ),
                onChanged: (value) {
                  final parsed = int.tryParse(value.trim());
                  if (parsed != null && parsed >= 5 && parsed <= 480) {
                    setState(() {
                      _duration = parsed;
                      _error = null;
                    });
                  }
                },
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: Colors.blueGrey.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Даты',
                      style: TextStyle(
                        color: Colors.grey.shade800,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final date in dates)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: Colors.blueGrey.shade100,
                              ),
                            ),
                            child: Text(
                              '${CenterTime.format(date, 'dd.MM')} '
                              '${_timeRange(date)}',
                              style: TextStyle(
                                color: Colors.grey.shade800,
                                fontSize: 12,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Длительность занятия: $_duration мин',
                      style: TextStyle(
                        color: Colors.grey.shade700,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              if (_mode == _RecurrenceMode.weekdays) ...[
                const SizedBox(height: 10),
                Text(
                  'Дни недели',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 6,
                  children: [
                    for (var day = 1; day <= 7; day++)
                      FilterChip(
                        label: Text(_weekdayLabel(day)),
                        selected: _weekdays.contains(day),
                        onSelected: (_) => _toggleWeekday(day),
                      ),
                  ],
                ),
              ] else ...[
                const SizedBox(height: 10),
                TextField(
                  controller: _intervalController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: 'Каждые N дней',
                    helperText: 'От 1 до 365',
                  ),
                  onChanged: (value) {
                    final parsed = int.tryParse(value);
                    if (parsed != null && parsed >= 1 && parsed <= 365) {
                      setState(() {
                        _intervalDays = parsed;
                        _error = null;
                      });
                    }
                  },
                ),
              ],
              if (_conflicts.isNotEmpty) ...[
                const Divider(height: 24),
                _buildConflicts(),
              ] else if (!isGroup) ...[
                const Divider(height: 24),
                Text('Клиенты', style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 6),
                if (widget.clients.isEmpty)
                  const Text('Нет доступных клиентов')
                else
                  InkWell(
                    onTap: _pickClients,
                    borderRadius: BorderRadius.circular(4),
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: _format == 1 ? 'Клиент' : 'Клиенты',
                        border: const OutlineInputBorder(),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              _selectedClients.isEmpty
                                  ? 'Выберите из списка'
                                  : [
                                      for (final client in widget.clients)
                                        if (_selectedClients.contains(
                                          client.id,
                                        ))
                                          client.fullName,
                                    ].join(', '),
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: _selectedClients.isEmpty
                                    ? Colors.grey.shade600
                                    : null,
                              ),
                            ),
                          ),
                          const Icon(Icons.arrow_drop_down),
                        ],
                      ),
                    ),
                  ),
                if (_selectedClients.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    'Услуга для занятия',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  for (final client in widget.clients)
                    if (_selectedClients.contains(client.id))
                      Card(
                        margin: const EdgeInsets.only(top: 8),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                client.fullName,
                                style: Theme.of(context).textTheme.titleSmall,
                              ),
                              const SizedBox(height: 8),
                              _buildClientServices(client.id),
                            ],
                          ),
                        ),
                      ),
                ],
              ],
              if (_error != null) ...[
                const SizedBox(height: 12),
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
          onPressed: _isSubmitting || _conflicts.isNotEmpty ? null : _submit,
          child: Text(
            _isSubmitting
                ? 'Проверяем…'
                : _conflicts.isNotEmpty
                ? 'Исправьте конфликты'
                : 'Создать ${_count > 1 ? 'серию' : 'занятие'}',
          ),
        ),
      ],
    );
  }
}

class _ClientPickerDialog extends StatefulWidget {
  const _ClientPickerDialog({
    required this.clients,
    required this.selected,
    required this.single,
    required this.maxCount,
  });

  final List<dynamic> clients;
  final Set<String> selected;
  final bool single;
  final int maxCount;

  @override
  State<_ClientPickerDialog> createState() => _ClientPickerDialogState();
}

class _ClientPickerDialogState extends State<_ClientPickerDialog> {
  final TextEditingController _searchController = TextEditingController();
  late final Set<String> _selected = {...widget.selected};
  bool _limitReached = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _toggle(String clientId) {
    setState(() {
      if (_selected.contains(clientId)) {
        _selected.remove(clientId);
        _limitReached = false;
        return;
      }
      if (_selected.length >= widget.maxCount) {
        _limitReached = true;
        return;
      }
      _selected.add(clientId);
      _limitReached = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.trim().toLowerCase();
    final filtered = widget.clients.where((client) {
      if (query.isEmpty) return true;
      return client.fullName.toString().toLowerCase().contains(query);
    }).toList();

    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 24),
      title: Text(widget.single ? 'Выбрать клиента' : 'Выбрать клиентов'),
      content: SizedBox(
        width: 460,
        height: MediaQuery.sizeOf(context).height * 0.55,
        child: Column(
          children: [
            TextField(
              controller: _searchController,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Поиск по ФИО',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: (_) => setState(() {}),
            ),
            if (!widget.single)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    _limitReached
                        ? 'Можно выбрать не больше ${widget.maxCount}'
                        : 'Выбрано ${_selected.length} из ${widget.maxCount}',
                    style: TextStyle(
                      color: _limitReached ? Colors.red : Colors.grey.shade700,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 8),
            Expanded(
              child: filtered.isEmpty
                  ? const Center(
                      child: Text(
                        'Клиенты не найдены',
                        style: TextStyle(color: Colors.grey),
                      ),
                    )
                  : ListView.builder(
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final client = filtered[index];
                        final selected = _selected.contains(client.id);
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: CircleAvatar(
                            child: Text(
                              client.fullName.toString().isEmpty
                                  ? '?'
                                  : client.fullName
                                        .toString()
                                        .substring(0, 1)
                                        .toUpperCase(),
                            ),
                          ),
                          title: Text(client.fullName.toString()),
                          trailing: widget.single
                              ? (selected
                                    ? const Icon(Icons.check_circle)
                                    : null)
                              : Checkbox(
                                  value: selected,
                                  onChanged: (_) => _toggle(client.id),
                                ),
                          onTap: () {
                            if (widget.single) {
                              Navigator.pop(context, <String>{client.id});
                            } else {
                              _toggle(client.id);
                            }
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Отмена'),
        ),
        if (!widget.single)
          FilledButton(
            onPressed: () => Navigator.pop(context, _selected),
            child: const Text('Готово'),
          ),
      ],
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface,
            ),
          ),
        ),
      ],
    );
  }
}

/// Пояснение, чем мини-группа отличается от тренировочной группы.
class _MiniGroupHint extends StatelessWidget {
  const _MiniGroupHint();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: theme.colorScheme.secondaryContainer.withAlpha(120),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.info_outline,
              size: 20,
              color: theme.colorScheme.onSecondaryContainer,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Мини-группа — не тренировочная группа. Она создаётся здесь, '
                'в слотах: 2–6 человек, состав и услуги выбираются на каждое '
                'занятие, карточка группы не нужна. Постоянные группы с общим '
                'расписанием ведутся в разделе «Тренировочные группы».',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSecondaryContainer,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.event_available, size: 64, color: Colors.grey),
          SizedBox(height: 12),
          Text('Слотов пока нет'),
          SizedBox(height: 4),
          Text(
            'Создайте индивидуальный слот или мини-группу',
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 48, color: Colors.red),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(onPressed: onRetry, child: const Text('Повторить')),
          ],
        ),
      ),
    );
  }
}

class _CancelAllLessonsDialog extends StatefulWidget {
  const _CancelAllLessonsDialog({required this.lessonsTotal});

  final int lessonsTotal;

  @override
  State<_CancelAllLessonsDialog> createState() =>
      _CancelAllLessonsDialogState();
}

class _CancelAllLessonsDialogState extends State<_CancelAllLessonsDialog> {
  final TextEditingController _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _controller.text.trim();
    if (text.isEmpty) {
      setState(() => _error = 'Укажите комментарий к отмене');
      return;
    }
    Navigator.pop(context, text);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Удалить все занятия из черновика?'),
      content: SizedBox(
        width: 460,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Будут удалены все незавершённые занятия черновика '
              '(${widget.lessonsTotal}). Резервы услуг и брони будут '
              'освобождены, уведомлений не будет. Действие нельзя отменить.',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _controller,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Комментарий *',
                hintText: 'Причина отмены',
                border: OutlineInputBorder(),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 6),
              Text(
                _error!,
                style: const TextStyle(color: Colors.red, fontSize: 12),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Отмена'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Удалить все')),
      ],
    );
  }
}

class _FormatStyle {
  const _FormatStyle(this.label, this.icon, this.color);

  final String label;
  final IconData icon;
  final Color color;
}

_FormatStyle _formatStyle(int format) {
  switch (format) {
    case 2:
      return const _FormatStyle(
        'Мини-группа',
        Icons.people_outline,
        Colors.orange,
      );
    case 3:
      return const _FormatStyle('Групповой', Icons.groups, Colors.purple);
    default:
      return const _FormatStyle(
        'Индивидуальный',
        Icons.person_outline,
        Colors.teal,
      );
  }
}

class _SlotFiltersSelection {
  const _SlotFiltersSelection({
    required this.format,
    required this.trainerId,
    required this.roomId,
    required this.onlyEmpty,
    required this.showArchived,
  });

  final int? format;
  final String? trainerId;
  final String? roomId;
  final bool onlyEmpty;
  final bool showArchived;
}

class _SlotFiltersSheet extends StatefulWidget {
  const _SlotFiltersSheet({
    required this.initialFormat,
    required this.initialTrainerId,
    required this.initialRoomId,
    required this.initialOnlyEmpty,
    required this.initialShowArchived,
    required this.trainerNames,
    required this.roomNames,
    required this.onOpenTrainerCard,
    required this.onOpenRoomCard,
  });

  final int? initialFormat;
  final String? initialTrainerId;
  final String? initialRoomId;
  final bool initialOnlyEmpty;
  final bool initialShowArchived;
  final Map<String, String> trainerNames;
  final Map<String, String> roomNames;
  final Future<void> Function(String id) onOpenTrainerCard;
  final Future<void> Function(String id) onOpenRoomCard;

  @override
  State<_SlotFiltersSheet> createState() => _SlotFiltersSheetState();
}

class _SlotFiltersSheetState extends State<_SlotFiltersSheet> {
  late int? _format;
  late String? _trainerId;
  late String? _roomId;
  late bool _onlyEmpty;
  late bool _showArchived;

  @override
  void initState() {
    super.initState();
    _format = widget.initialFormat;
    _trainerId = widget.initialTrainerId;
    _roomId = widget.initialRoomId;
    _onlyEmpty = widget.initialOnlyEmpty;
    _showArchived = widget.initialShowArchived;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        16 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text('Фильтры', style: Theme.of(context).textTheme.titleLarge),
                const Spacer(),
                TextButton(
                  onPressed: () => setState(() {
                    _format = null;
                    _trainerId = null;
                    _roomId = null;
                    _onlyEmpty = false;
                    _showArchived = false;
                  }),
                  child: const Text('Сбросить'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<int?>(
              key: ValueKey('slot-filter-format-$_format'),
              initialValue: _format,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Формат занятий',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              items: const [
                DropdownMenuItem<int?>(value: null, child: Text('Все')),
                DropdownMenuItem<int?>(value: 1, child: Text('Индивидуальные')),
                DropdownMenuItem<int?>(value: 2, child: Text('Мини-группы')),
                DropdownMenuItem<int?>(value: 3, child: Text('Групповые')),
              ],
              onChanged: (value) => setState(() => _format = value),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Без занятий'),
              value: _onlyEmpty,
              onChanged: (value) => setState(() => _onlyEmpty = value),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Архив'),
              value: _showArchived,
              onChanged: (value) => setState(() => _showArchived = value),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String?>(
              key: ValueKey('slot-filter-trainer-$_trainerId'),
              initialValue: _trainerId,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: 'Тренер',
                border: const OutlineInputBorder(),
                isDense: true,
                suffixIcon: _trainerId == null
                    ? null
                    : IconButton(
                        tooltip: 'Открыть карточку тренера',
                        icon: const Icon(Icons.search, size: 18),
                        onPressed: () => widget.onOpenTrainerCard(_trainerId!),
                      ),
              ),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('Все тренеры'),
                ),
                for (final entry
                    in widget.trainerNames.entries.toList()
                      ..sort((a, b) => a.value.compareTo(b.value)))
                  DropdownMenuItem<String?>(
                    value: entry.key,
                    child: Text(entry.value, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (value) => setState(() => _trainerId = value),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String?>(
              key: ValueKey('slot-filter-room-$_roomId'),
              initialValue: _roomId,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: 'Помещение',
                border: const OutlineInputBorder(),
                isDense: true,
                suffixIcon: _roomId == null
                    ? null
                    : IconButton(
                        tooltip: 'Открыть карточку помещения',
                        icon: const Icon(Icons.search, size: 18),
                        onPressed: () => widget.onOpenRoomCard(_roomId!),
                      ),
              ),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('Все помещения'),
                ),
                for (final entry
                    in widget.roomNames.entries.toList()
                      ..sort((a, b) => a.value.compareTo(b.value)))
                  DropdownMenuItem<String?>(
                    value: entry.key,
                    child: Text(entry.value, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (value) => setState(() => _roomId = value),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => Navigator.of(context).pop(
                _SlotFiltersSelection(
                  format: _format,
                  trainerId: _trainerId,
                  roomId: _roomId,
                  onlyEmpty: _onlyEmpty,
                  showArchived: _showArchived,
                ),
              ),
              icon: const Icon(Icons.check),
              label: const Text('Применить'),
            ),
          ],
        ),
      ),
    );
  }
}
