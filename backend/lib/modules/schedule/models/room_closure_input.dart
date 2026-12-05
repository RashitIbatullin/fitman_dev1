/// Входная модель разового закрытия помещения.
library;

/// Виды закрытия: совпадают с `room_closures.kind`.
/// Праздничного вида у помещения нет.
abstract final class RoomClosureKind {
  static const int suspension = 1;
  static const int technical = 2;

  static const Set<int> all = {suspension, technical};

  static String title(int kind) => switch (kind) {
        suspension => 'Приостановка эксплуатации',
        technical => 'Техническое закрытие',
        _ => 'Закрытие помещения',
      };
}

class RoomClosureInput {
  const RoomClosureInput({
    required this.roomId,
    required this.kind,
    required this.title,
    required this.reason,
    required this.startsAt,
    required this.endsAt,
  });

  final String roomId;
  final int kind;
  final String? title;
  final String reason;
  final DateTime startsAt;

  /// `null` — закрытие до особого распоряжения.
  final DateTime? endsAt;
}

/// Результат создания: закрытие и занятия, отменённые вместе с ним.
class RoomClosureResult {
  const RoomClosureResult({
    required this.closure,
    this.cancelledLessons = const [],
  });

  final Map<String, dynamic> closure;
  final List<Map<String, dynamic>> cancelledLessons;
}
