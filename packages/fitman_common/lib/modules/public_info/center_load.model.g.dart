// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'center_load.model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CenterLoad _$CenterLoadFromJson(Map<String, dynamic> json) => CenterLoad(
  percent: (json['percent'] as num).toInt(),
  asOf: const CustomDateTimeConverter().fromJson(json['as_of'] as Object),
  isOpen: json['is_open'] as bool? ?? false,
  statusText: json['status_text'] as String? ?? '',
);

Map<String, dynamic> _$CenterLoadToJson(CenterLoad instance) =>
    <String, dynamic>{
      'percent': instance.percent,
      'as_of': const CustomDateTimeConverter().toJson(instance.asOf),
      'is_open': instance.isOpen,
      'status_text': instance.statusText,
    };
