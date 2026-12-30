// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'club_card_sales_report.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

ClubCardSalesTariffRow _$ClubCardSalesTariffRowFromJson(
  Map<String, dynamic> json,
) {
  return _ClubCardSalesTariffRow.fromJson(json);
}

/// @nodoc
mixin _$ClubCardSalesTariffRow {
  String get tariffId => throw _privateConstructorUsedError;
  String get tariffName => throw _privateConstructorUsedError;
  int get soldCount => throw _privateConstructorUsedError;
  int get paidCount => throw _privateConstructorUsedError;
  double get revenue => throw _privateConstructorUsedError;
  double get sharePercent => throw _privateConstructorUsedError;

  /// Serializes this ClubCardSalesTariffRow to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of ClubCardSalesTariffRow
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $ClubCardSalesTariffRowCopyWith<ClubCardSalesTariffRow> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $ClubCardSalesTariffRowCopyWith<$Res> {
  factory $ClubCardSalesTariffRowCopyWith(
    ClubCardSalesTariffRow value,
    $Res Function(ClubCardSalesTariffRow) then,
  ) = _$ClubCardSalesTariffRowCopyWithImpl<$Res, ClubCardSalesTariffRow>;
  @useResult
  $Res call({
    String tariffId,
    String tariffName,
    int soldCount,
    int paidCount,
    double revenue,
    double sharePercent,
  });
}

/// @nodoc
class _$ClubCardSalesTariffRowCopyWithImpl<
  $Res,
  $Val extends ClubCardSalesTariffRow
>
    implements $ClubCardSalesTariffRowCopyWith<$Res> {
  _$ClubCardSalesTariffRowCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of ClubCardSalesTariffRow
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? tariffId = null,
    Object? tariffName = null,
    Object? soldCount = null,
    Object? paidCount = null,
    Object? revenue = null,
    Object? sharePercent = null,
  }) {
    return _then(
      _value.copyWith(
            tariffId: null == tariffId
                ? _value.tariffId
                : tariffId // ignore: cast_nullable_to_non_nullable
                      as String,
            tariffName: null == tariffName
                ? _value.tariffName
                : tariffName // ignore: cast_nullable_to_non_nullable
                      as String,
            soldCount: null == soldCount
                ? _value.soldCount
                : soldCount // ignore: cast_nullable_to_non_nullable
                      as int,
            paidCount: null == paidCount
                ? _value.paidCount
                : paidCount // ignore: cast_nullable_to_non_nullable
                      as int,
            revenue: null == revenue
                ? _value.revenue
                : revenue // ignore: cast_nullable_to_non_nullable
                      as double,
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
abstract class _$$ClubCardSalesTariffRowImplCopyWith<$Res>
    implements $ClubCardSalesTariffRowCopyWith<$Res> {
  factory _$$ClubCardSalesTariffRowImplCopyWith(
    _$ClubCardSalesTariffRowImpl value,
    $Res Function(_$ClubCardSalesTariffRowImpl) then,
  ) = __$$ClubCardSalesTariffRowImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String tariffId,
    String tariffName,
    int soldCount,
    int paidCount,
    double revenue,
    double sharePercent,
  });
}

/// @nodoc
class __$$ClubCardSalesTariffRowImplCopyWithImpl<$Res>
    extends
        _$ClubCardSalesTariffRowCopyWithImpl<$Res, _$ClubCardSalesTariffRowImpl>
    implements _$$ClubCardSalesTariffRowImplCopyWith<$Res> {
  __$$ClubCardSalesTariffRowImplCopyWithImpl(
    _$ClubCardSalesTariffRowImpl _value,
    $Res Function(_$ClubCardSalesTariffRowImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of ClubCardSalesTariffRow
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? tariffId = null,
    Object? tariffName = null,
    Object? soldCount = null,
    Object? paidCount = null,
    Object? revenue = null,
    Object? sharePercent = null,
  }) {
    return _then(
      _$ClubCardSalesTariffRowImpl(
        tariffId: null == tariffId
            ? _value.tariffId
            : tariffId // ignore: cast_nullable_to_non_nullable
                  as String,
        tariffName: null == tariffName
            ? _value.tariffName
            : tariffName // ignore: cast_nullable_to_non_nullable
                  as String,
        soldCount: null == soldCount
            ? _value.soldCount
            : soldCount // ignore: cast_nullable_to_non_nullable
                  as int,
        paidCount: null == paidCount
            ? _value.paidCount
            : paidCount // ignore: cast_nullable_to_non_nullable
                  as int,
        revenue: null == revenue
            ? _value.revenue
            : revenue // ignore: cast_nullable_to_non_nullable
                  as double,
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
class _$ClubCardSalesTariffRowImpl implements _ClubCardSalesTariffRow {
  const _$ClubCardSalesTariffRowImpl({
    required this.tariffId,
    required this.tariffName,
    this.soldCount = 0,
    this.paidCount = 0,
    this.revenue = 0.0,
    this.sharePercent = 0.0,
  });

  factory _$ClubCardSalesTariffRowImpl.fromJson(Map<String, dynamic> json) =>
      _$$ClubCardSalesTariffRowImplFromJson(json);

  @override
  final String tariffId;
  @override
  final String tariffName;
  @override
  @JsonKey()
  final int soldCount;
  @override
  @JsonKey()
  final int paidCount;
  @override
  @JsonKey()
  final double revenue;
  @override
  @JsonKey()
  final double sharePercent;

  @override
  String toString() {
    return 'ClubCardSalesTariffRow(tariffId: $tariffId, tariffName: $tariffName, soldCount: $soldCount, paidCount: $paidCount, revenue: $revenue, sharePercent: $sharePercent)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$ClubCardSalesTariffRowImpl &&
            (identical(other.tariffId, tariffId) ||
                other.tariffId == tariffId) &&
            (identical(other.tariffName, tariffName) ||
                other.tariffName == tariffName) &&
            (identical(other.soldCount, soldCount) ||
                other.soldCount == soldCount) &&
            (identical(other.paidCount, paidCount) ||
                other.paidCount == paidCount) &&
            (identical(other.revenue, revenue) || other.revenue == revenue) &&
            (identical(other.sharePercent, sharePercent) ||
                other.sharePercent == sharePercent));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    tariffId,
    tariffName,
    soldCount,
    paidCount,
    revenue,
    sharePercent,
  );

  /// Create a copy of ClubCardSalesTariffRow
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$ClubCardSalesTariffRowImplCopyWith<_$ClubCardSalesTariffRowImpl>
  get copyWith =>
      __$$ClubCardSalesTariffRowImplCopyWithImpl<_$ClubCardSalesTariffRowImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$ClubCardSalesTariffRowImplToJson(this);
  }
}

abstract class _ClubCardSalesTariffRow implements ClubCardSalesTariffRow {
  const factory _ClubCardSalesTariffRow({
    required final String tariffId,
    required final String tariffName,
    final int soldCount,
    final int paidCount,
    final double revenue,
    final double sharePercent,
  }) = _$ClubCardSalesTariffRowImpl;

  factory _ClubCardSalesTariffRow.fromJson(Map<String, dynamic> json) =
      _$ClubCardSalesTariffRowImpl.fromJson;

  @override
  String get tariffId;
  @override
  String get tariffName;
  @override
  int get soldCount;
  @override
  int get paidCount;
  @override
  double get revenue;
  @override
  double get sharePercent;

  /// Create a copy of ClubCardSalesTariffRow
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$ClubCardSalesTariffRowImplCopyWith<_$ClubCardSalesTariffRowImpl>
  get copyWith => throw _privateConstructorUsedError;
}

ClubCardSalesMonthPoint _$ClubCardSalesMonthPointFromJson(
  Map<String, dynamic> json,
) {
  return _ClubCardSalesMonthPoint.fromJson(json);
}

/// @nodoc
mixin _$ClubCardSalesMonthPoint {
  String get month => throw _privateConstructorUsedError;
  int get soldCount => throw _privateConstructorUsedError;
  int get paidCount => throw _privateConstructorUsedError;
  double get revenue => throw _privateConstructorUsedError;

  /// Serializes this ClubCardSalesMonthPoint to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of ClubCardSalesMonthPoint
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $ClubCardSalesMonthPointCopyWith<ClubCardSalesMonthPoint> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $ClubCardSalesMonthPointCopyWith<$Res> {
  factory $ClubCardSalesMonthPointCopyWith(
    ClubCardSalesMonthPoint value,
    $Res Function(ClubCardSalesMonthPoint) then,
  ) = _$ClubCardSalesMonthPointCopyWithImpl<$Res, ClubCardSalesMonthPoint>;
  @useResult
  $Res call({String month, int soldCount, int paidCount, double revenue});
}

/// @nodoc
class _$ClubCardSalesMonthPointCopyWithImpl<
  $Res,
  $Val extends ClubCardSalesMonthPoint
>
    implements $ClubCardSalesMonthPointCopyWith<$Res> {
  _$ClubCardSalesMonthPointCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of ClubCardSalesMonthPoint
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? month = null,
    Object? soldCount = null,
    Object? paidCount = null,
    Object? revenue = null,
  }) {
    return _then(
      _value.copyWith(
            month: null == month
                ? _value.month
                : month // ignore: cast_nullable_to_non_nullable
                      as String,
            soldCount: null == soldCount
                ? _value.soldCount
                : soldCount // ignore: cast_nullable_to_non_nullable
                      as int,
            paidCount: null == paidCount
                ? _value.paidCount
                : paidCount // ignore: cast_nullable_to_non_nullable
                      as int,
            revenue: null == revenue
                ? _value.revenue
                : revenue // ignore: cast_nullable_to_non_nullable
                      as double,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$ClubCardSalesMonthPointImplCopyWith<$Res>
    implements $ClubCardSalesMonthPointCopyWith<$Res> {
  factory _$$ClubCardSalesMonthPointImplCopyWith(
    _$ClubCardSalesMonthPointImpl value,
    $Res Function(_$ClubCardSalesMonthPointImpl) then,
  ) = __$$ClubCardSalesMonthPointImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({String month, int soldCount, int paidCount, double revenue});
}

/// @nodoc
class __$$ClubCardSalesMonthPointImplCopyWithImpl<$Res>
    extends
        _$ClubCardSalesMonthPointCopyWithImpl<
          $Res,
          _$ClubCardSalesMonthPointImpl
        >
    implements _$$ClubCardSalesMonthPointImplCopyWith<$Res> {
  __$$ClubCardSalesMonthPointImplCopyWithImpl(
    _$ClubCardSalesMonthPointImpl _value,
    $Res Function(_$ClubCardSalesMonthPointImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of ClubCardSalesMonthPoint
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? month = null,
    Object? soldCount = null,
    Object? paidCount = null,
    Object? revenue = null,
  }) {
    return _then(
      _$ClubCardSalesMonthPointImpl(
        month: null == month
            ? _value.month
            : month // ignore: cast_nullable_to_non_nullable
                  as String,
        soldCount: null == soldCount
            ? _value.soldCount
            : soldCount // ignore: cast_nullable_to_non_nullable
                  as int,
        paidCount: null == paidCount
            ? _value.paidCount
            : paidCount // ignore: cast_nullable_to_non_nullable
                  as int,
        revenue: null == revenue
            ? _value.revenue
            : revenue // ignore: cast_nullable_to_non_nullable
                  as double,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$ClubCardSalesMonthPointImpl implements _ClubCardSalesMonthPoint {
  const _$ClubCardSalesMonthPointImpl({
    required this.month,
    this.soldCount = 0,
    this.paidCount = 0,
    this.revenue = 0.0,
  });

  factory _$ClubCardSalesMonthPointImpl.fromJson(Map<String, dynamic> json) =>
      _$$ClubCardSalesMonthPointImplFromJson(json);

  @override
  final String month;
  @override
  @JsonKey()
  final int soldCount;
  @override
  @JsonKey()
  final int paidCount;
  @override
  @JsonKey()
  final double revenue;

  @override
  String toString() {
    return 'ClubCardSalesMonthPoint(month: $month, soldCount: $soldCount, paidCount: $paidCount, revenue: $revenue)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$ClubCardSalesMonthPointImpl &&
            (identical(other.month, month) || other.month == month) &&
            (identical(other.soldCount, soldCount) ||
                other.soldCount == soldCount) &&
            (identical(other.paidCount, paidCount) ||
                other.paidCount == paidCount) &&
            (identical(other.revenue, revenue) || other.revenue == revenue));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode =>
      Object.hash(runtimeType, month, soldCount, paidCount, revenue);

  /// Create a copy of ClubCardSalesMonthPoint
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$ClubCardSalesMonthPointImplCopyWith<_$ClubCardSalesMonthPointImpl>
  get copyWith =>
      __$$ClubCardSalesMonthPointImplCopyWithImpl<
        _$ClubCardSalesMonthPointImpl
      >(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$ClubCardSalesMonthPointImplToJson(this);
  }
}

abstract class _ClubCardSalesMonthPoint implements ClubCardSalesMonthPoint {
  const factory _ClubCardSalesMonthPoint({
    required final String month,
    final int soldCount,
    final int paidCount,
    final double revenue,
  }) = _$ClubCardSalesMonthPointImpl;

  factory _ClubCardSalesMonthPoint.fromJson(Map<String, dynamic> json) =
      _$ClubCardSalesMonthPointImpl.fromJson;

  @override
  String get month;
  @override
  int get soldCount;
  @override
  int get paidCount;
  @override
  double get revenue;

  /// Create a copy of ClubCardSalesMonthPoint
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$ClubCardSalesMonthPointImplCopyWith<_$ClubCardSalesMonthPointImpl>
  get copyWith => throw _privateConstructorUsedError;
}

ClubCardSalesMetrics _$ClubCardSalesMetricsFromJson(Map<String, dynamic> json) {
  return _ClubCardSalesMetrics.fromJson(json);
}

/// @nodoc
mixin _$ClubCardSalesMetrics {
  int get totalSold => throw _privateConstructorUsedError;
  int get totalPaid => throw _privateConstructorUsedError;
  double get totalRevenue => throw _privateConstructorUsedError;
  double get averagePrice => throw _privateConstructorUsedError;

  /// Serializes this ClubCardSalesMetrics to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of ClubCardSalesMetrics
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $ClubCardSalesMetricsCopyWith<ClubCardSalesMetrics> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $ClubCardSalesMetricsCopyWith<$Res> {
  factory $ClubCardSalesMetricsCopyWith(
    ClubCardSalesMetrics value,
    $Res Function(ClubCardSalesMetrics) then,
  ) = _$ClubCardSalesMetricsCopyWithImpl<$Res, ClubCardSalesMetrics>;
  @useResult
  $Res call({
    int totalSold,
    int totalPaid,
    double totalRevenue,
    double averagePrice,
  });
}

/// @nodoc
class _$ClubCardSalesMetricsCopyWithImpl<
  $Res,
  $Val extends ClubCardSalesMetrics
>
    implements $ClubCardSalesMetricsCopyWith<$Res> {
  _$ClubCardSalesMetricsCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of ClubCardSalesMetrics
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? totalSold = null,
    Object? totalPaid = null,
    Object? totalRevenue = null,
    Object? averagePrice = null,
  }) {
    return _then(
      _value.copyWith(
            totalSold: null == totalSold
                ? _value.totalSold
                : totalSold // ignore: cast_nullable_to_non_nullable
                      as int,
            totalPaid: null == totalPaid
                ? _value.totalPaid
                : totalPaid // ignore: cast_nullable_to_non_nullable
                      as int,
            totalRevenue: null == totalRevenue
                ? _value.totalRevenue
                : totalRevenue // ignore: cast_nullable_to_non_nullable
                      as double,
            averagePrice: null == averagePrice
                ? _value.averagePrice
                : averagePrice // ignore: cast_nullable_to_non_nullable
                      as double,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$ClubCardSalesMetricsImplCopyWith<$Res>
    implements $ClubCardSalesMetricsCopyWith<$Res> {
  factory _$$ClubCardSalesMetricsImplCopyWith(
    _$ClubCardSalesMetricsImpl value,
    $Res Function(_$ClubCardSalesMetricsImpl) then,
  ) = __$$ClubCardSalesMetricsImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    int totalSold,
    int totalPaid,
    double totalRevenue,
    double averagePrice,
  });
}

/// @nodoc
class __$$ClubCardSalesMetricsImplCopyWithImpl<$Res>
    extends _$ClubCardSalesMetricsCopyWithImpl<$Res, _$ClubCardSalesMetricsImpl>
    implements _$$ClubCardSalesMetricsImplCopyWith<$Res> {
  __$$ClubCardSalesMetricsImplCopyWithImpl(
    _$ClubCardSalesMetricsImpl _value,
    $Res Function(_$ClubCardSalesMetricsImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of ClubCardSalesMetrics
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? totalSold = null,
    Object? totalPaid = null,
    Object? totalRevenue = null,
    Object? averagePrice = null,
  }) {
    return _then(
      _$ClubCardSalesMetricsImpl(
        totalSold: null == totalSold
            ? _value.totalSold
            : totalSold // ignore: cast_nullable_to_non_nullable
                  as int,
        totalPaid: null == totalPaid
            ? _value.totalPaid
            : totalPaid // ignore: cast_nullable_to_non_nullable
                  as int,
        totalRevenue: null == totalRevenue
            ? _value.totalRevenue
            : totalRevenue // ignore: cast_nullable_to_non_nullable
                  as double,
        averagePrice: null == averagePrice
            ? _value.averagePrice
            : averagePrice // ignore: cast_nullable_to_non_nullable
                  as double,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$ClubCardSalesMetricsImpl implements _ClubCardSalesMetrics {
  const _$ClubCardSalesMetricsImpl({
    this.totalSold = 0,
    this.totalPaid = 0,
    this.totalRevenue = 0.0,
    this.averagePrice = 0.0,
  });

  factory _$ClubCardSalesMetricsImpl.fromJson(Map<String, dynamic> json) =>
      _$$ClubCardSalesMetricsImplFromJson(json);

  @override
  @JsonKey()
  final int totalSold;
  @override
  @JsonKey()
  final int totalPaid;
  @override
  @JsonKey()
  final double totalRevenue;
  @override
  @JsonKey()
  final double averagePrice;

  @override
  String toString() {
    return 'ClubCardSalesMetrics(totalSold: $totalSold, totalPaid: $totalPaid, totalRevenue: $totalRevenue, averagePrice: $averagePrice)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$ClubCardSalesMetricsImpl &&
            (identical(other.totalSold, totalSold) ||
                other.totalSold == totalSold) &&
            (identical(other.totalPaid, totalPaid) ||
                other.totalPaid == totalPaid) &&
            (identical(other.totalRevenue, totalRevenue) ||
                other.totalRevenue == totalRevenue) &&
            (identical(other.averagePrice, averagePrice) ||
                other.averagePrice == averagePrice));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    totalSold,
    totalPaid,
    totalRevenue,
    averagePrice,
  );

  /// Create a copy of ClubCardSalesMetrics
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$ClubCardSalesMetricsImplCopyWith<_$ClubCardSalesMetricsImpl>
  get copyWith =>
      __$$ClubCardSalesMetricsImplCopyWithImpl<_$ClubCardSalesMetricsImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$ClubCardSalesMetricsImplToJson(this);
  }
}

abstract class _ClubCardSalesMetrics implements ClubCardSalesMetrics {
  const factory _ClubCardSalesMetrics({
    final int totalSold,
    final int totalPaid,
    final double totalRevenue,
    final double averagePrice,
  }) = _$ClubCardSalesMetricsImpl;

  factory _ClubCardSalesMetrics.fromJson(Map<String, dynamic> json) =
      _$ClubCardSalesMetricsImpl.fromJson;

  @override
  int get totalSold;
  @override
  int get totalPaid;
  @override
  double get totalRevenue;
  @override
  double get averagePrice;

  /// Create a copy of ClubCardSalesMetrics
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$ClubCardSalesMetricsImplCopyWith<_$ClubCardSalesMetricsImpl>
  get copyWith => throw _privateConstructorUsedError;
}

ClubCardSalesReport _$ClubCardSalesReportFromJson(Map<String, dynamic> json) {
  return _ClubCardSalesReport.fromJson(json);
}

/// @nodoc
mixin _$ClubCardSalesReport {
  String get periodStart => throw _privateConstructorUsedError;
  String get periodEnd => throw _privateConstructorUsedError;
  String get timezone => throw _privateConstructorUsedError;
  DateTime get generatedAt => throw _privateConstructorUsedError;
  bool get isProvisional => throw _privateConstructorUsedError;
  bool get canRebuild => throw _privateConstructorUsedError;
  ClubCardSalesMetrics get metrics => throw _privateConstructorUsedError;
  List<ClubCardSalesTariffRow> get tariffs =>
      throw _privateConstructorUsedError;
  List<ClubCardSalesMonthPoint> get monthly =>
      throw _privateConstructorUsedError;

  /// Serializes this ClubCardSalesReport to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of ClubCardSalesReport
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $ClubCardSalesReportCopyWith<ClubCardSalesReport> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $ClubCardSalesReportCopyWith<$Res> {
  factory $ClubCardSalesReportCopyWith(
    ClubCardSalesReport value,
    $Res Function(ClubCardSalesReport) then,
  ) = _$ClubCardSalesReportCopyWithImpl<$Res, ClubCardSalesReport>;
  @useResult
  $Res call({
    String periodStart,
    String periodEnd,
    String timezone,
    DateTime generatedAt,
    bool isProvisional,
    bool canRebuild,
    ClubCardSalesMetrics metrics,
    List<ClubCardSalesTariffRow> tariffs,
    List<ClubCardSalesMonthPoint> monthly,
  });

  $ClubCardSalesMetricsCopyWith<$Res> get metrics;
}

/// @nodoc
class _$ClubCardSalesReportCopyWithImpl<$Res, $Val extends ClubCardSalesReport>
    implements $ClubCardSalesReportCopyWith<$Res> {
  _$ClubCardSalesReportCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of ClubCardSalesReport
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
    Object? tariffs = null,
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
                      as ClubCardSalesMetrics,
            tariffs: null == tariffs
                ? _value.tariffs
                : tariffs // ignore: cast_nullable_to_non_nullable
                      as List<ClubCardSalesTariffRow>,
            monthly: null == monthly
                ? _value.monthly
                : monthly // ignore: cast_nullable_to_non_nullable
                      as List<ClubCardSalesMonthPoint>,
          )
          as $Val,
    );
  }

  /// Create a copy of ClubCardSalesReport
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $ClubCardSalesMetricsCopyWith<$Res> get metrics {
    return $ClubCardSalesMetricsCopyWith<$Res>(_value.metrics, (value) {
      return _then(_value.copyWith(metrics: value) as $Val);
    });
  }
}

/// @nodoc
abstract class _$$ClubCardSalesReportImplCopyWith<$Res>
    implements $ClubCardSalesReportCopyWith<$Res> {
  factory _$$ClubCardSalesReportImplCopyWith(
    _$ClubCardSalesReportImpl value,
    $Res Function(_$ClubCardSalesReportImpl) then,
  ) = __$$ClubCardSalesReportImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String periodStart,
    String periodEnd,
    String timezone,
    DateTime generatedAt,
    bool isProvisional,
    bool canRebuild,
    ClubCardSalesMetrics metrics,
    List<ClubCardSalesTariffRow> tariffs,
    List<ClubCardSalesMonthPoint> monthly,
  });

  @override
  $ClubCardSalesMetricsCopyWith<$Res> get metrics;
}

/// @nodoc
class __$$ClubCardSalesReportImplCopyWithImpl<$Res>
    extends _$ClubCardSalesReportCopyWithImpl<$Res, _$ClubCardSalesReportImpl>
    implements _$$ClubCardSalesReportImplCopyWith<$Res> {
  __$$ClubCardSalesReportImplCopyWithImpl(
    _$ClubCardSalesReportImpl _value,
    $Res Function(_$ClubCardSalesReportImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of ClubCardSalesReport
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
    Object? tariffs = null,
    Object? monthly = null,
  }) {
    return _then(
      _$ClubCardSalesReportImpl(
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
                  as ClubCardSalesMetrics,
        tariffs: null == tariffs
            ? _value._tariffs
            : tariffs // ignore: cast_nullable_to_non_nullable
                  as List<ClubCardSalesTariffRow>,
        monthly: null == monthly
            ? _value._monthly
            : monthly // ignore: cast_nullable_to_non_nullable
                  as List<ClubCardSalesMonthPoint>,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$ClubCardSalesReportImpl implements _ClubCardSalesReport {
  const _$ClubCardSalesReportImpl({
    required this.periodStart,
    required this.periodEnd,
    required this.timezone,
    required this.generatedAt,
    this.isProvisional = false,
    this.canRebuild = false,
    required this.metrics,
    final List<ClubCardSalesTariffRow> tariffs =
        const <ClubCardSalesTariffRow>[],
    final List<ClubCardSalesMonthPoint> monthly =
        const <ClubCardSalesMonthPoint>[],
  }) : _tariffs = tariffs,
       _monthly = monthly;

  factory _$ClubCardSalesReportImpl.fromJson(Map<String, dynamic> json) =>
      _$$ClubCardSalesReportImplFromJson(json);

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
  final ClubCardSalesMetrics metrics;
  final List<ClubCardSalesTariffRow> _tariffs;
  @override
  @JsonKey()
  List<ClubCardSalesTariffRow> get tariffs {
    if (_tariffs is EqualUnmodifiableListView) return _tariffs;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_tariffs);
  }

  final List<ClubCardSalesMonthPoint> _monthly;
  @override
  @JsonKey()
  List<ClubCardSalesMonthPoint> get monthly {
    if (_monthly is EqualUnmodifiableListView) return _monthly;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_monthly);
  }

  @override
  String toString() {
    return 'ClubCardSalesReport(periodStart: $periodStart, periodEnd: $periodEnd, timezone: $timezone, generatedAt: $generatedAt, isProvisional: $isProvisional, canRebuild: $canRebuild, metrics: $metrics, tariffs: $tariffs, monthly: $monthly)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$ClubCardSalesReportImpl &&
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
            const DeepCollectionEquality().equals(other._tariffs, _tariffs) &&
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
    const DeepCollectionEquality().hash(_tariffs),
    const DeepCollectionEquality().hash(_monthly),
  );

  /// Create a copy of ClubCardSalesReport
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$ClubCardSalesReportImplCopyWith<_$ClubCardSalesReportImpl> get copyWith =>
      __$$ClubCardSalesReportImplCopyWithImpl<_$ClubCardSalesReportImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$ClubCardSalesReportImplToJson(this);
  }
}

abstract class _ClubCardSalesReport implements ClubCardSalesReport {
  const factory _ClubCardSalesReport({
    required final String periodStart,
    required final String periodEnd,
    required final String timezone,
    required final DateTime generatedAt,
    final bool isProvisional,
    final bool canRebuild,
    required final ClubCardSalesMetrics metrics,
    final List<ClubCardSalesTariffRow> tariffs,
    final List<ClubCardSalesMonthPoint> monthly,
  }) = _$ClubCardSalesReportImpl;

  factory _ClubCardSalesReport.fromJson(Map<String, dynamic> json) =
      _$ClubCardSalesReportImpl.fromJson;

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
  ClubCardSalesMetrics get metrics;
  @override
  List<ClubCardSalesTariffRow> get tariffs;
  @override
  List<ClubCardSalesMonthPoint> get monthly;

  /// Create a copy of ClubCardSalesReport
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$ClubCardSalesReportImplCopyWith<_$ClubCardSalesReportImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
