/// Справочник причин отмены и переноса занятия.
///
/// Код хранится в БД (`lessons.cancel_reason_code`,
/// `lesson_events.reason_code`), подпись используется в UI. Свободный текст
/// остаётся комментарием к причине.
library;

class LessonReasonOption {
  const LessonReasonOption(this.code, this.label);

  final String code;
  final String label;
}

abstract final class LessonCancelReasons {
  static const String clientRequest = 'client_request';
  static const String clientIllness = 'client_illness';
  static const String trainerIllness = 'trainer_illness';
  static const String trainerUnavailable = 'trainer_unavailable';
  static const String centerClosure = 'center_closure';
  static const String roomClosure = 'room_closure';
  static const String equipmentUnavailable = 'equipment_unavailable';
  static const String admin = 'admin';
  static const String other = 'other';

  static const List<LessonReasonOption> options = [
    LessonReasonOption(clientRequest, 'По просьбе клиента'),
    LessonReasonOption(clientIllness, 'Болезнь клиента'),
    LessonReasonOption(trainerIllness, 'Болезнь тренера'),
    LessonReasonOption(trainerUnavailable, 'Тренер недоступен'),
    LessonReasonOption(centerClosure, 'Центр закрыт'),
    LessonReasonOption(roomClosure, 'Помещение закрыто'),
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
}

abstract final class LessonRescheduleReasons {
  static const String clientRequest = 'client_request';
  static const String trainerRequest = 'trainer_request';
  static const String roomBusy = 'room_busy';
  static const String equipmentUnavailable = 'equipment_unavailable';
  static const String admin = 'admin';
  static const String other = 'other';

  static const List<LessonReasonOption> options = [
    LessonReasonOption(clientRequest, 'По просьбе клиента'),
    LessonReasonOption(trainerRequest, 'По просьбе тренера'),
    LessonReasonOption(roomBusy, 'Помещение занято'),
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
}
