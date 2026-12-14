import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'center_photo.model.g.dart';

/// Фотография для карусели на публичной странице «О центре».
@JsonSerializable()
class CenterPhoto extends Equatable {
  final String id;
  final String url;
  final String caption;

  const CenterPhoto({required this.id, required this.url, this.caption = ''});

  factory CenterPhoto.fromJson(Map<String, dynamic> json) =>
      _$CenterPhotoFromJson(json);

  Map<String, dynamic> toJson() => _$CenterPhotoToJson(this);

  @override
  List<Object?> get props => [id, url, caption];
}
