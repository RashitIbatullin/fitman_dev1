import 'package:equatable/equatable.dart';
import 'package:fitman_common/custom/custom_date_time_converter.dart';
import 'package:json_annotation/json_annotation.dart';

part 'login_lead.model.g.dart';

/// Заявка на пробное занятие со страницы входа.
@JsonSerializable()
class LoginLead extends Equatable {
  final String? id;
  final String name;
  final String phone;
  final String direction;
  final String comment;
  final bool consent;

  /// Числовой код статуса; значения — [LoginLeadStatus].
  final int status;

  /// Ответственный менеджер.
  final String? assigneeId;
  final String? assigneeName;

  /// Клиент, в которого сконвертирована заявка.
  final String? clientId;
  final String? clientName;

  /// Пробное занятие: слот, занятие и время начала.
  final String? trialSlotId;
  final String? trialLessonId;

  @NullableCustomDateTimeConverter()
  final DateTime? trialStartAt;

  @NullableCustomDateTimeConverter()
  final DateTime? nextContactAt;

  @NullableCustomDateTimeConverter()
  final DateTime? createdAt;

  @NullableCustomDateTimeConverter()
  final DateTime? processedAt;

  @NullableCustomDateTimeConverter()
  final DateTime? statusChangedAt;

  @NullableCustomDateTimeConverter()
  final DateTime? updatedAt;

  const LoginLead({
    this.id,
    required this.name,
    required this.phone,
    this.direction = '',
    this.comment = '',
    this.consent = false,
    this.status = 0,
    this.assigneeId,
    this.assigneeName,
    this.clientId,
    this.clientName,
    this.trialSlotId,
    this.trialLessonId,
    this.trialStartAt,
    this.nextContactAt,
    this.createdAt,
    this.processedAt,
    this.statusChangedAt,
    this.updatedAt,
  });

  factory LoginLead.fromJson(Map<String, dynamic> json) =>
      _$LoginLeadFromJson(json);

  Map<String, dynamic> toJson() => _$LoginLeadToJson(this);

  bool get isProcessed => status == 1;

  LoginLead copyWith({
    String? id,
    String? name,
    String? phone,
    String? direction,
    String? comment,
    bool? consent,
    int? status,
    String? assigneeId,
    String? assigneeName,
    String? clientId,
    String? clientName,
    String? trialSlotId,
    String? trialLessonId,
    DateTime? trialStartAt,
    DateTime? nextContactAt,
    DateTime? createdAt,
    DateTime? processedAt,
    DateTime? statusChangedAt,
    DateTime? updatedAt,
  }) {
    return LoginLead(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      direction: direction ?? this.direction,
      comment: comment ?? this.comment,
      consent: consent ?? this.consent,
      status: status ?? this.status,
      assigneeId: assigneeId ?? this.assigneeId,
      assigneeName: assigneeName ?? this.assigneeName,
      clientId: clientId ?? this.clientId,
      clientName: clientName ?? this.clientName,
      trialSlotId: trialSlotId ?? this.trialSlotId,
      trialLessonId: trialLessonId ?? this.trialLessonId,
      trialStartAt: trialStartAt ?? this.trialStartAt,
      nextContactAt: nextContactAt ?? this.nextContactAt,
      createdAt: createdAt ?? this.createdAt,
      processedAt: processedAt ?? this.processedAt,
      statusChangedAt: statusChangedAt ?? this.statusChangedAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
    id,
    name,
    phone,
    direction,
    comment,
    consent,
    status,
    assigneeId,
    assigneeName,
    clientId,
    clientName,
    trialSlotId,
    trialLessonId,
    trialStartAt,
    nextContactAt,
    createdAt,
    processedAt,
    statusChangedAt,
    updatedAt,
  ];
}
