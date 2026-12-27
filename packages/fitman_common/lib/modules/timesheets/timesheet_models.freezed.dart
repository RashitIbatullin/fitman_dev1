// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'timesheet_models.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

TimesheetColumn _$TimesheetColumnFromJson(Map<String, dynamic> json) {
  return _TimesheetColumn.fromJson(json);
}

/// @nodoc
mixin _$TimesheetColumn {
  String get key => throw _privateConstructorUsedError;
  String get label => throw _privateConstructorUsedError;
  String get startDate => throw _privateConstructorUsedError;
  String get endDate => throw _privateConstructorUsedError;

  /// Serializes this TimesheetColumn to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of TimesheetColumn
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $TimesheetColumnCopyWith<TimesheetColumn> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $TimesheetColumnCopyWith<$Res> {
  factory $TimesheetColumnCopyWith(
    TimesheetColumn value,
    $Res Function(TimesheetColumn) then,
  ) = _$TimesheetColumnCopyWithImpl<$Res, TimesheetColumn>;
  @useResult
  $Res call({String key, String label, String startDate, String endDate});
}

/// @nodoc
class _$TimesheetColumnCopyWithImpl<$Res, $Val extends TimesheetColumn>
    implements $TimesheetColumnCopyWith<$Res> {
  _$TimesheetColumnCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of TimesheetColumn
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? key = null,
    Object? label = null,
    Object? startDate = null,
    Object? endDate = null,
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
            startDate: null == startDate
                ? _value.startDate
                : startDate // ignore: cast_nullable_to_non_nullable
                      as String,
            endDate: null == endDate
                ? _value.endDate
                : endDate // ignore: cast_nullable_to_non_nullable
                      as String,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$TimesheetColumnImplCopyWith<$Res>
    implements $TimesheetColumnCopyWith<$Res> {
  factory _$$TimesheetColumnImplCopyWith(
    _$TimesheetColumnImpl value,
    $Res Function(_$TimesheetColumnImpl) then,
  ) = __$$TimesheetColumnImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({String key, String label, String startDate, String endDate});
}

/// @nodoc
class __$$TimesheetColumnImplCopyWithImpl<$Res>
    extends _$TimesheetColumnCopyWithImpl<$Res, _$TimesheetColumnImpl>
    implements _$$TimesheetColumnImplCopyWith<$Res> {
  __$$TimesheetColumnImplCopyWithImpl(
    _$TimesheetColumnImpl _value,
    $Res Function(_$TimesheetColumnImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of TimesheetColumn
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? key = null,
    Object? label = null,
    Object? startDate = null,
    Object? endDate = null,
  }) {
    return _then(
      _$TimesheetColumnImpl(
        key: null == key
            ? _value.key
            : key // ignore: cast_nullable_to_non_nullable
                  as String,
        label: null == label
            ? _value.label
            : label // ignore: cast_nullable_to_non_nullable
                  as String,
        startDate: null == startDate
            ? _value.startDate
            : startDate // ignore: cast_nullable_to_non_nullable
                  as String,
        endDate: null == endDate
            ? _value.endDate
            : endDate // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$TimesheetColumnImpl implements _TimesheetColumn {
  const _$TimesheetColumnImpl({
    required this.key,
    required this.label,
    required this.startDate,
    required this.endDate,
  });

  factory _$TimesheetColumnImpl.fromJson(Map<String, dynamic> json) =>
      _$$TimesheetColumnImplFromJson(json);

  @override
  final String key;
  @override
  final String label;
  @override
  final String startDate;
  @override
  final String endDate;

  @override
  String toString() {
    return 'TimesheetColumn(key: $key, label: $label, startDate: $startDate, endDate: $endDate)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$TimesheetColumnImpl &&
            (identical(other.key, key) || other.key == key) &&
            (identical(other.label, label) || other.label == label) &&
            (identical(other.startDate, startDate) ||
                other.startDate == startDate) &&
            (identical(other.endDate, endDate) || other.endDate == endDate));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, key, label, startDate, endDate);

  /// Create a copy of TimesheetColumn
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$TimesheetColumnImplCopyWith<_$TimesheetColumnImpl> get copyWith =>
      __$$TimesheetColumnImplCopyWithImpl<_$TimesheetColumnImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$TimesheetColumnImplToJson(this);
  }
}

abstract class _TimesheetColumn implements TimesheetColumn {
  const factory _TimesheetColumn({
    required final String key,
    required final String label,
    required final String startDate,
    required final String endDate,
  }) = _$TimesheetColumnImpl;

  factory _TimesheetColumn.fromJson(Map<String, dynamic> json) =
      _$TimesheetColumnImpl.fromJson;

  @override
  String get key;
  @override
  String get label;
  @override
  String get startDate;
  @override
  String get endDate;

  /// Create a copy of TimesheetColumn
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$TimesheetColumnImplCopyWith<_$TimesheetColumnImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

TimesheetLesson _$TimesheetLessonFromJson(Map<String, dynamic> json) {
  return _TimesheetLesson.fromJson(json);
}

/// @nodoc
mixin _$TimesheetLesson {
  String get id => throw _privateConstructorUsedError;
  String get title => throw _privateConstructorUsedError;
  String get startAt => throw _privateConstructorUsedError;
  String get endAt => throw _privateConstructorUsedError;
  int get minutes => throw _privateConstructorUsedError;

  /// Serializes this TimesheetLesson to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of TimesheetLesson
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $TimesheetLessonCopyWith<TimesheetLesson> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $TimesheetLessonCopyWith<$Res> {
  factory $TimesheetLessonCopyWith(
    TimesheetLesson value,
    $Res Function(TimesheetLesson) then,
  ) = _$TimesheetLessonCopyWithImpl<$Res, TimesheetLesson>;
  @useResult
  $Res call({
    String id,
    String title,
    String startAt,
    String endAt,
    int minutes,
  });
}

/// @nodoc
class _$TimesheetLessonCopyWithImpl<$Res, $Val extends TimesheetLesson>
    implements $TimesheetLessonCopyWith<$Res> {
  _$TimesheetLessonCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of TimesheetLesson
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? title = null,
    Object? startAt = null,
    Object? endAt = null,
    Object? minutes = null,
  }) {
    return _then(
      _value.copyWith(
            id: null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                      as String,
            title: null == title
                ? _value.title
                : title // ignore: cast_nullable_to_non_nullable
                      as String,
            startAt: null == startAt
                ? _value.startAt
                : startAt // ignore: cast_nullable_to_non_nullable
                      as String,
            endAt: null == endAt
                ? _value.endAt
                : endAt // ignore: cast_nullable_to_non_nullable
                      as String,
            minutes: null == minutes
                ? _value.minutes
                : minutes // ignore: cast_nullable_to_non_nullable
                      as int,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$TimesheetLessonImplCopyWith<$Res>
    implements $TimesheetLessonCopyWith<$Res> {
  factory _$$TimesheetLessonImplCopyWith(
    _$TimesheetLessonImpl value,
    $Res Function(_$TimesheetLessonImpl) then,
  ) = __$$TimesheetLessonImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    String title,
    String startAt,
    String endAt,
    int minutes,
  });
}

/// @nodoc
class __$$TimesheetLessonImplCopyWithImpl<$Res>
    extends _$TimesheetLessonCopyWithImpl<$Res, _$TimesheetLessonImpl>
    implements _$$TimesheetLessonImplCopyWith<$Res> {
  __$$TimesheetLessonImplCopyWithImpl(
    _$TimesheetLessonImpl _value,
    $Res Function(_$TimesheetLessonImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of TimesheetLesson
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? title = null,
    Object? startAt = null,
    Object? endAt = null,
    Object? minutes = null,
  }) {
    return _then(
      _$TimesheetLessonImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        title: null == title
            ? _value.title
            : title // ignore: cast_nullable_to_non_nullable
                  as String,
        startAt: null == startAt
            ? _value.startAt
            : startAt // ignore: cast_nullable_to_non_nullable
                  as String,
        endAt: null == endAt
            ? _value.endAt
            : endAt // ignore: cast_nullable_to_non_nullable
                  as String,
        minutes: null == minutes
            ? _value.minutes
            : minutes // ignore: cast_nullable_to_non_nullable
                  as int,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$TimesheetLessonImpl implements _TimesheetLesson {
  const _$TimesheetLessonImpl({
    required this.id,
    required this.title,
    required this.startAt,
    required this.endAt,
    required this.minutes,
  });

  factory _$TimesheetLessonImpl.fromJson(Map<String, dynamic> json) =>
      _$$TimesheetLessonImplFromJson(json);

  @override
  final String id;
  @override
  final String title;
  @override
  final String startAt;
  @override
  final String endAt;
  @override
  final int minutes;

  @override
  String toString() {
    return 'TimesheetLesson(id: $id, title: $title, startAt: $startAt, endAt: $endAt, minutes: $minutes)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$TimesheetLessonImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.title, title) || other.title == title) &&
            (identical(other.startAt, startAt) || other.startAt == startAt) &&
            (identical(other.endAt, endAt) || other.endAt == endAt) &&
            (identical(other.minutes, minutes) || other.minutes == minutes));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode =>
      Object.hash(runtimeType, id, title, startAt, endAt, minutes);

  /// Create a copy of TimesheetLesson
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$TimesheetLessonImplCopyWith<_$TimesheetLessonImpl> get copyWith =>
      __$$TimesheetLessonImplCopyWithImpl<_$TimesheetLessonImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$TimesheetLessonImplToJson(this);
  }
}

abstract class _TimesheetLesson implements TimesheetLesson {
  const factory _TimesheetLesson({
    required final String id,
    required final String title,
    required final String startAt,
    required final String endAt,
    required final int minutes,
  }) = _$TimesheetLessonImpl;

  factory _TimesheetLesson.fromJson(Map<String, dynamic> json) =
      _$TimesheetLessonImpl.fromJson;

  @override
  String get id;
  @override
  String get title;
  @override
  String get startAt;
  @override
  String get endAt;
  @override
  int get minutes;

  /// Create a copy of TimesheetLesson
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$TimesheetLessonImplCopyWith<_$TimesheetLessonImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

TimesheetRow _$TimesheetRowFromJson(Map<String, dynamic> json) {
  return _TimesheetRow.fromJson(json);
}

/// @nodoc
mixin _$TimesheetRow {
  String get id => throw _privateConstructorUsedError;
  String get title => throw _privateConstructorUsedError;
  String? get subtitle => throw _privateConstructorUsedError;
  int get totalMinutes => throw _privateConstructorUsedError;
  int get lessonCount => throw _privateConstructorUsedError;
  Map<String, int> get cells => throw _privateConstructorUsedError;
  bool get archived => throw _privateConstructorUsedError;
  List<TimesheetLesson> get lessons => throw _privateConstructorUsedError;

  /// Serializes this TimesheetRow to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of TimesheetRow
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $TimesheetRowCopyWith<TimesheetRow> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $TimesheetRowCopyWith<$Res> {
  factory $TimesheetRowCopyWith(
    TimesheetRow value,
    $Res Function(TimesheetRow) then,
  ) = _$TimesheetRowCopyWithImpl<$Res, TimesheetRow>;
  @useResult
  $Res call({
    String id,
    String title,
    String? subtitle,
    int totalMinutes,
    int lessonCount,
    Map<String, int> cells,
    bool archived,
    List<TimesheetLesson> lessons,
  });
}

/// @nodoc
class _$TimesheetRowCopyWithImpl<$Res, $Val extends TimesheetRow>
    implements $TimesheetRowCopyWith<$Res> {
  _$TimesheetRowCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of TimesheetRow
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? title = null,
    Object? subtitle = freezed,
    Object? totalMinutes = null,
    Object? lessonCount = null,
    Object? cells = null,
    Object? archived = null,
    Object? lessons = null,
  }) {
    return _then(
      _value.copyWith(
            id: null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                      as String,
            title: null == title
                ? _value.title
                : title // ignore: cast_nullable_to_non_nullable
                      as String,
            subtitle: freezed == subtitle
                ? _value.subtitle
                : subtitle // ignore: cast_nullable_to_non_nullable
                      as String?,
            totalMinutes: null == totalMinutes
                ? _value.totalMinutes
                : totalMinutes // ignore: cast_nullable_to_non_nullable
                      as int,
            lessonCount: null == lessonCount
                ? _value.lessonCount
                : lessonCount // ignore: cast_nullable_to_non_nullable
                      as int,
            cells: null == cells
                ? _value.cells
                : cells // ignore: cast_nullable_to_non_nullable
                      as Map<String, int>,
            archived: null == archived
                ? _value.archived
                : archived // ignore: cast_nullable_to_non_nullable
                      as bool,
            lessons: null == lessons
                ? _value.lessons
                : lessons // ignore: cast_nullable_to_non_nullable
                      as List<TimesheetLesson>,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$TimesheetRowImplCopyWith<$Res>
    implements $TimesheetRowCopyWith<$Res> {
  factory _$$TimesheetRowImplCopyWith(
    _$TimesheetRowImpl value,
    $Res Function(_$TimesheetRowImpl) then,
  ) = __$$TimesheetRowImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    String title,
    String? subtitle,
    int totalMinutes,
    int lessonCount,
    Map<String, int> cells,
    bool archived,
    List<TimesheetLesson> lessons,
  });
}

/// @nodoc
class __$$TimesheetRowImplCopyWithImpl<$Res>
    extends _$TimesheetRowCopyWithImpl<$Res, _$TimesheetRowImpl>
    implements _$$TimesheetRowImplCopyWith<$Res> {
  __$$TimesheetRowImplCopyWithImpl(
    _$TimesheetRowImpl _value,
    $Res Function(_$TimesheetRowImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of TimesheetRow
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? title = null,
    Object? subtitle = freezed,
    Object? totalMinutes = null,
    Object? lessonCount = null,
    Object? cells = null,
    Object? archived = null,
    Object? lessons = null,
  }) {
    return _then(
      _$TimesheetRowImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        title: null == title
            ? _value.title
            : title // ignore: cast_nullable_to_non_nullable
                  as String,
        subtitle: freezed == subtitle
            ? _value.subtitle
            : subtitle // ignore: cast_nullable_to_non_nullable
                  as String?,
        totalMinutes: null == totalMinutes
            ? _value.totalMinutes
            : totalMinutes // ignore: cast_nullable_to_non_nullable
                  as int,
        lessonCount: null == lessonCount
            ? _value.lessonCount
            : lessonCount // ignore: cast_nullable_to_non_nullable
                  as int,
        cells: null == cells
            ? _value._cells
            : cells // ignore: cast_nullable_to_non_nullable
                  as Map<String, int>,
        archived: null == archived
            ? _value.archived
            : archived // ignore: cast_nullable_to_non_nullable
                  as bool,
        lessons: null == lessons
            ? _value._lessons
            : lessons // ignore: cast_nullable_to_non_nullable
                  as List<TimesheetLesson>,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$TimesheetRowImpl implements _TimesheetRow {
  const _$TimesheetRowImpl({
    required this.id,
    required this.title,
    this.subtitle,
    this.totalMinutes = 0,
    this.lessonCount = 0,
    required final Map<String, int> cells,
    this.archived = false,
    final List<TimesheetLesson> lessons = const <TimesheetLesson>[],
  }) : _cells = cells,
       _lessons = lessons;

  factory _$TimesheetRowImpl.fromJson(Map<String, dynamic> json) =>
      _$$TimesheetRowImplFromJson(json);

  @override
  final String id;
  @override
  final String title;
  @override
  final String? subtitle;
  @override
  @JsonKey()
  final int totalMinutes;
  @override
  @JsonKey()
  final int lessonCount;
  final Map<String, int> _cells;
  @override
  Map<String, int> get cells {
    if (_cells is EqualUnmodifiableMapView) return _cells;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableMapView(_cells);
  }

  @override
  @JsonKey()
  final bool archived;
  final List<TimesheetLesson> _lessons;
  @override
  @JsonKey()
  List<TimesheetLesson> get lessons {
    if (_lessons is EqualUnmodifiableListView) return _lessons;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_lessons);
  }

  @override
  String toString() {
    return 'TimesheetRow(id: $id, title: $title, subtitle: $subtitle, totalMinutes: $totalMinutes, lessonCount: $lessonCount, cells: $cells, archived: $archived, lessons: $lessons)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$TimesheetRowImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.title, title) || other.title == title) &&
            (identical(other.subtitle, subtitle) ||
                other.subtitle == subtitle) &&
            (identical(other.totalMinutes, totalMinutes) ||
                other.totalMinutes == totalMinutes) &&
            (identical(other.lessonCount, lessonCount) ||
                other.lessonCount == lessonCount) &&
            const DeepCollectionEquality().equals(other._cells, _cells) &&
            (identical(other.archived, archived) ||
                other.archived == archived) &&
            const DeepCollectionEquality().equals(other._lessons, _lessons));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    id,
    title,
    subtitle,
    totalMinutes,
    lessonCount,
    const DeepCollectionEquality().hash(_cells),
    archived,
    const DeepCollectionEquality().hash(_lessons),
  );

  /// Create a copy of TimesheetRow
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$TimesheetRowImplCopyWith<_$TimesheetRowImpl> get copyWith =>
      __$$TimesheetRowImplCopyWithImpl<_$TimesheetRowImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$TimesheetRowImplToJson(this);
  }
}

abstract class _TimesheetRow implements TimesheetRow {
  const factory _TimesheetRow({
    required final String id,
    required final String title,
    final String? subtitle,
    final int totalMinutes,
    final int lessonCount,
    required final Map<String, int> cells,
    final bool archived,
    final List<TimesheetLesson> lessons,
  }) = _$TimesheetRowImpl;

  factory _TimesheetRow.fromJson(Map<String, dynamic> json) =
      _$TimesheetRowImpl.fromJson;

  @override
  String get id;
  @override
  String get title;
  @override
  String? get subtitle;
  @override
  int get totalMinutes;
  @override
  int get lessonCount;
  @override
  Map<String, int> get cells;
  @override
  bool get archived;
  @override
  List<TimesheetLesson> get lessons;

  /// Create a copy of TimesheetRow
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$TimesheetRowImplCopyWith<_$TimesheetRowImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

TimesheetEmployee _$TimesheetEmployeeFromJson(Map<String, dynamic> json) {
  return _TimesheetEmployee.fromJson(json);
}

/// @nodoc
mixin _$TimesheetEmployee {
  String get id => throw _privateConstructorUsedError;
  String get title => throw _privateConstructorUsedError;
  String? get subtitle => throw _privateConstructorUsedError;
  bool get archived => throw _privateConstructorUsedError;

  /// Serializes this TimesheetEmployee to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of TimesheetEmployee
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $TimesheetEmployeeCopyWith<TimesheetEmployee> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $TimesheetEmployeeCopyWith<$Res> {
  factory $TimesheetEmployeeCopyWith(
    TimesheetEmployee value,
    $Res Function(TimesheetEmployee) then,
  ) = _$TimesheetEmployeeCopyWithImpl<$Res, TimesheetEmployee>;
  @useResult
  $Res call({String id, String title, String? subtitle, bool archived});
}

/// @nodoc
class _$TimesheetEmployeeCopyWithImpl<$Res, $Val extends TimesheetEmployee>
    implements $TimesheetEmployeeCopyWith<$Res> {
  _$TimesheetEmployeeCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of TimesheetEmployee
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? title = null,
    Object? subtitle = freezed,
    Object? archived = null,
  }) {
    return _then(
      _value.copyWith(
            id: null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                      as String,
            title: null == title
                ? _value.title
                : title // ignore: cast_nullable_to_non_nullable
                      as String,
            subtitle: freezed == subtitle
                ? _value.subtitle
                : subtitle // ignore: cast_nullable_to_non_nullable
                      as String?,
            archived: null == archived
                ? _value.archived
                : archived // ignore: cast_nullable_to_non_nullable
                      as bool,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$TimesheetEmployeeImplCopyWith<$Res>
    implements $TimesheetEmployeeCopyWith<$Res> {
  factory _$$TimesheetEmployeeImplCopyWith(
    _$TimesheetEmployeeImpl value,
    $Res Function(_$TimesheetEmployeeImpl) then,
  ) = __$$TimesheetEmployeeImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({String id, String title, String? subtitle, bool archived});
}

/// @nodoc
class __$$TimesheetEmployeeImplCopyWithImpl<$Res>
    extends _$TimesheetEmployeeCopyWithImpl<$Res, _$TimesheetEmployeeImpl>
    implements _$$TimesheetEmployeeImplCopyWith<$Res> {
  __$$TimesheetEmployeeImplCopyWithImpl(
    _$TimesheetEmployeeImpl _value,
    $Res Function(_$TimesheetEmployeeImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of TimesheetEmployee
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? title = null,
    Object? subtitle = freezed,
    Object? archived = null,
  }) {
    return _then(
      _$TimesheetEmployeeImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        title: null == title
            ? _value.title
            : title // ignore: cast_nullable_to_non_nullable
                  as String,
        subtitle: freezed == subtitle
            ? _value.subtitle
            : subtitle // ignore: cast_nullable_to_non_nullable
                  as String?,
        archived: null == archived
            ? _value.archived
            : archived // ignore: cast_nullable_to_non_nullable
                  as bool,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$TimesheetEmployeeImpl implements _TimesheetEmployee {
  const _$TimesheetEmployeeImpl({
    required this.id,
    required this.title,
    this.subtitle,
    this.archived = false,
  });

  factory _$TimesheetEmployeeImpl.fromJson(Map<String, dynamic> json) =>
      _$$TimesheetEmployeeImplFromJson(json);

  @override
  final String id;
  @override
  final String title;
  @override
  final String? subtitle;
  @override
  @JsonKey()
  final bool archived;

  @override
  String toString() {
    return 'TimesheetEmployee(id: $id, title: $title, subtitle: $subtitle, archived: $archived)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$TimesheetEmployeeImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.title, title) || other.title == title) &&
            (identical(other.subtitle, subtitle) ||
                other.subtitle == subtitle) &&
            (identical(other.archived, archived) ||
                other.archived == archived));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, id, title, subtitle, archived);

  /// Create a copy of TimesheetEmployee
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$TimesheetEmployeeImplCopyWith<_$TimesheetEmployeeImpl> get copyWith =>
      __$$TimesheetEmployeeImplCopyWithImpl<_$TimesheetEmployeeImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$TimesheetEmployeeImplToJson(this);
  }
}

abstract class _TimesheetEmployee implements TimesheetEmployee {
  const factory _TimesheetEmployee({
    required final String id,
    required final String title,
    final String? subtitle,
    final bool archived,
  }) = _$TimesheetEmployeeImpl;

  factory _TimesheetEmployee.fromJson(Map<String, dynamic> json) =
      _$TimesheetEmployeeImpl.fromJson;

  @override
  String get id;
  @override
  String get title;
  @override
  String? get subtitle;
  @override
  bool get archived;

  /// Create a copy of TimesheetEmployee
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$TimesheetEmployeeImplCopyWith<_$TimesheetEmployeeImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

TimesheetData _$TimesheetDataFromJson(Map<String, dynamic> json) {
  return _TimesheetData.fromJson(json);
}

/// @nodoc
mixin _$TimesheetData {
  String get mode => throw _privateConstructorUsedError;
  String get from => throw _privateConstructorUsedError;
  String get to => throw _privateConstructorUsedError;
  String get grid => throw _privateConstructorUsedError;
  String get timezone => throw _privateConstructorUsedError;
  List<TimesheetColumn> get columns => throw _privateConstructorUsedError;
  List<TimesheetRow> get rows => throw _privateConstructorUsedError;
  int get totalMinutes => throw _privateConstructorUsedError;
  int get totalLessons => throw _privateConstructorUsedError;
  Map<String, int> get columnTotals => throw _privateConstructorUsedError;
  List<TimesheetEmployee> get employees => throw _privateConstructorUsedError;
  TimesheetEmployee? get employee => throw _privateConstructorUsedError;

  /// Serializes this TimesheetData to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of TimesheetData
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $TimesheetDataCopyWith<TimesheetData> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $TimesheetDataCopyWith<$Res> {
  factory $TimesheetDataCopyWith(
    TimesheetData value,
    $Res Function(TimesheetData) then,
  ) = _$TimesheetDataCopyWithImpl<$Res, TimesheetData>;
  @useResult
  $Res call({
    String mode,
    String from,
    String to,
    String grid,
    String timezone,
    List<TimesheetColumn> columns,
    List<TimesheetRow> rows,
    int totalMinutes,
    int totalLessons,
    Map<String, int> columnTotals,
    List<TimesheetEmployee> employees,
    TimesheetEmployee? employee,
  });

  $TimesheetEmployeeCopyWith<$Res>? get employee;
}

/// @nodoc
class _$TimesheetDataCopyWithImpl<$Res, $Val extends TimesheetData>
    implements $TimesheetDataCopyWith<$Res> {
  _$TimesheetDataCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of TimesheetData
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? mode = null,
    Object? from = null,
    Object? to = null,
    Object? grid = null,
    Object? timezone = null,
    Object? columns = null,
    Object? rows = null,
    Object? totalMinutes = null,
    Object? totalLessons = null,
    Object? columnTotals = null,
    Object? employees = null,
    Object? employee = freezed,
  }) {
    return _then(
      _value.copyWith(
            mode: null == mode
                ? _value.mode
                : mode // ignore: cast_nullable_to_non_nullable
                      as String,
            from: null == from
                ? _value.from
                : from // ignore: cast_nullable_to_non_nullable
                      as String,
            to: null == to
                ? _value.to
                : to // ignore: cast_nullable_to_non_nullable
                      as String,
            grid: null == grid
                ? _value.grid
                : grid // ignore: cast_nullable_to_non_nullable
                      as String,
            timezone: null == timezone
                ? _value.timezone
                : timezone // ignore: cast_nullable_to_non_nullable
                      as String,
            columns: null == columns
                ? _value.columns
                : columns // ignore: cast_nullable_to_non_nullable
                      as List<TimesheetColumn>,
            rows: null == rows
                ? _value.rows
                : rows // ignore: cast_nullable_to_non_nullable
                      as List<TimesheetRow>,
            totalMinutes: null == totalMinutes
                ? _value.totalMinutes
                : totalMinutes // ignore: cast_nullable_to_non_nullable
                      as int,
            totalLessons: null == totalLessons
                ? _value.totalLessons
                : totalLessons // ignore: cast_nullable_to_non_nullable
                      as int,
            columnTotals: null == columnTotals
                ? _value.columnTotals
                : columnTotals // ignore: cast_nullable_to_non_nullable
                      as Map<String, int>,
            employees: null == employees
                ? _value.employees
                : employees // ignore: cast_nullable_to_non_nullable
                      as List<TimesheetEmployee>,
            employee: freezed == employee
                ? _value.employee
                : employee // ignore: cast_nullable_to_non_nullable
                      as TimesheetEmployee?,
          )
          as $Val,
    );
  }

  /// Create a copy of TimesheetData
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $TimesheetEmployeeCopyWith<$Res>? get employee {
    if (_value.employee == null) {
      return null;
    }

    return $TimesheetEmployeeCopyWith<$Res>(_value.employee!, (value) {
      return _then(_value.copyWith(employee: value) as $Val);
    });
  }
}

/// @nodoc
abstract class _$$TimesheetDataImplCopyWith<$Res>
    implements $TimesheetDataCopyWith<$Res> {
  factory _$$TimesheetDataImplCopyWith(
    _$TimesheetDataImpl value,
    $Res Function(_$TimesheetDataImpl) then,
  ) = __$$TimesheetDataImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String mode,
    String from,
    String to,
    String grid,
    String timezone,
    List<TimesheetColumn> columns,
    List<TimesheetRow> rows,
    int totalMinutes,
    int totalLessons,
    Map<String, int> columnTotals,
    List<TimesheetEmployee> employees,
    TimesheetEmployee? employee,
  });

  @override
  $TimesheetEmployeeCopyWith<$Res>? get employee;
}

/// @nodoc
class __$$TimesheetDataImplCopyWithImpl<$Res>
    extends _$TimesheetDataCopyWithImpl<$Res, _$TimesheetDataImpl>
    implements _$$TimesheetDataImplCopyWith<$Res> {
  __$$TimesheetDataImplCopyWithImpl(
    _$TimesheetDataImpl _value,
    $Res Function(_$TimesheetDataImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of TimesheetData
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? mode = null,
    Object? from = null,
    Object? to = null,
    Object? grid = null,
    Object? timezone = null,
    Object? columns = null,
    Object? rows = null,
    Object? totalMinutes = null,
    Object? totalLessons = null,
    Object? columnTotals = null,
    Object? employees = null,
    Object? employee = freezed,
  }) {
    return _then(
      _$TimesheetDataImpl(
        mode: null == mode
            ? _value.mode
            : mode // ignore: cast_nullable_to_non_nullable
                  as String,
        from: null == from
            ? _value.from
            : from // ignore: cast_nullable_to_non_nullable
                  as String,
        to: null == to
            ? _value.to
            : to // ignore: cast_nullable_to_non_nullable
                  as String,
        grid: null == grid
            ? _value.grid
            : grid // ignore: cast_nullable_to_non_nullable
                  as String,
        timezone: null == timezone
            ? _value.timezone
            : timezone // ignore: cast_nullable_to_non_nullable
                  as String,
        columns: null == columns
            ? _value._columns
            : columns // ignore: cast_nullable_to_non_nullable
                  as List<TimesheetColumn>,
        rows: null == rows
            ? _value._rows
            : rows // ignore: cast_nullable_to_non_nullable
                  as List<TimesheetRow>,
        totalMinutes: null == totalMinutes
            ? _value.totalMinutes
            : totalMinutes // ignore: cast_nullable_to_non_nullable
                  as int,
        totalLessons: null == totalLessons
            ? _value.totalLessons
            : totalLessons // ignore: cast_nullable_to_non_nullable
                  as int,
        columnTotals: null == columnTotals
            ? _value._columnTotals
            : columnTotals // ignore: cast_nullable_to_non_nullable
                  as Map<String, int>,
        employees: null == employees
            ? _value._employees
            : employees // ignore: cast_nullable_to_non_nullable
                  as List<TimesheetEmployee>,
        employee: freezed == employee
            ? _value.employee
            : employee // ignore: cast_nullable_to_non_nullable
                  as TimesheetEmployee?,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$TimesheetDataImpl implements _TimesheetData {
  const _$TimesheetDataImpl({
    required this.mode,
    required this.from,
    required this.to,
    required this.grid,
    required this.timezone,
    required final List<TimesheetColumn> columns,
    required final List<TimesheetRow> rows,
    required this.totalMinutes,
    required this.totalLessons,
    required final Map<String, int> columnTotals,
    required final List<TimesheetEmployee> employees,
    this.employee,
  }) : _columns = columns,
       _rows = rows,
       _columnTotals = columnTotals,
       _employees = employees;

  factory _$TimesheetDataImpl.fromJson(Map<String, dynamic> json) =>
      _$$TimesheetDataImplFromJson(json);

  @override
  final String mode;
  @override
  final String from;
  @override
  final String to;
  @override
  final String grid;
  @override
  final String timezone;
  final List<TimesheetColumn> _columns;
  @override
  List<TimesheetColumn> get columns {
    if (_columns is EqualUnmodifiableListView) return _columns;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_columns);
  }

  final List<TimesheetRow> _rows;
  @override
  List<TimesheetRow> get rows {
    if (_rows is EqualUnmodifiableListView) return _rows;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_rows);
  }

  @override
  final int totalMinutes;
  @override
  final int totalLessons;
  final Map<String, int> _columnTotals;
  @override
  Map<String, int> get columnTotals {
    if (_columnTotals is EqualUnmodifiableMapView) return _columnTotals;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableMapView(_columnTotals);
  }

  final List<TimesheetEmployee> _employees;
  @override
  List<TimesheetEmployee> get employees {
    if (_employees is EqualUnmodifiableListView) return _employees;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_employees);
  }

  @override
  final TimesheetEmployee? employee;

  @override
  String toString() {
    return 'TimesheetData(mode: $mode, from: $from, to: $to, grid: $grid, timezone: $timezone, columns: $columns, rows: $rows, totalMinutes: $totalMinutes, totalLessons: $totalLessons, columnTotals: $columnTotals, employees: $employees, employee: $employee)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$TimesheetDataImpl &&
            (identical(other.mode, mode) || other.mode == mode) &&
            (identical(other.from, from) || other.from == from) &&
            (identical(other.to, to) || other.to == to) &&
            (identical(other.grid, grid) || other.grid == grid) &&
            (identical(other.timezone, timezone) ||
                other.timezone == timezone) &&
            const DeepCollectionEquality().equals(other._columns, _columns) &&
            const DeepCollectionEquality().equals(other._rows, _rows) &&
            (identical(other.totalMinutes, totalMinutes) ||
                other.totalMinutes == totalMinutes) &&
            (identical(other.totalLessons, totalLessons) ||
                other.totalLessons == totalLessons) &&
            const DeepCollectionEquality().equals(
              other._columnTotals,
              _columnTotals,
            ) &&
            const DeepCollectionEquality().equals(
              other._employees,
              _employees,
            ) &&
            (identical(other.employee, employee) ||
                other.employee == employee));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    mode,
    from,
    to,
    grid,
    timezone,
    const DeepCollectionEquality().hash(_columns),
    const DeepCollectionEquality().hash(_rows),
    totalMinutes,
    totalLessons,
    const DeepCollectionEquality().hash(_columnTotals),
    const DeepCollectionEquality().hash(_employees),
    employee,
  );

  /// Create a copy of TimesheetData
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$TimesheetDataImplCopyWith<_$TimesheetDataImpl> get copyWith =>
      __$$TimesheetDataImplCopyWithImpl<_$TimesheetDataImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$TimesheetDataImplToJson(this);
  }
}

abstract class _TimesheetData implements TimesheetData {
  const factory _TimesheetData({
    required final String mode,
    required final String from,
    required final String to,
    required final String grid,
    required final String timezone,
    required final List<TimesheetColumn> columns,
    required final List<TimesheetRow> rows,
    required final int totalMinutes,
    required final int totalLessons,
    required final Map<String, int> columnTotals,
    required final List<TimesheetEmployee> employees,
    final TimesheetEmployee? employee,
  }) = _$TimesheetDataImpl;

  factory _TimesheetData.fromJson(Map<String, dynamic> json) =
      _$TimesheetDataImpl.fromJson;

  @override
  String get mode;
  @override
  String get from;
  @override
  String get to;
  @override
  String get grid;
  @override
  String get timezone;
  @override
  List<TimesheetColumn> get columns;
  @override
  List<TimesheetRow> get rows;
  @override
  int get totalMinutes;
  @override
  int get totalLessons;
  @override
  Map<String, int> get columnTotals;
  @override
  List<TimesheetEmployee> get employees;
  @override
  TimesheetEmployee? get employee;

  /// Create a copy of TimesheetData
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$TimesheetDataImplCopyWith<_$TimesheetDataImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
