import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/groups/repositories/group_repository.dart';
import 'package:fitman_backend/modules/schedule/models/schedule_inputs.dart';
import 'package:fitman_backend/modules/schedule/services/training_slot_service.dart';
import 'package:fitman_common/fitman_common.dart';

/// Правило серии группы и генерация занятий по нему.
class GroupScheduleRuleService {
  const GroupScheduleRuleService(this._repository, this._trainingSlotService);

  final GroupRepository _repository;
  final TrainingSlotService _trainingSlotService;

  Future<Map<String, dynamic>> get(String groupId) async {
    final context = await _repository.getGroupScheduleContext(groupId);
    if (context == null) {
      throw const NotFoundException('Группа не найдена');
    }
    final rule = await _repository.getGroupScheduleRule(groupId);
    final slotId = await _repository.getGroupRuleSlotId(groupId);
    final start = _dateOnly(context['start_date'] as DateTime);
    final end = context['end_date'] == null
        ? null
        : _dateOnly(context['end_date'] as DateTime);
    final periodOpen = end == null;
    final from = DateTime.now().isAfter(start)
        ? _dateOnly(DateTime.now())
        : start;
    // Для открытого периода показываем ближайший месяц как предпросмотр,
    // но сама генерация потребует явную дату окончания.
    final previewEnd = end ?? from.add(const Duration(days: 30));
    final dates = rule == null
        ? const <DateTime>[]
        : rule.occurrences(
            anchor: start,
            from: from,
            to: previewEnd,
            limit: 30,
          );
    // Реальные созданные занятия: предпросмотр по правилу и список занятий
    // в карточке группы — разные вещи, их нельзя смешивать.
    final lessons = slotId == null
        ? const <Map<String, dynamic>>[]
        : await _repository.upcomingGroupLessons(slotId);
    return {
      if (rule != null) 'rule': rule.toJson(),
      'slot_id': slotId,
      'room_id': context['primary_room_id']?.toString(),
      'room_name': context['room_name']?.toString(),
      'trainer_name': context['trainer_name']?.toString(),
      'period_start': start.toIso8601String(),
      'period_end': end?.toIso8601String(),
      'period_open': periodOpen,
      'dates': [for (final date in dates) date.toIso8601String()],
      'lessons': [
        for (final lesson in lessons)
          {
            'id': lesson['id'].toString(),
            'start_plan_at': (lesson['start_plan_at'] as DateTime)
                .toUtc()
                .toIso8601String(),
          },
      ],
    };
  }

  Future<Map<String, dynamic>> save(
    String groupId,
    GroupScheduleRule rule,
    AuditContext audit,
  ) async {
    _validate(rule);
    final group = await _repository.getGroupScheduleContext(groupId);
    if (group == null) {
      throw const NotFoundException('Группа не найдена');
    }
    if (group['primary_trainer_id'] == null) {
      throw const ValidationException(
        'Укажите основного тренера группы перед настройкой расписания',
      );
    }
    if (group['primary_room_id'] == null ||
        group['primary_room_id'].toString().isEmpty) {
      throw const ValidationException(
        'Выберите помещение группы для расписания',
      );
    }
    final saved = await _repository.saveGroupScheduleRule(
      rule,
      actorId: audit.actorId,
    );
    final result = await get(groupId);
    return {...result, 'rule': saved.toJson()};
  }

