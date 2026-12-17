// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'club_card_tariff.model.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

ClubCardIncludedService _$ClubCardIncludedServiceFromJson(
  Map<String, dynamic> json,
) {
  return _ClubCardIncludedService.fromJson(json);
}

/// @nodoc
mixin _$ClubCardIncludedService {
  String get serviceId => throw _privateConstructorUsedError;
  String get serviceName => throw _privateConstructorUsedError;
  String? get serviceTypeCode => throw _privateConstructorUsedError;
  String? get serviceTypeTitle => throw _privateConstructorUsedError;
  int get usageLimitMode => throw _privateConstructorUsedError;
  int? get visitLimit => throw _privateConstructorUsedError;

  /// Serializes this ClubCardIncludedService to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of ClubCardIncludedService
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $ClubCardIncludedServiceCopyWith<ClubCardIncludedService> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $ClubCardIncludedServiceCopyWith<$Res> {
  factory $ClubCardIncludedServiceCopyWith(
    ClubCardIncludedService value,
    $Res Function(ClubCardIncludedService) then,
  ) = _$ClubCardIncludedServiceCopyWithImpl<$Res, ClubCardIncludedService>;
  @useResult
  $Res call({
    String serviceId,
    String serviceName,
    String? serviceTypeCode,
    String? serviceTypeTitle,
    int usageLimitMode,
    int? visitLimit,
  });
}

/// @nodoc
class _$ClubCardIncludedServiceCopyWithImpl<
  $Res,
  $Val extends ClubCardIncludedService
>
    implements $ClubCardIncludedServiceCopyWith<$Res> {
  _$ClubCardIncludedServiceCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of ClubCardIncludedService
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
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$ClubCardIncludedServiceImplCopyWith<$Res>
    implements $ClubCardIncludedServiceCopyWith<$Res> {
  factory _$$ClubCardIncludedServiceImplCopyWith(
    _$ClubCardIncludedServiceImpl value,
    $Res Function(_$ClubCardIncludedServiceImpl) then,
  ) = __$$ClubCardIncludedServiceImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String serviceId,
    String serviceName,
    String? serviceTypeCode,
    String? serviceTypeTitle,
    int usageLimitMode,
    int? visitLimit,
  });
}

