import 'package:equatable/equatable.dart';
import 'package:fitman_common/custom/custom_date_time_converter.dart';
import 'package:fitman_common/modules/login_page/login_lead_status.dart';
import 'package:json_annotation/json_annotation.dart';

part 'login_lead_event.model.g.dart';

class LoginLeadEventTypeConverter
    implements JsonConverter<LoginLeadEventType, String> {
  const LoginLeadEventTypeConverter();

  @override
  LoginLeadEventType fromJson(String json) => LoginLeadEventType.fromCode(json);

  @override
  String toJson(LoginLeadEventType object) => object.code;
}

/// Событие истории заявки: смена статуса, назначение, комментарий.
@JsonSerializable()
class LoginLeadEvent extends Equatable {
  final String? id;
  final String leadId;

  @LoginLeadEventTypeConverter()
  final LoginLeadEventType type;

  final String body;
  final int? oldStatus;
  final int? newStatus;
  final String? actorId;
  final String? actorName;

  @NullableCustomDateTimeConverter()
  final DateTime? createdAt;

  const LoginLeadEvent({
    this.id,
    required this.leadId,
    required this.type,
    this.body = '',
    this.oldStatus,
    this.newStatus,
    this.actorId,
    this.actorName,
    this.createdAt,
  });

  factory LoginLeadEvent.fromJson(Map<String, dynamic> json) =>
      _$LoginLeadEventFromJson(json);

  Map<String, dynamic> toJson() => _$LoginLeadEventToJson(this);

  @override
  List<Object?> get props => [
    id,
    leadId,
    type,
    body,
    oldStatus,
    newStatus,
    actorId,
    actorName,
    createdAt,
  ];
}
