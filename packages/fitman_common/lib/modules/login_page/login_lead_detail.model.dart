import 'package:equatable/equatable.dart';
import 'package:fitman_common/modules/login_page/login_lead.model.dart';
import 'package:fitman_common/modules/login_page/login_lead_event.model.dart';
import 'package:json_annotation/json_annotation.dart';

part 'login_lead_detail.model.g.dart';

/// Карточка заявки: поля заявки и история действий.
@JsonSerializable()
class LoginLeadDetail extends Equatable {
  final LoginLead lead;
  final List<LoginLeadEvent> events;

  const LoginLeadDetail({required this.lead, this.events = const []});

  factory LoginLeadDetail.fromJson(Map<String, dynamic> json) =>
      _$LoginLeadDetailFromJson(json);

  Map<String, dynamic> toJson() => _$LoginLeadDetailToJson(this);

  @override
  List<Object?> get props => [lead, events];
}
