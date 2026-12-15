// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'center_photo.model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CenterPhoto _$CenterPhotoFromJson(Map<String, dynamic> json) => CenterPhoto(
  id: json['id'] as String,
  url: json['url'] as String,
  caption: json['caption'] as String? ?? '',
);

Map<String, dynamic> _$CenterPhotoToJson(CenterPhoto instance) =>
    <String, dynamic>{
      'id': instance.id,
      'url': instance.url,
      'caption': instance.caption,
    };
