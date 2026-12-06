import '../../custom/time_of_day_custom.dart';

/// Шаг серии групповых занятий.
abstract final class GroupScheduleStep {
  static const int daily = 1;
  static const int everyOtherDay = 2;
  static const int twiceWeek = 3;
  static const int threeWeek = 4;
  static const int weekly = 5;
  static const int biweekly = 6;

  static const Set<int> all = {
    daily,
    everyOtherDay,
    twiceWeek,
    threeWeek,
    weekly,
    biweekly,
  };

  static String label(int step) => switch (step) {
        daily => 'Каждый день',
        everyOtherDay => 'Через день',
        twiceWeek => '2 раза в неделю',
        threeWeek => '3 раза в неделю',
        weekly => 'Раз в неделю',
        biweekly => 'Раз в 2 недели',
        _ => 'Неизвестно',
      };

  static bool usesWeekdays(int step) =>
      step == twiceWeek || step == threeWeek || step == weekly;

  static int? weekdayCount(int step) => switch (step) {
        twiceWeek => 2,
        threeWeek => 3,
        weekly => 1,
        _ => null,
      };
}

/// Правило недельной/календарной серии группы.
///
/// Даты не хранятся: они вычисляются от `periodStart` (дата начала группы)
/// до `periodEnd` включительно. Это позволяет поддержать «через день» и
/// «раз в 2 недели», которые нельзя выразить днями недели.
class GroupScheduleRule {
  const GroupScheduleRule({
    this.id,
    required this.groupId,
    required this.step,
    required this.weekdays,
    required this.startTime,
    required this.durationMinutes,
    this.roomId,
    this.roomName,
    this.isActive = true,
  });

  final String? id;
  final String groupId;
  final int step;

  /// Дни недели 1–7 для шагов 2/3/1 раз в неделю.
  final List<int> weekdays;
  final TimeOfDayCustom startTime;
  final int durationMinutes;
  final String? roomId;
  final String? roomName;
  final bool isActive;

  /// Даты серии в диапазоне [from]..[to]; [anchor] — дата начала группы.
  ///
  /// [from] не сдвигает шаг «через день»/«раз в 2 недели»: он считается
  /// от [anchor], иначе при генерации с середины периода фаза сбилась бы.
  List<DateTime> occurrences({
    required DateTime anchor,
    DateTime? from,
    DateTime? to,
    int limit = 120,
  }) {
    if (!GroupScheduleStep.all.contains(step)) return const [];
    final anchorDate = _dateOnly(anchor);
    var cursor = _dateOnly(from ?? anchorDate);
    if (cursor.isBefore(anchorDate)) cursor = anchorDate;
    final end = to == null ? null : _dateOnly(to);
    final maxDate = end ?? DateTime(anchorDate.year + 2, anchorDate.month, anchorDate.day);
    final result = <DateTime>[];
    while (!cursor.isAfter(maxDate) && result.length < limit) {
      if (occursOn(cursor, anchor: anchorDate)) {
        result.add(cursor);
      }
      cursor = cursor.add(const Duration(days: 1));
    }
    return result;
  }

  /// Попадает ли [day] в серию; [anchor] — дата начала группы.
  bool occursOn(DateTime day, {required DateTime anchor}) {
    final date = _dateOnly(day);
    final start = _dateOnly(anchor);
    if (date.isBefore(start)) return false;
    final diff = date.difference(start).inDays;
    switch (step) {
      case GroupScheduleStep.daily:
        return true;
      case GroupScheduleStep.everyOtherDay:
        return diff % 2 == 0;
      case GroupScheduleStep.biweekly:
        return diff % 14 == 0;
      case GroupScheduleStep.twiceWeek:
      case GroupScheduleStep.threeWeek:
      case GroupScheduleStep.weekly:
        final days = weekdays.isEmpty ? [start.weekday] : weekdays;
        return days.contains(date.weekday);
      default:
        return false;
    }
  }

  Map<String, dynamic> toJson() => {
        if (id != null) 'id': id,
        'group_id': groupId,
        'step': step,
        'weekdays': weekdays,
        'start_time': startTime.toJson(),
        'duration_minutes': durationMinutes,
        if (roomId != null) 'room_id': roomId,
        if (roomName != null) 'room_name': roomName,
        'is_active': isActive,
      };

  factory GroupScheduleRule.fromJson(Map<String, dynamic> json) {
    return GroupScheduleRule(
      id: json['id']?.toString(),
      groupId: (json['group_id'] ?? json['groupId']).toString(),
      step: (json['step'] as num).toInt(),
      weekdays: [
        for (final day in (json['weekdays'] as List? ?? const []))
          (day as num).toInt(),
      ],
      startTime: TimeOfDayCustom.fromJson(
        json['start_time']?.toString() ?? '10:00:00',
      ),
      durationMinutes:
          (json['duration_minutes'] as num?)?.toInt() ?? 60,
      roomId: json['room_id']?.toString(),
      roomName: json['room_name']?.toString(),
      isActive: json['is_active'] as bool? ?? true,
    );
  }

  static DateTime _dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);
}
