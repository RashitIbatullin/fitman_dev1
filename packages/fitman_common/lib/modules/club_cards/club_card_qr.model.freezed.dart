// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'club_card_qr.model.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

ClubCardQrToken _$ClubCardQrTokenFromJson(Map<String, dynamic> json) {
  return _ClubCardQrToken.fromJson(json);
}

/// @nodoc
mixin _$ClubCardQrToken {
  String get cardId => throw _privateConstructorUsedError;
  String get token => throw _privateConstructorUsedError;
  DateTime get issuedAt => throw _privateConstructorUsedError;
  DateTime get expiresAt => throw _privateConstructorUsedError;
  bool get accessAllowed => throw _privateConstructorUsedError;
  String get accessReason => throw _privateConstructorUsedError;

  /// Serializes this ClubCardQrToken to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of ClubCardQrToken
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $ClubCardQrTokenCopyWith<ClubCardQrToken> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $ClubCardQrTokenCopyWith<$Res> {
  factory $ClubCardQrTokenCopyWith(
    ClubCardQrToken value,
    $Res Function(ClubCardQrToken) then,
  ) = _$ClubCardQrTokenCopyWithImpl<$Res, ClubCardQrToken>;
  @useResult
  $Res call({
    String cardId,
    String token,
    DateTime issuedAt,
    DateTime expiresAt,
    bool accessAllowed,
    String accessReason,
  });
}

/// @nodoc
class _$ClubCardQrTokenCopyWithImpl<$Res, $Val extends ClubCardQrToken>
    implements $ClubCardQrTokenCopyWith<$Res> {
  _$ClubCardQrTokenCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of ClubCardQrToken
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? cardId = null,
    Object? token = null,
    Object? issuedAt = null,
    Object? expiresAt = null,
    Object? accessAllowed = null,
    Object? accessReason = null,
  }) {
    return _then(
      _value.copyWith(
            cardId: null == cardId
                ? _value.cardId
                : cardId // ignore: cast_nullable_to_non_nullable
                      as String,
            token: null == token
                ? _value.token
                : token // ignore: cast_nullable_to_non_nullable
                      as String,
            issuedAt: null == issuedAt
                ? _value.issuedAt
                : issuedAt // ignore: cast_nullable_to_non_nullable
                      as DateTime,
            expiresAt: null == expiresAt
                ? _value.expiresAt
                : expiresAt // ignore: cast_nullable_to_non_nullable
                      as DateTime,
            accessAllowed: null == accessAllowed
                ? _value.accessAllowed
                : accessAllowed // ignore: cast_nullable_to_non_nullable
                      as bool,
            accessReason: null == accessReason
                ? _value.accessReason
                : accessReason // ignore: cast_nullable_to_non_nullable
                      as String,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$ClubCardQrTokenImplCopyWith<$Res>
    implements $ClubCardQrTokenCopyWith<$Res> {
  factory _$$ClubCardQrTokenImplCopyWith(
    _$ClubCardQrTokenImpl value,
    $Res Function(_$ClubCardQrTokenImpl) then,
  ) = __$$ClubCardQrTokenImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String cardId,
    String token,
    DateTime issuedAt,
    DateTime expiresAt,
    bool accessAllowed,
    String accessReason,
  });
}

/// @nodoc
class __$$ClubCardQrTokenImplCopyWithImpl<$Res>
    extends _$ClubCardQrTokenCopyWithImpl<$Res, _$ClubCardQrTokenImpl>
    implements _$$ClubCardQrTokenImplCopyWith<$Res> {
  __$$ClubCardQrTokenImplCopyWithImpl(
    _$ClubCardQrTokenImpl _value,
    $Res Function(_$ClubCardQrTokenImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of ClubCardQrToken
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? cardId = null,
    Object? token = null,
    Object? issuedAt = null,
    Object? expiresAt = null,
    Object? accessAllowed = null,
    Object? accessReason = null,
  }) {
    return _then(
      _$ClubCardQrTokenImpl(
        cardId: null == cardId
            ? _value.cardId
            : cardId // ignore: cast_nullable_to_non_nullable
                  as String,
        token: null == token
            ? _value.token
            : token // ignore: cast_nullable_to_non_nullable
                  as String,
        issuedAt: null == issuedAt
            ? _value.issuedAt
            : issuedAt // ignore: cast_nullable_to_non_nullable
                  as DateTime,
        expiresAt: null == expiresAt
            ? _value.expiresAt
            : expiresAt // ignore: cast_nullable_to_non_nullable
                  as DateTime,
        accessAllowed: null == accessAllowed
            ? _value.accessAllowed
            : accessAllowed // ignore: cast_nullable_to_non_nullable
                  as bool,
        accessReason: null == accessReason
            ? _value.accessReason
            : accessReason // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$ClubCardQrTokenImpl implements _ClubCardQrToken {
  const _$ClubCardQrTokenImpl({
    required this.cardId,
    required this.token,
    required this.issuedAt,
    required this.expiresAt,
    required this.accessAllowed,
    required this.accessReason,
  });

  factory _$ClubCardQrTokenImpl.fromJson(Map<String, dynamic> json) =>
      _$$ClubCardQrTokenImplFromJson(json);

  @override
  final String cardId;
  @override
  final String token;
  @override
  final DateTime issuedAt;
  @override
  final DateTime expiresAt;
  @override
  final bool accessAllowed;
  @override
  final String accessReason;

  @override
  String toString() {
    return 'ClubCardQrToken(cardId: $cardId, token: $token, issuedAt: $issuedAt, expiresAt: $expiresAt, accessAllowed: $accessAllowed, accessReason: $accessReason)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$ClubCardQrTokenImpl &&
            (identical(other.cardId, cardId) || other.cardId == cardId) &&
            (identical(other.token, token) || other.token == token) &&
            (identical(other.issuedAt, issuedAt) ||
                other.issuedAt == issuedAt) &&
            (identical(other.expiresAt, expiresAt) ||
                other.expiresAt == expiresAt) &&
            (identical(other.accessAllowed, accessAllowed) ||
                other.accessAllowed == accessAllowed) &&
            (identical(other.accessReason, accessReason) ||
                other.accessReason == accessReason));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    cardId,
    token,
    issuedAt,
    expiresAt,
    accessAllowed,
    accessReason,
  );

  /// Create a copy of ClubCardQrToken
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$ClubCardQrTokenImplCopyWith<_$ClubCardQrTokenImpl> get copyWith =>
      __$$ClubCardQrTokenImplCopyWithImpl<_$ClubCardQrTokenImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$ClubCardQrTokenImplToJson(this);
  }
}

abstract class _ClubCardQrToken implements ClubCardQrToken {
  const factory _ClubCardQrToken({
    required final String cardId,
    required final String token,
    required final DateTime issuedAt,
    required final DateTime expiresAt,
    required final bool accessAllowed,
    required final String accessReason,
  }) = _$ClubCardQrTokenImpl;

  factory _ClubCardQrToken.fromJson(Map<String, dynamic> json) =
      _$ClubCardQrTokenImpl.fromJson;

  @override
  String get cardId;
  @override
  String get token;
  @override
  DateTime get issuedAt;
  @override
  DateTime get expiresAt;
  @override
  bool get accessAllowed;
  @override
  String get accessReason;

  /// Create a copy of ClubCardQrToken
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$ClubCardQrTokenImplCopyWith<_$ClubCardQrTokenImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

ClubCardQrValidation _$ClubCardQrValidationFromJson(Map<String, dynamic> json) {
  return _ClubCardQrValidation.fromJson(json);
}

/// @nodoc
mixin _$ClubCardQrValidation {
  bool get valid => throw _privateConstructorUsedError;
  String get reason => throw _privateConstructorUsedError;
  String? get cardId => throw _privateConstructorUsedError;
  String? get cardNumber => throw _privateConstructorUsedError;
  String? get clientId => throw _privateConstructorUsedError;
  String? get clientName => throw _privateConstructorUsedError;
  int? get status => throw _privateConstructorUsedError;
  DateTime? get expiresAt => throw _privateConstructorUsedError;

  /// Serializes this ClubCardQrValidation to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of ClubCardQrValidation
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $ClubCardQrValidationCopyWith<ClubCardQrValidation> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $ClubCardQrValidationCopyWith<$Res> {
  factory $ClubCardQrValidationCopyWith(
    ClubCardQrValidation value,
    $Res Function(ClubCardQrValidation) then,
  ) = _$ClubCardQrValidationCopyWithImpl<$Res, ClubCardQrValidation>;
  @useResult
  $Res call({
    bool valid,
    String reason,
    String? cardId,
    String? cardNumber,
    String? clientId,
    String? clientName,
    int? status,
    DateTime? expiresAt,
  });
}

/// @nodoc
class _$ClubCardQrValidationCopyWithImpl<
  $Res,
  $Val extends ClubCardQrValidation
>
    implements $ClubCardQrValidationCopyWith<$Res> {
  _$ClubCardQrValidationCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of ClubCardQrValidation
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? valid = null,
    Object? reason = null,
    Object? cardId = freezed,
    Object? cardNumber = freezed,
    Object? clientId = freezed,
    Object? clientName = freezed,
    Object? status = freezed,
    Object? expiresAt = freezed,
  }) {
    return _then(
      _value.copyWith(
            valid: null == valid
                ? _value.valid
                : valid // ignore: cast_nullable_to_non_nullable
                      as bool,
            reason: null == reason
                ? _value.reason
                : reason // ignore: cast_nullable_to_non_nullable
                      as String,
            cardId: freezed == cardId
                ? _value.cardId
                : cardId // ignore: cast_nullable_to_non_nullable
                      as String?,
            cardNumber: freezed == cardNumber
                ? _value.cardNumber
                : cardNumber // ignore: cast_nullable_to_non_nullable
                      as String?,
            clientId: freezed == clientId
                ? _value.clientId
                : clientId // ignore: cast_nullable_to_non_nullable
                      as String?,
            clientName: freezed == clientName
                ? _value.clientName
                : clientName // ignore: cast_nullable_to_non_nullable
                      as String?,
            status: freezed == status
                ? _value.status
                : status // ignore: cast_nullable_to_non_nullable
                      as int?,
            expiresAt: freezed == expiresAt
                ? _value.expiresAt
                : expiresAt // ignore: cast_nullable_to_non_nullable
                      as DateTime?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$ClubCardQrValidationImplCopyWith<$Res>
    implements $ClubCardQrValidationCopyWith<$Res> {
  factory _$$ClubCardQrValidationImplCopyWith(
    _$ClubCardQrValidationImpl value,
    $Res Function(_$ClubCardQrValidationImpl) then,
  ) = __$$ClubCardQrValidationImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    bool valid,
    String reason,
    String? cardId,
    String? cardNumber,
    String? clientId,
    String? clientName,
    int? status,
    DateTime? expiresAt,
  });
}

/// @nodoc
class __$$ClubCardQrValidationImplCopyWithImpl<$Res>
    extends _$ClubCardQrValidationCopyWithImpl<$Res, _$ClubCardQrValidationImpl>
    implements _$$ClubCardQrValidationImplCopyWith<$Res> {
  __$$ClubCardQrValidationImplCopyWithImpl(
    _$ClubCardQrValidationImpl _value,
    $Res Function(_$ClubCardQrValidationImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of ClubCardQrValidation
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? valid = null,
    Object? reason = null,
    Object? cardId = freezed,
    Object? cardNumber = freezed,
    Object? clientId = freezed,
    Object? clientName = freezed,
    Object? status = freezed,
    Object? expiresAt = freezed,
  }) {
    return _then(
      _$ClubCardQrValidationImpl(
        valid: null == valid
            ? _value.valid
            : valid // ignore: cast_nullable_to_non_nullable
                  as bool,
        reason: null == reason
            ? _value.reason
            : reason // ignore: cast_nullable_to_non_nullable
                  as String,
        cardId: freezed == cardId
            ? _value.cardId
            : cardId // ignore: cast_nullable_to_non_nullable
                  as String?,
        cardNumber: freezed == cardNumber
            ? _value.cardNumber
            : cardNumber // ignore: cast_nullable_to_non_nullable
                  as String?,
        clientId: freezed == clientId
            ? _value.clientId
            : clientId // ignore: cast_nullable_to_non_nullable
                  as String?,
        clientName: freezed == clientName
            ? _value.clientName
            : clientName // ignore: cast_nullable_to_non_nullable
                  as String?,
        status: freezed == status
            ? _value.status
            : status // ignore: cast_nullable_to_non_nullable
                  as int?,
        expiresAt: freezed == expiresAt
            ? _value.expiresAt
            : expiresAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$ClubCardQrValidationImpl implements _ClubCardQrValidation {
  const _$ClubCardQrValidationImpl({
    required this.valid,
    required this.reason,
    this.cardId,
    this.cardNumber,
    this.clientId,
    this.clientName,
    this.status,
    this.expiresAt,
  });

  factory _$ClubCardQrValidationImpl.fromJson(Map<String, dynamic> json) =>
      _$$ClubCardQrValidationImplFromJson(json);

  @override
  final bool valid;
  @override
  final String reason;
  @override
  final String? cardId;
  @override
  final String? cardNumber;
  @override
  final String? clientId;
  @override
  final String? clientName;
  @override
  final int? status;
  @override
  final DateTime? expiresAt;

  @override
  String toString() {
    return 'ClubCardQrValidation(valid: $valid, reason: $reason, cardId: $cardId, cardNumber: $cardNumber, clientId: $clientId, clientName: $clientName, status: $status, expiresAt: $expiresAt)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$ClubCardQrValidationImpl &&
            (identical(other.valid, valid) || other.valid == valid) &&
            (identical(other.reason, reason) || other.reason == reason) &&
            (identical(other.cardId, cardId) || other.cardId == cardId) &&
            (identical(other.cardNumber, cardNumber) ||
                other.cardNumber == cardNumber) &&
            (identical(other.clientId, clientId) ||
                other.clientId == clientId) &&
            (identical(other.clientName, clientName) ||
                other.clientName == clientName) &&
            (identical(other.status, status) || other.status == status) &&
            (identical(other.expiresAt, expiresAt) ||
                other.expiresAt == expiresAt));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    valid,
    reason,
    cardId,
    cardNumber,
    clientId,
    clientName,
    status,
    expiresAt,
  );

  /// Create a copy of ClubCardQrValidation
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$ClubCardQrValidationImplCopyWith<_$ClubCardQrValidationImpl>
  get copyWith =>
      __$$ClubCardQrValidationImplCopyWithImpl<_$ClubCardQrValidationImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$ClubCardQrValidationImplToJson(this);
  }
}

abstract class _ClubCardQrValidation implements ClubCardQrValidation {
  const factory _ClubCardQrValidation({
    required final bool valid,
    required final String reason,
    final String? cardId,
    final String? cardNumber,
    final String? clientId,
    final String? clientName,
    final int? status,
    final DateTime? expiresAt,
  }) = _$ClubCardQrValidationImpl;

  factory _ClubCardQrValidation.fromJson(Map<String, dynamic> json) =
      _$ClubCardQrValidationImpl.fromJson;

  @override
  bool get valid;
  @override
  String get reason;
  @override
  String? get cardId;
  @override
  String? get cardNumber;
  @override
  String? get clientId;
  @override
  String? get clientName;
  @override
  int? get status;
  @override
  DateTime? get expiresAt;

  /// Create a copy of ClubCardQrValidation
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$ClubCardQrValidationImplCopyWith<_$ClubCardQrValidationImpl>
  get copyWith => throw _privateConstructorUsedError;
}
