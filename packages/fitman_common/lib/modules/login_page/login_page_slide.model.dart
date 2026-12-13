import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'login_page_slide.model.g.dart';

/// Слайд карусели страницы входа.
///
/// [photoUrl] — публичный URL уже существующей фотографии группы,
/// [groupId] — группа, из галереи которой выбрано фото.
@JsonSerializable()
class LoginPageSlide extends Equatable {
  final String? id;
  final String groupId;
  final String groupName;
  final String photoUrl;
  final String caption;
  final int sortOrder;
  final bool isActive;

  const LoginPageSlide({
    this.id,
    required this.groupId,
    this.groupName = '',
    required this.photoUrl,
    this.caption = '',
    this.sortOrder = 0,
    this.isActive = true,
  });

  factory LoginPageSlide.fromJson(Map<String, dynamic> json) =>
      _$LoginPageSlideFromJson(json);

  Map<String, dynamic> toJson() => _$LoginPageSlideToJson(this);

  LoginPageSlide copyWith({
    String? id,
    String? groupId,
    String? groupName,
    String? photoUrl,
    String? caption,
    int? sortOrder,
    bool? isActive,
  }) {
    return LoginPageSlide(
      id: id ?? this.id,
      groupId: groupId ?? this.groupId,
      groupName: groupName ?? this.groupName,
      photoUrl: photoUrl ?? this.photoUrl,
      caption: caption ?? this.caption,
      sortOrder: sortOrder ?? this.sortOrder,
      isActive: isActive ?? this.isActive,
    );
  }

  @override
  List<Object?> get props => [
        id,
        groupId,
        groupName,
        photoUrl,
        caption,
        sortOrder,
        isActive,
      ];
}
