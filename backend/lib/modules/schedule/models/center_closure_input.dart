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
    required this.cancelLessons,
  });

  final int kind;
  final String? title;
  final String reason;
  final DateTime startsAt;

  /// `null` — закрытие до особого распоряжения.
  final DateTime? endsAt;

  /// Отменить занятия, попавшие в интервал. Иначе закрытие не создаётся,
  /// пока занятия не перенесены вручную.
  final bool cancelLessons;
}

/// Результат создания: либо закрытие и отменённые занятия, либо список
/// занятий, которые мешают закрытию.
class CenterClosureResult {
  const CenterClosureResult({
    this.closure,
    this.cancelledLessons = const [],
    this.affectedLessons = const [],
  });

  final Map<String, dynamic>? closure;
  final List<Map<String, dynamic>> cancelledLessons;
  final List<Map<String, dynamic>> affectedLessons;

  bool get blocked => closure == null && affectedLessons.isNotEmpty;
}
