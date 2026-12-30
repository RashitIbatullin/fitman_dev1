// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'lesson_stats_report.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

LessonStatsBreakdown _$LessonStatsBreakdownFromJson(Map<String, dynamic> json) {
  return _LessonStatsBreakdown.fromJson(json);
}

/// @nodoc
mixin _$LessonStatsBreakdown {
  String get key => throw _privateConstructorUsedError;
  String get label => throw _privateConstructorUsedError;
  int get count => throw _privateConstructorUsedError;
  double get sharePercent => throw _privateConstructorUsedError;

  /// Serializes this LessonStatsBreakdown to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of LessonStatsBreakdown
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $LessonStatsBreakdownCopyWith<LessonStatsBreakdown> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $LessonStatsBreakdownCopyWith<$Res> {
  factory $LessonStatsBreakdownCopyWith(
    LessonStatsBreakdown value,
    $Res Function(LessonStatsBreakdown) then,
  ) = _$LessonStatsBreakdownCopyWithImpl<$Res, LessonStatsBreakdown>;
  @useResult
  $Res call({String key, String label, int count, double sharePercent});
}

/// @nodoc
class _$LessonStatsBreakdownCopyWithImpl<
  $Res,
  $Val extends LessonStatsBreakdown
>
    implements $LessonStatsBreakdownCopyWith<$Res> {
  _$LessonStatsBreakdownCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of LessonStatsBreakdown
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? key = null,
    Object? label = null,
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
abstract class _$$LessonStatsBreakdownImplCopyWith<$Res>
    implements $LessonStatsBreakdownCopyWith<$Res> {
  factory _$$LessonStatsBreakdownImplCopyWith(
    _$LessonStatsBreakdownImpl value,
    $Res Function(_$LessonStatsBreakdownImpl) then,
  ) = __$$LessonStatsBreakdownImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({String key, String label, int count, double sharePercent});
}

/// @nodoc
class __$$LessonStatsBreakdownImplCopyWithImpl<$Res>
    extends _$LessonStatsBreakdownCopyWithImpl<$Res, _$LessonStatsBreakdownImpl>
    implements _$$LessonStatsBreakdownImplCopyWith<$Res> {
  __$$LessonStatsBreakdownImplCopyWithImpl(
    _$LessonStatsBreakdownImpl _value,
    $Res Function(_$LessonStatsBreakdownImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of LessonStatsBreakdown
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? key = null,
    Object? label = null,
    Object? count = null,
    Object? sharePercent = null,
  }) {
    return _then(
      _$LessonStatsBreakdownImpl(
        key: null == key
            ? _value.key
            : key // ignore: cast_nullable_to_non_nullable
                  as String,
        label: null == label
            ? _value.label
            : label // ignore: cast_nullable_to_non_nullable
                  as String,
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
class _$LessonStatsBreakdownImpl implements _LessonStatsBreakdown {
  const _$LessonStatsBreakdownImpl({
    required this.key,
    required this.label,
    this.count = 0,
    this.sharePercent = 0.0,
  });

  factory _$LessonStatsBreakdownImpl.fromJson(Map<String, dynamic> json) =>
      _$$LessonStatsBreakdownImplFromJson(json);

  @override
  final String key;
  @override
  final String label;
  @override
  @JsonKey()
  final int count;
  @override
  @JsonKey()
  final double sharePercent;

  @override
  String toString() {
    return 'LessonStatsBreakdown(key: $key, label: $label, count: $count, sharePercent: $sharePercent)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$LessonStatsBreakdownImpl &&
            (identical(other.key, key) || other.key == key) &&
            (identical(other.label, label) || other.label == label) &&
            (identical(other.count, count) || other.count == count) &&
            (identical(other.sharePercent, sharePercent) ||
                other.sharePercent == sharePercent));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, key, label, count, sharePercent);

  /// Create a copy of LessonStatsBreakdown
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$LessonStatsBreakdownImplCopyWith<_$LessonStatsBreakdownImpl>
  get copyWith =>
      __$$LessonStatsBreakdownImplCopyWithImpl<_$LessonStatsBreakdownImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$LessonStatsBreakdownImplToJson(this);
  }
}

abstract class _LessonStatsBreakdown implements LessonStatsBreakdown {
  const factory _LessonStatsBreakdown({
    required final String key,
    required final String label,
    final int count,
    final double sharePercent,
  }) = _$LessonStatsBreakdownImpl;

  factory _LessonStatsBreakdown.fromJson(Map<String, dynamic> json) =
      _$LessonStatsBreakdownImpl.fromJson;

  @override
  String get key;
  @override
  String get label;
  @override
  int get count;
  @override
  double get sharePercent;

  /// Create a copy of LessonStatsBreakdown
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$LessonStatsBreakdownImplCopyWith<_$LessonStatsBreakdownImpl>
  get copyWith => throw _privateConstructorUsedError;
}

LessonStatsHeatCell _$LessonStatsHeatCellFromJson(Map<String, dynamic> json) {
  return _LessonStatsHeatCell.fromJson(json);
}

/// @nodoc
mixin _$LessonStatsHeatCell {
  int get weekday => throw _privateConstructorUsedError;
  int get timeSlot => throw _privateConstructorUsedError;
  int get lessons => throw _privateConstructorUsedError;

  /// Serializes this LessonStatsHeatCell to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of LessonStatsHeatCell
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $LessonStatsHeatCellCopyWith<LessonStatsHeatCell> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $LessonStatsHeatCellCopyWith<$Res> {
  factory $LessonStatsHeatCellCopyWith(
    LessonStatsHeatCell value,
    $Res Function(LessonStatsHeatCell) then,
  ) = _$LessonStatsHeatCellCopyWithImpl<$Res, LessonStatsHeatCell>;
  @useResult
  $Res call({int weekday, int timeSlot, int lessons});
}

/// @nodoc
class _$LessonStatsHeatCellCopyWithImpl<$Res, $Val extends LessonStatsHeatCell>
    implements $LessonStatsHeatCellCopyWith<$Res> {
  _$LessonStatsHeatCellCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of LessonStatsHeatCell
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? weekday = null,
    Object? timeSlot = null,
    Object? lessons = null,
  }) {
    return _then(
      _value.copyWith(
            weekday: null == weekday
                ? _value.weekday
                : weekday // ignore: cast_nullable_to_non_nullable
                      as int,
            timeSlot: null == timeSlot
                ? _value.timeSlot
                : timeSlot // ignore: cast_nullable_to_non_nullable
                      as int,
            lessons: null == lessons
                ? _value.lessons
                : lessons // ignore: cast_nullable_to_non_nullable
                      as int,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$LessonStatsHeatCellImplCopyWith<$Res>
    implements $LessonStatsHeatCellCopyWith<$Res> {
  factory _$$LessonStatsHeatCellImplCopyWith(
    _$LessonStatsHeatCellImpl value,
    $Res Function(_$LessonStatsHeatCellImpl) then,
  ) = __$$LessonStatsHeatCellImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({int weekday, int timeSlot, int lessons});
}

/// @nodoc
class __$$LessonStatsHeatCellImplCopyWithImpl<$Res>
    extends _$LessonStatsHeatCellCopyWithImpl<$Res, _$LessonStatsHeatCellImpl>
    implements _$$LessonStatsHeatCellImplCopyWith<$Res> {
  __$$LessonStatsHeatCellImplCopyWithImpl(
    _$LessonStatsHeatCellImpl _value,
    $Res Function(_$LessonStatsHeatCellImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of LessonStatsHeatCell
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? weekday = null,
    Object? timeSlot = null,
    Object? lessons = null,
  }) {
    return _then(
      _$LessonStatsHeatCellImpl(
        weekday: null == weekday
            ? _value.weekday
            : weekday // ignore: cast_nullable_to_non_nullable
                  as int,
        timeSlot: null == timeSlot
            ? _value.timeSlot
            : timeSlot // ignore: cast_nullable_to_non_nullable
                  as int,
        lessons: null == lessons
            ? _value.lessons
            : lessons // ignore: cast_nullable_to_non_nullable
                  as int,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$LessonStatsHeatCellImpl implements _LessonStatsHeatCell {
  const _$LessonStatsHeatCellImpl({
    required this.weekday,
    required this.timeSlot,
    this.lessons = 0,
  });

  factory _$LessonStatsHeatCellImpl.fromJson(Map<String, dynamic> json) =>
      _$$LessonStatsHeatCellImplFromJson(json);

  @override
  final int weekday;
  @override
  final int timeSlot;
  @override
  @JsonKey()
  final int lessons;

  @override
  String toString() {
    return 'LessonStatsHeatCell(weekday: $weekday, timeSlot: $timeSlot, lessons: $lessons)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$LessonStatsHeatCellImpl &&
            (identical(other.weekday, weekday) || other.weekday == weekday) &&
            (identical(other.timeSlot, timeSlot) ||
                other.timeSlot == timeSlot) &&
            (identical(other.lessons, lessons) || other.lessons == lessons));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, weekday, timeSlot, lessons);

  /// Create a copy of LessonStatsHeatCell
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$LessonStatsHeatCellImplCopyWith<_$LessonStatsHeatCellImpl> get copyWith =>
      __$$LessonStatsHeatCellImplCopyWithImpl<_$LessonStatsHeatCellImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$LessonStatsHeatCellImplToJson(this);
  }
}

abstract class _LessonStatsHeatCell implements LessonStatsHeatCell {
  const factory _LessonStatsHeatCell({
    required final int weekday,
    required final int timeSlot,
    final int lessons,
  }) = _$LessonStatsHeatCellImpl;

  factory _LessonStatsHeatCell.fromJson(Map<String, dynamic> json) =
      _$LessonStatsHeatCellImpl.fromJson;

  @override
  int get weekday;
  @override
  int get timeSlot;
  @override
  int get lessons;

  /// Create a copy of LessonStatsHeatCell
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$LessonStatsHeatCellImplCopyWith<_$LessonStatsHeatCellImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

LessonStatsMetrics _$LessonStatsMetricsFromJson(Map<String, dynamic> json) {
  return _LessonStatsMetrics.fromJson(json);
}

/// @nodoc
mixin _$LessonStatsMetrics {
  int get totalLessons => throw _privateConstructorUsedError;
  int get canceledLessons => throw _privateConstructorUsedError;
  int get rescheduledLessons => throw _privateConstructorUsedError;
  int get canceledOrRescheduledLessons => throw _privateConstructorUsedError;
  double get canceledOrRescheduledPercent => throw _privateConstructorUsedError;
  int get completedGroupLessons => throw _privateConstructorUsedError;
  int get groupParticipants => throw _privateConstructorUsedError;
  double get averageGroupParticipants => throw _privateConstructorUsedError;

  /// Serializes this LessonStatsMetrics to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of LessonStatsMetrics
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $LessonStatsMetricsCopyWith<LessonStatsMetrics> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $LessonStatsMetricsCopyWith<$Res> {
  factory $LessonStatsMetricsCopyWith(
    LessonStatsMetrics value,
    $Res Function(LessonStatsMetrics) then,
  ) = _$LessonStatsMetricsCopyWithImpl<$Res, LessonStatsMetrics>;
  @useResult
  $Res call({
    int totalLessons,
    int canceledLessons,
    int rescheduledLessons,
    int canceledOrRescheduledLessons,
    double canceledOrRescheduledPercent,
    int completedGroupLessons,
    int groupParticipants,
    double averageGroupParticipants,
  });
}

/// @nodoc
class _$LessonStatsMetricsCopyWithImpl<$Res, $Val extends LessonStatsMetrics>
    implements $LessonStatsMetricsCopyWith<$Res> {
  _$LessonStatsMetricsCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of LessonStatsMetrics
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? totalLessons = null,
    Object? canceledLessons = null,
    Object? rescheduledLessons = null,
    Object? canceledOrRescheduledLessons = null,
    Object? canceledOrRescheduledPercent = null,
    Object? completedGroupLessons = null,
    Object? groupParticipants = null,
    Object? averageGroupParticipants = null,
  }) {
    return _then(
      _value.copyWith(
            totalLessons: null == totalLessons
                ? _value.totalLessons
                : totalLessons // ignore: cast_nullable_to_non_nullable
                      as int,
            canceledLessons: null == canceledLessons
                ? _value.canceledLessons
                : canceledLessons // ignore: cast_nullable_to_non_nullable
                      as int,
            rescheduledLessons: null == rescheduledLessons
                ? _value.rescheduledLessons
                : rescheduledLessons // ignore: cast_nullable_to_non_nullable
                      as int,
            canceledOrRescheduledLessons: null == canceledOrRescheduledLessons
                ? _value.canceledOrRescheduledLessons
                : canceledOrRescheduledLessons // ignore: cast_nullable_to_non_nullable
                      as int,
            canceledOrRescheduledPercent: null == canceledOrRescheduledPercent
                ? _value.canceledOrRescheduledPercent
                : canceledOrRescheduledPercent // ignore: cast_nullable_to_non_nullable
                      as double,
            completedGroupLessons: null == completedGroupLessons
                ? _value.completedGroupLessons
                : completedGroupLessons // ignore: cast_nullable_to_non_nullable
                      as int,
            groupParticipants: null == groupParticipants
                ? _value.groupParticipants
                : groupParticipants // ignore: cast_nullable_to_non_nullable
                      as int,
            averageGroupParticipants: null == averageGroupParticipants
                ? _value.averageGroupParticipants
                : averageGroupParticipants // ignore: cast_nullable_to_non_nullable
                      as double,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$LessonStatsMetricsImplCopyWith<$Res>
    implements $LessonStatsMetricsCopyWith<$Res> {
  factory _$$LessonStatsMetricsImplCopyWith(
    _$LessonStatsMetricsImpl value,
    $Res Function(_$LessonStatsMetricsImpl) then,
  ) = __$$LessonStatsMetricsImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    int totalLessons,
    int canceledLessons,
    int rescheduledLessons,
    int canceledOrRescheduledLessons,
    double canceledOrRescheduledPercent,
    int completedGroupLessons,
    int groupParticipants,
    double averageGroupParticipants,
  });
}

/// @nodoc
class __$$LessonStatsMetricsImplCopyWithImpl<$Res>
    extends _$LessonStatsMetricsCopyWithImpl<$Res, _$LessonStatsMetricsImpl>
    implements _$$LessonStatsMetricsImplCopyWith<$Res> {
  __$$LessonStatsMetricsImplCopyWithImpl(
    _$LessonStatsMetricsImpl _value,
    $Res Function(_$LessonStatsMetricsImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of LessonStatsMetrics
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? totalLessons = null,
    Object? canceledLessons = null,
    Object? rescheduledLessons = null,
    Object? canceledOrRescheduledLessons = null,
    Object? canceledOrRescheduledPercent = null,
    Object? completedGroupLessons = null,
    Object? groupParticipants = null,
    Object? averageGroupParticipants = null,
  }) {
    return _then(
      _$LessonStatsMetricsImpl(
        totalLessons: null == totalLessons
            ? _value.totalLessons
            : totalLessons // ignore: cast_nullable_to_non_nullable
                  as int,
        canceledLessons: null == canceledLessons
            ? _value.canceledLessons
            : canceledLessons // ignore: cast_nullable_to_non_nullable
                  as int,
        rescheduledLessons: null == rescheduledLessons
            ? _value.rescheduledLessons
            : rescheduledLessons // ignore: cast_nullable_to_non_nullable
                  as int,
        canceledOrRescheduledLessons: null == canceledOrRescheduledLessons
            ? _value.canceledOrRescheduledLessons
            : canceledOrRescheduledLessons // ignore: cast_nullable_to_non_nullable
                  as int,
        canceledOrRescheduledPercent: null == canceledOrRescheduledPercent
            ? _value.canceledOrRescheduledPercent
            : canceledOrRescheduledPercent // ignore: cast_nullable_to_non_nullable
                  as double,
        completedGroupLessons: null == completedGroupLessons
            ? _value.completedGroupLessons
            : completedGroupLessons // ignore: cast_nullable_to_non_nullable
                  as int,
        groupParticipants: null == groupParticipants
            ? _value.groupParticipants
            : groupParticipants // ignore: cast_nullable_to_non_nullable
                  as int,
        averageGroupParticipants: null == averageGroupParticipants
            ? _value.averageGroupParticipants
            : averageGroupParticipants // ignore: cast_nullable_to_non_nullable
                  as double,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$LessonStatsMetricsImpl implements _LessonStatsMetrics {
  const _$LessonStatsMetricsImpl({
    this.totalLessons = 0,
    this.canceledLessons = 0,
    this.rescheduledLessons = 0,
    this.canceledOrRescheduledLessons = 0,
    this.canceledOrRescheduledPercent = 0.0,
    this.completedGroupLessons = 0,
    this.groupParticipants = 0,
    this.averageGroupParticipants = 0.0,
  });

  factory _$LessonStatsMetricsImpl.fromJson(Map<String, dynamic> json) =>
      _$$LessonStatsMetricsImplFromJson(json);

  @override
  @JsonKey()
  final int totalLessons;
  @override
  @JsonKey()
  final int canceledLessons;
  @override
  @JsonKey()
  final int rescheduledLessons;
  @override
  @JsonKey()
  final int canceledOrRescheduledLessons;
  @override
  @JsonKey()
  final double canceledOrRescheduledPercent;
  @override
  @JsonKey()
  final int completedGroupLessons;
  @override
  @JsonKey()
  final int groupParticipants;
  @override
  @JsonKey()
  final double averageGroupParticipants;

  @override
  String toString() {
    return 'LessonStatsMetrics(totalLessons: $totalLessons, canceledLessons: $canceledLessons, rescheduledLessons: $rescheduledLessons, canceledOrRescheduledLessons: $canceledOrRescheduledLessons, canceledOrRescheduledPercent: $canceledOrRescheduledPercent, completedGroupLessons: $completedGroupLessons, groupParticipants: $groupParticipants, averageGroupParticipants: $averageGroupParticipants)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$LessonStatsMetricsImpl &&
            (identical(other.totalLessons, totalLessons) ||
                other.totalLessons == totalLessons) &&
            (identical(other.canceledLessons, canceledLessons) ||
                other.canceledLessons == canceledLessons) &&
            (identical(other.rescheduledLessons, rescheduledLessons) ||
                other.rescheduledLessons == rescheduledLessons) &&
            (identical(
                  other.canceledOrRescheduledLessons,
                  canceledOrRescheduledLessons,
                ) ||
                other.canceledOrRescheduledLessons ==
                    canceledOrRescheduledLessons) &&
            (identical(
                  other.canceledOrRescheduledPercent,
                  canceledOrRescheduledPercent,
                ) ||
                other.canceledOrRescheduledPercent ==
                    canceledOrRescheduledPercent) &&
            (identical(other.completedGroupLessons, completedGroupLessons) ||
                other.completedGroupLessons == completedGroupLessons) &&
            (identical(other.groupParticipants, groupParticipants) ||
                other.groupParticipants == groupParticipants) &&
            (identical(
                  other.averageGroupParticipants,
                  averageGroupParticipants,
                ) ||
                other.averageGroupParticipants == averageGroupParticipants));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    totalLessons,
    canceledLessons,
    rescheduledLessons,
    canceledOrRescheduledLessons,
    canceledOrRescheduledPercent,
    completedGroupLessons,
    groupParticipants,
    averageGroupParticipants,
  );

  /// Create a copy of LessonStatsMetrics
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$LessonStatsMetricsImplCopyWith<_$LessonStatsMetricsImpl> get copyWith =>
      __$$LessonStatsMetricsImplCopyWithImpl<_$LessonStatsMetricsImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$LessonStatsMetricsImplToJson(this);
  }
}

abstract class _LessonStatsMetrics implements LessonStatsMetrics {
  const factory _LessonStatsMetrics({
    final int totalLessons,
    final int canceledLessons,
    final int rescheduledLessons,
    final int canceledOrRescheduledLessons,
    final double canceledOrRescheduledPercent,
    final int completedGroupLessons,
    final int groupParticipants,
    final double averageGroupParticipants,
  }) = _$LessonStatsMetricsImpl;

  factory _LessonStatsMetrics.fromJson(Map<String, dynamic> json) =
      _$LessonStatsMetricsImpl.fromJson;

  @override
  int get totalLessons;
  @override
  int get canceledLessons;
  @override
  int get rescheduledLessons;
  @override
  int get canceledOrRescheduledLessons;
  @override
  double get canceledOrRescheduledPercent;
  @override
  int get completedGroupLessons;
  @override
  int get groupParticipants;
  @override
  double get averageGroupParticipants;

  /// Create a copy of LessonStatsMetrics
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$LessonStatsMetricsImplCopyWith<_$LessonStatsMetricsImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

LessonStatsReport _$LessonStatsReportFromJson(Map<String, dynamic> json) {
  return _LessonStatsReport.fromJson(json);
}

/// @nodoc
mixin _$LessonStatsReport {
  String get periodStart => throw _privateConstructorUsedError;
  String get periodEnd => throw _privateConstructorUsedError;
  String get timezone => throw _privateConstructorUsedError;
  DateTime get generatedAt => throw _privateConstructorUsedError;
  bool get isProvisional => throw _privateConstructorUsedError;
  bool get canRebuild => throw _privateConstructorUsedError;
  LessonStatsMetrics get metrics => throw _privateConstructorUsedError;
  List<LessonStatsBreakdown> get formatDistribution =>
      throw _privateConstructorUsedError;
  List<LessonStatsBreakdown> get goalDistribution =>
      throw _privateConstructorUsedError;
  List<LessonStatsHeatCell> get heatmap => throw _privateConstructorUsedError;

  /// Serializes this LessonStatsReport to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of LessonStatsReport
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $LessonStatsReportCopyWith<LessonStatsReport> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $LessonStatsReportCopyWith<$Res> {
  factory $LessonStatsReportCopyWith(
    LessonStatsReport value,
    $Res Function(LessonStatsReport) then,
  ) = _$LessonStatsReportCopyWithImpl<$Res, LessonStatsReport>;
  @useResult
  $Res call({
    String periodStart,
    String periodEnd,
    String timezone,
    DateTime generatedAt,
    bool isProvisional,
    bool canRebuild,
    LessonStatsMetrics metrics,
    List<LessonStatsBreakdown> formatDistribution,
    List<LessonStatsBreakdown> goalDistribution,
    List<LessonStatsHeatCell> heatmap,
  });

  $LessonStatsMetricsCopyWith<$Res> get metrics;
}

/// @nodoc
class _$LessonStatsReportCopyWithImpl<$Res, $Val extends LessonStatsReport>
    implements $LessonStatsReportCopyWith<$Res> {
  _$LessonStatsReportCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of LessonStatsReport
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
    Object? formatDistribution = null,
    Object? goalDistribution = null,
    Object? heatmap = null,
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
                      as LessonStatsMetrics,
            formatDistribution: null == formatDistribution
                ? _value.formatDistribution
                : formatDistribution // ignore: cast_nullable_to_non_nullable
                      as List<LessonStatsBreakdown>,
            goalDistribution: null == goalDistribution
                ? _value.goalDistribution
                : goalDistribution // ignore: cast_nullable_to_non_nullable
                      as List<LessonStatsBreakdown>,
            heatmap: null == heatmap
                ? _value.heatmap
                : heatmap // ignore: cast_nullable_to_non_nullable
                      as List<LessonStatsHeatCell>,
          )
          as $Val,
    );
  }

  /// Create a copy of LessonStatsReport
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $LessonStatsMetricsCopyWith<$Res> get metrics {
    return $LessonStatsMetricsCopyWith<$Res>(_value.metrics, (value) {
      return _then(_value.copyWith(metrics: value) as $Val);
    });
  }
}

/// @nodoc
abstract class _$$LessonStatsReportImplCopyWith<$Res>
    implements $LessonStatsReportCopyWith<$Res> {
  factory _$$LessonStatsReportImplCopyWith(
    _$LessonStatsReportImpl value,
    $Res Function(_$LessonStatsReportImpl) then,
  ) = __$$LessonStatsReportImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String periodStart,
    String periodEnd,
    String timezone,
    DateTime generatedAt,
    bool isProvisional,
    bool canRebuild,
    LessonStatsMetrics metrics,
    List<LessonStatsBreakdown> formatDistribution,
    List<LessonStatsBreakdown> goalDistribution,
    List<LessonStatsHeatCell> heatmap,
  });

  @override
  $LessonStatsMetricsCopyWith<$Res> get metrics;
}

/// @nodoc
class __$$LessonStatsReportImplCopyWithImpl<$Res>
    extends _$LessonStatsReportCopyWithImpl<$Res, _$LessonStatsReportImpl>
    implements _$$LessonStatsReportImplCopyWith<$Res> {
  __$$LessonStatsReportImplCopyWithImpl(
    _$LessonStatsReportImpl _value,
    $Res Function(_$LessonStatsReportImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of LessonStatsReport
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
    Object? formatDistribution = null,
    Object? goalDistribution = null,
    Object? heatmap = null,
  }) {
    return _then(
      _$LessonStatsReportImpl(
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
                  as LessonStatsMetrics,
        formatDistribution: null == formatDistribution
            ? _value._formatDistribution
            : formatDistribution // ignore: cast_nullable_to_non_nullable
                  as List<LessonStatsBreakdown>,
        goalDistribution: null == goalDistribution
            ? _value._goalDistribution
            : goalDistribution // ignore: cast_nullable_to_non_nullable
                  as List<LessonStatsBreakdown>,
        heatmap: null == heatmap
            ? _value._heatmap
            : heatmap // ignore: cast_nullable_to_non_nullable
                  as List<LessonStatsHeatCell>,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$LessonStatsReportImpl implements _LessonStatsReport {
  const _$LessonStatsReportImpl({
    required this.periodStart,
    required this.periodEnd,
    required this.timezone,
    required this.generatedAt,
    this.isProvisional = false,
    this.canRebuild = false,
    required this.metrics,
    final List<LessonStatsBreakdown> formatDistribution =
        const <LessonStatsBreakdown>[],
    final List<LessonStatsBreakdown> goalDistribution =
        const <LessonStatsBreakdown>[],
    final List<LessonStatsHeatCell> heatmap = const <LessonStatsHeatCell>[],
  }) : _formatDistribution = formatDistribution,
       _goalDistribution = goalDistribution,
       _heatmap = heatmap;

  factory _$LessonStatsReportImpl.fromJson(Map<String, dynamic> json) =>
      _$$LessonStatsReportImplFromJson(json);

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
  final LessonStatsMetrics metrics;
  final List<LessonStatsBreakdown> _formatDistribution;
  @override
  @JsonKey()
  List<LessonStatsBreakdown> get formatDistribution {
    if (_formatDistribution is EqualUnmodifiableListView)
      return _formatDistribution;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_formatDistribution);
  }

  final List<LessonStatsBreakdown> _goalDistribution;
  @override
  @JsonKey()
  List<LessonStatsBreakdown> get goalDistribution {
    if (_goalDistribution is EqualUnmodifiableListView)
      return _goalDistribution;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_goalDistribution);
  }

  final List<LessonStatsHeatCell> _heatmap;
  @override
  @JsonKey()
  List<LessonStatsHeatCell> get heatmap {
    if (_heatmap is EqualUnmodifiableListView) return _heatmap;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_heatmap);
  }

  @override
  String toString() {
    return 'LessonStatsReport(periodStart: $periodStart, periodEnd: $periodEnd, timezone: $timezone, generatedAt: $generatedAt, isProvisional: $isProvisional, canRebuild: $canRebuild, metrics: $metrics, formatDistribution: $formatDistribution, goalDistribution: $goalDistribution, heatmap: $heatmap)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$LessonStatsReportImpl &&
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
              other._formatDistribution,
              _formatDistribution,
            ) &&
            const DeepCollectionEquality().equals(
              other._goalDistribution,
              _goalDistribution,
            ) &&
            const DeepCollectionEquality().equals(other._heatmap, _heatmap));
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
    const DeepCollectionEquality().hash(_formatDistribution),
    const DeepCollectionEquality().hash(_goalDistribution),
    const DeepCollectionEquality().hash(_heatmap),
  );

  /// Create a copy of LessonStatsReport
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$LessonStatsReportImplCopyWith<_$LessonStatsReportImpl> get copyWith =>
      __$$LessonStatsReportImplCopyWithImpl<_$LessonStatsReportImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$LessonStatsReportImplToJson(this);
  }
}

abstract class _LessonStatsReport implements LessonStatsReport {
  const factory _LessonStatsReport({
    required final String periodStart,
    required final String periodEnd,
    required final String timezone,
    required final DateTime generatedAt,
    final bool isProvisional,
    final bool canRebuild,
    required final LessonStatsMetrics metrics,
    final List<LessonStatsBreakdown> formatDistribution,
    final List<LessonStatsBreakdown> goalDistribution,
    final List<LessonStatsHeatCell> heatmap,
  }) = _$LessonStatsReportImpl;

  factory _LessonStatsReport.fromJson(Map<String, dynamic> json) =
      _$LessonStatsReportImpl.fromJson;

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
  LessonStatsMetrics get metrics;
  @override
  List<LessonStatsBreakdown> get formatDistribution;
  @override
  List<LessonStatsBreakdown> get goalDistribution;
  @override
  List<LessonStatsHeatCell> get heatmap;

  /// Create a copy of LessonStatsReport
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$LessonStatsReportImplCopyWith<_$LessonStatsReportImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
