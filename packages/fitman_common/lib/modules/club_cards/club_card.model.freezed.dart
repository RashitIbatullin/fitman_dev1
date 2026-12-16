// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'club_card.model.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

ClientClubCardServiceBalance _$ClientClubCardServiceBalanceFromJson(
  Map<String, dynamic> json,
) {
  return _ClientClubCardServiceBalance.fromJson(json);
}

/// @nodoc
mixin _$ClientClubCardServiceBalance {
  String get serviceId => throw _privateConstructorUsedError;
  String get serviceName => throw _privateConstructorUsedError;
  String? get serviceTypeCode => throw _privateConstructorUsedError;
  String? get serviceTypeTitle => throw _privateConstructorUsedError;
  int get usageLimitMode => throw _privateConstructorUsedError;
  int? get visitLimit => throw _privateConstructorUsedError;
  int get usedCount => throw _privateConstructorUsedError;
  int? get remainingVisits => throw _privateConstructorUsedError;

  /// Serializes this ClientClubCardServiceBalance to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of ClientClubCardServiceBalance
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $ClientClubCardServiceBalanceCopyWith<ClientClubCardServiceBalance>
  get copyWith => throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $ClientClubCardServiceBalanceCopyWith<$Res> {
  factory $ClientClubCardServiceBalanceCopyWith(
    ClientClubCardServiceBalance value,
    $Res Function(ClientClubCardServiceBalance) then,
  ) =
      _$ClientClubCardServiceBalanceCopyWithImpl<
        $Res,
        ClientClubCardServiceBalance
      >;
  @useResult
  $Res call({
    String serviceId,
    String serviceName,
    String? serviceTypeCode,
    String? serviceTypeTitle,
    int usageLimitMode,
    int? visitLimit,
    int usedCount,
    int? remainingVisits,
  });
}

/// @nodoc
class _$ClientClubCardServiceBalanceCopyWithImpl<
  $Res,
  $Val extends ClientClubCardServiceBalance
>
    implements $ClientClubCardServiceBalanceCopyWith<$Res> {
  _$ClientClubCardServiceBalanceCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of ClientClubCardServiceBalance
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? serviceId = null,
    Object? serviceName = null,
    Object? serviceTypeCode = freezed,
    Object? serviceTypeTitle = freezed,
    Object? usageLimitMode = null,
    Object? visitLimit = freezed,
    Object? usedCount = null,
    Object? remainingVisits = freezed,
  }) {
    return _then(
      _value.copyWith(
            serviceId: null == serviceId
                ? _value.serviceId
                : serviceId // ignore: cast_nullable_to_non_nullable
                      as String,
            serviceName: null == serviceName
                ? _value.serviceName
                : serviceName // ignore: cast_nullable_to_non_nullable
                      as String,
            serviceTypeCode: freezed == serviceTypeCode
                ? _value.serviceTypeCode
                : serviceTypeCode // ignore: cast_nullable_to_non_nullable
                      as String?,
            serviceTypeTitle: freezed == serviceTypeTitle
                ? _value.serviceTypeTitle
                : serviceTypeTitle // ignore: cast_nullable_to_non_nullable
                      as String?,
            usageLimitMode: null == usageLimitMode
                ? _value.usageLimitMode
                : usageLimitMode // ignore: cast_nullable_to_non_nullable
                      as int,
            visitLimit: freezed == visitLimit
                ? _value.visitLimit
                : visitLimit // ignore: cast_nullable_to_non_nullable
                      as int?,
            usedCount: null == usedCount
                ? _value.usedCount
                : usedCount // ignore: cast_nullable_to_non_nullable
                      as int,
            remainingVisits: freezed == remainingVisits
                ? _value.remainingVisits
                : remainingVisits // ignore: cast_nullable_to_non_nullable
                      as int?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$ClientClubCardServiceBalanceImplCopyWith<$Res>
    implements $ClientClubCardServiceBalanceCopyWith<$Res> {
  factory _$$ClientClubCardServiceBalanceImplCopyWith(
    _$ClientClubCardServiceBalanceImpl value,
    $Res Function(_$ClientClubCardServiceBalanceImpl) then,
  ) = __$$ClientClubCardServiceBalanceImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String serviceId,
    String serviceName,
    String? serviceTypeCode,
    String? serviceTypeTitle,
    int usageLimitMode,
    int? visitLimit,
    int usedCount,
    int? remainingVisits,
  });
}

/// @nodoc
class __$$ClientClubCardServiceBalanceImplCopyWithImpl<$Res>
    extends
        _$ClientClubCardServiceBalanceCopyWithImpl<
          $Res,
          _$ClientClubCardServiceBalanceImpl
        >
    implements _$$ClientClubCardServiceBalanceImplCopyWith<$Res> {
  __$$ClientClubCardServiceBalanceImplCopyWithImpl(
    _$ClientClubCardServiceBalanceImpl _value,
    $Res Function(_$ClientClubCardServiceBalanceImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of ClientClubCardServiceBalance
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? serviceId = null,
    Object? serviceName = null,
    Object? serviceTypeCode = freezed,
    Object? serviceTypeTitle = freezed,
    Object? usageLimitMode = null,
    Object? visitLimit = freezed,
    Object? usedCount = null,
    Object? remainingVisits = freezed,
  }) {
    return _then(
      _$ClientClubCardServiceBalanceImpl(
        serviceId: null == serviceId
            ? _value.serviceId
            : serviceId // ignore: cast_nullable_to_non_nullable
                  as String,
        serviceName: null == serviceName
            ? _value.serviceName
            : serviceName // ignore: cast_nullable_to_non_nullable
                  as String,
        serviceTypeCode: freezed == serviceTypeCode
            ? _value.serviceTypeCode
            : serviceTypeCode // ignore: cast_nullable_to_non_nullable
                  as String?,
        serviceTypeTitle: freezed == serviceTypeTitle
            ? _value.serviceTypeTitle
            : serviceTypeTitle // ignore: cast_nullable_to_non_nullable
                  as String?,
        usageLimitMode: null == usageLimitMode
            ? _value.usageLimitMode
            : usageLimitMode // ignore: cast_nullable_to_non_nullable
                  as int,
        visitLimit: freezed == visitLimit
            ? _value.visitLimit
            : visitLimit // ignore: cast_nullable_to_non_nullable
                  as int?,
        usedCount: null == usedCount
            ? _value.usedCount
            : usedCount // ignore: cast_nullable_to_non_nullable
                  as int,
        remainingVisits: freezed == remainingVisits
            ? _value.remainingVisits
            : remainingVisits // ignore: cast_nullable_to_non_nullable
                  as int?,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$ClientClubCardServiceBalanceImpl
    implements _ClientClubCardServiceBalance {
  const _$ClientClubCardServiceBalanceImpl({
    required this.serviceId,
    required this.serviceName,
    this.serviceTypeCode,
    this.serviceTypeTitle,
    required this.usageLimitMode,
    this.visitLimit,
    required this.usedCount,
    this.remainingVisits,
  });

  factory _$ClientClubCardServiceBalanceImpl.fromJson(
    Map<String, dynamic> json,
  ) => _$$ClientClubCardServiceBalanceImplFromJson(json);

  @override
  final String serviceId;
  @override
  final String serviceName;
  @override
  final String? serviceTypeCode;
  @override
  final String? serviceTypeTitle;
  @override
  final int usageLimitMode;
  @override
  final int? visitLimit;
  @override
  final int usedCount;
  @override
  final int? remainingVisits;

  @override
  String toString() {
    return 'ClientClubCardServiceBalance(serviceId: $serviceId, serviceName: $serviceName, serviceTypeCode: $serviceTypeCode, serviceTypeTitle: $serviceTypeTitle, usageLimitMode: $usageLimitMode, visitLimit: $visitLimit, usedCount: $usedCount, remainingVisits: $remainingVisits)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$ClientClubCardServiceBalanceImpl &&
            (identical(other.serviceId, serviceId) ||
                other.serviceId == serviceId) &&
            (identical(other.serviceName, serviceName) ||
                other.serviceName == serviceName) &&
            (identical(other.serviceTypeCode, serviceTypeCode) ||
                other.serviceTypeCode == serviceTypeCode) &&
            (identical(other.serviceTypeTitle, serviceTypeTitle) ||
                other.serviceTypeTitle == serviceTypeTitle) &&
            (identical(other.usageLimitMode, usageLimitMode) ||
                other.usageLimitMode == usageLimitMode) &&
            (identical(other.visitLimit, visitLimit) ||
                other.visitLimit == visitLimit) &&
            (identical(other.usedCount, usedCount) ||
                other.usedCount == usedCount) &&
            (identical(other.remainingVisits, remainingVisits) ||
                other.remainingVisits == remainingVisits));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    serviceId,
    serviceName,
    serviceTypeCode,
    serviceTypeTitle,
    usageLimitMode,
    visitLimit,
    usedCount,
    remainingVisits,
  );

  /// Create a copy of ClientClubCardServiceBalance
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$ClientClubCardServiceBalanceImplCopyWith<
    _$ClientClubCardServiceBalanceImpl
  >
  get copyWith =>
      __$$ClientClubCardServiceBalanceImplCopyWithImpl<
        _$ClientClubCardServiceBalanceImpl
      >(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$ClientClubCardServiceBalanceImplToJson(this);
  }
}

abstract class _ClientClubCardServiceBalance
    implements ClientClubCardServiceBalance {
  const factory _ClientClubCardServiceBalance({
    required final String serviceId,
    required final String serviceName,
    final String? serviceTypeCode,
    final String? serviceTypeTitle,
    required final int usageLimitMode,
    final int? visitLimit,
    required final int usedCount,
    final int? remainingVisits,
  }) = _$ClientClubCardServiceBalanceImpl;

  factory _ClientClubCardServiceBalance.fromJson(Map<String, dynamic> json) =
      _$ClientClubCardServiceBalanceImpl.fromJson;

  @override
  String get serviceId;
  @override
  String get serviceName;
  @override
  String? get serviceTypeCode;
  @override
  String? get serviceTypeTitle;
  @override
  int get usageLimitMode;
  @override
  int? get visitLimit;
  @override
  int get usedCount;
  @override
  int? get remainingVisits;

  /// Create a copy of ClientClubCardServiceBalance
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$ClientClubCardServiceBalanceImplCopyWith<
    _$ClientClubCardServiceBalanceImpl
  >
  get copyWith => throw _privateConstructorUsedError;
}

ClientClubCardFreeze _$ClientClubCardFreezeFromJson(Map<String, dynamic> json) {
  return _ClientClubCardFreeze.fromJson(json);
}

/// @nodoc
mixin _$ClientClubCardFreeze {
  String get id => throw _privateConstructorUsedError;
  DateTime get startsAt => throw _privateConstructorUsedError;
  DateTime get endsAt => throw _privateConstructorUsedError;
  DateTime? get actualEndsAt => throw _privateConstructorUsedError;
  int get days => throw _privateConstructorUsedError;
  String? get reason => throw _privateConstructorUsedError;
  int get status => throw _privateConstructorUsedError;

  /// Serializes this ClientClubCardFreeze to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of ClientClubCardFreeze
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $ClientClubCardFreezeCopyWith<ClientClubCardFreeze> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $ClientClubCardFreezeCopyWith<$Res> {
  factory $ClientClubCardFreezeCopyWith(
    ClientClubCardFreeze value,
    $Res Function(ClientClubCardFreeze) then,
  ) = _$ClientClubCardFreezeCopyWithImpl<$Res, ClientClubCardFreeze>;
  @useResult
  $Res call({
    String id,
    DateTime startsAt,
    DateTime endsAt,
    DateTime? actualEndsAt,
    int days,
    String? reason,
    int status,
  });
}

/// @nodoc
class _$ClientClubCardFreezeCopyWithImpl<
  $Res,
  $Val extends ClientClubCardFreeze
>
    implements $ClientClubCardFreezeCopyWith<$Res> {
  _$ClientClubCardFreezeCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of ClientClubCardFreeze
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? startsAt = null,
    Object? endsAt = null,
    Object? actualEndsAt = freezed,
    Object? days = null,
    Object? reason = freezed,
    Object? status = null,
  }) {
    return _then(
      _value.copyWith(
            id: null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                      as String,
            startsAt: null == startsAt
                ? _value.startsAt
                : startsAt // ignore: cast_nullable_to_non_nullable
                      as DateTime,
            endsAt: null == endsAt
                ? _value.endsAt
                : endsAt // ignore: cast_nullable_to_non_nullable
                      as DateTime,
            actualEndsAt: freezed == actualEndsAt
                ? _value.actualEndsAt
                : actualEndsAt // ignore: cast_nullable_to_non_nullable
                      as DateTime?,
            days: null == days
                ? _value.days
                : days // ignore: cast_nullable_to_non_nullable
                      as int,
            reason: freezed == reason
                ? _value.reason
                : reason // ignore: cast_nullable_to_non_nullable
                      as String?,
            status: null == status
                ? _value.status
                : status // ignore: cast_nullable_to_non_nullable
                      as int,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$ClientClubCardFreezeImplCopyWith<$Res>
    implements $ClientClubCardFreezeCopyWith<$Res> {
  factory _$$ClientClubCardFreezeImplCopyWith(
    _$ClientClubCardFreezeImpl value,
    $Res Function(_$ClientClubCardFreezeImpl) then,
  ) = __$$ClientClubCardFreezeImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    DateTime startsAt,
    DateTime endsAt,
    DateTime? actualEndsAt,
    int days,
    String? reason,
    int status,
  });
}

/// @nodoc
class __$$ClientClubCardFreezeImplCopyWithImpl<$Res>
    extends _$ClientClubCardFreezeCopyWithImpl<$Res, _$ClientClubCardFreezeImpl>
    implements _$$ClientClubCardFreezeImplCopyWith<$Res> {
  __$$ClientClubCardFreezeImplCopyWithImpl(
    _$ClientClubCardFreezeImpl _value,
    $Res Function(_$ClientClubCardFreezeImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of ClientClubCardFreeze
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? startsAt = null,
    Object? endsAt = null,
    Object? actualEndsAt = freezed,
    Object? days = null,
    Object? reason = freezed,
    Object? status = null,
  }) {
    return _then(
      _$ClientClubCardFreezeImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        startsAt: null == startsAt
            ? _value.startsAt
            : startsAt // ignore: cast_nullable_to_non_nullable
                  as DateTime,
        endsAt: null == endsAt
            ? _value.endsAt
            : endsAt // ignore: cast_nullable_to_non_nullable
                  as DateTime,
        actualEndsAt: freezed == actualEndsAt
            ? _value.actualEndsAt
            : actualEndsAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        days: null == days
            ? _value.days
            : days // ignore: cast_nullable_to_non_nullable
                  as int,
        reason: freezed == reason
            ? _value.reason
            : reason // ignore: cast_nullable_to_non_nullable
                  as String?,
        status: null == status
            ? _value.status
            : status // ignore: cast_nullable_to_non_nullable
                  as int,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$ClientClubCardFreezeImpl implements _ClientClubCardFreeze {
  const _$ClientClubCardFreezeImpl({
    required this.id,
    required this.startsAt,
    required this.endsAt,
    this.actualEndsAt,
    required this.days,
    this.reason,
    required this.status,
  });

  factory _$ClientClubCardFreezeImpl.fromJson(Map<String, dynamic> json) =>
      _$$ClientClubCardFreezeImplFromJson(json);

  @override
  final String id;
  @override
  final DateTime startsAt;
  @override
  final DateTime endsAt;
  @override
  final DateTime? actualEndsAt;
  @override
  final int days;
  @override
  final String? reason;
  @override
  final int status;

  @override
  String toString() {
    return 'ClientClubCardFreeze(id: $id, startsAt: $startsAt, endsAt: $endsAt, actualEndsAt: $actualEndsAt, days: $days, reason: $reason, status: $status)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$ClientClubCardFreezeImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.startsAt, startsAt) ||
                other.startsAt == startsAt) &&
            (identical(other.endsAt, endsAt) || other.endsAt == endsAt) &&
            (identical(other.actualEndsAt, actualEndsAt) ||
                other.actualEndsAt == actualEndsAt) &&
            (identical(other.days, days) || other.days == days) &&
            (identical(other.reason, reason) || other.reason == reason) &&
            (identical(other.status, status) || other.status == status));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    id,
    startsAt,
    endsAt,
    actualEndsAt,
    days,
    reason,
    status,
  );

  /// Create a copy of ClientClubCardFreeze
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$ClientClubCardFreezeImplCopyWith<_$ClientClubCardFreezeImpl>
  get copyWith =>
      __$$ClientClubCardFreezeImplCopyWithImpl<_$ClientClubCardFreezeImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$ClientClubCardFreezeImplToJson(this);
  }
}

abstract class _ClientClubCardFreeze implements ClientClubCardFreeze {
  const factory _ClientClubCardFreeze({
    required final String id,
    required final DateTime startsAt,
    required final DateTime endsAt,
    final DateTime? actualEndsAt,
    required final int days,
    final String? reason,
    required final int status,
  }) = _$ClientClubCardFreezeImpl;

  factory _ClientClubCardFreeze.fromJson(Map<String, dynamic> json) =
      _$ClientClubCardFreezeImpl.fromJson;

  @override
  String get id;
  @override
  DateTime get startsAt;
  @override
  DateTime get endsAt;
  @override
  DateTime? get actualEndsAt;
  @override
  int get days;
  @override
  String? get reason;
  @override
  int get status;

  /// Create a copy of ClientClubCardFreeze
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$ClientClubCardFreezeImplCopyWith<_$ClientClubCardFreezeImpl>
  get copyWith => throw _privateConstructorUsedError;
}

ClientClubCardOperation _$ClientClubCardOperationFromJson(
  Map<String, dynamic> json,
) {
  return _ClientClubCardOperation.fromJson(json);
}

/// @nodoc
mixin _$ClientClubCardOperation {
  String get id => throw _privateConstructorUsedError;
  int get kind => throw _privateConstructorUsedError;
  String? get serviceId => throw _privateConstructorUsedError;
  String? get serviceName => throw _privateConstructorUsedError;
  int get quantity => throw _privateConstructorUsedError;
  int? get days => throw _privateConstructorUsedError;
  double? get amount => throw _privateConstructorUsedError;
  int? get paymentSource => throw _privateConstructorUsedError;
  String? get reason => throw _privateConstructorUsedError;
  DateTime get occurredAt => throw _privateConstructorUsedError;
  String? get createdBy => throw _privateConstructorUsedError;
  String? get createdByName => throw _privateConstructorUsedError;

  /// Serializes this ClientClubCardOperation to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of ClientClubCardOperation
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $ClientClubCardOperationCopyWith<ClientClubCardOperation> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $ClientClubCardOperationCopyWith<$Res> {
  factory $ClientClubCardOperationCopyWith(
    ClientClubCardOperation value,
    $Res Function(ClientClubCardOperation) then,
  ) = _$ClientClubCardOperationCopyWithImpl<$Res, ClientClubCardOperation>;
  @useResult
  $Res call({
    String id,
    int kind,
    String? serviceId,
    String? serviceName,
    int quantity,
    int? days,
    double? amount,
    int? paymentSource,
    String? reason,
    DateTime occurredAt,
    String? createdBy,
    String? createdByName,
  });
}

/// @nodoc
class _$ClientClubCardOperationCopyWithImpl<
  $Res,
  $Val extends ClientClubCardOperation
>
    implements $ClientClubCardOperationCopyWith<$Res> {
  _$ClientClubCardOperationCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of ClientClubCardOperation
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? kind = null,
    Object? serviceId = freezed,
    Object? serviceName = freezed,
    Object? quantity = null,
    Object? days = freezed,
    Object? amount = freezed,
    Object? paymentSource = freezed,
    Object? reason = freezed,
    Object? occurredAt = null,
    Object? createdBy = freezed,
    Object? createdByName = freezed,
  }) {
    return _then(
      _value.copyWith(
            id: null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                      as String,
            kind: null == kind
                ? _value.kind
                : kind // ignore: cast_nullable_to_non_nullable
                      as int,
            serviceId: freezed == serviceId
                ? _value.serviceId
                : serviceId // ignore: cast_nullable_to_non_nullable
                      as String?,
            serviceName: freezed == serviceName
                ? _value.serviceName
                : serviceName // ignore: cast_nullable_to_non_nullable
                      as String?,
            quantity: null == quantity
                ? _value.quantity
                : quantity // ignore: cast_nullable_to_non_nullable
                      as int,
            days: freezed == days
                ? _value.days
                : days // ignore: cast_nullable_to_non_nullable
                      as int?,
            amount: freezed == amount
                ? _value.amount
                : amount // ignore: cast_nullable_to_non_nullable
                      as double?,
            paymentSource: freezed == paymentSource
                ? _value.paymentSource
                : paymentSource // ignore: cast_nullable_to_non_nullable
                      as int?,
            reason: freezed == reason
                ? _value.reason
                : reason // ignore: cast_nullable_to_non_nullable
                      as String?,
            occurredAt: null == occurredAt
                ? _value.occurredAt
                : occurredAt // ignore: cast_nullable_to_non_nullable
                      as DateTime,
            createdBy: freezed == createdBy
                ? _value.createdBy
                : createdBy // ignore: cast_nullable_to_non_nullable
                      as String?,
            createdByName: freezed == createdByName
                ? _value.createdByName
                : createdByName // ignore: cast_nullable_to_non_nullable
                      as String?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$ClientClubCardOperationImplCopyWith<$Res>
    implements $ClientClubCardOperationCopyWith<$Res> {
  factory _$$ClientClubCardOperationImplCopyWith(
    _$ClientClubCardOperationImpl value,
    $Res Function(_$ClientClubCardOperationImpl) then,
  ) = __$$ClientClubCardOperationImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    int kind,
    String? serviceId,
    String? serviceName,
    int quantity,
    int? days,
    double? amount,
    int? paymentSource,
    String? reason,
    DateTime occurredAt,
    String? createdBy,
    String? createdByName,
  });
}

/// @nodoc
class __$$ClientClubCardOperationImplCopyWithImpl<$Res>
    extends
        _$ClientClubCardOperationCopyWithImpl<
          $Res,
          _$ClientClubCardOperationImpl
        >
    implements _$$ClientClubCardOperationImplCopyWith<$Res> {
  __$$ClientClubCardOperationImplCopyWithImpl(
    _$ClientClubCardOperationImpl _value,
    $Res Function(_$ClientClubCardOperationImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of ClientClubCardOperation
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? kind = null,
    Object? serviceId = freezed,
    Object? serviceName = freezed,
    Object? quantity = null,
    Object? days = freezed,
    Object? amount = freezed,
    Object? paymentSource = freezed,
    Object? reason = freezed,
    Object? occurredAt = null,
    Object? createdBy = freezed,
    Object? createdByName = freezed,
  }) {
    return _then(
      _$ClientClubCardOperationImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        kind: null == kind
            ? _value.kind
            : kind // ignore: cast_nullable_to_non_nullable
                  as int,
        serviceId: freezed == serviceId
            ? _value.serviceId
            : serviceId // ignore: cast_nullable_to_non_nullable
                  as String?,
        serviceName: freezed == serviceName
            ? _value.serviceName
            : serviceName // ignore: cast_nullable_to_non_nullable
                  as String?,
        quantity: null == quantity
            ? _value.quantity
            : quantity // ignore: cast_nullable_to_non_nullable
                  as int,
        days: freezed == days
            ? _value.days
            : days // ignore: cast_nullable_to_non_nullable
                  as int?,
        amount: freezed == amount
            ? _value.amount
            : amount // ignore: cast_nullable_to_non_nullable
                  as double?,
        paymentSource: freezed == paymentSource
            ? _value.paymentSource
            : paymentSource // ignore: cast_nullable_to_non_nullable
                  as int?,
        reason: freezed == reason
            ? _value.reason
            : reason // ignore: cast_nullable_to_non_nullable
                  as String?,
        occurredAt: null == occurredAt
            ? _value.occurredAt
            : occurredAt // ignore: cast_nullable_to_non_nullable
                  as DateTime,
        createdBy: freezed == createdBy
            ? _value.createdBy
            : createdBy // ignore: cast_nullable_to_non_nullable
                  as String?,
        createdByName: freezed == createdByName
            ? _value.createdByName
            : createdByName // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$ClientClubCardOperationImpl implements _ClientClubCardOperation {
  const _$ClientClubCardOperationImpl({
    required this.id,
    required this.kind,
    this.serviceId,
    this.serviceName,
    required this.quantity,
    this.days,
    this.amount,
    this.paymentSource,
    this.reason,
    required this.occurredAt,
    this.createdBy,
    this.createdByName,
  });

  factory _$ClientClubCardOperationImpl.fromJson(Map<String, dynamic> json) =>
      _$$ClientClubCardOperationImplFromJson(json);

  @override
  final String id;
  @override
  final int kind;
  @override
  final String? serviceId;
  @override
  final String? serviceName;
  @override
  final int quantity;
  @override
  final int? days;
  @override
  final double? amount;
  @override
  final int? paymentSource;
  @override
  final String? reason;
  @override
  final DateTime occurredAt;
  @override
  final String? createdBy;
  @override
  final String? createdByName;

  @override
  String toString() {
    return 'ClientClubCardOperation(id: $id, kind: $kind, serviceId: $serviceId, serviceName: $serviceName, quantity: $quantity, days: $days, amount: $amount, paymentSource: $paymentSource, reason: $reason, occurredAt: $occurredAt, createdBy: $createdBy, createdByName: $createdByName)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$ClientClubCardOperationImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.kind, kind) || other.kind == kind) &&
            (identical(other.serviceId, serviceId) ||
                other.serviceId == serviceId) &&
            (identical(other.serviceName, serviceName) ||
                other.serviceName == serviceName) &&
            (identical(other.quantity, quantity) ||
                other.quantity == quantity) &&
            (identical(other.days, days) || other.days == days) &&
            (identical(other.amount, amount) || other.amount == amount) &&
            (identical(other.paymentSource, paymentSource) ||
                other.paymentSource == paymentSource) &&
            (identical(other.reason, reason) || other.reason == reason) &&
            (identical(other.occurredAt, occurredAt) ||
                other.occurredAt == occurredAt) &&
            (identical(other.createdBy, createdBy) ||
                other.createdBy == createdBy) &&
            (identical(other.createdByName, createdByName) ||
                other.createdByName == createdByName));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    id,
    kind,
    serviceId,
    serviceName,
    quantity,
    days,
    amount,
    paymentSource,
    reason,
    occurredAt,
    createdBy,
    createdByName,
  );

  /// Create a copy of ClientClubCardOperation
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$ClientClubCardOperationImplCopyWith<_$ClientClubCardOperationImpl>
  get copyWith =>
      __$$ClientClubCardOperationImplCopyWithImpl<
        _$ClientClubCardOperationImpl
      >(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$ClientClubCardOperationImplToJson(this);
  }
}

abstract class _ClientClubCardOperation implements ClientClubCardOperation {
  const factory _ClientClubCardOperation({
    required final String id,
    required final int kind,
    final String? serviceId,
    final String? serviceName,
    required final int quantity,
    final int? days,
    final double? amount,
    final int? paymentSource,
    final String? reason,
    required final DateTime occurredAt,
    final String? createdBy,
    final String? createdByName,
  }) = _$ClientClubCardOperationImpl;

  factory _ClientClubCardOperation.fromJson(Map<String, dynamic> json) =
      _$ClientClubCardOperationImpl.fromJson;

  @override
  String get id;
  @override
  int get kind;
  @override
  String? get serviceId;
  @override
  String? get serviceName;
  @override
  int get quantity;
  @override
  int? get days;
  @override
  double? get amount;
  @override
  int? get paymentSource;
  @override
  String? get reason;
  @override
  DateTime get occurredAt;
  @override
  String? get createdBy;
  @override
  String? get createdByName;

  /// Create a copy of ClientClubCardOperation
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$ClientClubCardOperationImplCopyWith<_$ClientClubCardOperationImpl>
  get copyWith => throw _privateConstructorUsedError;
}

ClientClubCard _$ClientClubCardFromJson(Map<String, dynamic> json) {
  return _ClientClubCard.fromJson(json);
}

/// @nodoc
mixin _$ClientClubCard {
  String get id => throw _privateConstructorUsedError;
  String get clientId => throw _privateConstructorUsedError;
  String get clientName => throw _privateConstructorUsedError;
  String get tariffId => throw _privateConstructorUsedError;
  String get tariffName => throw _privateConstructorUsedError;
  String get cardNumber => throw _privateConstructorUsedError;
  int get status => throw _privateConstructorUsedError;
  DateTime get purchaseDate => throw _privateConstructorUsedError;
  DateTime? get activationDate => throw _privateConstructorUsedError;
  DateTime? get expiresAt => throw _privateConstructorUsedError;
  double get price => throw _privateConstructorUsedError;
  int get paymentStatus => throw _privateConstructorUsedError;
  int? get paymentSource => throw _privateConstructorUsedError;
  int get visitLimitMode => throw _privateConstructorUsedError;
  int? get visitLimit => throw _privateConstructorUsedError;
  int? get remainingVisits => throw _privateConstructorUsedError;
  bool get freezeAllowed => throw _privateConstructorUsedError;
  int get freezeMinDays => throw _privateConstructorUsedError;
  int get freezeMaxDays => throw _privateConstructorUsedError;
  int get validityDays => throw _privateConstructorUsedError;
  String? get blockedReason => throw _privateConstructorUsedError;
  DateTime? get blockedAt => throw _privateConstructorUsedError;
  String? get closedReason => throw _privateConstructorUsedError;
  DateTime? get closedAt => throw _privateConstructorUsedError;
  DateTime? get archivedAt => throw _privateConstructorUsedError;
  String? get archivedBy => throw _privateConstructorUsedError;
  String? get archivedReason => throw _privateConstructorUsedError;
  List<ClientClubCardServiceBalance> get services =>
      throw _privateConstructorUsedError;
  List<ClubCardAccessWindow> get schedules =>
      throw _privateConstructorUsedError;
  ClientClubCardFreeze? get activeFreeze => throw _privateConstructorUsedError;
  List<ClientClubCardOperation> get operations =>
      throw _privateConstructorUsedError;
  bool get accessAllowed => throw _privateConstructorUsedError;
  String get accessReason => throw _privateConstructorUsedError;
  DateTime? get createdAt => throw _privateConstructorUsedError;
  DateTime? get updatedAt => throw _privateConstructorUsedError;

  /// Serializes this ClientClubCard to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of ClientClubCard
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $ClientClubCardCopyWith<ClientClubCard> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $ClientClubCardCopyWith<$Res> {
  factory $ClientClubCardCopyWith(
    ClientClubCard value,
    $Res Function(ClientClubCard) then,
  ) = _$ClientClubCardCopyWithImpl<$Res, ClientClubCard>;
  @useResult
  $Res call({
    String id,
    String clientId,
    String clientName,
    String tariffId,
    String tariffName,
    String cardNumber,
    int status,
    DateTime purchaseDate,
    DateTime? activationDate,
    DateTime? expiresAt,
    double price,
    int paymentStatus,
    int? paymentSource,
    int visitLimitMode,
    int? visitLimit,
    int? remainingVisits,
    bool freezeAllowed,
    int freezeMinDays,
    int freezeMaxDays,
    int validityDays,
    String? blockedReason,
    DateTime? blockedAt,
    String? closedReason,
    DateTime? closedAt,
    DateTime? archivedAt,
    String? archivedBy,
    String? archivedReason,
    List<ClientClubCardServiceBalance> services,
    List<ClubCardAccessWindow> schedules,
    ClientClubCardFreeze? activeFreeze,
    List<ClientClubCardOperation> operations,
    bool accessAllowed,
    String accessReason,
    DateTime? createdAt,
    DateTime? updatedAt,
  });

  $ClientClubCardFreezeCopyWith<$Res>? get activeFreeze;
}

/// @nodoc
class _$ClientClubCardCopyWithImpl<$Res, $Val extends ClientClubCard>
    implements $ClientClubCardCopyWith<$Res> {
  _$ClientClubCardCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of ClientClubCard
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? clientId = null,
    Object? clientName = null,
    Object? tariffId = null,
    Object? tariffName = null,
    Object? cardNumber = null,
    Object? status = null,
    Object? purchaseDate = null,
    Object? activationDate = freezed,
    Object? expiresAt = freezed,
    Object? price = null,
    Object? paymentStatus = null,
    Object? paymentSource = freezed,
    Object? visitLimitMode = null,
    Object? visitLimit = freezed,
    Object? remainingVisits = freezed,
    Object? freezeAllowed = null,
    Object? freezeMinDays = null,
    Object? freezeMaxDays = null,
    Object? validityDays = null,
    Object? blockedReason = freezed,
    Object? blockedAt = freezed,
    Object? closedReason = freezed,
    Object? closedAt = freezed,
    Object? archivedAt = freezed,
    Object? archivedBy = freezed,
    Object? archivedReason = freezed,
    Object? services = null,
    Object? schedules = null,
    Object? activeFreeze = freezed,
    Object? operations = null,
    Object? accessAllowed = null,
    Object? accessReason = null,
    Object? createdAt = freezed,
    Object? updatedAt = freezed,
  }) {
    return _then(
      _value.copyWith(
            id: null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                      as String,
            clientId: null == clientId
                ? _value.clientId
                : clientId // ignore: cast_nullable_to_non_nullable
                      as String,
            clientName: null == clientName
                ? _value.clientName
                : clientName // ignore: cast_nullable_to_non_nullable
                      as String,
            tariffId: null == tariffId
                ? _value.tariffId
                : tariffId // ignore: cast_nullable_to_non_nullable
                      as String,
            tariffName: null == tariffName
                ? _value.tariffName
                : tariffName // ignore: cast_nullable_to_non_nullable
                      as String,
            cardNumber: null == cardNumber
                ? _value.cardNumber
                : cardNumber // ignore: cast_nullable_to_non_nullable
                      as String,
            status: null == status
                ? _value.status
                : status // ignore: cast_nullable_to_non_nullable
                      as int,
            purchaseDate: null == purchaseDate
                ? _value.purchaseDate
                : purchaseDate // ignore: cast_nullable_to_non_nullable
                      as DateTime,
            activationDate: freezed == activationDate
                ? _value.activationDate
                : activationDate // ignore: cast_nullable_to_non_nullable
                      as DateTime?,
            expiresAt: freezed == expiresAt
                ? _value.expiresAt
                : expiresAt // ignore: cast_nullable_to_non_nullable
                      as DateTime?,
            price: null == price
                ? _value.price
                : price // ignore: cast_nullable_to_non_nullable
                      as double,
            paymentStatus: null == paymentStatus
                ? _value.paymentStatus
                : paymentStatus // ignore: cast_nullable_to_non_nullable
                      as int,
            paymentSource: freezed == paymentSource
                ? _value.paymentSource
                : paymentSource // ignore: cast_nullable_to_non_nullable
                      as int?,
            visitLimitMode: null == visitLimitMode
                ? _value.visitLimitMode
                : visitLimitMode // ignore: cast_nullable_to_non_nullable
                      as int,
            visitLimit: freezed == visitLimit
                ? _value.visitLimit
                : visitLimit // ignore: cast_nullable_to_non_nullable
                      as int?,
            remainingVisits: freezed == remainingVisits
                ? _value.remainingVisits
                : remainingVisits // ignore: cast_nullable_to_non_nullable
                      as int?,
            freezeAllowed: null == freezeAllowed
                ? _value.freezeAllowed
                : freezeAllowed // ignore: cast_nullable_to_non_nullable
                      as bool,
            freezeMinDays: null == freezeMinDays
                ? _value.freezeMinDays
                : freezeMinDays // ignore: cast_nullable_to_non_nullable
                      as int,
            freezeMaxDays: null == freezeMaxDays
                ? _value.freezeMaxDays
                : freezeMaxDays // ignore: cast_nullable_to_non_nullable
                      as int,
            validityDays: null == validityDays
                ? _value.validityDays
                : validityDays // ignore: cast_nullable_to_non_nullable
                      as int,
            blockedReason: freezed == blockedReason
                ? _value.blockedReason
                : blockedReason // ignore: cast_nullable_to_non_nullable
                      as String?,
            blockedAt: freezed == blockedAt
                ? _value.blockedAt
                : blockedAt // ignore: cast_nullable_to_non_nullable
                      as DateTime?,
            closedReason: freezed == closedReason
                ? _value.closedReason
                : closedReason // ignore: cast_nullable_to_non_nullable
                      as String?,
            closedAt: freezed == closedAt
                ? _value.closedAt
                : closedAt // ignore: cast_nullable_to_non_nullable
                      as DateTime?,
            archivedAt: freezed == archivedAt
                ? _value.archivedAt
                : archivedAt // ignore: cast_nullable_to_non_nullable
                      as DateTime?,
            archivedBy: freezed == archivedBy
                ? _value.archivedBy
                : archivedBy // ignore: cast_nullable_to_non_nullable
                      as String?,
            archivedReason: freezed == archivedReason
                ? _value.archivedReason
                : archivedReason // ignore: cast_nullable_to_non_nullable
                      as String?,
            services: null == services
                ? _value.services
                : services // ignore: cast_nullable_to_non_nullable
                      as List<ClientClubCardServiceBalance>,
            schedules: null == schedules
                ? _value.schedules
                : schedules // ignore: cast_nullable_to_non_nullable
                      as List<ClubCardAccessWindow>,
            activeFreeze: freezed == activeFreeze
                ? _value.activeFreeze
                : activeFreeze // ignore: cast_nullable_to_non_nullable
                      as ClientClubCardFreeze?,
            operations: null == operations
                ? _value.operations
                : operations // ignore: cast_nullable_to_non_nullable
                      as List<ClientClubCardOperation>,
            accessAllowed: null == accessAllowed
                ? _value.accessAllowed
                : accessAllowed // ignore: cast_nullable_to_non_nullable
                      as bool,
            accessReason: null == accessReason
                ? _value.accessReason
                : accessReason // ignore: cast_nullable_to_non_nullable
                      as String,
            createdAt: freezed == createdAt
                ? _value.createdAt
                : createdAt // ignore: cast_nullable_to_non_nullable
                      as DateTime?,
            updatedAt: freezed == updatedAt
                ? _value.updatedAt
                : updatedAt // ignore: cast_nullable_to_non_nullable
                      as DateTime?,
          )
          as $Val,
    );
  }

  /// Create a copy of ClientClubCard
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $ClientClubCardFreezeCopyWith<$Res>? get activeFreeze {
    if (_value.activeFreeze == null) {
      return null;
    }

    return $ClientClubCardFreezeCopyWith<$Res>(_value.activeFreeze!, (value) {
      return _then(_value.copyWith(activeFreeze: value) as $Val);
    });
  }
}

/// @nodoc
abstract class _$$ClientClubCardImplCopyWith<$Res>
    implements $ClientClubCardCopyWith<$Res> {
  factory _$$ClientClubCardImplCopyWith(
    _$ClientClubCardImpl value,
    $Res Function(_$ClientClubCardImpl) then,
  ) = __$$ClientClubCardImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    String clientId,
    String clientName,
    String tariffId,
    String tariffName,
    String cardNumber,
    int status,
    DateTime purchaseDate,
    DateTime? activationDate,
    DateTime? expiresAt,
    double price,
    int paymentStatus,
    int? paymentSource,
    int visitLimitMode,
    int? visitLimit,
    int? remainingVisits,
    bool freezeAllowed,
    int freezeMinDays,
    int freezeMaxDays,
    int validityDays,
    String? blockedReason,
    DateTime? blockedAt,
    String? closedReason,
    DateTime? closedAt,
    DateTime? archivedAt,
    String? archivedBy,
    String? archivedReason,
    List<ClientClubCardServiceBalance> services,
    List<ClubCardAccessWindow> schedules,
    ClientClubCardFreeze? activeFreeze,
    List<ClientClubCardOperation> operations,
    bool accessAllowed,
    String accessReason,
    DateTime? createdAt,
    DateTime? updatedAt,
  });

  @override
  $ClientClubCardFreezeCopyWith<$Res>? get activeFreeze;
}

/// @nodoc
class __$$ClientClubCardImplCopyWithImpl<$Res>
    extends _$ClientClubCardCopyWithImpl<$Res, _$ClientClubCardImpl>
    implements _$$ClientClubCardImplCopyWith<$Res> {
  __$$ClientClubCardImplCopyWithImpl(
    _$ClientClubCardImpl _value,
    $Res Function(_$ClientClubCardImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of ClientClubCard
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? clientId = null,
    Object? clientName = null,
    Object? tariffId = null,
    Object? tariffName = null,
    Object? cardNumber = null,
    Object? status = null,
    Object? purchaseDate = null,
    Object? activationDate = freezed,
    Object? expiresAt = freezed,
    Object? price = null,
    Object? paymentStatus = null,
    Object? paymentSource = freezed,
    Object? visitLimitMode = null,
    Object? visitLimit = freezed,
    Object? remainingVisits = freezed,
    Object? freezeAllowed = null,
    Object? freezeMinDays = null,
    Object? freezeMaxDays = null,
    Object? validityDays = null,
    Object? blockedReason = freezed,
    Object? blockedAt = freezed,
    Object? closedReason = freezed,
    Object? closedAt = freezed,
    Object? archivedAt = freezed,
    Object? archivedBy = freezed,
    Object? archivedReason = freezed,
    Object? services = null,
    Object? schedules = null,
    Object? activeFreeze = freezed,
    Object? operations = null,
    Object? accessAllowed = null,
    Object? accessReason = null,
    Object? createdAt = freezed,
    Object? updatedAt = freezed,
  }) {
    return _then(
      _$ClientClubCardImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        clientId: null == clientId
            ? _value.clientId
            : clientId // ignore: cast_nullable_to_non_nullable
                  as String,
        clientName: null == clientName
            ? _value.clientName
            : clientName // ignore: cast_nullable_to_non_nullable
                  as String,
        tariffId: null == tariffId
            ? _value.tariffId
            : tariffId // ignore: cast_nullable_to_non_nullable
                  as String,
        tariffName: null == tariffName
            ? _value.tariffName
            : tariffName // ignore: cast_nullable_to_non_nullable
                  as String,
        cardNumber: null == cardNumber
            ? _value.cardNumber
            : cardNumber // ignore: cast_nullable_to_non_nullable
                  as String,
        status: null == status
            ? _value.status
            : status // ignore: cast_nullable_to_non_nullable
                  as int,
        purchaseDate: null == purchaseDate
            ? _value.purchaseDate
            : purchaseDate // ignore: cast_nullable_to_non_nullable
                  as DateTime,
        activationDate: freezed == activationDate
            ? _value.activationDate
            : activationDate // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        expiresAt: freezed == expiresAt
            ? _value.expiresAt
            : expiresAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        price: null == price
            ? _value.price
            : price // ignore: cast_nullable_to_non_nullable
                  as double,
        paymentStatus: null == paymentStatus
            ? _value.paymentStatus
            : paymentStatus // ignore: cast_nullable_to_non_nullable
                  as int,
        paymentSource: freezed == paymentSource
            ? _value.paymentSource
            : paymentSource // ignore: cast_nullable_to_non_nullable
                  as int?,
        visitLimitMode: null == visitLimitMode
            ? _value.visitLimitMode
            : visitLimitMode // ignore: cast_nullable_to_non_nullable
                  as int,
        visitLimit: freezed == visitLimit
            ? _value.visitLimit
            : visitLimit // ignore: cast_nullable_to_non_nullable
                  as int?,
        remainingVisits: freezed == remainingVisits
            ? _value.remainingVisits
            : remainingVisits // ignore: cast_nullable_to_non_nullable
                  as int?,
        freezeAllowed: null == freezeAllowed
            ? _value.freezeAllowed
            : freezeAllowed // ignore: cast_nullable_to_non_nullable
                  as bool,
        freezeMinDays: null == freezeMinDays
            ? _value.freezeMinDays
            : freezeMinDays // ignore: cast_nullable_to_non_nullable
                  as int,
        freezeMaxDays: null == freezeMaxDays
            ? _value.freezeMaxDays
            : freezeMaxDays // ignore: cast_nullable_to_non_nullable
                  as int,
        validityDays: null == validityDays
            ? _value.validityDays
            : validityDays // ignore: cast_nullable_to_non_nullable
                  as int,
        blockedReason: freezed == blockedReason
            ? _value.blockedReason
            : blockedReason // ignore: cast_nullable_to_non_nullable
                  as String?,
        blockedAt: freezed == blockedAt
            ? _value.blockedAt
            : blockedAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        closedReason: freezed == closedReason
            ? _value.closedReason
            : closedReason // ignore: cast_nullable_to_non_nullable
                  as String?,
        closedAt: freezed == closedAt
            ? _value.closedAt
            : closedAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        archivedAt: freezed == archivedAt
            ? _value.archivedAt
            : archivedAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        archivedBy: freezed == archivedBy
            ? _value.archivedBy
            : archivedBy // ignore: cast_nullable_to_non_nullable
                  as String?,
        archivedReason: freezed == archivedReason
            ? _value.archivedReason
            : archivedReason // ignore: cast_nullable_to_non_nullable
                  as String?,
        services: null == services
            ? _value._services
            : services // ignore: cast_nullable_to_non_nullable
                  as List<ClientClubCardServiceBalance>,
        schedules: null == schedules
            ? _value._schedules
            : schedules // ignore: cast_nullable_to_non_nullable
                  as List<ClubCardAccessWindow>,
        activeFreeze: freezed == activeFreeze
            ? _value.activeFreeze
            : activeFreeze // ignore: cast_nullable_to_non_nullable
                  as ClientClubCardFreeze?,
        operations: null == operations
            ? _value._operations
            : operations // ignore: cast_nullable_to_non_nullable
                  as List<ClientClubCardOperation>,
        accessAllowed: null == accessAllowed
            ? _value.accessAllowed
            : accessAllowed // ignore: cast_nullable_to_non_nullable
                  as bool,
        accessReason: null == accessReason
            ? _value.accessReason
            : accessReason // ignore: cast_nullable_to_non_nullable
                  as String,
        createdAt: freezed == createdAt
            ? _value.createdAt
            : createdAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        updatedAt: freezed == updatedAt
            ? _value.updatedAt
            : updatedAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$ClientClubCardImpl implements _ClientClubCard {
  const _$ClientClubCardImpl({
    required this.id,
    required this.clientId,
    required this.clientName,
    required this.tariffId,
    required this.tariffName,
    required this.cardNumber,
    required this.status,
    required this.purchaseDate,
    this.activationDate,
    this.expiresAt,
    required this.price,
    required this.paymentStatus,
    this.paymentSource,
    required this.visitLimitMode,
    this.visitLimit,
    this.remainingVisits,
    required this.freezeAllowed,
    required this.freezeMinDays,
    required this.freezeMaxDays,
    required this.validityDays,
    this.blockedReason,
    this.blockedAt,
    this.closedReason,
    this.closedAt,
    this.archivedAt,
    this.archivedBy,
    this.archivedReason,
    final List<ClientClubCardServiceBalance> services =
        const <ClientClubCardServiceBalance>[],
    final List<ClubCardAccessWindow> schedules = const <ClubCardAccessWindow>[],
    this.activeFreeze,
    final List<ClientClubCardOperation> operations =
        const <ClientClubCardOperation>[],
    this.accessAllowed = false,
    this.accessReason = '',
    this.createdAt,
    this.updatedAt,
  }) : _services = services,
       _schedules = schedules,
       _operations = operations;

  factory _$ClientClubCardImpl.fromJson(Map<String, dynamic> json) =>
      _$$ClientClubCardImplFromJson(json);

  @override
  final String id;
  @override
  final String clientId;
  @override
  final String clientName;
  @override
  final String tariffId;
  @override
  final String tariffName;
  @override
  final String cardNumber;
  @override
  final int status;
  @override
  final DateTime purchaseDate;
  @override
  final DateTime? activationDate;
  @override
  final DateTime? expiresAt;
  @override
  final double price;
  @override
  final int paymentStatus;
  @override
  final int? paymentSource;
  @override
  final int visitLimitMode;
  @override
  final int? visitLimit;
  @override
  final int? remainingVisits;
  @override
  final bool freezeAllowed;
  @override
  final int freezeMinDays;
  @override
  final int freezeMaxDays;
  @override
  final int validityDays;
  @override
  final String? blockedReason;
  @override
  final DateTime? blockedAt;
  @override
  final String? closedReason;
  @override
  final DateTime? closedAt;
  @override
  final DateTime? archivedAt;
  @override
  final String? archivedBy;
  @override
  final String? archivedReason;
  final List<ClientClubCardServiceBalance> _services;
  @override
  @JsonKey()
  List<ClientClubCardServiceBalance> get services {
    if (_services is EqualUnmodifiableListView) return _services;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_services);
  }

  final List<ClubCardAccessWindow> _schedules;
  @override
  @JsonKey()
  List<ClubCardAccessWindow> get schedules {
    if (_schedules is EqualUnmodifiableListView) return _schedules;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_schedules);
  }

  @override
  final ClientClubCardFreeze? activeFreeze;
  final List<ClientClubCardOperation> _operations;
  @override
  @JsonKey()
  List<ClientClubCardOperation> get operations {
    if (_operations is EqualUnmodifiableListView) return _operations;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_operations);
  }

  @override
  @JsonKey()
  final bool accessAllowed;
  @override
  @JsonKey()
  final String accessReason;
  @override
  final DateTime? createdAt;
  @override
  final DateTime? updatedAt;

  @override
  String toString() {
    return 'ClientClubCard(id: $id, clientId: $clientId, clientName: $clientName, tariffId: $tariffId, tariffName: $tariffName, cardNumber: $cardNumber, status: $status, purchaseDate: $purchaseDate, activationDate: $activationDate, expiresAt: $expiresAt, price: $price, paymentStatus: $paymentStatus, paymentSource: $paymentSource, visitLimitMode: $visitLimitMode, visitLimit: $visitLimit, remainingVisits: $remainingVisits, freezeAllowed: $freezeAllowed, freezeMinDays: $freezeMinDays, freezeMaxDays: $freezeMaxDays, validityDays: $validityDays, blockedReason: $blockedReason, blockedAt: $blockedAt, closedReason: $closedReason, closedAt: $closedAt, archivedAt: $archivedAt, archivedBy: $archivedBy, archivedReason: $archivedReason, services: $services, schedules: $schedules, activeFreeze: $activeFreeze, operations: $operations, accessAllowed: $accessAllowed, accessReason: $accessReason, createdAt: $createdAt, updatedAt: $updatedAt)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$ClientClubCardImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.clientId, clientId) ||
                other.clientId == clientId) &&
            (identical(other.clientName, clientName) ||
                other.clientName == clientName) &&
            (identical(other.tariffId, tariffId) ||
                other.tariffId == tariffId) &&
            (identical(other.tariffName, tariffName) ||
                other.tariffName == tariffName) &&
            (identical(other.cardNumber, cardNumber) ||
                other.cardNumber == cardNumber) &&
            (identical(other.status, status) || other.status == status) &&
            (identical(other.purchaseDate, purchaseDate) ||
                other.purchaseDate == purchaseDate) &&
            (identical(other.activationDate, activationDate) ||
                other.activationDate == activationDate) &&
            (identical(other.expiresAt, expiresAt) ||
                other.expiresAt == expiresAt) &&
            (identical(other.price, price) || other.price == price) &&
            (identical(other.paymentStatus, paymentStatus) ||
                other.paymentStatus == paymentStatus) &&
            (identical(other.paymentSource, paymentSource) ||
                other.paymentSource == paymentSource) &&
            (identical(other.visitLimitMode, visitLimitMode) ||
                other.visitLimitMode == visitLimitMode) &&
            (identical(other.visitLimit, visitLimit) ||
                other.visitLimit == visitLimit) &&
            (identical(other.remainingVisits, remainingVisits) ||
                other.remainingVisits == remainingVisits) &&
            (identical(other.freezeAllowed, freezeAllowed) ||
                other.freezeAllowed == freezeAllowed) &&
            (identical(other.freezeMinDays, freezeMinDays) ||
                other.freezeMinDays == freezeMinDays) &&
            (identical(other.freezeMaxDays, freezeMaxDays) ||
                other.freezeMaxDays == freezeMaxDays) &&
            (identical(other.validityDays, validityDays) ||
                other.validityDays == validityDays) &&
            (identical(other.blockedReason, blockedReason) ||
                other.blockedReason == blockedReason) &&
            (identical(other.blockedAt, blockedAt) ||
                other.blockedAt == blockedAt) &&
            (identical(other.closedReason, closedReason) ||
                other.closedReason == closedReason) &&
            (identical(other.closedAt, closedAt) ||
                other.closedAt == closedAt) &&
            (identical(other.archivedAt, archivedAt) ||
                other.archivedAt == archivedAt) &&
            (identical(other.archivedBy, archivedBy) ||
                other.archivedBy == archivedBy) &&
            (identical(other.archivedReason, archivedReason) ||
                other.archivedReason == archivedReason) &&
            const DeepCollectionEquality().equals(other._services, _services) &&
            const DeepCollectionEquality().equals(
              other._schedules,
              _schedules,
            ) &&
            (identical(other.activeFreeze, activeFreeze) ||
                other.activeFreeze == activeFreeze) &&
            const DeepCollectionEquality().equals(
              other._operations,
              _operations,
            ) &&
            (identical(other.accessAllowed, accessAllowed) ||
                other.accessAllowed == accessAllowed) &&
            (identical(other.accessReason, accessReason) ||
                other.accessReason == accessReason) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt) &&
            (identical(other.updatedAt, updatedAt) ||
                other.updatedAt == updatedAt));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hashAll([
    runtimeType,
    id,
    clientId,
    clientName,
    tariffId,
    tariffName,
    cardNumber,
    status,
    purchaseDate,
    activationDate,
    expiresAt,
    price,
    paymentStatus,
    paymentSource,
    visitLimitMode,
    visitLimit,
    remainingVisits,
    freezeAllowed,
    freezeMinDays,
    freezeMaxDays,
    validityDays,
    blockedReason,
    blockedAt,
    closedReason,
    closedAt,
    archivedAt,
    archivedBy,
    archivedReason,
    const DeepCollectionEquality().hash(_services),
    const DeepCollectionEquality().hash(_schedules),
    activeFreeze,
    const DeepCollectionEquality().hash(_operations),
    accessAllowed,
    accessReason,
    createdAt,
    updatedAt,
  ]);

  /// Create a copy of ClientClubCard
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$ClientClubCardImplCopyWith<_$ClientClubCardImpl> get copyWith =>
      __$$ClientClubCardImplCopyWithImpl<_$ClientClubCardImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$ClientClubCardImplToJson(this);
  }
}

abstract class _ClientClubCard implements ClientClubCard {
  const factory _ClientClubCard({
    required final String id,
    required final String clientId,
    required final String clientName,
    required final String tariffId,
    required final String tariffName,
    required final String cardNumber,
    required final int status,
    required final DateTime purchaseDate,
    final DateTime? activationDate,
    final DateTime? expiresAt,
    required final double price,
    required final int paymentStatus,
    final int? paymentSource,
    required final int visitLimitMode,
    final int? visitLimit,
    final int? remainingVisits,
    required final bool freezeAllowed,
    required final int freezeMinDays,
    required final int freezeMaxDays,
    required final int validityDays,
    final String? blockedReason,
    final DateTime? blockedAt,
    final String? closedReason,
    final DateTime? closedAt,
    final DateTime? archivedAt,
    final String? archivedBy,
    final String? archivedReason,
    final List<ClientClubCardServiceBalance> services,
    final List<ClubCardAccessWindow> schedules,
    final ClientClubCardFreeze? activeFreeze,
    final List<ClientClubCardOperation> operations,
    final bool accessAllowed,
    final String accessReason,
    final DateTime? createdAt,
    final DateTime? updatedAt,
  }) = _$ClientClubCardImpl;

  factory _ClientClubCard.fromJson(Map<String, dynamic> json) =
      _$ClientClubCardImpl.fromJson;

  @override
  String get id;
  @override
  String get clientId;
  @override
  String get clientName;
  @override
  String get tariffId;
  @override
  String get tariffName;
  @override
  String get cardNumber;
  @override
  int get status;
  @override
  DateTime get purchaseDate;
  @override
  DateTime? get activationDate;
  @override
  DateTime? get expiresAt;
  @override
  double get price;
  @override
  int get paymentStatus;
  @override
  int? get paymentSource;
  @override
  int get visitLimitMode;
  @override
  int? get visitLimit;
  @override
  int? get remainingVisits;
  @override
  bool get freezeAllowed;
  @override
  int get freezeMinDays;
  @override
  int get freezeMaxDays;
  @override
  int get validityDays;
  @override
  String? get blockedReason;
  @override
  DateTime? get blockedAt;
  @override
  String? get closedReason;
  @override
  DateTime? get closedAt;
  @override
  DateTime? get archivedAt;
  @override
  String? get archivedBy;
  @override
  String? get archivedReason;
  @override
  List<ClientClubCardServiceBalance> get services;
  @override
  List<ClubCardAccessWindow> get schedules;
  @override
  ClientClubCardFreeze? get activeFreeze;
  @override
  List<ClientClubCardOperation> get operations;
  @override
  bool get accessAllowed;
  @override
  String get accessReason;
  @override
  DateTime? get createdAt;
  @override
  DateTime? get updatedAt;

  /// Create a copy of ClientClubCard
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$ClientClubCardImplCopyWith<_$ClientClubCardImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
