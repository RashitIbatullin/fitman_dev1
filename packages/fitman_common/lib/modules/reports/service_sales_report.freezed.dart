// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'service_sales_report.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

ServiceSalesRow _$ServiceSalesRowFromJson(Map<String, dynamic> json) {
  return _ServiceSalesRow.fromJson(json);
}

/// @nodoc
mixin _$ServiceSalesRow {
  String get serviceId => throw _privateConstructorUsedError;
  String get serviceName => throw _privateConstructorUsedError;
  String get serviceType => throw _privateConstructorUsedError;
  int get soldCount => throw _privateConstructorUsedError;
  int get paidCount => throw _privateConstructorUsedError;
  double get revenue => throw _privateConstructorUsedError;
  int get totalUses => throw _privateConstructorUsedError;
  int get usedUses => throw _privateConstructorUsedError;
  int get remainingUses => throw _privateConstructorUsedError;
  double get utilizationPercent => throw _privateConstructorUsedError;
  double get sharePercent => throw _privateConstructorUsedError;

  /// Serializes this ServiceSalesRow to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of ServiceSalesRow
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $ServiceSalesRowCopyWith<ServiceSalesRow> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $ServiceSalesRowCopyWith<$Res> {
  factory $ServiceSalesRowCopyWith(
    ServiceSalesRow value,
    $Res Function(ServiceSalesRow) then,
  ) = _$ServiceSalesRowCopyWithImpl<$Res, ServiceSalesRow>;
  @useResult
  $Res call({
    String serviceId,
    String serviceName,
    String serviceType,
    int soldCount,
    int paidCount,
    double revenue,
    int totalUses,
    int usedUses,
    int remainingUses,
    double utilizationPercent,
    double sharePercent,
  });
}

/// @nodoc
class _$ServiceSalesRowCopyWithImpl<$Res, $Val extends ServiceSalesRow>
    implements $ServiceSalesRowCopyWith<$Res> {
  _$ServiceSalesRowCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of ServiceSalesRow
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? serviceId = null,
    Object? serviceName = null,
    Object? serviceType = null,
    Object? soldCount = null,
    Object? paidCount = null,
    Object? revenue = null,
    Object? totalUses = null,
    Object? usedUses = null,
    Object? remainingUses = null,
    Object? utilizationPercent = null,
    Object? sharePercent = null,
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
            serviceType: null == serviceType
                ? _value.serviceType
                : serviceType // ignore: cast_nullable_to_non_nullable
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
            totalUses: null == totalUses
                ? _value.totalUses
                : totalUses // ignore: cast_nullable_to_non_nullable
                      as int,
            usedUses: null == usedUses
                ? _value.usedUses
                : usedUses // ignore: cast_nullable_to_non_nullable
                      as int,
            remainingUses: null == remainingUses
                ? _value.remainingUses
                : remainingUses // ignore: cast_nullable_to_non_nullable
                      as int,
            utilizationPercent: null == utilizationPercent
                ? _value.utilizationPercent
                : utilizationPercent // ignore: cast_nullable_to_non_nullable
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
abstract class _$$ServiceSalesRowImplCopyWith<$Res>
    implements $ServiceSalesRowCopyWith<$Res> {
  factory _$$ServiceSalesRowImplCopyWith(
    _$ServiceSalesRowImpl value,
    $Res Function(_$ServiceSalesRowImpl) then,
  ) = __$$ServiceSalesRowImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String serviceId,
    String serviceName,
    String serviceType,
    int soldCount,
    int paidCount,
    double revenue,
    int totalUses,
    int usedUses,
    int remainingUses,
    double utilizationPercent,
    double sharePercent,
  });
}

