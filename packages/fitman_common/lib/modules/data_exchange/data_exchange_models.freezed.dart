// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'data_exchange_models.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

DataExchangeColumnInfo _$DataExchangeColumnInfoFromJson(
  Map<String, dynamic> json,
) {
  return _DataExchangeColumnInfo.fromJson(json);
}

/// @nodoc
mixin _$DataExchangeColumnInfo {
  String get key => throw _privateConstructorUsedError;
  String get label => throw _privateConstructorUsedError;
  bool get required => throw _privateConstructorUsedError;
  String? get note => throw _privateConstructorUsedError;

  /// Serializes this DataExchangeColumnInfo to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of DataExchangeColumnInfo
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $DataExchangeColumnInfoCopyWith<DataExchangeColumnInfo> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $DataExchangeColumnInfoCopyWith<$Res> {
  factory $DataExchangeColumnInfoCopyWith(
    DataExchangeColumnInfo value,
    $Res Function(DataExchangeColumnInfo) then,
  ) = _$DataExchangeColumnInfoCopyWithImpl<$Res, DataExchangeColumnInfo>;
  @useResult
  $Res call({String key, String label, bool required, String? note});
}

/// @nodoc
class _$DataExchangeColumnInfoCopyWithImpl<
  $Res,
  $Val extends DataExchangeColumnInfo
>
    implements $DataExchangeColumnInfoCopyWith<$Res> {
  _$DataExchangeColumnInfoCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of DataExchangeColumnInfo
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? key = null,
    Object? label = null,
    Object? required = null,
    Object? note = freezed,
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
            required: null == required
                ? _value.required
                : required // ignore: cast_nullable_to_non_nullable
                      as bool,
            note: freezed == note
                ? _value.note
                : note // ignore: cast_nullable_to_non_nullable
                      as String?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$DataExchangeColumnInfoImplCopyWith<$Res>
    implements $DataExchangeColumnInfoCopyWith<$Res> {
  factory _$$DataExchangeColumnInfoImplCopyWith(
    _$DataExchangeColumnInfoImpl value,
    $Res Function(_$DataExchangeColumnInfoImpl) then,
  ) = __$$DataExchangeColumnInfoImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({String key, String label, bool required, String? note});
}

/// @nodoc
class __$$DataExchangeColumnInfoImplCopyWithImpl<$Res>
    extends
        _$DataExchangeColumnInfoCopyWithImpl<$Res, _$DataExchangeColumnInfoImpl>
    implements _$$DataExchangeColumnInfoImplCopyWith<$Res> {
  __$$DataExchangeColumnInfoImplCopyWithImpl(
    _$DataExchangeColumnInfoImpl _value,
    $Res Function(_$DataExchangeColumnInfoImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of DataExchangeColumnInfo
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? key = null,
    Object? label = null,
    Object? required = null,
    Object? note = freezed,
  }) {
    return _then(
      _$DataExchangeColumnInfoImpl(
        key: null == key
            ? _value.key
            : key // ignore: cast_nullable_to_non_nullable
                  as String,
        label: null == label
            ? _value.label
            : label // ignore: cast_nullable_to_non_nullable
                  as String,
        required: null == required
            ? _value.required
            : required // ignore: cast_nullable_to_non_nullable
                  as bool,
        note: freezed == note
            ? _value.note
            : note // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$DataExchangeColumnInfoImpl implements _DataExchangeColumnInfo {
  const _$DataExchangeColumnInfoImpl({
    required this.key,
    required this.label,
    this.required = false,
    this.note,
  });

  factory _$DataExchangeColumnInfoImpl.fromJson(Map<String, dynamic> json) =>
      _$$DataExchangeColumnInfoImplFromJson(json);

  @override
  final String key;
  @override
  final String label;
  @override
  @JsonKey()
  final bool required;
  @override
  final String? note;

  @override
  String toString() {
    return 'DataExchangeColumnInfo(key: $key, label: $label, required: $required, note: $note)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$DataExchangeColumnInfoImpl &&
            (identical(other.key, key) || other.key == key) &&
            (identical(other.label, label) || other.label == label) &&
            (identical(other.required, required) ||
                other.required == required) &&
            (identical(other.note, note) || other.note == note));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, key, label, required, note);

  /// Create a copy of DataExchangeColumnInfo
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$DataExchangeColumnInfoImplCopyWith<_$DataExchangeColumnInfoImpl>
  get copyWith =>
      __$$DataExchangeColumnInfoImplCopyWithImpl<_$DataExchangeColumnInfoImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$DataExchangeColumnInfoImplToJson(this);
  }
}

abstract class _DataExchangeColumnInfo implements DataExchangeColumnInfo {
  const factory _DataExchangeColumnInfo({
    required final String key,
    required final String label,
    final bool required,
    final String? note,
  }) = _$DataExchangeColumnInfoImpl;

  factory _DataExchangeColumnInfo.fromJson(Map<String, dynamic> json) =
      _$DataExchangeColumnInfoImpl.fromJson;

  @override
  String get key;
  @override
  String get label;
  @override
  bool get required;
  @override
  String? get note;

  /// Create a copy of DataExchangeColumnInfo
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$DataExchangeColumnInfoImplCopyWith<_$DataExchangeColumnInfoImpl>
  get copyWith => throw _privateConstructorUsedError;
}

DataExchangeEntityInfo _$DataExchangeEntityInfoFromJson(
  Map<String, dynamic> json,
) {
  return _DataExchangeEntityInfo.fromJson(json);
}

/// @nodoc
mixin _$DataExchangeEntityInfo {
  DataExchangeEntityCode get entity => throw _privateConstructorUsedError;
  String get title => throw _privateConstructorUsedError;
  String get description => throw _privateConstructorUsedError;
  List<DataExchangeColumnInfo> get columns =>
      throw _privateConstructorUsedError;

  /// Serializes this DataExchangeEntityInfo to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of DataExchangeEntityInfo
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $DataExchangeEntityInfoCopyWith<DataExchangeEntityInfo> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $DataExchangeEntityInfoCopyWith<$Res> {
  factory $DataExchangeEntityInfoCopyWith(
    DataExchangeEntityInfo value,
    $Res Function(DataExchangeEntityInfo) then,
  ) = _$DataExchangeEntityInfoCopyWithImpl<$Res, DataExchangeEntityInfo>;
  @useResult
  $Res call({
    DataExchangeEntityCode entity,
    String title,
    String description,
    List<DataExchangeColumnInfo> columns,
  });
}

/// @nodoc
class _$DataExchangeEntityInfoCopyWithImpl<
  $Res,
  $Val extends DataExchangeEntityInfo
>
    implements $DataExchangeEntityInfoCopyWith<$Res> {
  _$DataExchangeEntityInfoCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of DataExchangeEntityInfo
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? entity = null,
    Object? title = null,
    Object? description = null,
    Object? columns = null,
  }) {
    return _then(
      _value.copyWith(
            entity: null == entity
                ? _value.entity
                : entity // ignore: cast_nullable_to_non_nullable
                      as DataExchangeEntityCode,
            title: null == title
                ? _value.title
                : title // ignore: cast_nullable_to_non_nullable
                      as String,
            description: null == description
                ? _value.description
                : description // ignore: cast_nullable_to_non_nullable
                      as String,
            columns: null == columns
                ? _value.columns
                : columns // ignore: cast_nullable_to_non_nullable
                      as List<DataExchangeColumnInfo>,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$DataExchangeEntityInfoImplCopyWith<$Res>
    implements $DataExchangeEntityInfoCopyWith<$Res> {
  factory _$$DataExchangeEntityInfoImplCopyWith(
    _$DataExchangeEntityInfoImpl value,
    $Res Function(_$DataExchangeEntityInfoImpl) then,
  ) = __$$DataExchangeEntityInfoImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    DataExchangeEntityCode entity,
    String title,
    String description,
    List<DataExchangeColumnInfo> columns,
  });
}

/// @nodoc
class __$$DataExchangeEntityInfoImplCopyWithImpl<$Res>
    extends
        _$DataExchangeEntityInfoCopyWithImpl<$Res, _$DataExchangeEntityInfoImpl>
    implements _$$DataExchangeEntityInfoImplCopyWith<$Res> {
  __$$DataExchangeEntityInfoImplCopyWithImpl(
    _$DataExchangeEntityInfoImpl _value,
    $Res Function(_$DataExchangeEntityInfoImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of DataExchangeEntityInfo
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? entity = null,
    Object? title = null,
    Object? description = null,
    Object? columns = null,
  }) {
    return _then(
      _$DataExchangeEntityInfoImpl(
        entity: null == entity
            ? _value.entity
            : entity // ignore: cast_nullable_to_non_nullable
                  as DataExchangeEntityCode,
        title: null == title
            ? _value.title
            : title // ignore: cast_nullable_to_non_nullable
                  as String,
        description: null == description
            ? _value.description
            : description // ignore: cast_nullable_to_non_nullable
                  as String,
        columns: null == columns
            ? _value._columns
            : columns // ignore: cast_nullable_to_non_nullable
                  as List<DataExchangeColumnInfo>,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$DataExchangeEntityInfoImpl implements _DataExchangeEntityInfo {
  const _$DataExchangeEntityInfoImpl({
    required this.entity,
    required this.title,
    required this.description,
    final List<DataExchangeColumnInfo> columns =
        const <DataExchangeColumnInfo>[],
  }) : _columns = columns;

  factory _$DataExchangeEntityInfoImpl.fromJson(Map<String, dynamic> json) =>
      _$$DataExchangeEntityInfoImplFromJson(json);

  @override
  final DataExchangeEntityCode entity;
  @override
  final String title;
  @override
  final String description;
  final List<DataExchangeColumnInfo> _columns;
  @override
  @JsonKey()
  List<DataExchangeColumnInfo> get columns {
    if (_columns is EqualUnmodifiableListView) return _columns;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_columns);
  }

  @override
  String toString() {
    return 'DataExchangeEntityInfo(entity: $entity, title: $title, description: $description, columns: $columns)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$DataExchangeEntityInfoImpl &&
            (identical(other.entity, entity) || other.entity == entity) &&
            (identical(other.title, title) || other.title == title) &&
            (identical(other.description, description) ||
                other.description == description) &&
            const DeepCollectionEquality().equals(other._columns, _columns));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    entity,
    title,
    description,
    const DeepCollectionEquality().hash(_columns),
  );

  /// Create a copy of DataExchangeEntityInfo
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$DataExchangeEntityInfoImplCopyWith<_$DataExchangeEntityInfoImpl>
  get copyWith =>
      __$$DataExchangeEntityInfoImplCopyWithImpl<_$DataExchangeEntityInfoImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$DataExchangeEntityInfoImplToJson(this);
  }
}

abstract class _DataExchangeEntityInfo implements DataExchangeEntityInfo {
  const factory _DataExchangeEntityInfo({
    required final DataExchangeEntityCode entity,
    required final String title,
    required final String description,
    final List<DataExchangeColumnInfo> columns,
  }) = _$DataExchangeEntityInfoImpl;

  factory _DataExchangeEntityInfo.fromJson(Map<String, dynamic> json) =
      _$DataExchangeEntityInfoImpl.fromJson;

  @override
  DataExchangeEntityCode get entity;
  @override
  String get title;
  @override
  String get description;
  @override
  List<DataExchangeColumnInfo> get columns;

  /// Create a copy of DataExchangeEntityInfo
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$DataExchangeEntityInfoImplCopyWith<_$DataExchangeEntityInfoImpl>
  get copyWith => throw _privateConstructorUsedError;
}

DataExchangeRowError _$DataExchangeRowErrorFromJson(Map<String, dynamic> json) {
  return _DataExchangeRowError.fromJson(json);
}

/// @nodoc
mixin _$DataExchangeRowError {
  int get rowNumber => throw _privateConstructorUsedError;
  String get message => throw _privateConstructorUsedError;

  /// Serializes this DataExchangeRowError to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of DataExchangeRowError
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $DataExchangeRowErrorCopyWith<DataExchangeRowError> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $DataExchangeRowErrorCopyWith<$Res> {
  factory $DataExchangeRowErrorCopyWith(
    DataExchangeRowError value,
    $Res Function(DataExchangeRowError) then,
  ) = _$DataExchangeRowErrorCopyWithImpl<$Res, DataExchangeRowError>;
  @useResult
  $Res call({int rowNumber, String message});
}

/// @nodoc
class _$DataExchangeRowErrorCopyWithImpl<
  $Res,
  $Val extends DataExchangeRowError
>
    implements $DataExchangeRowErrorCopyWith<$Res> {
  _$DataExchangeRowErrorCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of DataExchangeRowError
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({Object? rowNumber = null, Object? message = null}) {
    return _then(
      _value.copyWith(
            rowNumber: null == rowNumber
                ? _value.rowNumber
                : rowNumber // ignore: cast_nullable_to_non_nullable
                      as int,
            message: null == message
                ? _value.message
                : message // ignore: cast_nullable_to_non_nullable
                      as String,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$DataExchangeRowErrorImplCopyWith<$Res>
    implements $DataExchangeRowErrorCopyWith<$Res> {
  factory _$$DataExchangeRowErrorImplCopyWith(
    _$DataExchangeRowErrorImpl value,
    $Res Function(_$DataExchangeRowErrorImpl) then,
  ) = __$$DataExchangeRowErrorImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({int rowNumber, String message});
}

/// @nodoc
class __$$DataExchangeRowErrorImplCopyWithImpl<$Res>
    extends _$DataExchangeRowErrorCopyWithImpl<$Res, _$DataExchangeRowErrorImpl>
    implements _$$DataExchangeRowErrorImplCopyWith<$Res> {
  __$$DataExchangeRowErrorImplCopyWithImpl(
    _$DataExchangeRowErrorImpl _value,
    $Res Function(_$DataExchangeRowErrorImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of DataExchangeRowError
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({Object? rowNumber = null, Object? message = null}) {
    return _then(
      _$DataExchangeRowErrorImpl(
        rowNumber: null == rowNumber
            ? _value.rowNumber
            : rowNumber // ignore: cast_nullable_to_non_nullable
                  as int,
        message: null == message
            ? _value.message
            : message // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$DataExchangeRowErrorImpl implements _DataExchangeRowError {
  const _$DataExchangeRowErrorImpl({
    required this.rowNumber,
    required this.message,
  });

  factory _$DataExchangeRowErrorImpl.fromJson(Map<String, dynamic> json) =>
      _$$DataExchangeRowErrorImplFromJson(json);

  @override
  final int rowNumber;
  @override
  final String message;

  @override
  String toString() {
    return 'DataExchangeRowError(rowNumber: $rowNumber, message: $message)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$DataExchangeRowErrorImpl &&
            (identical(other.rowNumber, rowNumber) ||
                other.rowNumber == rowNumber) &&
            (identical(other.message, message) || other.message == message));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, rowNumber, message);

  /// Create a copy of DataExchangeRowError
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$DataExchangeRowErrorImplCopyWith<_$DataExchangeRowErrorImpl>
  get copyWith =>
      __$$DataExchangeRowErrorImplCopyWithImpl<_$DataExchangeRowErrorImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$DataExchangeRowErrorImplToJson(this);
  }
}

abstract class _DataExchangeRowError implements DataExchangeRowError {
  const factory _DataExchangeRowError({
    required final int rowNumber,
    required final String message,
  }) = _$DataExchangeRowErrorImpl;

  factory _DataExchangeRowError.fromJson(Map<String, dynamic> json) =
      _$DataExchangeRowErrorImpl.fromJson;

  @override
  int get rowNumber;
  @override
  String get message;

  /// Create a copy of DataExchangeRowError
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$DataExchangeRowErrorImplCopyWith<_$DataExchangeRowErrorImpl>
  get copyWith => throw _privateConstructorUsedError;
}

DataExchangeImportResult _$DataExchangeImportResultFromJson(
  Map<String, dynamic> json,
) {
  return _DataExchangeImportResult.fromJson(json);
}

/// @nodoc
mixin _$DataExchangeImportResult {
  DataExchangeEntityCode get entity => throw _privateConstructorUsedError;
  bool get dryRun => throw _privateConstructorUsedError;
  int get totalRows => throw _privateConstructorUsedError;
  int get created => throw _privateConstructorUsedError;
  int get updated => throw _privateConstructorUsedError;
  int get skipped => throw _privateConstructorUsedError;
  List<DataExchangeRowError> get errors => throw _privateConstructorUsedError;
  List<String> get warnings => throw _privateConstructorUsedError;
  String? get importId => throw _privateConstructorUsedError;

  /// Serializes this DataExchangeImportResult to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of DataExchangeImportResult
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $DataExchangeImportResultCopyWith<DataExchangeImportResult> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $DataExchangeImportResultCopyWith<$Res> {
  factory $DataExchangeImportResultCopyWith(
    DataExchangeImportResult value,
    $Res Function(DataExchangeImportResult) then,
  ) = _$DataExchangeImportResultCopyWithImpl<$Res, DataExchangeImportResult>;
  @useResult
  $Res call({
    DataExchangeEntityCode entity,
    bool dryRun,
    int totalRows,
    int created,
    int updated,
    int skipped,
    List<DataExchangeRowError> errors,
    List<String> warnings,
    String? importId,
  });
}

/// @nodoc
class _$DataExchangeImportResultCopyWithImpl<
  $Res,
  $Val extends DataExchangeImportResult
>
    implements $DataExchangeImportResultCopyWith<$Res> {
  _$DataExchangeImportResultCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of DataExchangeImportResult
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? entity = null,
    Object? dryRun = null,
    Object? totalRows = null,
    Object? created = null,
    Object? updated = null,
    Object? skipped = null,
    Object? errors = null,
    Object? warnings = null,
    Object? importId = freezed,
  }) {
    return _then(
      _value.copyWith(
            entity: null == entity
                ? _value.entity
                : entity // ignore: cast_nullable_to_non_nullable
                      as DataExchangeEntityCode,
            dryRun: null == dryRun
                ? _value.dryRun
                : dryRun // ignore: cast_nullable_to_non_nullable
                      as bool,
            totalRows: null == totalRows
                ? _value.totalRows
                : totalRows // ignore: cast_nullable_to_non_nullable
                      as int,
            created: null == created
                ? _value.created
                : created // ignore: cast_nullable_to_non_nullable
                      as int,
            updated: null == updated
                ? _value.updated
                : updated // ignore: cast_nullable_to_non_nullable
                      as int,
            skipped: null == skipped
                ? _value.skipped
                : skipped // ignore: cast_nullable_to_non_nullable
                      as int,
            errors: null == errors
                ? _value.errors
                : errors // ignore: cast_nullable_to_non_nullable
                      as List<DataExchangeRowError>,
            warnings: null == warnings
                ? _value.warnings
                : warnings // ignore: cast_nullable_to_non_nullable
                      as List<String>,
            importId: freezed == importId
                ? _value.importId
                : importId // ignore: cast_nullable_to_non_nullable
                      as String?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$DataExchangeImportResultImplCopyWith<$Res>
    implements $DataExchangeImportResultCopyWith<$Res> {
  factory _$$DataExchangeImportResultImplCopyWith(
    _$DataExchangeImportResultImpl value,
    $Res Function(_$DataExchangeImportResultImpl) then,
  ) = __$$DataExchangeImportResultImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    DataExchangeEntityCode entity,
    bool dryRun,
    int totalRows,
    int created,
    int updated,
    int skipped,
    List<DataExchangeRowError> errors,
    List<String> warnings,
    String? importId,
  });
}

/// @nodoc
class __$$DataExchangeImportResultImplCopyWithImpl<$Res>
    extends
        _$DataExchangeImportResultCopyWithImpl<
          $Res,
          _$DataExchangeImportResultImpl
        >
    implements _$$DataExchangeImportResultImplCopyWith<$Res> {
  __$$DataExchangeImportResultImplCopyWithImpl(
    _$DataExchangeImportResultImpl _value,
    $Res Function(_$DataExchangeImportResultImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of DataExchangeImportResult
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? entity = null,
    Object? dryRun = null,
    Object? totalRows = null,
    Object? created = null,
    Object? updated = null,
    Object? skipped = null,
    Object? errors = null,
    Object? warnings = null,
    Object? importId = freezed,
  }) {
    return _then(
      _$DataExchangeImportResultImpl(
        entity: null == entity
            ? _value.entity
            : entity // ignore: cast_nullable_to_non_nullable
                  as DataExchangeEntityCode,
        dryRun: null == dryRun
            ? _value.dryRun
            : dryRun // ignore: cast_nullable_to_non_nullable
                  as bool,
        totalRows: null == totalRows
            ? _value.totalRows
            : totalRows // ignore: cast_nullable_to_non_nullable
                  as int,
        created: null == created
            ? _value.created
            : created // ignore: cast_nullable_to_non_nullable
                  as int,
        updated: null == updated
            ? _value.updated
            : updated // ignore: cast_nullable_to_non_nullable
                  as int,
        skipped: null == skipped
            ? _value.skipped
            : skipped // ignore: cast_nullable_to_non_nullable
                  as int,
        errors: null == errors
            ? _value._errors
            : errors // ignore: cast_nullable_to_non_nullable
                  as List<DataExchangeRowError>,
        warnings: null == warnings
            ? _value._warnings
            : warnings // ignore: cast_nullable_to_non_nullable
                  as List<String>,
        importId: freezed == importId
            ? _value.importId
            : importId // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$DataExchangeImportResultImpl implements _DataExchangeImportResult {
  const _$DataExchangeImportResultImpl({
    required this.entity,
    this.dryRun = false,
    this.totalRows = 0,
    this.created = 0,
    this.updated = 0,
    this.skipped = 0,
    final List<DataExchangeRowError> errors = const <DataExchangeRowError>[],
    final List<String> warnings = const <String>[],
    this.importId,
  }) : _errors = errors,
       _warnings = warnings;

  factory _$DataExchangeImportResultImpl.fromJson(Map<String, dynamic> json) =>
      _$$DataExchangeImportResultImplFromJson(json);

  @override
  final DataExchangeEntityCode entity;
  @override
  @JsonKey()
  final bool dryRun;
  @override
  @JsonKey()
  final int totalRows;
  @override
  @JsonKey()
  final int created;
  @override
  @JsonKey()
  final int updated;
  @override
  @JsonKey()
  final int skipped;
  final List<DataExchangeRowError> _errors;
  @override
  @JsonKey()
  List<DataExchangeRowError> get errors {
    if (_errors is EqualUnmodifiableListView) return _errors;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_errors);
  }

  final List<String> _warnings;
  @override
  @JsonKey()
  List<String> get warnings {
    if (_warnings is EqualUnmodifiableListView) return _warnings;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_warnings);
  }

  @override
  final String? importId;

  @override
  String toString() {
    return 'DataExchangeImportResult(entity: $entity, dryRun: $dryRun, totalRows: $totalRows, created: $created, updated: $updated, skipped: $skipped, errors: $errors, warnings: $warnings, importId: $importId)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$DataExchangeImportResultImpl &&
            (identical(other.entity, entity) || other.entity == entity) &&
            (identical(other.dryRun, dryRun) || other.dryRun == dryRun) &&
            (identical(other.totalRows, totalRows) ||
                other.totalRows == totalRows) &&
            (identical(other.created, created) || other.created == created) &&
            (identical(other.updated, updated) || other.updated == updated) &&
            (identical(other.skipped, skipped) || other.skipped == skipped) &&
            const DeepCollectionEquality().equals(other._errors, _errors) &&
            const DeepCollectionEquality().equals(other._warnings, _warnings) &&
            (identical(other.importId, importId) ||
                other.importId == importId));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    entity,
    dryRun,
    totalRows,
    created,
    updated,
    skipped,
    const DeepCollectionEquality().hash(_errors),
    const DeepCollectionEquality().hash(_warnings),
    importId,
  );

  /// Create a copy of DataExchangeImportResult
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$DataExchangeImportResultImplCopyWith<_$DataExchangeImportResultImpl>
  get copyWith =>
      __$$DataExchangeImportResultImplCopyWithImpl<
        _$DataExchangeImportResultImpl
      >(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$DataExchangeImportResultImplToJson(this);
  }
}

abstract class _DataExchangeImportResult implements DataExchangeImportResult {
  const factory _DataExchangeImportResult({
    required final DataExchangeEntityCode entity,
    final bool dryRun,
    final int totalRows,
    final int created,
    final int updated,
    final int skipped,
    final List<DataExchangeRowError> errors,
    final List<String> warnings,
    final String? importId,
  }) = _$DataExchangeImportResultImpl;

  factory _DataExchangeImportResult.fromJson(Map<String, dynamic> json) =
      _$DataExchangeImportResultImpl.fromJson;

  @override
  DataExchangeEntityCode get entity;
  @override
  bool get dryRun;
  @override
  int get totalRows;
  @override
  int get created;
  @override
  int get updated;
  @override
  int get skipped;
  @override
  List<DataExchangeRowError> get errors;
  @override
  List<String> get warnings;
  @override
  String? get importId;

  /// Create a copy of DataExchangeImportResult
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$DataExchangeImportResultImplCopyWith<_$DataExchangeImportResultImpl>
  get copyWith => throw _privateConstructorUsedError;
}
