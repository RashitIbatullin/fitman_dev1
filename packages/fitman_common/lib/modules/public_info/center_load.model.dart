import 'package:equatable/equatable.dart';
import 'package:fitman_common/custom/custom_date_time_converter.dart';
import 'package:json_annotation/json_annotation.dart';

part 'center_load.model.g.dart';

/// Текущая загрузка центра для публичной страницы входа.
@JsonSerializable()
class CenterLoad extends Equatable {
  final int percent;

  @CustomDateTimeConverter()
  final DateTime asOf;

  /// Открыт ли центр сейчас.
  @JsonKey(defaultValue: false)
  final bool isOpen;

  /// Текст состояния: «Открыт до 21:00», «Откроется в 09:00» и т. п.
  @JsonKey(defaultValue: '')
  final String statusText;

  const CenterLoad({
    required this.percent,
    required this.asOf,
    this.isOpen = false,
    this.statusText = '',
  });

  factory CenterLoad.fromJson(Map<String, dynamic> json) =>
      _$CenterLoadFromJson(json);

  Map<String, dynamic> toJson() => _$CenterLoadToJson(this);

  @override
  List<Object?> get props => [percent, asOf, isOpen, statusText];
}
