// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'revenue_report.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

RevenueBreakdown _$RevenueBreakdownFromJson(Map<String, dynamic> json) {
  return _RevenueBreakdown.fromJson(json);
}

/// @nodoc
mixin _$RevenueBreakdown {
  String get key => throw _privateConstructorUsedError;
  String get label => throw _privateConstructorUsedError;
  double get amount => throw _privateConstructorUsedError;
  int get count => throw _privateConstructorUsedError;
  double get sharePercent => throw _privateConstructorUsedError;

  /// Serializes this RevenueBreakdown to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of RevenueBreakdown
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $RevenueBreakdownCopyWith<RevenueBreakdown> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $RevenueBreakdownCopyWith<$Res> {
  factory $RevenueBreakdownCopyWith(
    RevenueBreakdown value,
    $Res Function(RevenueBreakdown) then,
  ) = _$RevenueBreakdownCopyWithImpl<$Res, RevenueBreakdown>;
  @useResult
  $Res call({
    String key,
    String label,
    double amount,
    int count,
    double sharePercent,
  });
}

/// @nodoc
class _$RevenueBreakdownCopyWithImpl<$Res, $Val extends RevenueBreakdown>
    implements $RevenueBreakdownCopyWith<$Res> {
  _$RevenueBreakdownCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of RevenueBreakdown
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? key = null,
    Object? label = null,
    Object? amount = null,
    Object? count = null,
    Object? sharePercent = null,
  }) {
    return _then(
      _value.copyWith(
            key: null == key
                ? _value.key
                : key // ignore: cast_nullable_to_non_nullable
                      as String,
            label: null == label
                ? _value.label
                : label // ignore: cast_nullable_to_non_nullable
                      as String,
            amount: null == amount
                ? _value.amount
                : amount // ignore: cast_nullable_to_non_nullable
                      as double,
            count: null == count
                ? _value.count
                : count // ignore: cast_nullable_to_non_nullable
                      as int,
            sharePercent: null == sharePercent
                ? _value.sharePercent
                : sharePercent // ignore: cast_nullable_to_non_nullable
                      as double,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$RevenueBreakdownImplCopyWith<$Res>
    implements $RevenueBreakdownCopyWith<$Res> {
  factory _$$RevenueBreakdownImplCopyWith(
    _$RevenueBreakdownImpl value,
    $Res Function(_$RevenueBreakdownImpl) then,
  ) = __$$RevenueBreakdownImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String key,
    String label,
    double amount,
    int count,
    double sharePercent,
  });
}

/// @nodoc
class __$$RevenueBreakdownImplCopyWithImpl<$Res>
    extends _$RevenueBreakdownCopyWithImpl<$Res, _$RevenueBreakdownImpl>
    implements _$$RevenueBreakdownImplCopyWith<$Res> {
  __$$RevenueBreakdownImplCopyWithImpl(
    _$RevenueBreakdownImpl _value,
    $Res Function(_$RevenueBreakdownImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of RevenueBreakdown
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? key = null,
    Object? label = null,
    Object? amount = null,
    Object? count = null,
    Object? sharePercent = null,
  }) {
    return _then(
      _$RevenueBreakdownImpl(
        key: null == key
            ? _value.key
            : key // ignore: cast_nullable_to_non_nullable
                  as String,
        label: null == label
            ? _value.label
            : label // ignore: cast_nullable_to_non_nullable
                  as String,
        amount: null == amount
            ? _value.amount
            : amount // ignore: cast_nullable_to_non_nullable
                  as double,
        count: null == count
            ? _value.count
            : count // ignore: cast_nullable_to_non_nullable
                  as int,
        sharePercent: null == sharePercent
            ? _value.sharePercent
            : sharePercent // ignore: cast_nullable_to_non_nullable
                  as double,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$RevenueBreakdownImpl implements _RevenueBreakdown {
  const _$RevenueBreakdownImpl({
    required this.key,
    required this.label,
    this.amount = 0.0,
    this.count = 0,
    this.sharePercent = 0.0,
  });

  factory _$RevenueBreakdownImpl.fromJson(Map<String, dynamic> json) =>
      _$$RevenueBreakdownImplFromJson(json);

  @override
  final String key;
  @override
  final String label;
  @override
  @JsonKey()
  final double amount;
  @override
  @JsonKey()
  final int count;
  @override
  @JsonKey()
  final double sharePercent;

  @override
  String toString() {
    return 'RevenueBreakdown(key: $key, label: $label, amount: $amount, count: $count, sharePercent: $sharePercent)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$RevenueBreakdownImpl &&
            (identical(other.key, key) || other.key == key) &&
            (identical(other.label, label) || other.label == label) &&
            (identical(other.amount, amount) || other.amount == amount) &&
            (identical(other.count, count) || other.count == count) &&
            (identical(other.sharePercent, sharePercent) ||
                other.sharePercent == sharePercent));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode =>
      Object.hash(runtimeType, key, label, amount, count, sharePercent);

  /// Create a copy of RevenueBreakdown
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$RevenueBreakdownImplCopyWith<_$RevenueBreakdownImpl> get copyWith =>
      __$$RevenueBreakdownImplCopyWithImpl<_$RevenueBreakdownImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$RevenueBreakdownImplToJson(this);
  }
}

abstract class _RevenueBreakdown implements RevenueBreakdown {
  const factory _RevenueBreakdown({
    required final String key,
    required final String label,
    final double amount,
    final int count,
    final double sharePercent,
  }) = _$RevenueBreakdownImpl;

  factory _RevenueBreakdown.fromJson(Map<String, dynamic> json) =
      _$RevenueBreakdownImpl.fromJson;

  @override
  String get key;
  @override
  String get label;
  @override
  double get amount;
  @override
  int get count;
  @override
  double get sharePercent;

  /// Create a copy of RevenueBreakdown
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$RevenueBreakdownImplCopyWith<_$RevenueBreakdownImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

RevenueMonthPoint _$RevenueMonthPointFromJson(Map<String, dynamic> json) {
  return _RevenueMonthPoint.fromJson(json);
}

/// @nodoc
mixin _$RevenueMonthPoint {
  String get month => throw _privateConstructorUsedError;
  double get serviceRevenue => throw _privateConstructorUsedError;
  double get clubCardRevenue => throw _privateConstructorUsedError;
  double get totalRevenue => throw _privateConstructorUsedError;
  int get paidSalesCount => throw _privateConstructorUsedError;

  /// Serializes this RevenueMonthPoint to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of RevenueMonthPoint
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $RevenueMonthPointCopyWith<RevenueMonthPoint> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $RevenueMonthPointCopyWith<$Res> {
  factory $RevenueMonthPointCopyWith(
    RevenueMonthPoint value,
    $Res Function(RevenueMonthPoint) then,
  ) = _$RevenueMonthPointCopyWithImpl<$Res, RevenueMonthPoint>;
  @useResult
  $Res call({
    String month,
    double serviceRevenue,
    double clubCardRevenue,
    double totalRevenue,
    int paidSalesCount,
  });
}

/// @nodoc
class _$RevenueMonthPointCopyWithImpl<$Res, $Val extends RevenueMonthPoint>
    implements $RevenueMonthPointCopyWith<$Res> {
  _$RevenueMonthPointCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of RevenueMonthPoint
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? month = null,
    Object? serviceRevenue = null,
    Object? clubCardRevenue = null,
    Object? totalRevenue = null,
    Object? paidSalesCount = null,
  }) {
    return _then(
      _value.copyWith(
            month: null == month
                ? _value.month
                : month // ignore: cast_nullable_to_non_nullable
                      as String,
            serviceRevenue: null == serviceRevenue
                ? _value.serviceRevenue
                : serviceRevenue // ignore: cast_nullable_to_non_nullable
                      as double,
            clubCardRevenue: null == clubCardRevenue
                ? _value.clubCardRevenue
                : clubCardRevenue // ignore: cast_nullable_to_non_nullable
                      as double,
            totalRevenue: null == totalRevenue
                ? _value.totalRevenue
                : totalRevenue // ignore: cast_nullable_to_non_nullable
                      as double,
            paidSalesCount: null == paidSalesCount
                ? _value.paidSalesCount
                : paidSalesCount // ignore: cast_nullable_to_non_nullable
                      as int,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$RevenueMonthPointImplCopyWith<$Res>
    implements $RevenueMonthPointCopyWith<$Res> {
  factory _$$RevenueMonthPointImplCopyWith(
    _$RevenueMonthPointImpl value,
    $Res Function(_$RevenueMonthPointImpl) then,
  ) = __$$RevenueMonthPointImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String month,
    double serviceRevenue,
    double clubCardRevenue,
    double totalRevenue,
    int paidSalesCount,
  });
}

/// @nodoc
class __$$RevenueMonthPointImplCopyWithImpl<$Res>
    extends _$RevenueMonthPointCopyWithImpl<$Res, _$RevenueMonthPointImpl>
    implements _$$RevenueMonthPointImplCopyWith<$Res> {
  __$$RevenueMonthPointImplCopyWithImpl(
    _$RevenueMonthPointImpl _value,
    $Res Function(_$RevenueMonthPointImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of RevenueMonthPoint
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? month = null,
    Object? serviceRevenue = null,
    Object? clubCardRevenue = null,
    Object? totalRevenue = null,
    Object? paidSalesCount = null,
  }) {
    return _then(
      _$RevenueMonthPointImpl(
        month: null == month
            ? _value.month
            : month // ignore: cast_nullable_to_non_nullable
                  as String,
        serviceRevenue: null == serviceRevenue
            ? _value.serviceRevenue
            : serviceRevenue // ignore: cast_nullable_to_non_nullable
                  as double,
        clubCardRevenue: null == clubCardRevenue
            ? _value.clubCardRevenue
            : clubCardRevenue // ignore: cast_nullable_to_non_nullable
                  as double,
        totalRevenue: null == totalRevenue
            ? _value.totalRevenue
            : totalRevenue // ignore: cast_nullable_to_non_nullable
                  as double,
        paidSalesCount: null == paidSalesCount
            ? _value.paidSalesCount
            : paidSalesCount // ignore: cast_nullable_to_non_nullable
                  as int,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$RevenueMonthPointImpl implements _RevenueMonthPoint {
  const _$RevenueMonthPointImpl({
    required this.month,
    this.serviceRevenue = 0.0,
    this.clubCardRevenue = 0.0,
    this.totalRevenue = 0.0,
    this.paidSalesCount = 0,
  });

  factory _$RevenueMonthPointImpl.fromJson(Map<String, dynamic> json) =>
      _$$RevenueMonthPointImplFromJson(json);

  @override
  final String month;
  @override
  @JsonKey()
  final double serviceRevenue;
  @override
  @JsonKey()
  final double clubCardRevenue;
  @override
  @JsonKey()
  final double totalRevenue;
  @override
  @JsonKey()
  final int paidSalesCount;

  @override
  String toString() {
    return 'RevenueMonthPoint(month: $month, serviceRevenue: $serviceRevenue, clubCardRevenue: $clubCardRevenue, totalRevenue: $totalRevenue, paidSalesCount: $paidSalesCount)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$RevenueMonthPointImpl &&
            (identical(other.month, month) || other.month == month) &&
            (identical(other.serviceRevenue, serviceRevenue) ||
                other.serviceRevenue == serviceRevenue) &&
            (identical(other.clubCardRevenue, clubCardRevenue) ||
                other.clubCardRevenue == clubCardRevenue) &&
            (identical(other.totalRevenue, totalRevenue) ||
                other.totalRevenue == totalRevenue) &&
            (identical(other.paidSalesCount, paidSalesCount) ||
                other.paidSalesCount == paidSalesCount));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    month,
    serviceRevenue,
    clubCardRevenue,
    totalRevenue,
    paidSalesCount,
  );

  /// Create a copy of RevenueMonthPoint
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$RevenueMonthPointImplCopyWith<_$RevenueMonthPointImpl> get copyWith =>
      __$$RevenueMonthPointImplCopyWithImpl<_$RevenueMonthPointImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$RevenueMonthPointImplToJson(this);
  }
}

abstract class _RevenueMonthPoint implements RevenueMonthPoint {
  const factory _RevenueMonthPoint({
    required final String month,
    final double serviceRevenue,
    final double clubCardRevenue,
    final double totalRevenue,
    final int paidSalesCount,
  }) = _$RevenueMonthPointImpl;

  factory _RevenueMonthPoint.fromJson(Map<String, dynamic> json) =
      _$RevenueMonthPointImpl.fromJson;

  @override
  String get month;
  @override
  double get serviceRevenue;
  @override
  double get clubCardRevenue;
  @override
  double get totalRevenue;
  @override
  int get paidSalesCount;

  /// Create a copy of RevenueMonthPoint
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$RevenueMonthPointImplCopyWith<_$RevenueMonthPointImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

RevenueMetrics _$RevenueMetricsFromJson(Map<String, dynamic> json) {
  return _RevenueMetrics.fromJson(json);
}

/// @nodoc
mixin _$RevenueMetrics {
  double get totalRevenue => throw _privateConstructorUsedError;
  double get serviceRevenue => throw _privateConstructorUsedError;
  double get clubCardRevenue => throw _privateConstructorUsedError;
  int get paidSalesCount => throw _privateConstructorUsedError;
  int get serviceSalesCount => throw _privateConstructorUsedError;
  int get clubCardSalesCount => throw _privateConstructorUsedError;
  double get averageCheck => throw _privateConstructorUsedError;
  double get previousPeriodRevenue => throw _privateConstructorUsedError;
  double? get revenueGrowthPercent => throw _privateConstructorUsedError;

  /// Serializes this RevenueMetrics to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of RevenueMetrics
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $RevenueMetricsCopyWith<RevenueMetrics> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $RevenueMetricsCopyWith<$Res> {
  factory $RevenueMetricsCopyWith(
    RevenueMetrics value,
    $Res Function(RevenueMetrics) then,
  ) = _$RevenueMetricsCopyWithImpl<$Res, RevenueMetrics>;
  @useResult
  $Res call({
    double totalRevenue,
    double serviceRevenue,
    double clubCardRevenue,
    int paidSalesCount,
    int serviceSalesCount,
    int clubCardSalesCount,
    double averageCheck,
    double previousPeriodRevenue,
    double? revenueGrowthPercent,
  });
}

/// @nodoc
class _$RevenueMetricsCopyWithImpl<$Res, $Val extends RevenueMetrics>
    implements $RevenueMetricsCopyWith<$Res> {
  _$RevenueMetricsCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of RevenueMetrics
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? totalRevenue = null,
    Object? serviceRevenue = null,
    Object? clubCardRevenue = null,
    Object? paidSalesCount = null,
    Object? serviceSalesCount = null,
    Object? clubCardSalesCount = null,
    Object? averageCheck = null,
    Object? previousPeriodRevenue = null,
    Object? revenueGrowthPercent = freezed,
  }) {
    return _then(
      _value.copyWith(
            totalRevenue: null == totalRevenue
                ? _value.totalRevenue
                : totalRevenue // ignore: cast_nullable_to_non_nullable
                      as double,
            serviceRevenue: null == serviceRevenue
                ? _value.serviceRevenue
                : serviceRevenue // ignore: cast_nullable_to_non_nullable
                      as double,
            clubCardRevenue: null == clubCardRevenue
                ? _value.clubCardRevenue
                : clubCardRevenue // ignore: cast_nullable_to_non_nullable
                      as double,
            paidSalesCount: null == paidSalesCount
                ? _value.paidSalesCount
                : paidSalesCount // ignore: cast_nullable_to_non_nullable
                      as int,
            serviceSalesCount: null == serviceSalesCount
                ? _value.serviceSalesCount
                : serviceSalesCount // ignore: cast_nullable_to_non_nullable
                      as int,
            clubCardSalesCount: null == clubCardSalesCount
                ? _value.clubCardSalesCount
                : clubCardSalesCount // ignore: cast_nullable_to_non_nullable
                      as int,
            averageCheck: null == averageCheck
                ? _value.averageCheck
                : averageCheck // ignore: cast_nullable_to_non_nullable
                      as double,
            previousPeriodRevenue: null == previousPeriodRevenue
                ? _value.previousPeriodRevenue
                : previousPeriodRevenue // ignore: cast_nullable_to_non_nullable
                      as double,
            revenueGrowthPercent: freezed == revenueGrowthPercent
                ? _value.revenueGrowthPercent
                : revenueGrowthPercent // ignore: cast_nullable_to_non_nullable
                      as double?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$RevenueMetricsImplCopyWith<$Res>
    implements $RevenueMetricsCopyWith<$Res> {
  factory _$$RevenueMetricsImplCopyWith(
    _$RevenueMetricsImpl value,
    $Res Function(_$RevenueMetricsImpl) then,
  ) = __$$RevenueMetricsImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    double totalRevenue,
    double serviceRevenue,
    double clubCardRevenue,
    int paidSalesCount,
    int serviceSalesCount,
    int clubCardSalesCount,
    double averageCheck,
    double previousPeriodRevenue,
    double? revenueGrowthPercent,
  });
}

/// @nodoc
class __$$RevenueMetricsImplCopyWithImpl<$Res>
    extends _$RevenueMetricsCopyWithImpl<$Res, _$RevenueMetricsImpl>
    implements _$$RevenueMetricsImplCopyWith<$Res> {
  __$$RevenueMetricsImplCopyWithImpl(
    _$RevenueMetricsImpl _value,
    $Res Function(_$RevenueMetricsImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of RevenueMetrics
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? totalRevenue = null,
    Object? serviceRevenue = null,
    Object? clubCardRevenue = null,
    Object? paidSalesCount = null,
    Object? serviceSalesCount = null,
    Object? clubCardSalesCount = null,
    Object? averageCheck = null,
    Object? previousPeriodRevenue = null,
    Object? revenueGrowthPercent = freezed,
  }) {
    return _then(
      _$RevenueMetricsImpl(
        totalRevenue: null == totalRevenue
            ? _value.totalRevenue
            : totalRevenue // ignore: cast_nullable_to_non_nullable
                  as double,
        serviceRevenue: null == serviceRevenue
            ? _value.serviceRevenue
            : serviceRevenue // ignore: cast_nullable_to_non_nullable
                  as double,
        clubCardRevenue: null == clubCardRevenue
            ? _value.clubCardRevenue
            : clubCardRevenue // ignore: cast_nullable_to_non_nullable
                  as double,
        paidSalesCount: null == paidSalesCount
            ? _value.paidSalesCount
            : paidSalesCount // ignore: cast_nullable_to_non_nullable
                  as int,
        serviceSalesCount: null == serviceSalesCount
            ? _value.serviceSalesCount
            : serviceSalesCount // ignore: cast_nullable_to_non_nullable
                  as int,
        clubCardSalesCount: null == clubCardSalesCount
            ? _value.clubCardSalesCount
            : clubCardSalesCount // ignore: cast_nullable_to_non_nullable
                  as int,
        averageCheck: null == averageCheck
            ? _value.averageCheck
            : averageCheck // ignore: cast_nullable_to_non_nullable
                  as double,
        previousPeriodRevenue: null == previousPeriodRevenue
            ? _value.previousPeriodRevenue
            : previousPeriodRevenue // ignore: cast_nullable_to_non_nullable
                  as double,
        revenueGrowthPercent: freezed == revenueGrowthPercent
            ? _value.revenueGrowthPercent
            : revenueGrowthPercent // ignore: cast_nullable_to_non_nullable
                  as double?,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$RevenueMetricsImpl implements _RevenueMetrics {
  const _$RevenueMetricsImpl({
    this.totalRevenue = 0.0,
    this.serviceRevenue = 0.0,
    this.clubCardRevenue = 0.0,
    this.paidSalesCount = 0,
    this.serviceSalesCount = 0,
    this.clubCardSalesCount = 0,
    this.averageCheck = 0.0,
    this.previousPeriodRevenue = 0.0,
    this.revenueGrowthPercent,
  });

  factory _$RevenueMetricsImpl.fromJson(Map<String, dynamic> json) =>
      _$$RevenueMetricsImplFromJson(json);

  @override
  @JsonKey()
  final double totalRevenue;
  @override
  @JsonKey()
  final double serviceRevenue;
  @override
  @JsonKey()
  final double clubCardRevenue;
  @override
  @JsonKey()
  final int paidSalesCount;
  @override
  @JsonKey()
  final int serviceSalesCount;
  @override
  @JsonKey()
  final int clubCardSalesCount;
  @override
  @JsonKey()
  final double averageCheck;
  @override
  @JsonKey()
  final double previousPeriodRevenue;
  @override
  final double? revenueGrowthPercent;

  @override
  String toString() {
    return 'RevenueMetrics(totalRevenue: $totalRevenue, serviceRevenue: $serviceRevenue, clubCardRevenue: $clubCardRevenue, paidSalesCount: $paidSalesCount, serviceSalesCount: $serviceSalesCount, clubCardSalesCount: $clubCardSalesCount, averageCheck: $averageCheck, previousPeriodRevenue: $previousPeriodRevenue, revenueGrowthPercent: $revenueGrowthPercent)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$RevenueMetricsImpl &&
            (identical(other.totalRevenue, totalRevenue) ||
                other.totalRevenue == totalRevenue) &&
            (identical(other.serviceRevenue, serviceRevenue) ||
                other.serviceRevenue == serviceRevenue) &&
            (identical(other.clubCardRevenue, clubCardRevenue) ||
                other.clubCardRevenue == clubCardRevenue) &&
            (identical(other.paidSalesCount, paidSalesCount) ||
                other.paidSalesCount == paidSalesCount) &&
            (identical(other.serviceSalesCount, serviceSalesCount) ||
                other.serviceSalesCount == serviceSalesCount) &&
            (identical(other.clubCardSalesCount, clubCardSalesCount) ||
                other.clubCardSalesCount == clubCardSalesCount) &&
            (identical(other.averageCheck, averageCheck) ||
                other.averageCheck == averageCheck) &&
            (identical(other.previousPeriodRevenue, previousPeriodRevenue) ||
                other.previousPeriodRevenue == previousPeriodRevenue) &&
            (identical(other.revenueGrowthPercent, revenueGrowthPercent) ||
                other.revenueGrowthPercent == revenueGrowthPercent));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    totalRevenue,
    serviceRevenue,
    clubCardRevenue,
    paidSalesCount,
    serviceSalesCount,
    clubCardSalesCount,
    averageCheck,
    previousPeriodRevenue,
    revenueGrowthPercent,
  );

  /// Create a copy of RevenueMetrics
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$RevenueMetricsImplCopyWith<_$RevenueMetricsImpl> get copyWith =>
      __$$RevenueMetricsImplCopyWithImpl<_$RevenueMetricsImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$RevenueMetricsImplToJson(this);
  }
}

abstract class _RevenueMetrics implements RevenueMetrics {
  const factory _RevenueMetrics({
    final double totalRevenue,
    final double serviceRevenue,
    final double clubCardRevenue,
    final int paidSalesCount,
    final int serviceSalesCount,
    final int clubCardSalesCount,
    final double averageCheck,
    final double previousPeriodRevenue,
    final double? revenueGrowthPercent,
  }) = _$RevenueMetricsImpl;

  factory _RevenueMetrics.fromJson(Map<String, dynamic> json) =
      _$RevenueMetricsImpl.fromJson;

  @override
  double get totalRevenue;
  @override
  double get serviceRevenue;
  @override
  double get clubCardRevenue;
  @override
  int get paidSalesCount;
  @override
  int get serviceSalesCount;
  @override
  int get clubCardSalesCount;
  @override
  double get averageCheck;
  @override
  double get previousPeriodRevenue;
  @override
  double? get revenueGrowthPercent;

  /// Create a copy of RevenueMetrics
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$RevenueMetricsImplCopyWith<_$RevenueMetricsImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

RevenueReport _$RevenueReportFromJson(Map<String, dynamic> json) {
  return _RevenueReport.fromJson(json);
}

/// @nodoc
mixin _$RevenueReport {
  String get periodStart => throw _privateConstructorUsedError;
  String get periodEnd => throw _privateConstructorUsedError;
  String get timezone => throw _privateConstructorUsedError;
  DateTime get generatedAt => throw _privateConstructorUsedError;
  bool get isProvisional => throw _privateConstructorUsedError;
  bool get canRebuild => throw _privateConstructorUsedError;
  RevenueMetrics get metrics => throw _privateConstructorUsedError;
  List<RevenueBreakdown> get breakdown => throw _privateConstructorUsedError;
  List<RevenueMonthPoint> get monthly => throw _privateConstructorUsedError;

  /// Serializes this RevenueReport to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of RevenueReport
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $RevenueReportCopyWith<RevenueReport> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $RevenueReportCopyWith<$Res> {
  factory $RevenueReportCopyWith(
    RevenueReport value,
    $Res Function(RevenueReport) then,
  ) = _$RevenueReportCopyWithImpl<$Res, RevenueReport>;
  @useResult
  $Res call({
    String periodStart,
    String periodEnd,
    String timezone,
    DateTime generatedAt,
    bool isProvisional,
    bool canRebuild,
    RevenueMetrics metrics,
    List<RevenueBreakdown> breakdown,
    List<RevenueMonthPoint> monthly,
  });

  $RevenueMetricsCopyWith<$Res> get metrics;
}

/// @nodoc
class _$RevenueReportCopyWithImpl<$Res, $Val extends RevenueReport>
    implements $RevenueReportCopyWith<$Res> {
  _$RevenueReportCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of RevenueReport
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? periodStart = null,
    Object? periodEnd = null,
    Object? timezone = null,
    Object? generatedAt = null,
    Object? isProvisional = null,
    Object? canRebuild = null,
    Object? metrics = null,
    Object? breakdown = null,
    Object? monthly = null,
  }) {
    return _then(
      _value.copyWith(
            periodStart: null == periodStart
                ? _value.periodStart
                : periodStart // ignore: cast_nullable_to_non_nullable
                      as String,
            periodEnd: null == periodEnd
                ? _value.periodEnd
                : periodEnd // ignore: cast_nullable_to_non_nullable
                      as String,
            timezone: null == timezone
                ? _value.timezone
                : timezone // ignore: cast_nullable_to_non_nullable
                      as String,
            generatedAt: null == generatedAt
                ? _value.generatedAt
                : generatedAt // ignore: cast_nullable_to_non_nullable
                      as DateTime,
            isProvisional: null == isProvisional
                ? _value.isProvisional
                : isProvisional // ignore: cast_nullable_to_non_nullable
                      as bool,
            canRebuild: null == canRebuild
                ? _value.canRebuild
                : canRebuild // ignore: cast_nullable_to_non_nullable
                      as bool,
            metrics: null == metrics
                ? _value.metrics
                : metrics // ignore: cast_nullable_to_non_nullable
                      as RevenueMetrics,
            breakdown: null == breakdown
                ? _value.breakdown
                : breakdown // ignore: cast_nullable_to_non_nullable
                      as List<RevenueBreakdown>,
            monthly: null == monthly
                ? _value.monthly
                : monthly // ignore: cast_nullable_to_non_nullable
                      as List<RevenueMonthPoint>,
          )
          as $Val,
    );
  }

  /// Create a copy of RevenueReport
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $RevenueMetricsCopyWith<$Res> get metrics {
    return $RevenueMetricsCopyWith<$Res>(_value.metrics, (value) {
      return _then(_value.copyWith(metrics: value) as $Val);
    });
  }
}

/// @nodoc
abstract class _$$RevenueReportImplCopyWith<$Res>
    implements $RevenueReportCopyWith<$Res> {
  factory _$$RevenueReportImplCopyWith(
    _$RevenueReportImpl value,
    $Res Function(_$RevenueReportImpl) then,
  ) = __$$RevenueReportImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String periodStart,
    String periodEnd,
    String timezone,
    DateTime generatedAt,
    bool isProvisional,
    bool canRebuild,
    RevenueMetrics metrics,
    List<RevenueBreakdown> breakdown,
    List<RevenueMonthPoint> monthly,
  });

  @override
  $RevenueMetricsCopyWith<$Res> get metrics;
}

/// @nodoc
class __$$RevenueReportImplCopyWithImpl<$Res>
    extends _$RevenueReportCopyWithImpl<$Res, _$RevenueReportImpl>
    implements _$$RevenueReportImplCopyWith<$Res> {
  __$$RevenueReportImplCopyWithImpl(
    _$RevenueReportImpl _value,
    $Res Function(_$RevenueReportImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of RevenueReport
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? periodStart = null,
    Object? periodEnd = null,
    Object? timezone = null,
    Object? generatedAt = null,
    Object? isProvisional = null,
    Object? canRebuild = null,
    Object? metrics = null,
    Object? breakdown = null,
    Object? monthly = null,
  }) {
    return _then(
      _$RevenueReportImpl(
        periodStart: null == periodStart
            ? _value.periodStart
            : periodStart // ignore: cast_nullable_to_non_nullable
                  as String,
        periodEnd: null == periodEnd
            ? _value.periodEnd
            : periodEnd // ignore: cast_nullable_to_non_nullable
                  as String,
        timezone: null == timezone
            ? _value.timezone
            : timezone // ignore: cast_nullable_to_non_nullable
                  as String,
        generatedAt: null == generatedAt
            ? _value.generatedAt
            : generatedAt // ignore: cast_nullable_to_non_nullable
                  as DateTime,
        isProvisional: null == isProvisional
            ? _value.isProvisional
            : isProvisional // ignore: cast_nullable_to_non_nullable
                  as bool,
        canRebuild: null == canRebuild
            ? _value.canRebuild
            : canRebuild // ignore: cast_nullable_to_non_nullable
                  as bool,
        metrics: null == metrics
            ? _value.metrics
            : metrics // ignore: cast_nullable_to_non_nullable
                  as RevenueMetrics,
        breakdown: null == breakdown
            ? _value._breakdown
            : breakdown // ignore: cast_nullable_to_non_nullable
                  as List<RevenueBreakdown>,
        monthly: null == monthly
            ? _value._monthly
            : monthly // ignore: cast_nullable_to_non_nullable
                  as List<RevenueMonthPoint>,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$RevenueReportImpl implements _RevenueReport {
  const _$RevenueReportImpl({
    required this.periodStart,
    required this.periodEnd,
    required this.timezone,
    required this.generatedAt,
    this.isProvisional = false,
    this.canRebuild = false,
    required this.metrics,
    final List<RevenueBreakdown> breakdown = const <RevenueBreakdown>[],
    final List<RevenueMonthPoint> monthly = const <RevenueMonthPoint>[],
  }) : _breakdown = breakdown,
       _monthly = monthly;

  factory _$RevenueReportImpl.fromJson(Map<String, dynamic> json) =>
      _$$RevenueReportImplFromJson(json);

  @override
  final String periodStart;
  @override
  final String periodEnd;
  @override
  final String timezone;
  @override
  final DateTime generatedAt;
  @override
  @JsonKey()
  final bool isProvisional;
  @override
  @JsonKey()
  final bool canRebuild;
  @override
  final RevenueMetrics metrics;
  final List<RevenueBreakdown> _breakdown;
  @override
  @JsonKey()
  List<RevenueBreakdown> get breakdown {
    if (_breakdown is EqualUnmodifiableListView) return _breakdown;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_breakdown);
  }

  final List<RevenueMonthPoint> _monthly;
  @override
  @JsonKey()
  List<RevenueMonthPoint> get monthly {
    if (_monthly is EqualUnmodifiableListView) return _monthly;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_monthly);
  }

  @override
  String toString() {
    return 'RevenueReport(periodStart: $periodStart, periodEnd: $periodEnd, timezone: $timezone, generatedAt: $generatedAt, isProvisional: $isProvisional, canRebuild: $canRebuild, metrics: $metrics, breakdown: $breakdown, monthly: $monthly)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$RevenueReportImpl &&
            (identical(other.periodStart, periodStart) ||
                other.periodStart == periodStart) &&
            (identical(other.periodEnd, periodEnd) ||
                other.periodEnd == periodEnd) &&
            (identical(other.timezone, timezone) ||
                other.timezone == timezone) &&
            (identical(other.generatedAt, generatedAt) ||
                other.generatedAt == generatedAt) &&
            (identical(other.isProvisional, isProvisional) ||
                other.isProvisional == isProvisional) &&
            (identical(other.canRebuild, canRebuild) ||
                other.canRebuild == canRebuild) &&
            (identical(other.metrics, metrics) || other.metrics == metrics) &&
            const DeepCollectionEquality().equals(
              other._breakdown,
              _breakdown,
            ) &&
            const DeepCollectionEquality().equals(other._monthly, _monthly));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    periodStart,
    periodEnd,
    timezone,
    generatedAt,
    isProvisional,
    canRebuild,
    metrics,
    const DeepCollectionEquality().hash(_breakdown),
    const DeepCollectionEquality().hash(_monthly),
  );

  /// Create a copy of RevenueReport
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$RevenueReportImplCopyWith<_$RevenueReportImpl> get copyWith =>
      __$$RevenueReportImplCopyWithImpl<_$RevenueReportImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$RevenueReportImplToJson(this);
  }
}

abstract class _RevenueReport implements RevenueReport {
  const factory _RevenueReport({
    required final String periodStart,
    required final String periodEnd,
    required final String timezone,
    required final DateTime generatedAt,
    final bool isProvisional,
    final bool canRebuild,
    required final RevenueMetrics metrics,
    final List<RevenueBreakdown> breakdown,
    final List<RevenueMonthPoint> monthly,
  }) = _$RevenueReportImpl;

  factory _RevenueReport.fromJson(Map<String, dynamic> json) =
      _$RevenueReportImpl.fromJson;

  @override
  String get periodStart;
  @override
  String get periodEnd;
  @override
  String get timezone;
  @override
  DateTime get generatedAt;
  @override
  bool get isProvisional;
  @override
  bool get canRebuild;
  @override
  RevenueMetrics get metrics;
  @override
  List<RevenueBreakdown> get breakdown;
  @override
  List<RevenueMonthPoint> get monthly;

  /// Create a copy of RevenueReport
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$RevenueReportImplCopyWith<_$RevenueReportImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
