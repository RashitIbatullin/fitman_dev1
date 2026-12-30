// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'maintenance_report.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

MaintenanceTypeRow _$MaintenanceTypeRowFromJson(Map<String, dynamic> json) {
  return _MaintenanceTypeRow.fromJson(json);
}

/// @nodoc
mixin _$MaintenanceTypeRow {
  String get typeId => throw _privateConstructorUsedError;
  String get typeName => throw _privateConstructorUsedError;
  int get maintenanceCount => throw _privateConstructorUsedError;
  int get completedCount => throw _privateConstructorUsedError;
  double get actualHours => throw _privateConstructorUsedError;
  double get standardHours => throw _privateConstructorUsedError;
  double get downtimeHours => throw _privateConstructorUsedError;

  /// Serializes this MaintenanceTypeRow to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of MaintenanceTypeRow
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $MaintenanceTypeRowCopyWith<MaintenanceTypeRow> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $MaintenanceTypeRowCopyWith<$Res> {
  factory $MaintenanceTypeRowCopyWith(
    MaintenanceTypeRow value,
    $Res Function(MaintenanceTypeRow) then,
  ) = _$MaintenanceTypeRowCopyWithImpl<$Res, MaintenanceTypeRow>;
  @useResult
  $Res call({
    String typeId,
    String typeName,
    int maintenanceCount,
    int completedCount,
    double actualHours,
    double standardHours,
    double downtimeHours,
  });
}

/// @nodoc
class _$MaintenanceTypeRowCopyWithImpl<$Res, $Val extends MaintenanceTypeRow>
    implements $MaintenanceTypeRowCopyWith<$Res> {
  _$MaintenanceTypeRowCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of MaintenanceTypeRow
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? typeId = null,
    Object? typeName = null,
    Object? maintenanceCount = null,
    Object? completedCount = null,
    Object? actualHours = null,
    Object? standardHours = null,
    Object? downtimeHours = null,
  }) {
    return _then(
      _value.copyWith(
            typeId: null == typeId
                ? _value.typeId
                : typeId // ignore: cast_nullable_to_non_nullable
                      as String,
            typeName: null == typeName
                ? _value.typeName
                : typeName // ignore: cast_nullable_to_non_nullable
                      as String,
            maintenanceCount: null == maintenanceCount
                ? _value.maintenanceCount
                : maintenanceCount // ignore: cast_nullable_to_non_nullable
                      as int,
            completedCount: null == completedCount
                ? _value.completedCount
                : completedCount // ignore: cast_nullable_to_non_nullable
                      as int,
            actualHours: null == actualHours
                ? _value.actualHours
                : actualHours // ignore: cast_nullable_to_non_nullable
                      as double,
            standardHours: null == standardHours
                ? _value.standardHours
                : standardHours // ignore: cast_nullable_to_non_nullable
                      as double,
            downtimeHours: null == downtimeHours
                ? _value.downtimeHours
                : downtimeHours // ignore: cast_nullable_to_non_nullable
                      as double,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$MaintenanceTypeRowImplCopyWith<$Res>
    implements $MaintenanceTypeRowCopyWith<$Res> {
  factory _$$MaintenanceTypeRowImplCopyWith(
    _$MaintenanceTypeRowImpl value,
    $Res Function(_$MaintenanceTypeRowImpl) then,
  ) = __$$MaintenanceTypeRowImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String typeId,
    String typeName,
    int maintenanceCount,
    int completedCount,
    double actualHours,
    double standardHours,
    double downtimeHours,
  });
}

/// @nodoc
class __$$MaintenanceTypeRowImplCopyWithImpl<$Res>
    extends _$MaintenanceTypeRowCopyWithImpl<$Res, _$MaintenanceTypeRowImpl>
    implements _$$MaintenanceTypeRowImplCopyWith<$Res> {
  __$$MaintenanceTypeRowImplCopyWithImpl(
    _$MaintenanceTypeRowImpl _value,
    $Res Function(_$MaintenanceTypeRowImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of MaintenanceTypeRow
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? typeId = null,
    Object? typeName = null,
    Object? maintenanceCount = null,
    Object? completedCount = null,
    Object? actualHours = null,
    Object? standardHours = null,
    Object? downtimeHours = null,
  }) {
    return _then(
      _$MaintenanceTypeRowImpl(
        typeId: null == typeId
            ? _value.typeId
            : typeId // ignore: cast_nullable_to_non_nullable
                  as String,
        typeName: null == typeName
            ? _value.typeName
            : typeName // ignore: cast_nullable_to_non_nullable
                  as String,
        maintenanceCount: null == maintenanceCount
            ? _value.maintenanceCount
            : maintenanceCount // ignore: cast_nullable_to_non_nullable
                  as int,
        completedCount: null == completedCount
            ? _value.completedCount
            : completedCount // ignore: cast_nullable_to_non_nullable
                  as int,
        actualHours: null == actualHours
            ? _value.actualHours
            : actualHours // ignore: cast_nullable_to_non_nullable
                  as double,
        standardHours: null == standardHours
            ? _value.standardHours
            : standardHours // ignore: cast_nullable_to_non_nullable
                  as double,
        downtimeHours: null == downtimeHours
            ? _value.downtimeHours
            : downtimeHours // ignore: cast_nullable_to_non_nullable
                  as double,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$MaintenanceTypeRowImpl implements _MaintenanceTypeRow {
  const _$MaintenanceTypeRowImpl({
    required this.typeId,
    required this.typeName,
    this.maintenanceCount = 0,
    this.completedCount = 0,
    this.actualHours = 0.0,
    this.standardHours = 0.0,
    this.downtimeHours = 0.0,
  });

  factory _$MaintenanceTypeRowImpl.fromJson(Map<String, dynamic> json) =>
      _$$MaintenanceTypeRowImplFromJson(json);

  @override
  final String typeId;
  @override
  final String typeName;
  @override
  @JsonKey()
  final int maintenanceCount;
  @override
  @JsonKey()
  final int completedCount;
  @override
  @JsonKey()
  final double actualHours;
  @override
  @JsonKey()
  final double standardHours;
  @override
  @JsonKey()
  final double downtimeHours;

  @override
  String toString() {
    return 'MaintenanceTypeRow(typeId: $typeId, typeName: $typeName, maintenanceCount: $maintenanceCount, completedCount: $completedCount, actualHours: $actualHours, standardHours: $standardHours, downtimeHours: $downtimeHours)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$MaintenanceTypeRowImpl &&
            (identical(other.typeId, typeId) || other.typeId == typeId) &&
            (identical(other.typeName, typeName) ||
                other.typeName == typeName) &&
            (identical(other.maintenanceCount, maintenanceCount) ||
                other.maintenanceCount == maintenanceCount) &&
            (identical(other.completedCount, completedCount) ||
                other.completedCount == completedCount) &&
            (identical(other.actualHours, actualHours) ||
                other.actualHours == actualHours) &&
            (identical(other.standardHours, standardHours) ||
                other.standardHours == standardHours) &&
            (identical(other.downtimeHours, downtimeHours) ||
                other.downtimeHours == downtimeHours));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    typeId,
    typeName,
    maintenanceCount,
    completedCount,
    actualHours,
    standardHours,
    downtimeHours,
  );

  /// Create a copy of MaintenanceTypeRow
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$MaintenanceTypeRowImplCopyWith<_$MaintenanceTypeRowImpl> get copyWith =>
      __$$MaintenanceTypeRowImplCopyWithImpl<_$MaintenanceTypeRowImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$MaintenanceTypeRowImplToJson(this);
  }
}

abstract class _MaintenanceTypeRow implements MaintenanceTypeRow {
  const factory _MaintenanceTypeRow({
    required final String typeId,
    required final String typeName,
    final int maintenanceCount,
    final int completedCount,
    final double actualHours,
    final double standardHours,
    final double downtimeHours,
  }) = _$MaintenanceTypeRowImpl;

  factory _MaintenanceTypeRow.fromJson(Map<String, dynamic> json) =
      _$MaintenanceTypeRowImpl.fromJson;

  @override
  String get typeId;
  @override
  String get typeName;
  @override
  int get maintenanceCount;
  @override
  int get completedCount;
  @override
  double get actualHours;
  @override
  double get standardHours;
  @override
  double get downtimeHours;

  /// Create a copy of MaintenanceTypeRow
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$MaintenanceTypeRowImplCopyWith<_$MaintenanceTypeRowImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

MaintenanceMetrics _$MaintenanceMetricsFromJson(Map<String, dynamic> json) {
  return _MaintenanceMetrics.fromJson(json);
}

/// @nodoc
mixin _$MaintenanceMetrics {
  int get totalCount => throw _privateConstructorUsedError;
  int get completedCount => throw _privateConstructorUsedError;
  double get actualHours => throw _privateConstructorUsedError;
  double get standardHours => throw _privateConstructorUsedError;
  double get downtimeHours => throw _privateConstructorUsedError;

  /// Serializes this MaintenanceMetrics to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of MaintenanceMetrics
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $MaintenanceMetricsCopyWith<MaintenanceMetrics> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $MaintenanceMetricsCopyWith<$Res> {
  factory $MaintenanceMetricsCopyWith(
    MaintenanceMetrics value,
    $Res Function(MaintenanceMetrics) then,
  ) = _$MaintenanceMetricsCopyWithImpl<$Res, MaintenanceMetrics>;
  @useResult
  $Res call({
    int totalCount,
    int completedCount,
    double actualHours,
    double standardHours,
    double downtimeHours,
  });
}

/// @nodoc
class _$MaintenanceMetricsCopyWithImpl<$Res, $Val extends MaintenanceMetrics>
    implements $MaintenanceMetricsCopyWith<$Res> {
  _$MaintenanceMetricsCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of MaintenanceMetrics
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? totalCount = null,
    Object? completedCount = null,
    Object? actualHours = null,
    Object? standardHours = null,
    Object? downtimeHours = null,
  }) {
    return _then(
      _value.copyWith(
            totalCount: null == totalCount
                ? _value.totalCount
                : totalCount // ignore: cast_nullable_to_non_nullable
                      as int,
            completedCount: null == completedCount
                ? _value.completedCount
                : completedCount // ignore: cast_nullable_to_non_nullable
                      as int,
            actualHours: null == actualHours
                ? _value.actualHours
                : actualHours // ignore: cast_nullable_to_non_nullable
                      as double,
            standardHours: null == standardHours
                ? _value.standardHours
                : standardHours // ignore: cast_nullable_to_non_nullable
                      as double,
            downtimeHours: null == downtimeHours
                ? _value.downtimeHours
                : downtimeHours // ignore: cast_nullable_to_non_nullable
                      as double,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$MaintenanceMetricsImplCopyWith<$Res>
    implements $MaintenanceMetricsCopyWith<$Res> {
  factory _$$MaintenanceMetricsImplCopyWith(
    _$MaintenanceMetricsImpl value,
    $Res Function(_$MaintenanceMetricsImpl) then,
  ) = __$$MaintenanceMetricsImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    int totalCount,
    int completedCount,
    double actualHours,
    double standardHours,
    double downtimeHours,
  });
}

/// @nodoc
class __$$MaintenanceMetricsImplCopyWithImpl<$Res>
    extends _$MaintenanceMetricsCopyWithImpl<$Res, _$MaintenanceMetricsImpl>
    implements _$$MaintenanceMetricsImplCopyWith<$Res> {
  __$$MaintenanceMetricsImplCopyWithImpl(
    _$MaintenanceMetricsImpl _value,
    $Res Function(_$MaintenanceMetricsImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of MaintenanceMetrics
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? totalCount = null,
    Object? completedCount = null,
    Object? actualHours = null,
    Object? standardHours = null,
    Object? downtimeHours = null,
  }) {
    return _then(
      _$MaintenanceMetricsImpl(
        totalCount: null == totalCount
            ? _value.totalCount
            : totalCount // ignore: cast_nullable_to_non_nullable
                  as int,
        completedCount: null == completedCount
            ? _value.completedCount
            : completedCount // ignore: cast_nullable_to_non_nullable
                  as int,
        actualHours: null == actualHours
            ? _value.actualHours
            : actualHours // ignore: cast_nullable_to_non_nullable
                  as double,
        standardHours: null == standardHours
            ? _value.standardHours
            : standardHours // ignore: cast_nullable_to_non_nullable
                  as double,
        downtimeHours: null == downtimeHours
            ? _value.downtimeHours
            : downtimeHours // ignore: cast_nullable_to_non_nullable
                  as double,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$MaintenanceMetricsImpl implements _MaintenanceMetrics {
  const _$MaintenanceMetricsImpl({
    this.totalCount = 0,
    this.completedCount = 0,
    this.actualHours = 0.0,
    this.standardHours = 0.0,
    this.downtimeHours = 0.0,
  });

  factory _$MaintenanceMetricsImpl.fromJson(Map<String, dynamic> json) =>
      _$$MaintenanceMetricsImplFromJson(json);

  @override
  @JsonKey()
  final int totalCount;
  @override
  @JsonKey()
  final int completedCount;
  @override
  @JsonKey()
  final double actualHours;
  @override
  @JsonKey()
  final double standardHours;
  @override
  @JsonKey()
  final double downtimeHours;

  @override
  String toString() {
    return 'MaintenanceMetrics(totalCount: $totalCount, completedCount: $completedCount, actualHours: $actualHours, standardHours: $standardHours, downtimeHours: $downtimeHours)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$MaintenanceMetricsImpl &&
            (identical(other.totalCount, totalCount) ||
                other.totalCount == totalCount) &&
            (identical(other.completedCount, completedCount) ||
                other.completedCount == completedCount) &&
            (identical(other.actualHours, actualHours) ||
                other.actualHours == actualHours) &&
            (identical(other.standardHours, standardHours) ||
                other.standardHours == standardHours) &&
            (identical(other.downtimeHours, downtimeHours) ||
                other.downtimeHours == downtimeHours));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    totalCount,
    completedCount,
    actualHours,
    standardHours,
    downtimeHours,
  );

  /// Create a copy of MaintenanceMetrics
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$MaintenanceMetricsImplCopyWith<_$MaintenanceMetricsImpl> get copyWith =>
      __$$MaintenanceMetricsImplCopyWithImpl<_$MaintenanceMetricsImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$MaintenanceMetricsImplToJson(this);
  }
}

abstract class _MaintenanceMetrics implements MaintenanceMetrics {
  const factory _MaintenanceMetrics({
    final int totalCount,
    final int completedCount,
    final double actualHours,
    final double standardHours,
    final double downtimeHours,
  }) = _$MaintenanceMetricsImpl;

  factory _MaintenanceMetrics.fromJson(Map<String, dynamic> json) =
      _$MaintenanceMetricsImpl.fromJson;

  @override
  int get totalCount;
  @override
  int get completedCount;
  @override
  double get actualHours;
  @override
  double get standardHours;
  @override
  double get downtimeHours;

  /// Create a copy of MaintenanceMetrics
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$MaintenanceMetricsImplCopyWith<_$MaintenanceMetricsImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

MaintenanceReport _$MaintenanceReportFromJson(Map<String, dynamic> json) {
  return _MaintenanceReport.fromJson(json);
}

/// @nodoc
mixin _$MaintenanceReport {
  String get periodStart => throw _privateConstructorUsedError;
  String get periodEnd => throw _privateConstructorUsedError;
  String get timezone => throw _privateConstructorUsedError;
  DateTime get generatedAt => throw _privateConstructorUsedError;
  bool get isProvisional => throw _privateConstructorUsedError;
  bool get canRebuild => throw _privateConstructorUsedError;
  MaintenanceMetrics get metrics => throw _privateConstructorUsedError;
  List<MaintenanceTypeRow> get types => throw _privateConstructorUsedError;

  /// Serializes this MaintenanceReport to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of MaintenanceReport
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $MaintenanceReportCopyWith<MaintenanceReport> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $MaintenanceReportCopyWith<$Res> {
  factory $MaintenanceReportCopyWith(
    MaintenanceReport value,
    $Res Function(MaintenanceReport) then,
  ) = _$MaintenanceReportCopyWithImpl<$Res, MaintenanceReport>;
  @useResult
  $Res call({
    String periodStart,
    String periodEnd,
    String timezone,
    DateTime generatedAt,
    bool isProvisional,
    bool canRebuild,
    MaintenanceMetrics metrics,
    List<MaintenanceTypeRow> types,
  });

  $MaintenanceMetricsCopyWith<$Res> get metrics;
}

/// @nodoc
class _$MaintenanceReportCopyWithImpl<$Res, $Val extends MaintenanceReport>
    implements $MaintenanceReportCopyWith<$Res> {
  _$MaintenanceReportCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of MaintenanceReport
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
    Object? types = null,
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
                      as MaintenanceMetrics,
            types: null == types
                ? _value.types
                : types // ignore: cast_nullable_to_non_nullable
                      as List<MaintenanceTypeRow>,
          )
          as $Val,
    );
  }

  /// Create a copy of MaintenanceReport
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $MaintenanceMetricsCopyWith<$Res> get metrics {
    return $MaintenanceMetricsCopyWith<$Res>(_value.metrics, (value) {
      return _then(_value.copyWith(metrics: value) as $Val);
    });
  }
}

/// @nodoc
abstract class _$$MaintenanceReportImplCopyWith<$Res>
    implements $MaintenanceReportCopyWith<$Res> {
  factory _$$MaintenanceReportImplCopyWith(
    _$MaintenanceReportImpl value,
    $Res Function(_$MaintenanceReportImpl) then,
  ) = __$$MaintenanceReportImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String periodStart,
    String periodEnd,
    String timezone,
    DateTime generatedAt,
    bool isProvisional,
    bool canRebuild,
    MaintenanceMetrics metrics,
    List<MaintenanceTypeRow> types,
  });

  @override
  $MaintenanceMetricsCopyWith<$Res> get metrics;
}

/// @nodoc
class __$$MaintenanceReportImplCopyWithImpl<$Res>
    extends _$MaintenanceReportCopyWithImpl<$Res, _$MaintenanceReportImpl>
    implements _$$MaintenanceReportImplCopyWith<$Res> {
  __$$MaintenanceReportImplCopyWithImpl(
    _$MaintenanceReportImpl _value,
    $Res Function(_$MaintenanceReportImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of MaintenanceReport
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
    Object? types = null,
  }) {
    return _then(
      _$MaintenanceReportImpl(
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
                  as MaintenanceMetrics,
        types: null == types
            ? _value._types
            : types // ignore: cast_nullable_to_non_nullable
                  as List<MaintenanceTypeRow>,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$MaintenanceReportImpl implements _MaintenanceReport {
  const _$MaintenanceReportImpl({
    required this.periodStart,
    required this.periodEnd,
    required this.timezone,
    required this.generatedAt,
    this.isProvisional = false,
    this.canRebuild = false,
    required this.metrics,
    final List<MaintenanceTypeRow> types = const <MaintenanceTypeRow>[],
  }) : _types = types;

  factory _$MaintenanceReportImpl.fromJson(Map<String, dynamic> json) =>
      _$$MaintenanceReportImplFromJson(json);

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
  final MaintenanceMetrics metrics;
  final List<MaintenanceTypeRow> _types;
  @override
  @JsonKey()
  List<MaintenanceTypeRow> get types {
    if (_types is EqualUnmodifiableListView) return _types;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_types);
  }

  @override
  String toString() {
    return 'MaintenanceReport(periodStart: $periodStart, periodEnd: $periodEnd, timezone: $timezone, generatedAt: $generatedAt, isProvisional: $isProvisional, canRebuild: $canRebuild, metrics: $metrics, types: $types)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$MaintenanceReportImpl &&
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
            const DeepCollectionEquality().equals(other._types, _types));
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
    const DeepCollectionEquality().hash(_types),
  );

  /// Create a copy of MaintenanceReport
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$MaintenanceReportImplCopyWith<_$MaintenanceReportImpl> get copyWith =>
      __$$MaintenanceReportImplCopyWithImpl<_$MaintenanceReportImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$MaintenanceReportImplToJson(this);
  }
}

abstract class _MaintenanceReport implements MaintenanceReport {
  const factory _MaintenanceReport({
    required final String periodStart,
    required final String periodEnd,
    required final String timezone,
    required final DateTime generatedAt,
    final bool isProvisional,
    final bool canRebuild,
    required final MaintenanceMetrics metrics,
    final List<MaintenanceTypeRow> types,
  }) = _$MaintenanceReportImpl;

  factory _MaintenanceReport.fromJson(Map<String, dynamic> json) =
      _$MaintenanceReportImpl.fromJson;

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
  MaintenanceMetrics get metrics;
  @override
  List<MaintenanceTypeRow> get types;

  /// Create a copy of MaintenanceReport
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$MaintenanceReportImplCopyWith<_$MaintenanceReportImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
