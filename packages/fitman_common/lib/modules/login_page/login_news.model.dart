import 'package:equatable/equatable.dart';
import 'package:fitman_common/custom/custom_date_time_converter.dart';
import 'package:json_annotation/json_annotation.dart';

part 'login_news.model.g.dart';

/// Новость на странице входа.
@JsonSerializable()
class LoginNews extends Equatable {
  final String? id;
  final String title;
  final String body;
  final bool isPublished;

  @NullableCustomDateTimeConverter()
  final DateTime? publishedAt;

  @NullableCustomDateTimeConverter()
  final DateTime? createdAt;

  @NullableCustomDateTimeConverter()
  final DateTime? updatedAt;

  const LoginNews({
    this.id,
    required this.title,
    required this.body,
    this.isPublished = false,
    this.publishedAt,
    this.createdAt,
    this.updatedAt,
  });

  factory LoginNews.fromJson(Map<String, dynamic> json) =>
      _$LoginNewsFromJson(json);

  Map<String, dynamic> toJson() => _$LoginNewsToJson(this);

  LoginNews copyWith({
    String? id,
    String? title,
    String? body,
    bool? isPublished,
    DateTime? publishedAt,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return LoginNews(
      id: id ?? this.id,
      title: title ?? this.title,
      body: body ?? this.body,
      isPublished: isPublished ?? this.isPublished,
      publishedAt: publishedAt ?? this.publishedAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
    id,
    title,
    body,
    isPublished,
    publishedAt,
    createdAt,
    updatedAt,
  ];
}
