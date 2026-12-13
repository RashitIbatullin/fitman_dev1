import 'package:equatable/equatable.dart';
import 'package:fitman_common/custom/custom_date_time_converter.dart';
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
  final String groupDescription;
  final String photoUrl;
  final String caption;
  final int sortOrder;
  final bool isActive;

  @NullableCustomDateTimeConverter()
  final DateTime? nextLessonAt;

  const LoginPageSlide({
    this.id,
    required this.groupId,
    this.groupName = '',
    this.groupDescription = '',
    required this.photoUrl,
    this.caption = '',
    this.sortOrder = 0,
    this.isActive = true,
    this.nextLessonAt,
  });

  factory LoginPageSlide.fromJson(Map<String, dynamic> json) =>
      _$LoginPageSlideFromJson(json);

  Map<String, dynamic> toJson() => _$LoginPageSlideToJson(this);

  LoginPageSlide copyWith({
    String? id,
    String? groupId,
    String? groupName,
    String? groupDescription,
    String? photoUrl,
    String? caption,
    int? sortOrder,
    bool? isActive,
    DateTime? nextLessonAt,
  }) {
    return LoginPageSlide(
      id: id ?? this.id,
      groupId: groupId ?? this.groupId,
      groupName: groupName ?? this.groupName,
      groupDescription: groupDescription ?? this.groupDescription,
      photoUrl: photoUrl ?? this.photoUrl,
      caption: caption ?? this.caption,
      sortOrder: sortOrder ?? this.sortOrder,
      isActive: isActive ?? this.isActive,
      nextLessonAt: nextLessonAt ?? this.nextLessonAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        groupId,
        groupName,
        groupDescription,
        photoUrl,
        caption,
        sortOrder,
        isActive,
        nextLessonAt,
      ];
}