  Future<LessonSeriesResult> generate(
    String groupId, {
    DateTime? from,
    DateTime? to,
    List<DateTime>? dates,
    Map<DateTime, DateTime>? moves,
    required AuditContext audit,
  }) async {
    final context = await _repository.getGroupScheduleContext(groupId);
    if (context == null) {
      throw const NotFoundException('Группа не найдена');
    }
    final rule = await _repository.getGroupScheduleRule(groupId);
    if (rule == null) {
      throw const ValidationException('Сначала настройте расписание группы');
    }
    if (!rule.isActive) {
      throw const ConflictException('Расписание группы отключено');
    }
    if (context['primary_trainer_id'] == null) {
      throw const ValidationException(
        'Укажите основного тренера группы перед созданием занятий',
      );
    }
    if (context['primary_room_id'] == null ||
        context['primary_room_id'].toString().isEmpty) {
      throw const ValidationException(
        'Выберите помещение группы для создания занятий',
      );
    }
    final slotId = await _repository.getGroupRuleSlotId(groupId);
    if (slotId == null) {
      throw const NotFoundException('Слот расписания группы не найден');
    }

    final groupStart = _dateOnly(context['start_date'] as DateTime);
    final groupEnd = context['end_date'] == null
        ? null
        : _dateOnly(context['end_date'] as DateTime);
    var start = _dateOnly(from ?? DateTime.now());
    if (start.isBefore(groupStart)) start = groupStart;
    var end = to == null ? null : _dateOnly(to);
    if (end == null || (groupEnd != null && end.isAfter(groupEnd))) {
      end = groupEnd;
    }
    if (dates != null && dates.isNotEmpty) {
      // Повторная попытка после разрешения конфликтов: диапазон берём
      // из самих дат, период группы уже проверен на первом шаге.
      start = _dateOnly(dates.first);
      end = _dateOnly(dates.last);
    }
    if (end == null) {
      throw const ValidationException(
        'Укажите дату окончания группы или период генерации',
      );
    }
    if (end.isBefore(start)) {
      throw const ValidationException(
        'Период генерации закончился раньше начала',
      );
    }

    final generatedDates = dates == null
        ? rule
              .occurrences(anchor: groupStart, from: start, to: end, limit: 365)
              .map(
                (date) => DateTime(
                  date.year,
                  date.month,
                  date.day,
                  rule.startTime.hour,
                  rule.startTime.minute,
                ),
              )
              .toList()
        : (dates..sort());
    final datesToCreate = generatedDates;
    if (datesToCreate.isEmpty) {
      throw const ValidationException(
        'В выбранном периоде нет дат по расписанию группы',
      );
    }
    final existing = await _repository.lessonStartsForSlot(
      slotId,
      from: datesToCreate.first.subtract(const Duration(hours: 1)),
      to: datesToCreate.last.add(const Duration(days: 1)),
    );
    final pending = datesToCreate
        .where((date) => !existing.contains(date.millisecondsSinceEpoch))
        .toList();
    if (pending.isEmpty) {
      throw const ValidationException(
        'Занятия на выбранный период уже созданы',
      );
    }
    final result = await _trainingSlotService.createLessons(
      slotId,
      dates: pending,
      participants: const [],
      durationMinutes: rule.durationMinutes,
      audit: audit,
    );
    if (moves != null && moves.isNotEmpty) {
      for (final lesson in result.lessons) {
        final start = DateTime.tryParse(
          lesson['start_plan_at']?.toString() ?? '',
        );
        if (start == null) continue;
        final source =
            moves[start.millisecondsSinceEpoch] ??
            moves[start.toLocal().millisecondsSinceEpoch];
        if (source == null) continue;
        await _trainingSlotService.markRescheduled(
          lesson['id'].toString(),
          from: source,
          reason: 'Перенесено из-за конфликта с занятием группы',
          audit: audit,
        );
      }
    }
    return result;
  }

  void _validate(GroupScheduleRule rule) {
    if (!GroupScheduleStep.all.contains(rule.step)) {
      throw const ValidationException('Неизвестный шаг расписания');
    }
    if (rule.durationMinutes < 5 || rule.durationMinutes > 480) {
      throw const ValidationException(
        'Длительность должна быть от 5 до 480 минут',
      );
    }
    final expected = GroupScheduleStep.weekdayCount(rule.step);
    if (rule.step == GroupScheduleStep.weekly) {
      final days = rule.weekdays.toSet();
      if (days.isEmpty || days.any((day) => day < 1 || day > 7)) {
        throw const ValidationException('Выберите дни недели');
      }
    } else if (expected != null) {
      final days = rule.weekdays.toSet();
      if (days.length != expected || days.any((day) => day < 1 || day > 7)) {
        throw ValidationException(
          'Выберите ${expected == 1 ? 'один день' : '$expected дня'} недели',
        );
      }
    }
  }

  static DateTime _dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);
}
