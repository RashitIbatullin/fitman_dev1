import 'package:equatable/equatable.dart';
import 'package:fitman_common/custom/custom_date_time_converter.dart';
import 'package:json_annotation/json_annotation.dart';

part 'group_announcement.model.g.dart';

/// Объявление тренировочной группы.
///
/// Автор и название группы приходят в списке готовыми строками, чтобы
/// карточка не делала дополнительных запросов.
@JsonSerializable()
class GroupAnnouncement extends Equatable {
  final String id;
  final String groupId;
  final String? groupName;
  final String authorId;
  final String? authorName;
  final String? title;
  final String body;
  final bool isPinned;

  @CustomDateTimeConverter()
  final DateTime publishedAt;

  @NullableCustomDateTimeConverter()
  final DateTime? createdAt;

  @NullableCustomDateTimeConverter()
  final DateTime? updatedAt;

  @NullableCustomDateTimeConverter()
  final DateTime? archivedAt;

  const GroupAnnouncement({
    required this.id,
    required this.groupId,
    this.groupName,
    required this.authorId,
    this.authorName,
    this.title,
    required this.body,
    this.isPinned = false,
    required this.publishedAt,
    this.createdAt,
    this.updatedAt,
    this.archivedAt,
  });

  factory GroupAnnouncement.fromJson(Map<String, dynamic> json) =>
      _$GroupAnnouncementFromJson(json);

  Map<String, dynamic> toJson() => _$GroupAnnouncementToJson(this);

  bool get isArchived => archivedAt != null;

  @override
  List<Object?> get props => [
        id,
        groupId,
        groupName,
        authorId,
        authorName,
        title,
        body,
        isPinned,
        publishedAt,
        createdAt,
        updatedAt,
        archivedAt,
      ];
}
