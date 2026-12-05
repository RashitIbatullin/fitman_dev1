/// Входная модель разового закрытия центра.
library;

/// Виды закрытия: совпадают с `center_closures.kind`.
abstract final class CenterClosureKind {
  static const int holiday = 1;
  static const int suspension = 2;
  static const int technical = 3;

  static const Set<int> all = {holiday, suspension, technical};

  static String title(int kind) => switch (kind) {
        holiday => 'Праздничный выходной',
        suspension => 'Приостановка деятельности',
        technical => 'Техническое закрытие',
        _ => 'Закрытие центра',
      };
}

class CenterClosureInput {
  const CenterClosureInput({
    required this.kind,
    required this.title,
    required this.reason,
    required this.startsAt,
    required this.endsAt,
  });

  final int kind;
  final String? title;
  final String reason;
  final DateTime startsAt;

  /// `null` — закрытие до особого распоряжения.
  final DateTime? endsAt;
}

/// Результат создания: закрытие и занятия, отменённые вместе с ним.
class CenterClosureResult {
  const CenterClosureResult({
    required this.closure,
    this.cancelledLessons = const [],
  });

  final Map<String, dynamic> closure;
  final List<Map<String, dynamic>> cancelledLessons;
}
