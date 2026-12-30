// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'client_dynamics_report.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

ClientDynamicsMonth _$ClientDynamicsMonthFromJson(Map<String, dynamic> json) {
  return _ClientDynamicsMonth.fromJson(json);
}

/// @nodoc
mixin _$ClientDynamicsMonth {
  /// Месяц в формате `YYYY-MM`.
  String get month => throw _privateConstructorUsedError;
  int get newClients => throw _privateConstructorUsedError;
  int get activeClients => throw _privateConstructorUsedError;
  int get churnedClients => throw _privateConstructorUsedError;
  int get totalClientsEnd => throw _privateConstructorUsedError;

  /// Serializes this ClientDynamicsMonth to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of ClientDynamicsMonth
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $ClientDynamicsMonthCopyWith<ClientDynamicsMonth> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $ClientDynamicsMonthCopyWith<$Res> {
  factory $ClientDynamicsMonthCopyWith(
    ClientDynamicsMonth value,
    $Res Function(ClientDynamicsMonth) then,
  ) = _$ClientDynamicsMonthCopyWithImpl<$Res, ClientDynamicsMonth>;
  @useResult
  $Res call({
    String month,
    int newClients,
    int activeClients,
    int churnedClients,
    int totalClientsEnd,
  });
}

/// @nodoc
class _$ClientDynamicsMonthCopyWithImpl<$Res, $Val extends ClientDynamicsMonth>
    implements $ClientDynamicsMonthCopyWith<$Res> {
  _$ClientDynamicsMonthCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of ClientDynamicsMonth
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? month = null,
    Object? newClients = null,
    Object? activeClients = null,
    Object? churnedClients = null,
    Object? totalClientsEnd = null,
  }) {
    return _then(
      _value.copyWith(
            month: null == month
                ? _value.month
                : month // ignore: cast_nullable_to_non_nullable
                      as String,
            newClients: null == newClients
                ? _value.newClients
                : newClients // ignore: cast_nullable_to_non_nullable
                      as int,
            activeClients: null == activeClients
                ? _value.activeClients
                : activeClients // ignore: cast_nullable_to_non_nullable
                      as int,
            churnedClients: null == churnedClients
                ? _value.churnedClients
                : churnedClients // ignore: cast_nullable_to_non_nullable
                      as int,
            totalClientsEnd: null == totalClientsEnd
                ? _value.totalClientsEnd
                : totalClientsEnd // ignore: cast_nullable_to_non_nullable
                      as int,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$ClientDynamicsMonthImplCopyWith<$Res>
    implements $ClientDynamicsMonthCopyWith<$Res> {
  factory _$$ClientDynamicsMonthImplCopyWith(
    _$ClientDynamicsMonthImpl value,
    $Res Function(_$ClientDynamicsMonthImpl) then,
  ) = __$$ClientDynamicsMonthImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String month,
    int newClients,
    int activeClients,
    int churnedClients,
    int totalClientsEnd,
  });
}

/// @nodoc
class __$$ClientDynamicsMonthImplCopyWithImpl<$Res>
    extends _$ClientDynamicsMonthCopyWithImpl<$Res, _$ClientDynamicsMonthImpl>
    implements _$$ClientDynamicsMonthImplCopyWith<$Res> {
  __$$ClientDynamicsMonthImplCopyWithImpl(
    _$ClientDynamicsMonthImpl _value,
    $Res Function(_$ClientDynamicsMonthImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of ClientDynamicsMonth
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? month = null,
    Object? newClients = null,
    Object? activeClients = null,
    Object? churnedClients = null,
    Object? totalClientsEnd = null,
  }) {
    return _then(
      _$ClientDynamicsMonthImpl(
        month: null == month
            ? _value.month
            : month // ignore: cast_nullable_to_non_nullable
                  as String,
        newClients: null == newClients
            ? _value.newClients
            : newClients // ignore: cast_nullable_to_non_nullable
                  as int,
        activeClients: null == activeClients
            ? _value.activeClients
            : activeClients // ignore: cast_nullable_to_non_nullable
                  as int,
        churnedClients: null == churnedClients
            ? _value.churnedClients
            : churnedClients // ignore: cast_nullable_to_non_nullable
                  as int,
        totalClientsEnd: null == totalClientsEnd
            ? _value.totalClientsEnd
            : totalClientsEnd // ignore: cast_nullable_to_non_nullable
                  as int,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$ClientDynamicsMonthImpl implements _ClientDynamicsMonth {
  const _$ClientDynamicsMonthImpl({
    required this.month,
    this.newClients = 0,
    this.activeClients = 0,
    this.churnedClients = 0,
    this.totalClientsEnd = 0,
  });

  factory _$ClientDynamicsMonthImpl.fromJson(Map<String, dynamic> json) =>
      _$$ClientDynamicsMonthImplFromJson(json);

  /// Месяц в формате `YYYY-MM`.
  @override
  final String month;
  @override
  @JsonKey()
  final int newClients;
  @override
  @JsonKey()
  final int activeClients;
  @override
  @JsonKey()
  final int churnedClients;
  @override
  @JsonKey()
  final int totalClientsEnd;

  @override
  String toString() {
    return 'ClientDynamicsMonth(month: $month, newClients: $newClients, activeClients: $activeClients, churnedClients: $churnedClients, totalClientsEnd: $totalClientsEnd)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$ClientDynamicsMonthImpl &&
            (identical(other.month, month) || other.month == month) &&
            (identical(other.newClients, newClients) ||
                other.newClients == newClients) &&
            (identical(other.activeClients, activeClients) ||
                other.activeClients == activeClients) &&
            (identical(other.churnedClients, churnedClients) ||
                other.churnedClients == churnedClients) &&
            (identical(other.totalClientsEnd, totalClientsEnd) ||
                other.totalClientsEnd == totalClientsEnd));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    month,
    newClients,
    activeClients,
    churnedClients,
    totalClientsEnd,
  );

  /// Create a copy of ClientDynamicsMonth
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$ClientDynamicsMonthImplCopyWith<_$ClientDynamicsMonthImpl> get copyWith =>
      __$$ClientDynamicsMonthImplCopyWithImpl<_$ClientDynamicsMonthImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$ClientDynamicsMonthImplToJson(this);
  }
}

abstract class _ClientDynamicsMonth implements ClientDynamicsMonth {
  const factory _ClientDynamicsMonth({
    required final String month,
    final int newClients,
    final int activeClients,
    final int churnedClients,
    final int totalClientsEnd,
  }) = _$ClientDynamicsMonthImpl;

  factory _ClientDynamicsMonth.fromJson(Map<String, dynamic> json) =
      _$ClientDynamicsMonthImpl.fromJson;

  /// Месяц в формате `YYYY-MM`.
  @override
  String get month;
  @override
  int get newClients;
  @override
  int get activeClients;
  @override
  int get churnedClients;
  @override
  int get totalClientsEnd;

  /// Create a copy of ClientDynamicsMonth
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$ClientDynamicsMonthImplCopyWith<_$ClientDynamicsMonthImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

ClientDynamicsMetrics _$ClientDynamicsMetricsFromJson(
  Map<String, dynamic> json,
) {
  return _ClientDynamicsMetrics.fromJson(json);
}

/// @nodoc
mixin _$ClientDynamicsMetrics {
  int get newClients => throw _privateConstructorUsedError;
  int get activeClients => throw _privateConstructorUsedError;
  int get churnedClients => throw _privateConstructorUsedError;
  int get totalClientsEnd => throw _privateConstructorUsedError;

  /// Serializes this ClientDynamicsMetrics to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of ClientDynamicsMetrics
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $ClientDynamicsMetricsCopyWith<ClientDynamicsMetrics> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $ClientDynamicsMetricsCopyWith<$Res> {
  factory $ClientDynamicsMetricsCopyWith(
    ClientDynamicsMetrics value,
    $Res Function(ClientDynamicsMetrics) then,
  ) = _$ClientDynamicsMetricsCopyWithImpl<$Res, ClientDynamicsMetrics>;
  @useResult
  $Res call({
    int newClients,
    int activeClients,
    int churnedClients,
    int totalClientsEnd,
  });
}

/// @nodoc
class _$ClientDynamicsMetricsCopyWithImpl<
  $Res,
  $Val extends ClientDynamicsMetrics
>
    implements $ClientDynamicsMetricsCopyWith<$Res> {
  _$ClientDynamicsMetricsCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of ClientDynamicsMetrics
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? newClients = null,
    Object? activeClients = null,
    Object? churnedClients = null,
    Object? totalClientsEnd = null,
  }) {
    return _then(
      _value.copyWith(
            newClients: null == newClients
                ? _value.newClients
                : newClients // ignore: cast_nullable_to_non_nullable
                      as int,
            activeClients: null == activeClients
                ? _value.activeClients
                : activeClients // ignore: cast_nullable_to_non_nullable
                      as int,
            churnedClients: null == churnedClients
                ? _value.churnedClients
                : churnedClients // ignore: cast_nullable_to_non_nullable
                      as int,
            totalClientsEnd: null == totalClientsEnd
                ? _value.totalClientsEnd
                : totalClientsEnd // ignore: cast_nullable_to_non_nullable
                      as int,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$ClientDynamicsMetricsImplCopyWith<$Res>
    implements $ClientDynamicsMetricsCopyWith<$Res> {
  factory _$$ClientDynamicsMetricsImplCopyWith(
    _$ClientDynamicsMetricsImpl value,
    $Res Function(_$ClientDynamicsMetricsImpl) then,
  ) = __$$ClientDynamicsMetricsImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    int newClients,
    int activeClients,
    int churnedClients,
    int totalClientsEnd,
  });
}

/// @nodoc
class __$$ClientDynamicsMetricsImplCopyWithImpl<$Res>
    extends
        _$ClientDynamicsMetricsCopyWithImpl<$Res, _$ClientDynamicsMetricsImpl>
    implements _$$ClientDynamicsMetricsImplCopyWith<$Res> {
  __$$ClientDynamicsMetricsImplCopyWithImpl(
    _$ClientDynamicsMetricsImpl _value,
    $Res Function(_$ClientDynamicsMetricsImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of ClientDynamicsMetrics
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? newClients = null,
    Object? activeClients = null,
    Object? churnedClients = null,
    Object? totalClientsEnd = null,
  }) {
    return _then(
      _$ClientDynamicsMetricsImpl(
        newClients: null == newClients
            ? _value.newClients
            : newClients // ignore: cast_nullable_to_non_nullable
                  as int,
        activeClients: null == activeClients
            ? _value.activeClients
            : activeClients // ignore: cast_nullable_to_non_nullable
                  as int,
        churnedClients: null == churnedClients
            ? _value.churnedClients
            : churnedClients // ignore: cast_nullable_to_non_nullable
                  as int,
        totalClientsEnd: null == totalClientsEnd
            ? _value.totalClientsEnd
            : totalClientsEnd // ignore: cast_nullable_to_non_nullable
                  as int,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$ClientDynamicsMetricsImpl implements _ClientDynamicsMetrics {
  const _$ClientDynamicsMetricsImpl({
    this.newClients = 0,
    this.activeClients = 0,
    this.churnedClients = 0,
    this.totalClientsEnd = 0,
  });

  factory _$ClientDynamicsMetricsImpl.fromJson(Map<String, dynamic> json) =>
      _$$ClientDynamicsMetricsImplFromJson(json);

  @override
  @JsonKey()
  final int newClients;
  @override
  @JsonKey()
  final int activeClients;
  @override
  @JsonKey()
  final int churnedClients;
  @override
  @JsonKey()
  final int totalClientsEnd;

  @override
  String toString() {
    return 'ClientDynamicsMetrics(newClients: $newClients, activeClients: $activeClients, churnedClients: $churnedClients, totalClientsEnd: $totalClientsEnd)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$ClientDynamicsMetricsImpl &&
            (identical(other.newClients, newClients) ||
                other.newClients == newClients) &&
            (identical(other.activeClients, activeClients) ||
                other.activeClients == activeClients) &&
            (identical(other.churnedClients, churnedClients) ||
                other.churnedClients == churnedClients) &&
            (identical(other.totalClientsEnd, totalClientsEnd) ||
                other.totalClientsEnd == totalClientsEnd));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    newClients,
    activeClients,
    churnedClients,
    totalClientsEnd,
  );

  /// Create a copy of ClientDynamicsMetrics
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$ClientDynamicsMetricsImplCopyWith<_$ClientDynamicsMetricsImpl>
  get copyWith =>
      __$$ClientDynamicsMetricsImplCopyWithImpl<_$ClientDynamicsMetricsImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$ClientDynamicsMetricsImplToJson(this);
  }
}

abstract class _ClientDynamicsMetrics implements ClientDynamicsMetrics {
  const factory _ClientDynamicsMetrics({
    final int newClients,
    final int activeClients,
    final int churnedClients,
    final int totalClientsEnd,
  }) = _$ClientDynamicsMetricsImpl;

  factory _ClientDynamicsMetrics.fromJson(Map<String, dynamic> json) =
      _$ClientDynamicsMetricsImpl.fromJson;

  @override
  int get newClients;
  @override
  int get activeClients;
  @override
  int get churnedClients;
  @override
  int get totalClientsEnd;

  /// Create a copy of ClientDynamicsMetrics
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$ClientDynamicsMetricsImplCopyWith<_$ClientDynamicsMetricsImpl>
  get copyWith => throw _privateConstructorUsedError;
}

ClientDynamicsReport _$ClientDynamicsReportFromJson(Map<String, dynamic> json) {
  return _ClientDynamicsReport.fromJson(json);
}

/// @nodoc
mixin _$ClientDynamicsReport {
  String get periodStart => throw _privateConstructorUsedError;
  String get periodEnd => throw _privateConstructorUsedError;
  String get timezone => throw _privateConstructorUsedError;
  int get churnDays => throw _privateConstructorUsedError;
  DateTime get generatedAt => throw _privateConstructorUsedError;
  bool get isProvisional => throw _privateConstructorUsedError;
  bool get canRebuild => throw _privateConstructorUsedError;
  ClientDynamicsMetrics get metrics => throw _privateConstructorUsedError;
  List<ClientDynamicsMonth> get chartData => throw _privateConstructorUsedError;

  /// Serializes this ClientDynamicsReport to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of ClientDynamicsReport
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $ClientDynamicsReportCopyWith<ClientDynamicsReport> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $ClientDynamicsReportCopyWith<$Res> {
  factory $ClientDynamicsReportCopyWith(
    ClientDynamicsReport value,
    $Res Function(ClientDynamicsReport) then,
  ) = _$ClientDynamicsReportCopyWithImpl<$Res, ClientDynamicsReport>;
  @useResult
  $Res call({
    String periodStart,
    String periodEnd,
    String timezone,
    int churnDays,
    DateTime generatedAt,
    bool isProvisional,
    bool canRebuild,
    ClientDynamicsMetrics metrics,
    List<ClientDynamicsMonth> chartData,
  });

  $ClientDynamicsMetricsCopyWith<$Res> get metrics;
}

/// @nodoc
class _$ClientDynamicsReportCopyWithImpl<
  $Res,
  $Val extends ClientDynamicsReport
>
    implements $ClientDynamicsReportCopyWith<$Res> {
  _$ClientDynamicsReportCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of ClientDynamicsReport
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? periodStart = null,
    Object? periodEnd = null,
    Object? timezone = null,
    Object? churnDays = null,
    Object? generatedAt = null,
    Object? isProvisional = null,
    Object? canRebuild = null,
    Object? metrics = null,
    Object? chartData = null,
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
            churnDays: null == churnDays
                ? _value.churnDays
                : churnDays // ignore: cast_nullable_to_non_nullable
                      as int,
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
                      as ClientDynamicsMetrics,
            chartData: null == chartData
                ? _value.chartData
                : chartData // ignore: cast_nullable_to_non_nullable
                      as List<ClientDynamicsMonth>,
          )
          as $Val,
    );
  }

  /// Create a copy of ClientDynamicsReport
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $ClientDynamicsMetricsCopyWith<$Res> get metrics {
    return $ClientDynamicsMetricsCopyWith<$Res>(_value.metrics, (value) {
      return _then(_value.copyWith(metrics: value) as $Val);
    });
  }
}

/// @nodoc
abstract class _$$ClientDynamicsReportImplCopyWith<$Res>
    implements $ClientDynamicsReportCopyWith<$Res> {
  factory _$$ClientDynamicsReportImplCopyWith(
    _$ClientDynamicsReportImpl value,
    $Res Function(_$ClientDynamicsReportImpl) then,
  ) = __$$ClientDynamicsReportImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String periodStart,
    String periodEnd,
    String timezone,
    int churnDays,
    DateTime generatedAt,
    bool isProvisional,
    bool canRebuild,
    ClientDynamicsMetrics metrics,
    List<ClientDynamicsMonth> chartData,
  });

  @override
  $ClientDynamicsMetricsCopyWith<$Res> get metrics;
}

/// @nodoc
class __$$ClientDynamicsReportImplCopyWithImpl<$Res>
    extends _$ClientDynamicsReportCopyWithImpl<$Res, _$ClientDynamicsReportImpl>
    implements _$$ClientDynamicsReportImplCopyWith<$Res> {
  __$$ClientDynamicsReportImplCopyWithImpl(
    _$ClientDynamicsReportImpl _value,
    $Res Function(_$ClientDynamicsReportImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of ClientDynamicsReport
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? periodStart = null,
    Object? periodEnd = null,
    Object? timezone = null,
    Object? churnDays = null,
    Object? generatedAt = null,
    Object? isProvisional = null,
    Object? canRebuild = null,
    Object? metrics = null,
    Object? chartData = null,
  }) {
    return _then(
      _$ClientDynamicsReportImpl(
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
        churnDays: null == churnDays
            ? _value.churnDays
            : churnDays // ignore: cast_nullable_to_non_nullable
                  as int,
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
                  as ClientDynamicsMetrics,
        chartData: null == chartData
            ? _value._chartData
            : chartData // ignore: cast_nullable_to_non_nullable
                  as List<ClientDynamicsMonth>,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$ClientDynamicsReportImpl implements _ClientDynamicsReport {
  const _$ClientDynamicsReportImpl({
    required this.periodStart,
    required this.periodEnd,
    required this.timezone,
    required this.churnDays,
    required this.generatedAt,
    this.isProvisional = false,
    this.canRebuild = false,
    required this.metrics,
    final List<ClientDynamicsMonth> chartData = const <ClientDynamicsMonth>[],
  }) : _chartData = chartData;

  factory _$ClientDynamicsReportImpl.fromJson(Map<String, dynamic> json) =>
      _$$ClientDynamicsReportImplFromJson(json);

  @override
  final String periodStart;
  @override
  final String periodEnd;
  @override
  final String timezone;
  @override
  final int churnDays;
  @override
  final DateTime generatedAt;
  @override
  @JsonKey()
  final bool isProvisional;
  @override
  @JsonKey()
  final bool canRebuild;
  @override
  final ClientDynamicsMetrics metrics;
  final List<ClientDynamicsMonth> _chartData;
  @override
  @JsonKey()
  List<ClientDynamicsMonth> get chartData {
    if (_chartData is EqualUnmodifiableListView) return _chartData;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_chartData);
  }

  @override
  String toString() {
    return 'ClientDynamicsReport(periodStart: $periodStart, periodEnd: $periodEnd, timezone: $timezone, churnDays: $churnDays, generatedAt: $generatedAt, isProvisional: $isProvisional, canRebuild: $canRebuild, metrics: $metrics, chartData: $chartData)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$ClientDynamicsReportImpl &&
            (identical(other.periodStart, periodStart) ||
                other.periodStart == periodStart) &&
            (identical(other.periodEnd, periodEnd) ||
                other.periodEnd == periodEnd) &&
            (identical(other.timezone, timezone) ||
                other.timezone == timezone) &&
            (identical(other.churnDays, churnDays) ||
                other.churnDays == churnDays) &&
            (identical(other.generatedAt, generatedAt) ||
                other.generatedAt == generatedAt) &&
            (identical(other.isProvisional, isProvisional) ||
                other.isProvisional == isProvisional) &&
            (identical(other.canRebuild, canRebuild) ||
                other.canRebuild == canRebuild) &&
            (identical(other.metrics, metrics) || other.metrics == metrics) &&
            const DeepCollectionEquality().equals(
              other._chartData,
              _chartData,
            ));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    periodStart,
    periodEnd,
    timezone,
    churnDays,
    generatedAt,
    isProvisional,
    canRebuild,
    metrics,
    const DeepCollectionEquality().hash(_chartData),
  );

  /// Create a copy of ClientDynamicsReport
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$ClientDynamicsReportImplCopyWith<_$ClientDynamicsReportImpl>
  get copyWith =>
      __$$ClientDynamicsReportImplCopyWithImpl<_$ClientDynamicsReportImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$ClientDynamicsReportImplToJson(this);
  }
}

abstract class _ClientDynamicsReport implements ClientDynamicsReport {
  const factory _ClientDynamicsReport({
    required final String periodStart,
    required final String periodEnd,
    required final String timezone,
    required final int churnDays,
    required final DateTime generatedAt,
    final bool isProvisional,
    final bool canRebuild,
    required final ClientDynamicsMetrics metrics,
    final List<ClientDynamicsMonth> chartData,
  }) = _$ClientDynamicsReportImpl;

  factory _ClientDynamicsReport.fromJson(Map<String, dynamic> json) =
      _$ClientDynamicsReportImpl.fromJson;

  @override
  String get periodStart;
  @override
  String get periodEnd;
  @override
  String get timezone;
  @override
  int get churnDays;
  @override
  DateTime get generatedAt;
  @override
  bool get isProvisional;
  @override
  bool get canRebuild;
  @override
  ClientDynamicsMetrics get metrics;
  @override
  List<ClientDynamicsMonth> get chartData;

  /// Create a copy of ClientDynamicsReport
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$ClientDynamicsReportImplCopyWith<_$ClientDynamicsReportImpl>
  get copyWith => throw _privateConstructorUsedError;
}
