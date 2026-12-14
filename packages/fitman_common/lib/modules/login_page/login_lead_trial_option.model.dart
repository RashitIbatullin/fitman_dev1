import 'package:equatable/equatable.dart';
import 'package:fitman_common/custom/custom_date_time_converter.dart';
import 'package:json_annotation/json_annotation.dart';

part 'login_lead_trial_option.model.g.dart';

/// Вариант записи на пробное: опубликованное индивидуальное занятие.
///
/// Одна единица записи — слот (`training_slots`), а конкретное занятие
/// (`lessons`) уточняет дату и время. Запись создаётся теми же таблицами,
/// что и обычная запись клиента.
@JsonSerializable()
class LoginLeadTrialOption extends Equatable {
  final String lessonId;
  final String slotId;
  final String trainerName;
  final String roomName;
  final bool isTrial;

  @NullableCustomDateTimeConverter()
  final DateTime? startAt;

  @NullableCustomDateTimeConverter()
  final DateTime? endAt;

  final int capacity;
  final int bookedCount;

  const LoginLeadTrialOption({
    required this.lessonId,
    required this.slotId,
    this.trainerName = '',
    this.roomName = '',
    this.isTrial = false,
    this.startAt,
    this.endAt,
    this.capacity = 1,
    this.bookedCount = 0,
  });

  factory LoginLeadTrialOption.fromJson(Map<String, dynamic> json) =>
      _$LoginLeadTrialOptionFromJson(json);

  Map<String, dynamic> toJson() => _$LoginLeadTrialOptionToJson(this);

  bool get hasFreePlace => bookedCount < capacity;

  @override
  List<Object?> get props => [
    lessonId,
    slotId,
    trainerName,
    roomName,
    isTrial,
    startAt,
    endAt,
    capacity,
    bookedCount,
  ];
}