/// @nodoc
class __$$ServiceSalesRowImplCopyWithImpl<$Res>
    extends _$ServiceSalesRowCopyWithImpl<$Res, _$ServiceSalesRowImpl>
    implements _$$ServiceSalesRowImplCopyWith<$Res> {
  __$$ServiceSalesRowImplCopyWithImpl(
    _$ServiceSalesRowImpl _value,
    $Res Function(_$ServiceSalesRowImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of ServiceSalesRow
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? serviceId = null,
    Object? serviceName = null,
    Object? serviceType = null,
    Object? soldCount = null,
    Object? paidCount = null,
    Object? revenue = null,
    Object? totalUses = null,
    Object? usedUses = null,
    Object? remainingUses = null,
    Object? utilizationPercent = null,
    Object? sharePercent = null,
  }) {
    return _then(
      _$ServiceSalesRowImpl(
        serviceId: null == serviceId
            ? _value.serviceId
            : serviceId // ignore: cast_nullable_to_non_nullable
                  as String,
        serviceName: null == serviceName
            ? _value.serviceName
            : serviceName // ignore: cast_nullable_to_non_nullable
                  as String,
        serviceType: null == serviceType
            ? _value.serviceType
            : serviceType // ignore: cast_nullable_to_non_nullable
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
        totalUses: null == totalUses
            ? _value.totalUses
            : totalUses // ignore: cast_nullable_to_non_nullable
                  as int,
        usedUses: null == usedUses
            ? _value.usedUses
            : usedUses // ignore: cast_nullable_to_non_nullable
                  as int,
        remainingUses: null == remainingUses
            ? _value.remainingUses
            : remainingUses // ignore: cast_nullable_to_non_nullable
                  as int,
        utilizationPercent: null == utilizationPercent
            ? _value.utilizationPercent
            : utilizationPercent // ignore: cast_nullable_to_non_nullable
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
class _$ServiceSalesRowImpl implements _ServiceSalesRow {
  const _$ServiceSalesRowImpl({
    required this.serviceId,
    required this.serviceName,
    this.serviceType = 'Прочие услуги',
    this.soldCount = 0,
    this.paidCount = 0,
    this.revenue = 0.0,
    this.totalUses = 0,
    this.usedUses = 0,
    this.remainingUses = 0,
    this.utilizationPercent = 0.0,
    this.sharePercent = 0.0,
  });

  factory _$ServiceSalesRowImpl.fromJson(Map<String, dynamic> json) =>
      _$$ServiceSalesRowImplFromJson(json);

  @override
  final String serviceId;
  @override
  final String serviceName;
  @override
  @JsonKey()
  final String serviceType;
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
  final int totalUses;
  @override
  @JsonKey()
  final int usedUses;
  @override
  @JsonKey()
  final int remainingUses;
  @override
  @JsonKey()
  final double utilizationPercent;
  @override
  @JsonKey()
  final double sharePercent;

  @override
  String toString() {
    return 'ServiceSalesRow(serviceId: $serviceId, serviceName: $serviceName, serviceType: $serviceType, soldCount: $soldCount, paidCount: $paidCount, revenue: $revenue, totalUses: $totalUses, usedUses: $usedUses, remainingUses: $remainingUses, utilizationPercent: $utilizationPercent, sharePercent: $sharePercent)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$ServiceSalesRowImpl &&
            (identical(other.serviceId, serviceId) ||
                other.serviceId == serviceId) &&
            (identical(other.serviceName, serviceName) ||
                other.serviceName == serviceName) &&
            (identical(other.serviceType, serviceType) ||
                other.serviceType == serviceType) &&
            (identical(other.soldCount, soldCount) ||
                other.soldCount == soldCount) &&
            (identical(other.paidCount, paidCount) ||
                other.paidCount == paidCount) &&
            (identical(other.revenue, revenue) || other.revenue == revenue) &&
            (identical(other.totalUses, totalUses) ||
                other.totalUses == totalUses) &&
            (identical(other.usedUses, usedUses) ||
                other.usedUses == usedUses) &&
            (identical(other.remainingUses, remainingUses) ||
                other.remainingUses == remainingUses) &&
            (identical(other.utilizationPercent, utilizationPercent) ||
                other.utilizationPercent == utilizationPercent) &&
            (identical(other.sharePercent, sharePercent) ||
                other.sharePercent == sharePercent));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    serviceId,
    serviceName,
    serviceType,
    soldCount,
    paidCount,
    revenue,
    totalUses,
    usedUses,
    remainingUses,
    utilizationPercent,
    sharePercent,
  );

  /// Create a copy of ServiceSalesRow
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$ServiceSalesRowImplCopyWith<_$ServiceSalesRowImpl> get copyWith =>
      __$$ServiceSalesRowImplCopyWithImpl<_$ServiceSalesRowImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$ServiceSalesRowImplToJson(this);
  }
}

abstract class _ServiceSalesRow implements ServiceSalesRow {
  const factory _ServiceSalesRow({
    required final String serviceId,
    required final String serviceName,
    final String serviceType,
    final int soldCount,
    final int paidCount,
    final double revenue,
    final int totalUses,
    final int usedUses,
    final int remainingUses,
    final double utilizationPercent,
    final double sharePercent,
  }) = _$ServiceSalesRowImpl;

  factory _ServiceSalesRow.fromJson(Map<String, dynamic> json) =
      _$ServiceSalesRowImpl.fromJson;

  @override
  String get serviceId;
  @override
  String get serviceName;
  @override
  String get serviceType;
  @override
  int get soldCount;
  @override
  int get paidCount;
  @override
  double get revenue;
  @override
  int get totalUses;
  @override
  int get usedUses;
  @override
  int get remainingUses;
  @override
  double get utilizationPercent;
  @override
  double get sharePercent;

  /// Create a copy of ServiceSalesRow
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$ServiceSalesRowImplCopyWith<_$ServiceSalesRowImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

ServiceSalesMetrics _$ServiceSalesMetricsFromJson(Map<String, dynamic> json) {
  return _ServiceSalesMetrics.fromJson(json);
}

/// @nodoc
mixin _$ServiceSalesMetrics {
  int get totalSold => throw _privateConstructorUsedError;
  int get totalPaid => throw _privateConstructorUsedError;
  double get totalRevenue => throw _privateConstructorUsedError;
  double get averagePrice => throw _privateConstructorUsedError;
  int get totalUses => throw _privateConstructorUsedError;
  int get usedUses => throw _privateConstructorUsedError;
  int get remainingUses => throw _privateConstructorUsedError;
  double get utilizationPercent => throw _privateConstructorUsedError;

  /// Serializes this ServiceSalesMetrics to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of ServiceSalesMetrics
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $ServiceSalesMetricsCopyWith<ServiceSalesMetrics> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $ServiceSalesMetricsCopyWith<$Res> {
  factory $ServiceSalesMetricsCopyWith(
    ServiceSalesMetrics value,
    $Res Function(ServiceSalesMetrics) then,
  ) = _$ServiceSalesMetricsCopyWithImpl<$Res, ServiceSalesMetrics>;
  @useResult
  $Res call({
    int totalSold,
    int totalPaid,
    double totalRevenue,
    double averagePrice,
    int totalUses,
    int usedUses,
    int remainingUses,
    double utilizationPercent,
  });
}

/// @nodoc
class _$ServiceSalesMetricsCopyWithImpl<$Res, $Val extends ServiceSalesMetrics>
    implements $ServiceSalesMetricsCopyWith<$Res> {
  _$ServiceSalesMetricsCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of ServiceSalesMetrics
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? totalSold = null,
    Object? totalPaid = null,
    Object? totalRevenue = null,
    Object? averagePrice = null,
    Object? totalUses = null,
    Object? usedUses = null,
    Object? remainingUses = null,
    Object? utilizationPercent = null,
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
            totalUses: null == totalUses
                ? _value.totalUses
                : totalUses // ignore: cast_nullable_to_non_nullable
                      as int,
            usedUses: null == usedUses
                ? _value.usedUses
                : usedUses // ignore: cast_nullable_to_non_nullable
                      as int,
            remainingUses: null == remainingUses
                ? _value.remainingUses
                : remainingUses // ignore: cast_nullable_to_non_nullable
                      as int,
            utilizationPercent: null == utilizationPercent
                ? _value.utilizationPercent
                : utilizationPercent // ignore: cast_nullable_to_non_nullable
                      as double,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$ServiceSalesMetricsImplCopyWith<$Res>
    implements $ServiceSalesMetricsCopyWith<$Res> {
  factory _$$ServiceSalesMetricsImplCopyWith(
    _$ServiceSalesMetricsImpl value,
    $Res Function(_$ServiceSalesMetricsImpl) then,
  ) = __$$ServiceSalesMetricsImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    int totalSold,
    int totalPaid,
    double totalRevenue,
    double averagePrice,
    int totalUses,
    int usedUses,
    int remainingUses,
    double utilizationPercent,
  });
}

/// @nodoc
class __$$ServiceSalesMetricsImplCopyWithImpl<$Res>
    extends _$ServiceSalesMetricsCopyWithImpl<$Res, _$ServiceSalesMetricsImpl>
    implements _$$ServiceSalesMetricsImplCopyWith<$Res> {
  __$$ServiceSalesMetricsImplCopyWithImpl(
    _$ServiceSalesMetricsImpl _value,
    $Res Function(_$ServiceSalesMetricsImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of ServiceSalesMetrics
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? totalSold = null,
    Object? totalPaid = null,
    Object? totalRevenue = null,
    Object? averagePrice = null,
    Object? totalUses = null,
    Object? usedUses = null,
    Object? remainingUses = null,
    Object? utilizationPercent = null,
  }) {
    return _then(
      _$ServiceSalesMetricsImpl(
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
        totalUses: null == totalUses
            ? _value.totalUses
            : totalUses // ignore: cast_nullable_to_non_nullable
                  as int,
        usedUses: null == usedUses
            ? _value.usedUses
            : usedUses // ignore: cast_nullable_to_non_nullable
                  as int,
        remainingUses: null == remainingUses
            ? _value.remainingUses
            : remainingUses // ignore: cast_nullable_to_non_nullable
                  as int,
        utilizationPercent: null == utilizationPercent
            ? _value.utilizationPercent
            : utilizationPercent // ignore: cast_nullable_to_non_nullable
                  as double,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$ServiceSalesMetricsImpl implements _ServiceSalesMetrics {
  const _$ServiceSalesMetricsImpl({
    this.totalSold = 0,
    this.totalPaid = 0,
    this.totalRevenue = 0.0,
    this.averagePrice = 0.0,
    this.totalUses = 0,
    this.usedUses = 0,
    this.remainingUses = 0,
    this.utilizationPercent = 0.0,
  });

  factory _$ServiceSalesMetricsImpl.fromJson(Map<String, dynamic> json) =>
      _$$ServiceSalesMetricsImplFromJson(json);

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
  @JsonKey()
  final int totalUses;
  @override
  @JsonKey()
  final int usedUses;
  @override
  @JsonKey()
  final int remainingUses;
  @override
  @JsonKey()
  final double utilizationPercent;

  @override
  String toString() {
    return 'ServiceSalesMetrics(totalSold: $totalSold, totalPaid: $totalPaid, totalRevenue: $totalRevenue, averagePrice: $averagePrice, totalUses: $totalUses, usedUses: $usedUses, remainingUses: $remainingUses, utilizationPercent: $utilizationPercent)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$ServiceSalesMetricsImpl &&
            (identical(other.totalSold, totalSold) ||
                other.totalSold == totalSold) &&
            (identical(other.totalPaid, totalPaid) ||
                other.totalPaid == totalPaid) &&
            (identical(other.totalRevenue, totalRevenue) ||
                other.totalRevenue == totalRevenue) &&
            (identical(other.averagePrice, averagePrice) ||
                other.averagePrice == averagePrice) &&
            (identical(other.totalUses, totalUses) ||
                other.totalUses == totalUses) &&
            (identical(other.usedUses, usedUses) ||
                other.usedUses == usedUses) &&
            (identical(other.remainingUses, remainingUses) ||
                other.remainingUses == remainingUses) &&
            (identical(other.utilizationPercent, utilizationPercent) ||
                other.utilizationPercent == utilizationPercent));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    totalSold,
    totalPaid,
    totalRevenue,
    averagePrice,
    totalUses,
    usedUses,
    remainingUses,
    utilizationPercent,
  );

  /// Create a copy of ServiceSalesMetrics
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$ServiceSalesMetricsImplCopyWith<_$ServiceSalesMetricsImpl> get copyWith =>
      __$$ServiceSalesMetricsImplCopyWithImpl<_$ServiceSalesMetricsImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$ServiceSalesMetricsImplToJson(this);
  }
}

abstract class _ServiceSalesMetrics implements ServiceSalesMetrics {
  const factory _ServiceSalesMetrics({
    final int totalSold,
    final int totalPaid,
    final double totalRevenue,
    final double averagePrice,
    final int totalUses,
    final int usedUses,
    final int remainingUses,
    final double utilizationPercent,
  }) = _$ServiceSalesMetricsImpl;

  factory _ServiceSalesMetrics.fromJson(Map<String, dynamic> json) =
      _$ServiceSalesMetricsImpl.fromJson;

  @override
  int get totalSold;
  @override
  int get totalPaid;
  @override
  double get totalRevenue;
  @override
  double get averagePrice;
  @override
  int get totalUses;
  @override
  int get usedUses;
  @override
  int get remainingUses;
  @override
  double get utilizationPercent;

  /// Create a copy of ServiceSalesMetrics
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$ServiceSalesMetricsImplCopyWith<_$ServiceSalesMetricsImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

ServiceSalesReport _$ServiceSalesReportFromJson(Map<String, dynamic> json) {
  return _ServiceSalesReport.fromJson(json);
}

/// @nodoc
mixin _$ServiceSalesReport {
  String get periodStart => throw _privateConstructorUsedError;
  String get periodEnd => throw _privateConstructorUsedError;
  String get timezone => throw _privateConstructorUsedError;
  DateTime get generatedAt => throw _privateConstructorUsedError;
  bool get isProvisional => throw _privateConstructorUsedError;
  bool get canRebuild => throw _privateConstructorUsedError;
  ServiceSalesMetrics get metrics => throw _privateConstructorUsedError;
  List<ServiceSalesRow> get services => throw _privateConstructorUsedError;

  /// Serializes this ServiceSalesReport to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of ServiceSalesReport
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $ServiceSalesReportCopyWith<ServiceSalesReport> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $ServiceSalesReportCopyWith<$Res> {
  factory $ServiceSalesReportCopyWith(
    ServiceSalesReport value,
    $Res Function(ServiceSalesReport) then,
  ) = _$ServiceSalesReportCopyWithImpl<$Res, ServiceSalesReport>;
  @useResult
  $Res call({
    String periodStart,
    String periodEnd,
    String timezone,
    DateTime generatedAt,
    bool isProvisional,
    bool canRebuild,
    ServiceSalesMetrics metrics,
    List<ServiceSalesRow> services,
  });

  $ServiceSalesMetricsCopyWith<$Res> get metrics;
}

/// @nodoc
class _$ServiceSalesReportCopyWithImpl<$Res, $Val extends ServiceSalesReport>
    implements $ServiceSalesReportCopyWith<$Res> {
  _$ServiceSalesReportCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of ServiceSalesReport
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
    Object? services = null,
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
                      as ServiceSalesMetrics,
            services: null == services
                ? _value.services
                : services // ignore: cast_nullable_to_non_nullable
                      as List<ServiceSalesRow>,
          )
          as $Val,
    );
  }

  /// Create a copy of ServiceSalesReport
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $ServiceSalesMetricsCopyWith<$Res> get metrics {
    return $ServiceSalesMetricsCopyWith<$Res>(_value.metrics, (value) {
      return _then(_value.copyWith(metrics: value) as $Val);
    });
  }
}

/// @nodoc
abstract class _$$ServiceSalesReportImplCopyWith<$Res>
    implements $ServiceSalesReportCopyWith<$Res> {
  factory _$$ServiceSalesReportImplCopyWith(
    _$ServiceSalesReportImpl value,
    $Res Function(_$ServiceSalesReportImpl) then,
  ) = __$$ServiceSalesReportImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String periodStart,
    String periodEnd,
    String timezone,
    DateTime generatedAt,
    bool isProvisional,
    bool canRebuild,
    ServiceSalesMetrics metrics,
    List<ServiceSalesRow> services,
  });

  @override
  $ServiceSalesMetricsCopyWith<$Res> get metrics;
}

/// @nodoc
class __$$ServiceSalesReportImplCopyWithImpl<$Res>
    extends _$ServiceSalesReportCopyWithImpl<$Res, _$ServiceSalesReportImpl>
    implements _$$ServiceSalesReportImplCopyWith<$Res> {
  __$$ServiceSalesReportImplCopyWithImpl(
    _$ServiceSalesReportImpl _value,
    $Res Function(_$ServiceSalesReportImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of ServiceSalesReport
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
    Object? services = null,
  }) {
    return _then(
      _$ServiceSalesReportImpl(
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
                  as ServiceSalesMetrics,
        services: null == services
            ? _value._services
            : services // ignore: cast_nullable_to_non_nullable
                  as List<ServiceSalesRow>,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$ServiceSalesReportImpl implements _ServiceSalesReport {
  const _$ServiceSalesReportImpl({
    required this.periodStart,
    required this.periodEnd,
    required this.timezone,
    required this.generatedAt,
    this.isProvisional = false,
    this.canRebuild = false,
    required this.metrics,
    final List<ServiceSalesRow> services = const <ServiceSalesRow>[],
  }) : _services = services;

  factory _$ServiceSalesReportImpl.fromJson(Map<String, dynamic> json) =>
      _$$ServiceSalesReportImplFromJson(json);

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
  final ServiceSalesMetrics metrics;
  final List<ServiceSalesRow> _services;
  @override
  @JsonKey()
  List<ServiceSalesRow> get services {
    if (_services is EqualUnmodifiableListView) return _services;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_services);
  }

  @override
  String toString() {
    return 'ServiceSalesReport(periodStart: $periodStart, periodEnd: $periodEnd, timezone: $timezone, generatedAt: $generatedAt, isProvisional: $isProvisional, canRebuild: $canRebuild, metrics: $metrics, services: $services)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$ServiceSalesReportImpl &&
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
            const DeepCollectionEquality().equals(other._services, _services));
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
    const DeepCollectionEquality().hash(_services),
  );

  /// Create a copy of ServiceSalesReport
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$ServiceSalesReportImplCopyWith<_$ServiceSalesReportImpl> get copyWith =>
      __$$ServiceSalesReportImplCopyWithImpl<_$ServiceSalesReportImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$ServiceSalesReportImplToJson(this);
  }
}

abstract class _ServiceSalesReport implements ServiceSalesReport {
  const factory _ServiceSalesReport({
    required final String periodStart,
    required final String periodEnd,
    required final String timezone,
    required final DateTime generatedAt,
    final bool isProvisional,
    final bool canRebuild,
    required final ServiceSalesMetrics metrics,
    final List<ServiceSalesRow> services,
  }) = _$ServiceSalesReportImpl;

  factory _ServiceSalesReport.fromJson(Map<String, dynamic> json) =
      _$ServiceSalesReportImpl.fromJson;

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
  ServiceSalesMetrics get metrics;
  @override
  List<ServiceSalesRow> get services;

  /// Create a copy of ServiceSalesReport
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$ServiceSalesReportImplCopyWith<_$ServiceSalesReportImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
