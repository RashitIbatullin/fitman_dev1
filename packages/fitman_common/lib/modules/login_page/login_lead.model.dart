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
  final int status;

  @NullableCustomDateTimeConverter()
  final DateTime? createdAt;

  @NullableCustomDateTimeConverter()
  final DateTime? processedAt;

  const LoginLead({
    this.id,
    required this.name,
    required this.phone,
    this.direction = '',
    this.comment = '',
    this.consent = false,
    this.status = 0,
    this.createdAt,
    this.processedAt,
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
    DateTime? createdAt,
    DateTime? processedAt,
  }) {
    return LoginLead(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      direction: direction ?? this.direction,
      comment: comment ?? this.comment,
      consent: consent ?? this.consent,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      processedAt: processedAt ?? this.processedAt,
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
    createdAt,
    processedAt,
  ];
}
