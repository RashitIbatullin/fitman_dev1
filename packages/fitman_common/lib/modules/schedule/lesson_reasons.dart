/// Справочник причин отмены и переноса занятия.
///
/// Для отмены и переноса используется один и тот же список, чтобы причины
/// было удобно сравнивать в отчётах. Код хранится в БД
/// (`lessons.cancel_reason_code`, `lesson_events.reason_code`), подпись
/// используется в UI. Свободный текст остаётся комментарием к причине.
library;

class LessonReasonOption {
  const LessonReasonOption(this.code, this.label);

  final String code;
  final String label;
}

abstract final class LessonReasons {
  static const String clientRequest = 'client_request';
  static const String clientIllness = 'client_illness';
  static const String trainerIllness = 'trainer_illness';
  static const String trainerUnavailable = 'trainer_unavailable';
  static const String roomBusy = 'room_busy';
  static const String roomClosure = 'room_closure';
  static const String centerClosure = 'center_closure';
  static const String equipmentUnavailable = 'equipment_unavailable';
  static const String admin = 'admin';
  static const String other = 'other';

  /// Единый список причин для отмены и переноса.
  static const List<LessonReasonOption> options = [
    LessonReasonOption(clientRequest, 'По просьбе клиента'),
    LessonReasonOption(clientIllness, 'Болезнь клиента'),
    LessonReasonOption(trainerIllness, 'Болезнь тренера'),
    LessonReasonOption(trainerUnavailable, 'Тренер недоступен'),
    LessonReasonOption(roomBusy, 'Помещение занято'),
    LessonReasonOption(roomClosure, 'Помещение закрыто'),
    LessonReasonOption(centerClosure, 'Центр закрыт'),
    LessonReasonOption(equipmentUnavailable, 'Оборудование недоступно'),
    LessonReasonOption(admin, 'По решению администрации'),
    LessonReasonOption(other, 'Другое'),
  ];

  static Set<String> get codes =>
      {for (final option in options) option.code};

  static String label(String? code) {
    for (final option in options) {
      if (option.code == code) return option.label;
    }
    return code ?? '';
  }

  /// У причины «Другое» комментарий обязателен.
  static bool requiresComment(String? code) => code == other;
}

/// Совместимые имена: причины отмены и переноса — один справочник.
abstract final class LessonCancelReasons {
  static const String clientRequest = LessonReasons.clientRequest;
  static const String clientIllness = LessonReasons.clientIllness;
  static const String trainerIllness = LessonReasons.trainerIllness;
  static const String trainerUnavailable = LessonReasons.trainerUnavailable;
  static const String centerClosure = LessonReasons.centerClosure;
  static const String roomClosure = LessonReasons.roomClosure;
  static const String equipmentUnavailable =
      LessonReasons.equipmentUnavailable;
  static const String admin = LessonReasons.admin;
  static const String other = LessonReasons.other;

  static const List<LessonReasonOption> options = LessonReasons.options;
  static Set<String> get codes => LessonReasons.codes;
  static String label(String? code) => LessonReasons.label(code);
}

abstract final class LessonRescheduleReasons {
  static const String clientRequest = LessonReasons.clientRequest;
  static const String trainerRequest = LessonReasons.clientRequest;
  static const String roomBusy = LessonReasons.roomBusy;
  static const String equipmentUnavailable =
      LessonReasons.equipmentUnavailable;
  static const String admin = LessonReasons.admin;
  static const String other = LessonReasons.other;

  static const List<LessonReasonOption> options = LessonReasons.options;
  static Set<String> get codes => LessonReasons.codes;
  static String label(String? code) => LessonReasons.label(code);
}