/// @nodoc
class __$$ClubCardIncludedServiceImplCopyWithImpl<$Res>
    extends
        _$ClubCardIncludedServiceCopyWithImpl<
          $Res,
          _$ClubCardIncludedServiceImpl
        >
    implements _$$ClubCardIncludedServiceImplCopyWith<$Res> {
  __$$ClubCardIncludedServiceImplCopyWithImpl(
    _$ClubCardIncludedServiceImpl _value,
    $Res Function(_$ClubCardIncludedServiceImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of ClubCardIncludedService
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
  }) {
    return _then(
      _$ClubCardIncludedServiceImpl(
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
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$ClubCardIncludedServiceImpl implements _ClubCardIncludedService {
  const _$ClubCardIncludedServiceImpl({
    required this.serviceId,
    required this.serviceName,
    this.serviceTypeCode,
    this.serviceTypeTitle,
    required this.usageLimitMode,
    this.visitLimit,
  });

  factory _$ClubCardIncludedServiceImpl.fromJson(Map<String, dynamic> json) =>
      _$$ClubCardIncludedServiceImplFromJson(json);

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
  String toString() {
    return 'ClubCardIncludedService(serviceId: $serviceId, serviceName: $serviceName, serviceTypeCode: $serviceTypeCode, serviceTypeTitle: $serviceTypeTitle, usageLimitMode: $usageLimitMode, visitLimit: $visitLimit)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$ClubCardIncludedServiceImpl &&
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
                other.visitLimit == visitLimit));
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
  );

  /// Create a copy of ClubCardIncludedService
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$ClubCardIncludedServiceImplCopyWith<_$ClubCardIncludedServiceImpl>
  get copyWith =>
      __$$ClubCardIncludedServiceImplCopyWithImpl<
        _$ClubCardIncludedServiceImpl
      >(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$ClubCardIncludedServiceImplToJson(this);
  }
}

abstract class _ClubCardIncludedService implements ClubCardIncludedService {
  const factory _ClubCardIncludedService({
    required final String serviceId,
    required final String serviceName,
    final String? serviceTypeCode,
    final String? serviceTypeTitle,
    required final int usageLimitMode,
    final int? visitLimit,
  }) = _$ClubCardIncludedServiceImpl;

  factory _ClubCardIncludedService.fromJson(Map<String, dynamic> json) =
      _$ClubCardIncludedServiceImpl.fromJson;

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

  /// Create a copy of ClubCardIncludedService
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$ClubCardIncludedServiceImplCopyWith<_$ClubCardIncludedServiceImpl>
  get copyWith => throw _privateConstructorUsedError;
}

ClubCardAccessWindow _$ClubCardAccessWindowFromJson(Map<String, dynamic> json) {
  return _ClubCardAccessWindow.fromJson(json);
}

/// @nodoc
mixin _$ClubCardAccessWindow {
  String? get id => throw _privateConstructorUsedError;
  int get weekday => throw _privateConstructorUsedError;
  String get timeFrom => throw _privateConstructorUsedError;
  String get timeTo => throw _privateConstructorUsedError;
  bool get isActive => throw _privateConstructorUsedError;

  /// Serializes this ClubCardAccessWindow to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of ClubCardAccessWindow
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $ClubCardAccessWindowCopyWith<ClubCardAccessWindow> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $ClubCardAccessWindowCopyWith<$Res> {
  factory $ClubCardAccessWindowCopyWith(
    ClubCardAccessWindow value,
    $Res Function(ClubCardAccessWindow) then,
  ) = _$ClubCardAccessWindowCopyWithImpl<$Res, ClubCardAccessWindow>;
  @useResult
  $Res call({
    String? id,
    int weekday,
    String timeFrom,
    String timeTo,
    bool isActive,
  });
}

/// @nodoc
class _$ClubCardAccessWindowCopyWithImpl<
  $Res,
  $Val extends ClubCardAccessWindow
>
    implements $ClubCardAccessWindowCopyWith<$Res> {
  _$ClubCardAccessWindowCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of ClubCardAccessWindow
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = freezed,
    Object? weekday = null,
    Object? timeFrom = null,
    Object? timeTo = null,
    Object? isActive = null,
  }) {
    return _then(
      _value.copyWith(
            id: freezed == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                      as String?,
            weekday: null == weekday
                ? _value.weekday
                : weekday // ignore: cast_nullable_to_non_nullable
                      as int,
            timeFrom: null == timeFrom
                ? _value.timeFrom
                : timeFrom // ignore: cast_nullable_to_non_nullable
                      as String,
            timeTo: null == timeTo
                ? _value.timeTo
                : timeTo // ignore: cast_nullable_to_non_nullable
                      as String,
            isActive: null == isActive
                ? _value.isActive
                : isActive // ignore: cast_nullable_to_non_nullable
                      as bool,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$ClubCardAccessWindowImplCopyWith<$Res>
    implements $ClubCardAccessWindowCopyWith<$Res> {
  factory _$$ClubCardAccessWindowImplCopyWith(
    _$ClubCardAccessWindowImpl value,
    $Res Function(_$ClubCardAccessWindowImpl) then,
  ) = __$$ClubCardAccessWindowImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String? id,
    int weekday,
    String timeFrom,
    String timeTo,
    bool isActive,
  });
}

/// @nodoc
class __$$ClubCardAccessWindowImplCopyWithImpl<$Res>
    extends _$ClubCardAccessWindowCopyWithImpl<$Res, _$ClubCardAccessWindowImpl>
    implements _$$ClubCardAccessWindowImplCopyWith<$Res> {
  __$$ClubCardAccessWindowImplCopyWithImpl(
    _$ClubCardAccessWindowImpl _value,
    $Res Function(_$ClubCardAccessWindowImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of ClubCardAccessWindow
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = freezed,
    Object? weekday = null,
    Object? timeFrom = null,
    Object? timeTo = null,
    Object? isActive = null,
  }) {
    return _then(
      _$ClubCardAccessWindowImpl(
        id: freezed == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String?,
        weekday: null == weekday
            ? _value.weekday
            : weekday // ignore: cast_nullable_to_non_nullable
                  as int,
        timeFrom: null == timeFrom
            ? _value.timeFrom
            : timeFrom // ignore: cast_nullable_to_non_nullable
                  as String,
        timeTo: null == timeTo
            ? _value.timeTo
            : timeTo // ignore: cast_nullable_to_non_nullable
                  as String,
        isActive: null == isActive
            ? _value.isActive
            : isActive // ignore: cast_nullable_to_non_nullable
                  as bool,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$ClubCardAccessWindowImpl implements _ClubCardAccessWindow {
  const _$ClubCardAccessWindowImpl({
    this.id,
    required this.weekday,
    required this.timeFrom,
    required this.timeTo,
    this.isActive = true,
  });

  factory _$ClubCardAccessWindowImpl.fromJson(Map<String, dynamic> json) =>
      _$$ClubCardAccessWindowImplFromJson(json);

  @override
  final String? id;
  @override
  final int weekday;
  @override
  final String timeFrom;
  @override
  final String timeTo;
  @override
  @JsonKey()
  final bool isActive;

  @override
  String toString() {
    return 'ClubCardAccessWindow(id: $id, weekday: $weekday, timeFrom: $timeFrom, timeTo: $timeTo, isActive: $isActive)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$ClubCardAccessWindowImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.weekday, weekday) || other.weekday == weekday) &&
            (identical(other.timeFrom, timeFrom) ||
                other.timeFrom == timeFrom) &&
            (identical(other.timeTo, timeTo) || other.timeTo == timeTo) &&
            (identical(other.isActive, isActive) ||
                other.isActive == isActive));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode =>
      Object.hash(runtimeType, id, weekday, timeFrom, timeTo, isActive);

  /// Create a copy of ClubCardAccessWindow
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$ClubCardAccessWindowImplCopyWith<_$ClubCardAccessWindowImpl>
  get copyWith =>
      __$$ClubCardAccessWindowImplCopyWithImpl<_$ClubCardAccessWindowImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$ClubCardAccessWindowImplToJson(this);
  }
}

abstract class _ClubCardAccessWindow implements ClubCardAccessWindow {
  const factory _ClubCardAccessWindow({
    final String? id,
    required final int weekday,
    required final String timeFrom,
    required final String timeTo,
    final bool isActive,
  }) = _$ClubCardAccessWindowImpl;

  factory _ClubCardAccessWindow.fromJson(Map<String, dynamic> json) =
      _$ClubCardAccessWindowImpl.fromJson;

  @override
  String? get id;
  @override
  int get weekday;
  @override
  String get timeFrom;
  @override
  String get timeTo;
  @override
  bool get isActive;

  /// Create a copy of ClubCardAccessWindow
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$ClubCardAccessWindowImplCopyWith<_$ClubCardAccessWindowImpl>
  get copyWith => throw _privateConstructorUsedError;
}

ClubCardTariff _$ClubCardTariffFromJson(Map<String, dynamic> json) {
  return _ClubCardTariff.fromJson(json);
}

/// @nodoc
mixin _$ClubCardTariff {
  String get id => throw _privateConstructorUsedError;
  String get name => throw _privateConstructorUsedError;
  String? get description => throw _privateConstructorUsedError;
  double get price => throw _privateConstructorUsedError;
  int get validityDays => throw _privateConstructorUsedError;
  int get visitLimitMode => throw _privateConstructorUsedError;
  int? get visitLimit => throw _privateConstructorUsedError;
  bool get freezeAllowed => throw _privateConstructorUsedError;
  int get freezeMinDays => throw _privateConstructorUsedError;
  int get freezeMaxDays => throw _privateConstructorUsedError;
  bool get isActive => throw _privateConstructorUsedError;
  DateTime? get archivedAt => throw _privateConstructorUsedError;
  String? get archivedBy => throw _privateConstructorUsedError;
  String? get archivedReason => throw _privateConstructorUsedError;
  List<ClubCardIncludedService> get services =>
      throw _privateConstructorUsedError;
  List<ClubCardAccessWindow> get schedules =>
      throw _privateConstructorUsedError;
  DateTime? get createdAt => throw _privateConstructorUsedError;
  DateTime? get updatedAt => throw _privateConstructorUsedError;

  /// Serializes this ClubCardTariff to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of ClubCardTariff
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $ClubCardTariffCopyWith<ClubCardTariff> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $ClubCardTariffCopyWith<$Res> {
  factory $ClubCardTariffCopyWith(
    ClubCardTariff value,
    $Res Function(ClubCardTariff) then,
  ) = _$ClubCardTariffCopyWithImpl<$Res, ClubCardTariff>;
  @useResult
  $Res call({
    String id,
    String name,
    String? description,
    double price,
    int validityDays,
    int visitLimitMode,
    int? visitLimit,
    bool freezeAllowed,
    int freezeMinDays,
    int freezeMaxDays,
    bool isActive,
    DateTime? archivedAt,
    String? archivedBy,
    String? archivedReason,
    List<ClubCardIncludedService> services,
    List<ClubCardAccessWindow> schedules,
    DateTime? createdAt,
    DateTime? updatedAt,
  });
}

/// @nodoc
class _$ClubCardTariffCopyWithImpl<$Res, $Val extends ClubCardTariff>
    implements $ClubCardTariffCopyWith<$Res> {
  _$ClubCardTariffCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of ClubCardTariff
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? description = freezed,
    Object? price = null,
    Object? validityDays = null,
    Object? visitLimitMode = null,
    Object? visitLimit = freezed,
    Object? freezeAllowed = null,
    Object? freezeMinDays = null,
    Object? freezeMaxDays = null,
    Object? isActive = null,
    Object? archivedAt = freezed,
    Object? archivedBy = freezed,
    Object? archivedReason = freezed,
    Object? services = null,
    Object? schedules = null,
    Object? createdAt = freezed,
    Object? updatedAt = freezed,
  }) {
    return _then(
      _value.copyWith(
            id: null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                      as String,
            name: null == name
                ? _value.name
                : name // ignore: cast_nullable_to_non_nullable
                      as String,
            description: freezed == description
                ? _value.description
                : description // ignore: cast_nullable_to_non_nullable
                      as String?,
            price: null == price
                ? _value.price
                : price // ignore: cast_nullable_to_non_nullable
                      as double,
            validityDays: null == validityDays
                ? _value.validityDays
                : validityDays // ignore: cast_nullable_to_non_nullable
                      as int,
            visitLimitMode: null == visitLimitMode
                ? _value.visitLimitMode
                : visitLimitMode // ignore: cast_nullable_to_non_nullable
                      as int,
            visitLimit: freezed == visitLimit
                ? _value.visitLimit
                : visitLimit // ignore: cast_nullable_to_non_nullable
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
            isActive: null == isActive
                ? _value.isActive
                : isActive // ignore: cast_nullable_to_non_nullable
                      as bool,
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
                      as List<ClubCardIncludedService>,
            schedules: null == schedules
                ? _value.schedules
                : schedules // ignore: cast_nullable_to_non_nullable
                      as List<ClubCardAccessWindow>,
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
}

/// @nodoc
abstract class _$$ClubCardTariffImplCopyWith<$Res>
    implements $ClubCardTariffCopyWith<$Res> {
  factory _$$ClubCardTariffImplCopyWith(
    _$ClubCardTariffImpl value,
    $Res Function(_$ClubCardTariffImpl) then,
  ) = __$$ClubCardTariffImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    String name,
    String? description,
    double price,
    int validityDays,
    int visitLimitMode,
    int? visitLimit,
    bool freezeAllowed,
    int freezeMinDays,
    int freezeMaxDays,
    bool isActive,
    DateTime? archivedAt,
    String? archivedBy,
    String? archivedReason,
    List<ClubCardIncludedService> services,
    List<ClubCardAccessWindow> schedules,
    DateTime? createdAt,
    DateTime? updatedAt,
  });
}

/// @nodoc
class __$$ClubCardTariffImplCopyWithImpl<$Res>
    extends _$ClubCardTariffCopyWithImpl<$Res, _$ClubCardTariffImpl>
    implements _$$ClubCardTariffImplCopyWith<$Res> {
  __$$ClubCardTariffImplCopyWithImpl(
    _$ClubCardTariffImpl _value,
    $Res Function(_$ClubCardTariffImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of ClubCardTariff
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? description = freezed,
    Object? price = null,
    Object? validityDays = null,
    Object? visitLimitMode = null,
    Object? visitLimit = freezed,
    Object? freezeAllowed = null,
    Object? freezeMinDays = null,
    Object? freezeMaxDays = null,
    Object? isActive = null,
    Object? archivedAt = freezed,
    Object? archivedBy = freezed,
    Object? archivedReason = freezed,
    Object? services = null,
    Object? schedules = null,
    Object? createdAt = freezed,
    Object? updatedAt = freezed,
  }) {
    return _then(
      _$ClubCardTariffImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        name: null == name
            ? _value.name
            : name // ignore: cast_nullable_to_non_nullable
                  as String,
        description: freezed == description
            ? _value.description
            : description // ignore: cast_nullable_to_non_nullable
                  as String?,
        price: null == price
            ? _value.price
            : price // ignore: cast_nullable_to_non_nullable
                  as double,
        validityDays: null == validityDays
            ? _value.validityDays
            : validityDays // ignore: cast_nullable_to_non_nullable
                  as int,
        visitLimitMode: null == visitLimitMode
            ? _value.visitLimitMode
            : visitLimitMode // ignore: cast_nullable_to_non_nullable
                  as int,
        visitLimit: freezed == visitLimit
            ? _value.visitLimit
            : visitLimit // ignore: cast_nullable_to_non_nullable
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
        isActive: null == isActive
            ? _value.isActive
            : isActive // ignore: cast_nullable_to_non_nullable
                  as bool,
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
                  as List<ClubCardIncludedService>,
        schedules: null == schedules
            ? _value._schedules
            : schedules // ignore: cast_nullable_to_non_nullable
                  as List<ClubCardAccessWindow>,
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
class _$ClubCardTariffImpl implements _ClubCardTariff {
  const _$ClubCardTariffImpl({
    required this.id,
    required this.name,
    this.description,
    required this.price,
    required this.validityDays,
    required this.visitLimitMode,
    this.visitLimit,
    required this.freezeAllowed,
    required this.freezeMinDays,
    required this.freezeMaxDays,
    required this.isActive,
    this.archivedAt,
    this.archivedBy,
    this.archivedReason,
    final List<ClubCardIncludedService> services =
        const <ClubCardIncludedService>[],
    final List<ClubCardAccessWindow> schedules = const <ClubCardAccessWindow>[],
    this.createdAt,
    this.updatedAt,
  }) : _services = services,
       _schedules = schedules;

  factory _$ClubCardTariffImpl.fromJson(Map<String, dynamic> json) =>
      _$$ClubCardTariffImplFromJson(json);

  @override
  final String id;
  @override
  final String name;
  @override
  final String? description;
  @override
  final double price;
  @override
  final int validityDays;
  @override
  final int visitLimitMode;
  @override
  final int? visitLimit;
  @override
  final bool freezeAllowed;
  @override
  final int freezeMinDays;
  @override
  final int freezeMaxDays;
  @override
  final bool isActive;
  @override
  final DateTime? archivedAt;
  @override
  final String? archivedBy;
  @override
  final String? archivedReason;
  final List<ClubCardIncludedService> _services;
  @override
  @JsonKey()
  List<ClubCardIncludedService> get services {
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
  final DateTime? createdAt;
  @override
  final DateTime? updatedAt;

  @override
  String toString() {
    return 'ClubCardTariff(id: $id, name: $name, description: $description, price: $price, validityDays: $validityDays, visitLimitMode: $visitLimitMode, visitLimit: $visitLimit, freezeAllowed: $freezeAllowed, freezeMinDays: $freezeMinDays, freezeMaxDays: $freezeMaxDays, isActive: $isActive, archivedAt: $archivedAt, archivedBy: $archivedBy, archivedReason: $archivedReason, services: $services, schedules: $schedules, createdAt: $createdAt, updatedAt: $updatedAt)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$ClubCardTariffImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.name, name) || other.name == name) &&
            (identical(other.description, description) ||
                other.description == description) &&
            (identical(other.price, price) || other.price == price) &&
            (identical(other.validityDays, validityDays) ||
                other.validityDays == validityDays) &&
            (identical(other.visitLimitMode, visitLimitMode) ||
                other.visitLimitMode == visitLimitMode) &&
            (identical(other.visitLimit, visitLimit) ||
                other.visitLimit == visitLimit) &&
            (identical(other.freezeAllowed, freezeAllowed) ||
                other.freezeAllowed == freezeAllowed) &&
            (identical(other.freezeMinDays, freezeMinDays) ||
                other.freezeMinDays == freezeMinDays) &&
            (identical(other.freezeMaxDays, freezeMaxDays) ||
                other.freezeMaxDays == freezeMaxDays) &&
            (identical(other.isActive, isActive) ||
                other.isActive == isActive) &&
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
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt) &&
            (identical(other.updatedAt, updatedAt) ||
                other.updatedAt == updatedAt));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    id,
    name,
    description,
    price,
    validityDays,
    visitLimitMode,
    visitLimit,
    freezeAllowed,
    freezeMinDays,
    freezeMaxDays,
    isActive,
    archivedAt,
    archivedBy,
    archivedReason,
    const DeepCollectionEquality().hash(_services),
    const DeepCollectionEquality().hash(_schedules),
    createdAt,
    updatedAt,
  );

  /// Create a copy of ClubCardTariff
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$ClubCardTariffImplCopyWith<_$ClubCardTariffImpl> get copyWith =>
      __$$ClubCardTariffImplCopyWithImpl<_$ClubCardTariffImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$ClubCardTariffImplToJson(this);
  }
}

abstract class _ClubCardTariff implements ClubCardTariff {
  const factory _ClubCardTariff({
    required final String id,
    required final String name,
    final String? description,
    required final double price,
    required final int validityDays,
    required final int visitLimitMode,
    final int? visitLimit,
    required final bool freezeAllowed,
    required final int freezeMinDays,
    required final int freezeMaxDays,
    required final bool isActive,
    final DateTime? archivedAt,
    final String? archivedBy,
    final String? archivedReason,
    final List<ClubCardIncludedService> services,
    final List<ClubCardAccessWindow> schedules,
    final DateTime? createdAt,
    final DateTime? updatedAt,
  }) = _$ClubCardTariffImpl;

  factory _ClubCardTariff.fromJson(Map<String, dynamic> json) =
      _$ClubCardTariffImpl.fromJson;

  @override
  String get id;
  @override
  String get name;
  @override
  String? get description;
  @override
  double get price;
  @override
  int get validityDays;
  @override
  int get visitLimitMode;
  @override
  int? get visitLimit;
  @override
  bool get freezeAllowed;
  @override
  int get freezeMinDays;
  @override
  int get freezeMaxDays;
  @override
  bool get isActive;
  @override
  DateTime? get archivedAt;
  @override
  String? get archivedBy;
  @override
  String? get archivedReason;
  @override
  List<ClubCardIncludedService> get services;
  @override
  List<ClubCardAccessWindow> get schedules;
  @override
  DateTime? get createdAt;
  @override
  DateTime? get updatedAt;

  /// Create a copy of ClubCardTariff
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$ClubCardTariffImplCopyWith<_$ClubCardTariffImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
