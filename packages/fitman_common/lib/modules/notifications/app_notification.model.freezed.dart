// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'app_notification.model.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

AppNotification _$AppNotificationFromJson(Map<String, dynamic> json) {
  return _AppNotification.fromJson(json);
}

/// @nodoc
mixin _$AppNotification {
  String get id => throw _privateConstructorUsedError;
  @NotificationTypeConverter()
  NotificationType get type => throw _privateConstructorUsedError;
  String get title => throw _privateConstructorUsedError;
  String get body => throw _privateConstructorUsedError;
  String? get lessonId => throw _privateConstructorUsedError;
  DateTime? get lessonStartAt => throw _privateConstructorUsedError;
  DateTime? get oldStartAt => throw _privateConstructorUsedError;
  String? get leadId => throw _privateConstructorUsedError;
  String? get chatId => throw _privateConstructorUsedError;
  DateTime? get readAt => throw _privateConstructorUsedError;
  DateTime get createdAt => throw _privateConstructorUsedError;

  /// Serializes this AppNotification to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of AppNotification
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $AppNotificationCopyWith<AppNotification> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $AppNotificationCopyWith<$Res> {
  factory $AppNotificationCopyWith(
    AppNotification value,
    $Res Function(AppNotification) then,
  ) = _$AppNotificationCopyWithImpl<$Res, AppNotification>;
  @useResult
  $Res call({
    String id,
    @NotificationTypeConverter() NotificationType type,
    String title,
    String body,
    String? lessonId,
    DateTime? lessonStartAt,
    DateTime? oldStartAt,
    String? leadId,
    String? chatId,
    DateTime? readAt,
    DateTime createdAt,
  });
}

/// @nodoc
class _$AppNotificationCopyWithImpl<$Res, $Val extends AppNotification>
    implements $AppNotificationCopyWith<$Res> {
  _$AppNotificationCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of AppNotification
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? type = null,
    Object? title = null,
    Object? body = null,
    Object? lessonId = freezed,
    Object? lessonStartAt = freezed,
    Object? oldStartAt = freezed,
    Object? leadId = freezed,
    Object? chatId = freezed,
    Object? readAt = freezed,
    Object? createdAt = null,
  }) {
    return _then(
      _value.copyWith(
            id: null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                      as String,
            type: null == type
                ? _value.type
                : type // ignore: cast_nullable_to_non_nullable
                      as NotificationType,
            title: null == title
                ? _value.title
                : title // ignore: cast_nullable_to_non_nullable
                      as String,
            body: null == body
                ? _value.body
                : body // ignore: cast_nullable_to_non_nullable
                      as String,
            lessonId: freezed == lessonId
                ? _value.lessonId
                : lessonId // ignore: cast_nullable_to_non_nullable
                      as String?,
            lessonStartAt: freezed == lessonStartAt
                ? _value.lessonStartAt
                : lessonStartAt // ignore: cast_nullable_to_non_nullable
                      as DateTime?,
            oldStartAt: freezed == oldStartAt
                ? _value.oldStartAt
                : oldStartAt // ignore: cast_nullable_to_non_nullable
                      as DateTime?,
            leadId: freezed == leadId
                ? _value.leadId
                : leadId // ignore: cast_nullable_to_non_nullable
                      as String?,
            chatId: freezed == chatId
                ? _value.chatId
                : chatId // ignore: cast_nullable_to_non_nullable
                      as String?,
            readAt: freezed == readAt
                ? _value.readAt
                : readAt // ignore: cast_nullable_to_non_nullable
                      as DateTime?,
            createdAt: null == createdAt
                ? _value.createdAt
                : createdAt // ignore: cast_nullable_to_non_nullable
                      as DateTime,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$AppNotificationImplCopyWith<$Res>
    implements $AppNotificationCopyWith<$Res> {
  factory _$$AppNotificationImplCopyWith(
    _$AppNotificationImpl value,
    $Res Function(_$AppNotificationImpl) then,
  ) = __$$AppNotificationImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    @NotificationTypeConverter() NotificationType type,
    String title,
    String body,
    String? lessonId,
    DateTime? lessonStartAt,
    DateTime? oldStartAt,
    String? leadId,
    String? chatId,
    DateTime? readAt,
    DateTime createdAt,
  });
}

/// @nodoc
class __$$AppNotificationImplCopyWithImpl<$Res>
    extends _$AppNotificationCopyWithImpl<$Res, _$AppNotificationImpl>
    implements _$$AppNotificationImplCopyWith<$Res> {
  __$$AppNotificationImplCopyWithImpl(
    _$AppNotificationImpl _value,
    $Res Function(_$AppNotificationImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of AppNotification
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? type = null,
    Object? title = null,
    Object? body = null,
    Object? lessonId = freezed,
    Object? lessonStartAt = freezed,
    Object? oldStartAt = freezed,
    Object? leadId = freezed,
    Object? chatId = freezed,
    Object? readAt = freezed,
    Object? createdAt = null,
  }) {
    return _then(
      _$AppNotificationImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        type: null == type
            ? _value.type
            : type // ignore: cast_nullable_to_non_nullable
                  as NotificationType,
        title: null == title
            ? _value.title
            : title // ignore: cast_nullable_to_non_nullable
                  as String,
        body: null == body
            ? _value.body
            : body // ignore: cast_nullable_to_non_nullable
                  as String,
        lessonId: freezed == lessonId
            ? _value.lessonId
            : lessonId // ignore: cast_nullable_to_non_nullable
                  as String?,
        lessonStartAt: freezed == lessonStartAt
            ? _value.lessonStartAt
            : lessonStartAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        oldStartAt: freezed == oldStartAt
            ? _value.oldStartAt
            : oldStartAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        leadId: freezed == leadId
            ? _value.leadId
            : leadId // ignore: cast_nullable_to_non_nullable
                  as String?,
        chatId: freezed == chatId
            ? _value.chatId
            : chatId // ignore: cast_nullable_to_non_nullable
                  as String?,
        readAt: freezed == readAt
            ? _value.readAt
            : readAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        createdAt: null == createdAt
            ? _value.createdAt
            : createdAt // ignore: cast_nullable_to_non_nullable
                  as DateTime,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$AppNotificationImpl implements _AppNotification {
  const _$AppNotificationImpl({
    required this.id,
    @NotificationTypeConverter() required this.type,
    required this.title,
    required this.body,
    this.lessonId,
    this.lessonStartAt,
    this.oldStartAt,
    this.leadId,
    this.chatId,
    this.readAt,
    required this.createdAt,
  });

  factory _$AppNotificationImpl.fromJson(Map<String, dynamic> json) =>
      _$$AppNotificationImplFromJson(json);

  @override
  final String id;
  @override
  @NotificationTypeConverter()
  final NotificationType type;
  @override
  final String title;
  @override
  final String body;
  @override
  final String? lessonId;
  @override
  final DateTime? lessonStartAt;
  @override
  final DateTime? oldStartAt;
  @override
  final String? leadId;
  @override
  final String? chatId;
  @override
  final DateTime? readAt;
  @override
  final DateTime createdAt;

  @override
  String toString() {
    return 'AppNotification(id: $id, type: $type, title: $title, body: $body, lessonId: $lessonId, lessonStartAt: $lessonStartAt, oldStartAt: $oldStartAt, leadId: $leadId, chatId: $chatId, readAt: $readAt, createdAt: $createdAt)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$AppNotificationImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.type, type) || other.type == type) &&
            (identical(other.title, title) || other.title == title) &&
            (identical(other.body, body) || other.body == body) &&
            (identical(other.lessonId, lessonId) ||
                other.lessonId == lessonId) &&
            (identical(other.lessonStartAt, lessonStartAt) ||
                other.lessonStartAt == lessonStartAt) &&
            (identical(other.oldStartAt, oldStartAt) ||
                other.oldStartAt == oldStartAt) &&
            (identical(other.leadId, leadId) || other.leadId == leadId) &&
            (identical(other.chatId, chatId) || other.chatId == chatId) &&
            (identical(other.readAt, readAt) || other.readAt == readAt) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    id,
    type,
    title,
    body,
    lessonId,
    lessonStartAt,
    oldStartAt,
    leadId,
    chatId,
    readAt,
    createdAt,
  );

  /// Create a copy of AppNotification
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$AppNotificationImplCopyWith<_$AppNotificationImpl> get copyWith =>
      __$$AppNotificationImplCopyWithImpl<_$AppNotificationImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$AppNotificationImplToJson(this);
  }
}

abstract class _AppNotification implements AppNotification {
  const factory _AppNotification({
    required final String id,
    @NotificationTypeConverter() required final NotificationType type,
    required final String title,
    required final String body,
    final String? lessonId,
    final DateTime? lessonStartAt,
    final DateTime? oldStartAt,
    final String? leadId,
    final String? chatId,
    final DateTime? readAt,
    required final DateTime createdAt,
  }) = _$AppNotificationImpl;

  factory _AppNotification.fromJson(Map<String, dynamic> json) =
      _$AppNotificationImpl.fromJson;

  @override
  String get id;
  @override
  @NotificationTypeConverter()
  NotificationType get type;
  @override
  String get title;
  @override
  String get body;
  @override
  String? get lessonId;
  @override
  DateTime? get lessonStartAt;
  @override
  DateTime? get oldStartAt;
  @override
  String? get leadId;
  @override
  String? get chatId;
  @override
  DateTime? get readAt;
  @override
  DateTime get createdAt;

  /// Create a copy of AppNotification
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$AppNotificationImplCopyWith<_$AppNotificationImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
