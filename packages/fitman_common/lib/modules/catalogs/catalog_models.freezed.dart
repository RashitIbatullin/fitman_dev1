// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'catalog_models.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

ExerciseKind _$ExerciseKindFromJson(Map<String, dynamic> json) {
  return _ExerciseKind.fromJson(json);
}

/// @nodoc
mixin _$ExerciseKind {
  String get id => throw _privateConstructorUsedError;
  String get name => throw _privateConstructorUsedError;
  String? get note => throw _privateConstructorUsedError;
  String? get archivedAt => throw _privateConstructorUsedError;
  String? get createdBy => throw _privateConstructorUsedError;
  String? get createdAt => throw _privateConstructorUsedError;
  String? get updatedAt => throw _privateConstructorUsedError;

  /// Serializes this ExerciseKind to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of ExerciseKind
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $ExerciseKindCopyWith<ExerciseKind> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $ExerciseKindCopyWith<$Res> {
  factory $ExerciseKindCopyWith(
    ExerciseKind value,
    $Res Function(ExerciseKind) then,
  ) = _$ExerciseKindCopyWithImpl<$Res, ExerciseKind>;
  @useResult
  $Res call({
    String id,
    String name,
    String? note,
    String? archivedAt,
    String? createdBy,
    String? createdAt,
    String? updatedAt,
  });
}

/// @nodoc
class _$ExerciseKindCopyWithImpl<$Res, $Val extends ExerciseKind>
    implements $ExerciseKindCopyWith<$Res> {
  _$ExerciseKindCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of ExerciseKind
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? note = freezed,
    Object? archivedAt = freezed,
    Object? createdBy = freezed,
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
            note: freezed == note
                ? _value.note
                : note // ignore: cast_nullable_to_non_nullable
                      as String?,
            archivedAt: freezed == archivedAt
                ? _value.archivedAt
                : archivedAt // ignore: cast_nullable_to_non_nullable
                      as String?,
            createdBy: freezed == createdBy
                ? _value.createdBy
                : createdBy // ignore: cast_nullable_to_non_nullable
                      as String?,
            createdAt: freezed == createdAt
                ? _value.createdAt
                : createdAt // ignore: cast_nullable_to_non_nullable
                      as String?,
            updatedAt: freezed == updatedAt
                ? _value.updatedAt
                : updatedAt // ignore: cast_nullable_to_non_nullable
                      as String?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$ExerciseKindImplCopyWith<$Res>
    implements $ExerciseKindCopyWith<$Res> {
  factory _$$ExerciseKindImplCopyWith(
    _$ExerciseKindImpl value,
    $Res Function(_$ExerciseKindImpl) then,
  ) = __$$ExerciseKindImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    String name,
    String? note,
    String? archivedAt,
    String? createdBy,
    String? createdAt,
    String? updatedAt,
  });
}

/// @nodoc
class __$$ExerciseKindImplCopyWithImpl<$Res>
    extends _$ExerciseKindCopyWithImpl<$Res, _$ExerciseKindImpl>
    implements _$$ExerciseKindImplCopyWith<$Res> {
  __$$ExerciseKindImplCopyWithImpl(
    _$ExerciseKindImpl _value,
    $Res Function(_$ExerciseKindImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of ExerciseKind
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? note = freezed,
    Object? archivedAt = freezed,
    Object? createdBy = freezed,
    Object? createdAt = freezed,
    Object? updatedAt = freezed,
  }) {
    return _then(
      _$ExerciseKindImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        name: null == name
            ? _value.name
            : name // ignore: cast_nullable_to_non_nullable
                  as String,
        note: freezed == note
            ? _value.note
            : note // ignore: cast_nullable_to_non_nullable
                  as String?,
        archivedAt: freezed == archivedAt
            ? _value.archivedAt
            : archivedAt // ignore: cast_nullable_to_non_nullable
                  as String?,
        createdBy: freezed == createdBy
            ? _value.createdBy
            : createdBy // ignore: cast_nullable_to_non_nullable
                  as String?,
        createdAt: freezed == createdAt
            ? _value.createdAt
            : createdAt // ignore: cast_nullable_to_non_nullable
                  as String?,
        updatedAt: freezed == updatedAt
            ? _value.updatedAt
            : updatedAt // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$ExerciseKindImpl implements _ExerciseKind {
  const _$ExerciseKindImpl({
    required this.id,
    required this.name,
    this.note,
    this.archivedAt,
    this.createdBy,
    this.createdAt,
    this.updatedAt,
  });

  factory _$ExerciseKindImpl.fromJson(Map<String, dynamic> json) =>
      _$$ExerciseKindImplFromJson(json);

  @override
  final String id;
  @override
  final String name;
  @override
  final String? note;
  @override
  final String? archivedAt;
  @override
  final String? createdBy;
  @override
  final String? createdAt;
  @override
  final String? updatedAt;

  @override
  String toString() {
    return 'ExerciseKind(id: $id, name: $name, note: $note, archivedAt: $archivedAt, createdBy: $createdBy, createdAt: $createdAt, updatedAt: $updatedAt)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$ExerciseKindImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.name, name) || other.name == name) &&
            (identical(other.note, note) || other.note == note) &&
            (identical(other.archivedAt, archivedAt) ||
                other.archivedAt == archivedAt) &&
            (identical(other.createdBy, createdBy) ||
                other.createdBy == createdBy) &&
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
    note,
    archivedAt,
    createdBy,
    createdAt,
    updatedAt,
  );

  /// Create a copy of ExerciseKind
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$ExerciseKindImplCopyWith<_$ExerciseKindImpl> get copyWith =>
      __$$ExerciseKindImplCopyWithImpl<_$ExerciseKindImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$ExerciseKindImplToJson(this);
  }
}

abstract class _ExerciseKind implements ExerciseKind {
  const factory _ExerciseKind({
    required final String id,
    required final String name,
    final String? note,
    final String? archivedAt,
    final String? createdBy,
    final String? createdAt,
    final String? updatedAt,
  }) = _$ExerciseKindImpl;

  factory _ExerciseKind.fromJson(Map<String, dynamic> json) =
      _$ExerciseKindImpl.fromJson;

  @override
  String get id;
  @override
  String get name;
  @override
  String? get note;
  @override
  String? get archivedAt;
  @override
  String? get createdBy;
  @override
  String? get createdAt;
  @override
  String? get updatedAt;

  /// Create a copy of ExerciseKind
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$ExerciseKindImplCopyWith<_$ExerciseKindImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

ExerciseType _$ExerciseTypeFromJson(Map<String, dynamic> json) {
  return _ExerciseType.fromJson(json);
}

/// @nodoc
mixin _$ExerciseType {
  String get id => throw _privateConstructorUsedError;
  String get name => throw _privateConstructorUsedError;
  String? get kindId => throw _privateConstructorUsedError;
  String? get kindName => throw _privateConstructorUsedError;
  String? get equipmentTypeId => throw _privateConstructorUsedError;
  String? get equipmentTypeName => throw _privateConstructorUsedError;
  bool get isPublic => throw _privateConstructorUsedError;
  String? get note => throw _privateConstructorUsedError;
  String? get createdByName => throw _privateConstructorUsedError;
  String? get archivedAt => throw _privateConstructorUsedError;
  String? get createdBy => throw _privateConstructorUsedError;
  String? get createdAt => throw _privateConstructorUsedError;
  String? get updatedAt => throw _privateConstructorUsedError;

  /// Serializes this ExerciseType to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of ExerciseType
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $ExerciseTypeCopyWith<ExerciseType> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $ExerciseTypeCopyWith<$Res> {
  factory $ExerciseTypeCopyWith(
    ExerciseType value,
    $Res Function(ExerciseType) then,
  ) = _$ExerciseTypeCopyWithImpl<$Res, ExerciseType>;
  @useResult
  $Res call({
    String id,
    String name,
    String? kindId,
    String? kindName,
    String? equipmentTypeId,
    String? equipmentTypeName,
    bool isPublic,
    String? note,
    String? createdByName,
    String? archivedAt,
    String? createdBy,
    String? createdAt,
    String? updatedAt,
  });
}

/// @nodoc
class _$ExerciseTypeCopyWithImpl<$Res, $Val extends ExerciseType>
    implements $ExerciseTypeCopyWith<$Res> {
  _$ExerciseTypeCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of ExerciseType
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? kindId = freezed,
    Object? kindName = freezed,
    Object? equipmentTypeId = freezed,
    Object? equipmentTypeName = freezed,
    Object? isPublic = null,
    Object? note = freezed,
    Object? createdByName = freezed,
    Object? archivedAt = freezed,
    Object? createdBy = freezed,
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
            kindId: freezed == kindId
                ? _value.kindId
                : kindId // ignore: cast_nullable_to_non_nullable
                      as String?,
            kindName: freezed == kindName
                ? _value.kindName
                : kindName // ignore: cast_nullable_to_non_nullable
                      as String?,
            equipmentTypeId: freezed == equipmentTypeId
                ? _value.equipmentTypeId
                : equipmentTypeId // ignore: cast_nullable_to_non_nullable
                      as String?,
            equipmentTypeName: freezed == equipmentTypeName
                ? _value.equipmentTypeName
                : equipmentTypeName // ignore: cast_nullable_to_non_nullable
                      as String?,
            isPublic: null == isPublic
                ? _value.isPublic
                : isPublic // ignore: cast_nullable_to_non_nullable
                      as bool,
            note: freezed == note
                ? _value.note
                : note // ignore: cast_nullable_to_non_nullable
                      as String?,
            createdByName: freezed == createdByName
                ? _value.createdByName
                : createdByName // ignore: cast_nullable_to_non_nullable
                      as String?,
            archivedAt: freezed == archivedAt
                ? _value.archivedAt
                : archivedAt // ignore: cast_nullable_to_non_nullable
                      as String?,
            createdBy: freezed == createdBy
                ? _value.createdBy
                : createdBy // ignore: cast_nullable_to_non_nullable
                      as String?,
            createdAt: freezed == createdAt
                ? _value.createdAt
                : createdAt // ignore: cast_nullable_to_non_nullable
                      as String?,
            updatedAt: freezed == updatedAt
                ? _value.updatedAt
                : updatedAt // ignore: cast_nullable_to_non_nullable
                      as String?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$ExerciseTypeImplCopyWith<$Res>
    implements $ExerciseTypeCopyWith<$Res> {
  factory _$$ExerciseTypeImplCopyWith(
    _$ExerciseTypeImpl value,
    $Res Function(_$ExerciseTypeImpl) then,
  ) = __$$ExerciseTypeImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    String name,
    String? kindId,
    String? kindName,
    String? equipmentTypeId,
    String? equipmentTypeName,
    bool isPublic,
    String? note,
    String? createdByName,
    String? archivedAt,
    String? createdBy,
    String? createdAt,
    String? updatedAt,
  });
}

/// @nodoc
class __$$ExerciseTypeImplCopyWithImpl<$Res>
    extends _$ExerciseTypeCopyWithImpl<$Res, _$ExerciseTypeImpl>
    implements _$$ExerciseTypeImplCopyWith<$Res> {
  __$$ExerciseTypeImplCopyWithImpl(
    _$ExerciseTypeImpl _value,
    $Res Function(_$ExerciseTypeImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of ExerciseType
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? kindId = freezed,
    Object? kindName = freezed,
    Object? equipmentTypeId = freezed,
    Object? equipmentTypeName = freezed,
    Object? isPublic = null,
    Object? note = freezed,
    Object? createdByName = freezed,
    Object? archivedAt = freezed,
    Object? createdBy = freezed,
    Object? createdAt = freezed,
    Object? updatedAt = freezed,
  }) {
    return _then(
      _$ExerciseTypeImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        name: null == name
            ? _value.name
            : name // ignore: cast_nullable_to_non_nullable
                  as String,
        kindId: freezed == kindId
            ? _value.kindId
            : kindId // ignore: cast_nullable_to_non_nullable
                  as String?,
        kindName: freezed == kindName
            ? _value.kindName
            : kindName // ignore: cast_nullable_to_non_nullable
                  as String?,
        equipmentTypeId: freezed == equipmentTypeId
            ? _value.equipmentTypeId
            : equipmentTypeId // ignore: cast_nullable_to_non_nullable
                  as String?,
        equipmentTypeName: freezed == equipmentTypeName
            ? _value.equipmentTypeName
            : equipmentTypeName // ignore: cast_nullable_to_non_nullable
                  as String?,
        isPublic: null == isPublic
            ? _value.isPublic
            : isPublic // ignore: cast_nullable_to_non_nullable
                  as bool,
        note: freezed == note
            ? _value.note
            : note // ignore: cast_nullable_to_non_nullable
                  as String?,
        createdByName: freezed == createdByName
            ? _value.createdByName
            : createdByName // ignore: cast_nullable_to_non_nullable
                  as String?,
        archivedAt: freezed == archivedAt
            ? _value.archivedAt
            : archivedAt // ignore: cast_nullable_to_non_nullable
                  as String?,
        createdBy: freezed == createdBy
            ? _value.createdBy
            : createdBy // ignore: cast_nullable_to_non_nullable
                  as String?,
        createdAt: freezed == createdAt
            ? _value.createdAt
            : createdAt // ignore: cast_nullable_to_non_nullable
                  as String?,
        updatedAt: freezed == updatedAt
            ? _value.updatedAt
            : updatedAt // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$ExerciseTypeImpl implements _ExerciseType {
  const _$ExerciseTypeImpl({
    required this.id,
    required this.name,
    this.kindId,
    this.kindName,
    this.equipmentTypeId,
    this.equipmentTypeName,
    this.isPublic = true,
    this.note,
    this.createdByName,
    this.archivedAt,
    this.createdBy,
    this.createdAt,
    this.updatedAt,
  });

  factory _$ExerciseTypeImpl.fromJson(Map<String, dynamic> json) =>
      _$$ExerciseTypeImplFromJson(json);

  @override
  final String id;
  @override
  final String name;
  @override
  final String? kindId;
  @override
  final String? kindName;
  @override
  final String? equipmentTypeId;
  @override
  final String? equipmentTypeName;
  @override
  @JsonKey()
  final bool isPublic;
  @override
  final String? note;
  @override
  final String? createdByName;
  @override
  final String? archivedAt;
  @override
  final String? createdBy;
  @override
  final String? createdAt;
  @override
  final String? updatedAt;

  @override
  String toString() {
    return 'ExerciseType(id: $id, name: $name, kindId: $kindId, kindName: $kindName, equipmentTypeId: $equipmentTypeId, equipmentTypeName: $equipmentTypeName, isPublic: $isPublic, note: $note, createdByName: $createdByName, archivedAt: $archivedAt, createdBy: $createdBy, createdAt: $createdAt, updatedAt: $updatedAt)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$ExerciseTypeImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.name, name) || other.name == name) &&
            (identical(other.kindId, kindId) || other.kindId == kindId) &&
            (identical(other.kindName, kindName) ||
                other.kindName == kindName) &&
            (identical(other.equipmentTypeId, equipmentTypeId) ||
                other.equipmentTypeId == equipmentTypeId) &&
            (identical(other.equipmentTypeName, equipmentTypeName) ||
                other.equipmentTypeName == equipmentTypeName) &&
            (identical(other.isPublic, isPublic) ||
                other.isPublic == isPublic) &&
            (identical(other.note, note) || other.note == note) &&
            (identical(other.createdByName, createdByName) ||
                other.createdByName == createdByName) &&
            (identical(other.archivedAt, archivedAt) ||
                other.archivedAt == archivedAt) &&
            (identical(other.createdBy, createdBy) ||
                other.createdBy == createdBy) &&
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
    kindId,
    kindName,
    equipmentTypeId,
    equipmentTypeName,
    isPublic,
    note,
    createdByName,
    archivedAt,
    createdBy,
    createdAt,
    updatedAt,
  );

  /// Create a copy of ExerciseType
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$ExerciseTypeImplCopyWith<_$ExerciseTypeImpl> get copyWith =>
      __$$ExerciseTypeImplCopyWithImpl<_$ExerciseTypeImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$ExerciseTypeImplToJson(this);
  }
}

abstract class _ExerciseType implements ExerciseType {
  const factory _ExerciseType({
    required final String id,
    required final String name,
    final String? kindId,
    final String? kindName,
    final String? equipmentTypeId,
    final String? equipmentTypeName,
    final bool isPublic,
    final String? note,
    final String? createdByName,
    final String? archivedAt,
    final String? createdBy,
    final String? createdAt,
    final String? updatedAt,
  }) = _$ExerciseTypeImpl;

  factory _ExerciseType.fromJson(Map<String, dynamic> json) =
      _$ExerciseTypeImpl.fromJson;

  @override
  String get id;
  @override
  String get name;
  @override
  String? get kindId;
  @override
  String? get kindName;
  @override
  String? get equipmentTypeId;
  @override
  String? get equipmentTypeName;
  @override
  bool get isPublic;
  @override
  String? get note;
  @override
  String? get createdByName;
  @override
  String? get archivedAt;
  @override
  String? get createdBy;
  @override
  String? get createdAt;
  @override
  String? get updatedAt;

  /// Create a copy of ExerciseType
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$ExerciseTypeImplCopyWith<_$ExerciseTypeImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

ExerciseTemplate _$ExerciseTemplateFromJson(Map<String, dynamic> json) {
  return _ExerciseTemplate.fromJson(json);
}

/// @nodoc
mixin _$ExerciseTemplate {
  String get id => throw _privateConstructorUsedError;
  String get name => throw _privateConstructorUsedError;
  int? get repeatQty => throw _privateConstructorUsedError;
  double? get durationExec => throw _privateConstructorUsedError;
  double? get durationRest => throw _privateConstructorUsedError;
  double? get caloriesOut => throw _privateConstructorUsedError;
  bool get isGroup => throw _privateConstructorUsedError;
  String? get typeId => throw _privateConstructorUsedError;
  String? get typeName => throw _privateConstructorUsedError;
  bool get isPublic => throw _privateConstructorUsedError;
  String? get note => throw _privateConstructorUsedError;
  String? get createdByName => throw _privateConstructorUsedError;
  String? get archivedAt => throw _privateConstructorUsedError;
  String? get createdBy => throw _privateConstructorUsedError;
  String? get createdAt => throw _privateConstructorUsedError;
  String? get updatedAt => throw _privateConstructorUsedError;

  /// Serializes this ExerciseTemplate to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of ExerciseTemplate
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $ExerciseTemplateCopyWith<ExerciseTemplate> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $ExerciseTemplateCopyWith<$Res> {
  factory $ExerciseTemplateCopyWith(
    ExerciseTemplate value,
    $Res Function(ExerciseTemplate) then,
  ) = _$ExerciseTemplateCopyWithImpl<$Res, ExerciseTemplate>;
  @useResult
  $Res call({
    String id,
    String name,
    int? repeatQty,
    double? durationExec,
    double? durationRest,
    double? caloriesOut,
    bool isGroup,
    String? typeId,
    String? typeName,
    bool isPublic,
    String? note,
    String? createdByName,
    String? archivedAt,
    String? createdBy,
    String? createdAt,
    String? updatedAt,
  });
}

/// @nodoc
class _$ExerciseTemplateCopyWithImpl<$Res, $Val extends ExerciseTemplate>
    implements $ExerciseTemplateCopyWith<$Res> {
  _$ExerciseTemplateCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of ExerciseTemplate
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? repeatQty = freezed,
    Object? durationExec = freezed,
    Object? durationRest = freezed,
    Object? caloriesOut = freezed,
    Object? isGroup = null,
    Object? typeId = freezed,
    Object? typeName = freezed,
    Object? isPublic = null,
    Object? note = freezed,
    Object? createdByName = freezed,
    Object? archivedAt = freezed,
    Object? createdBy = freezed,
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
            repeatQty: freezed == repeatQty
                ? _value.repeatQty
                : repeatQty // ignore: cast_nullable_to_non_nullable
                      as int?,
            durationExec: freezed == durationExec
                ? _value.durationExec
                : durationExec // ignore: cast_nullable_to_non_nullable
                      as double?,
            durationRest: freezed == durationRest
                ? _value.durationRest
                : durationRest // ignore: cast_nullable_to_non_nullable
                      as double?,
            caloriesOut: freezed == caloriesOut
                ? _value.caloriesOut
                : caloriesOut // ignore: cast_nullable_to_non_nullable
                      as double?,
            isGroup: null == isGroup
                ? _value.isGroup
                : isGroup // ignore: cast_nullable_to_non_nullable
                      as bool,
            typeId: freezed == typeId
                ? _value.typeId
                : typeId // ignore: cast_nullable_to_non_nullable
                      as String?,
            typeName: freezed == typeName
                ? _value.typeName
                : typeName // ignore: cast_nullable_to_non_nullable
                      as String?,
            isPublic: null == isPublic
                ? _value.isPublic
                : isPublic // ignore: cast_nullable_to_non_nullable
                      as bool,
            note: freezed == note
                ? _value.note
                : note // ignore: cast_nullable_to_non_nullable
                      as String?,
            createdByName: freezed == createdByName
                ? _value.createdByName
                : createdByName // ignore: cast_nullable_to_non_nullable
                      as String?,
            archivedAt: freezed == archivedAt
                ? _value.archivedAt
                : archivedAt // ignore: cast_nullable_to_non_nullable
                      as String?,
            createdBy: freezed == createdBy
                ? _value.createdBy
                : createdBy // ignore: cast_nullable_to_non_nullable
                      as String?,
            createdAt: freezed == createdAt
                ? _value.createdAt
                : createdAt // ignore: cast_nullable_to_non_nullable
                      as String?,
            updatedAt: freezed == updatedAt
                ? _value.updatedAt
                : updatedAt // ignore: cast_nullable_to_non_nullable
                      as String?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$ExerciseTemplateImplCopyWith<$Res>
    implements $ExerciseTemplateCopyWith<$Res> {
  factory _$$ExerciseTemplateImplCopyWith(
    _$ExerciseTemplateImpl value,
    $Res Function(_$ExerciseTemplateImpl) then,
  ) = __$$ExerciseTemplateImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    String name,
    int? repeatQty,
    double? durationExec,
    double? durationRest,
    double? caloriesOut,
    bool isGroup,
    String? typeId,
    String? typeName,
    bool isPublic,
    String? note,
    String? createdByName,
    String? archivedAt,
    String? createdBy,
    String? createdAt,
    String? updatedAt,
  });
}

/// @nodoc
class __$$ExerciseTemplateImplCopyWithImpl<$Res>
    extends _$ExerciseTemplateCopyWithImpl<$Res, _$ExerciseTemplateImpl>
    implements _$$ExerciseTemplateImplCopyWith<$Res> {
  __$$ExerciseTemplateImplCopyWithImpl(
    _$ExerciseTemplateImpl _value,
    $Res Function(_$ExerciseTemplateImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of ExerciseTemplate
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? repeatQty = freezed,
    Object? durationExec = freezed,
    Object? durationRest = freezed,
    Object? caloriesOut = freezed,
    Object? isGroup = null,
    Object? typeId = freezed,
    Object? typeName = freezed,
    Object? isPublic = null,
    Object? note = freezed,
    Object? createdByName = freezed,
    Object? archivedAt = freezed,
    Object? createdBy = freezed,
    Object? createdAt = freezed,
    Object? updatedAt = freezed,
  }) {
    return _then(
      _$ExerciseTemplateImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        name: null == name
            ? _value.name
            : name // ignore: cast_nullable_to_non_nullable
                  as String,
        repeatQty: freezed == repeatQty
            ? _value.repeatQty
            : repeatQty // ignore: cast_nullable_to_non_nullable
                  as int?,
        durationExec: freezed == durationExec
            ? _value.durationExec
            : durationExec // ignore: cast_nullable_to_non_nullable
                  as double?,
        durationRest: freezed == durationRest
            ? _value.durationRest
            : durationRest // ignore: cast_nullable_to_non_nullable
                  as double?,
        caloriesOut: freezed == caloriesOut
            ? _value.caloriesOut
            : caloriesOut // ignore: cast_nullable_to_non_nullable
                  as double?,
        isGroup: null == isGroup
            ? _value.isGroup
            : isGroup // ignore: cast_nullable_to_non_nullable
                  as bool,
        typeId: freezed == typeId
            ? _value.typeId
            : typeId // ignore: cast_nullable_to_non_nullable
                  as String?,
        typeName: freezed == typeName
            ? _value.typeName
            : typeName // ignore: cast_nullable_to_non_nullable
                  as String?,
        isPublic: null == isPublic
            ? _value.isPublic
            : isPublic // ignore: cast_nullable_to_non_nullable
                  as bool,
        note: freezed == note
            ? _value.note
            : note // ignore: cast_nullable_to_non_nullable
                  as String?,
        createdByName: freezed == createdByName
            ? _value.createdByName
            : createdByName // ignore: cast_nullable_to_non_nullable
                  as String?,
        archivedAt: freezed == archivedAt
            ? _value.archivedAt
            : archivedAt // ignore: cast_nullable_to_non_nullable
                  as String?,
        createdBy: freezed == createdBy
            ? _value.createdBy
            : createdBy // ignore: cast_nullable_to_non_nullable
                  as String?,
        createdAt: freezed == createdAt
            ? _value.createdAt
            : createdAt // ignore: cast_nullable_to_non_nullable
                  as String?,
        updatedAt: freezed == updatedAt
            ? _value.updatedAt
            : updatedAt // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$ExerciseTemplateImpl implements _ExerciseTemplate {
  const _$ExerciseTemplateImpl({
    required this.id,
    required this.name,
    this.repeatQty,
    this.durationExec,
    this.durationRest,
    this.caloriesOut,
    this.isGroup = false,
    this.typeId,
    this.typeName,
    this.isPublic = true,
    this.note,
    this.createdByName,
    this.archivedAt,
    this.createdBy,
    this.createdAt,
    this.updatedAt,
  });

  factory _$ExerciseTemplateImpl.fromJson(Map<String, dynamic> json) =>
      _$$ExerciseTemplateImplFromJson(json);

  @override
  final String id;
  @override
  final String name;
  @override
  final int? repeatQty;
  @override
  final double? durationExec;
  @override
  final double? durationRest;
  @override
  final double? caloriesOut;
  @override
  @JsonKey()
  final bool isGroup;
  @override
  final String? typeId;
  @override
  final String? typeName;
  @override
  @JsonKey()
  final bool isPublic;
  @override
  final String? note;
  @override
  final String? createdByName;
  @override
  final String? archivedAt;
  @override
  final String? createdBy;
  @override
  final String? createdAt;
  @override
  final String? updatedAt;

  @override
  String toString() {
    return 'ExerciseTemplate(id: $id, name: $name, repeatQty: $repeatQty, durationExec: $durationExec, durationRest: $durationRest, caloriesOut: $caloriesOut, isGroup: $isGroup, typeId: $typeId, typeName: $typeName, isPublic: $isPublic, note: $note, createdByName: $createdByName, archivedAt: $archivedAt, createdBy: $createdBy, createdAt: $createdAt, updatedAt: $updatedAt)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$ExerciseTemplateImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.name, name) || other.name == name) &&
            (identical(other.repeatQty, repeatQty) ||
                other.repeatQty == repeatQty) &&
            (identical(other.durationExec, durationExec) ||
                other.durationExec == durationExec) &&
            (identical(other.durationRest, durationRest) ||
                other.durationRest == durationRest) &&
            (identical(other.caloriesOut, caloriesOut) ||
                other.caloriesOut == caloriesOut) &&
            (identical(other.isGroup, isGroup) || other.isGroup == isGroup) &&
            (identical(other.typeId, typeId) || other.typeId == typeId) &&
            (identical(other.typeName, typeName) ||
                other.typeName == typeName) &&
            (identical(other.isPublic, isPublic) ||
                other.isPublic == isPublic) &&
            (identical(other.note, note) || other.note == note) &&
            (identical(other.createdByName, createdByName) ||
                other.createdByName == createdByName) &&
            (identical(other.archivedAt, archivedAt) ||
                other.archivedAt == archivedAt) &&
            (identical(other.createdBy, createdBy) ||
                other.createdBy == createdBy) &&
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
    repeatQty,
    durationExec,
    durationRest,
    caloriesOut,
    isGroup,
    typeId,
    typeName,
    isPublic,
    note,
    createdByName,
    archivedAt,
    createdBy,
    createdAt,
    updatedAt,
  );

  /// Create a copy of ExerciseTemplate
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$ExerciseTemplateImplCopyWith<_$ExerciseTemplateImpl> get copyWith =>
      __$$ExerciseTemplateImplCopyWithImpl<_$ExerciseTemplateImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$ExerciseTemplateImplToJson(this);
  }
}

abstract class _ExerciseTemplate implements ExerciseTemplate {
  const factory _ExerciseTemplate({
    required final String id,
    required final String name,
    final int? repeatQty,
    final double? durationExec,
    final double? durationRest,
    final double? caloriesOut,
    final bool isGroup,
    final String? typeId,
    final String? typeName,
    final bool isPublic,
    final String? note,
    final String? createdByName,
    final String? archivedAt,
    final String? createdBy,
    final String? createdAt,
    final String? updatedAt,
  }) = _$ExerciseTemplateImpl;

  factory _ExerciseTemplate.fromJson(Map<String, dynamic> json) =
      _$ExerciseTemplateImpl.fromJson;

  @override
  String get id;
  @override
  String get name;
  @override
  int? get repeatQty;
  @override
  double? get durationExec;
  @override
  double? get durationRest;
  @override
  double? get caloriesOut;
  @override
  bool get isGroup;
  @override
  String? get typeId;
  @override
  String? get typeName;
  @override
  bool get isPublic;
  @override
  String? get note;
  @override
  String? get createdByName;
  @override
  String? get archivedAt;
  @override
  String? get createdBy;
  @override
  String? get createdAt;
  @override
  String? get updatedAt;

  /// Create a copy of ExerciseTemplate
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$ExerciseTemplateImplCopyWith<_$ExerciseTemplateImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

ExerciseSet _$ExerciseSetFromJson(Map<String, dynamic> json) {
  return _ExerciseSet.fromJson(json);
}

/// @nodoc
mixin _$ExerciseSet {
  String get id => throw _privateConstructorUsedError;
  String get name => throw _privateConstructorUsedError;
  String? get levelTrainingId => throw _privateConstructorUsedError;
  String? get levelName => throw _privateConstructorUsedError;
  String? get description => throw _privateConstructorUsedError;
  String? get note => throw _privateConstructorUsedError;
  bool get isPublic => throw _privateConstructorUsedError;
  double? get calorieMultiplier => throw _privateConstructorUsedError;
  String? get createdByName => throw _privateConstructorUsedError;
  String? get archivedAt => throw _privateConstructorUsedError;
  String? get createdBy => throw _privateConstructorUsedError;
  String? get createdAt => throw _privateConstructorUsedError;
  String? get updatedAt => throw _privateConstructorUsedError;
  List<String> get exerciseIds => throw _privateConstructorUsedError;
  List<SetExercise> get exercises => throw _privateConstructorUsedError;
  int get exerciseQty => throw _privateConstructorUsedError;
  double get durationExecSum => throw _privateConstructorUsedError;
  double get durationRestSum => throw _privateConstructorUsedError;
  double get durationSum => throw _privateConstructorUsedError;
  double get caloriesOutSum => throw _privateConstructorUsedError;

  /// Serializes this ExerciseSet to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of ExerciseSet
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $ExerciseSetCopyWith<ExerciseSet> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $ExerciseSetCopyWith<$Res> {
  factory $ExerciseSetCopyWith(
    ExerciseSet value,
    $Res Function(ExerciseSet) then,
  ) = _$ExerciseSetCopyWithImpl<$Res, ExerciseSet>;
  @useResult
  $Res call({
    String id,
    String name,
    String? levelTrainingId,
    String? levelName,
    String? description,
    String? note,
    bool isPublic,
    double? calorieMultiplier,
    String? createdByName,
    String? archivedAt,
    String? createdBy,
    String? createdAt,
    String? updatedAt,
    List<String> exerciseIds,
    List<SetExercise> exercises,
    int exerciseQty,
    double durationExecSum,
    double durationRestSum,
    double durationSum,
    double caloriesOutSum,
  });
}

/// @nodoc
class _$ExerciseSetCopyWithImpl<$Res, $Val extends ExerciseSet>
    implements $ExerciseSetCopyWith<$Res> {
  _$ExerciseSetCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of ExerciseSet
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? levelTrainingId = freezed,
    Object? levelName = freezed,
    Object? description = freezed,
    Object? note = freezed,
    Object? isPublic = null,
    Object? calorieMultiplier = freezed,
    Object? createdByName = freezed,
    Object? archivedAt = freezed,
    Object? createdBy = freezed,
    Object? createdAt = freezed,
    Object? updatedAt = freezed,
    Object? exerciseIds = null,
    Object? exercises = null,
    Object? exerciseQty = null,
    Object? durationExecSum = null,
    Object? durationRestSum = null,
    Object? durationSum = null,
    Object? caloriesOutSum = null,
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
            levelTrainingId: freezed == levelTrainingId
                ? _value.levelTrainingId
                : levelTrainingId // ignore: cast_nullable_to_non_nullable
                      as String?,
            levelName: freezed == levelName
                ? _value.levelName
                : levelName // ignore: cast_nullable_to_non_nullable
                      as String?,
            description: freezed == description
                ? _value.description
                : description // ignore: cast_nullable_to_non_nullable
                      as String?,
            note: freezed == note
                ? _value.note
                : note // ignore: cast_nullable_to_non_nullable
                      as String?,
            isPublic: null == isPublic
                ? _value.isPublic
                : isPublic // ignore: cast_nullable_to_non_nullable
                      as bool,
            calorieMultiplier: freezed == calorieMultiplier
                ? _value.calorieMultiplier
                : calorieMultiplier // ignore: cast_nullable_to_non_nullable
                      as double?,
            createdByName: freezed == createdByName
                ? _value.createdByName
                : createdByName // ignore: cast_nullable_to_non_nullable
                      as String?,
            archivedAt: freezed == archivedAt
                ? _value.archivedAt
                : archivedAt // ignore: cast_nullable_to_non_nullable
                      as String?,
            createdBy: freezed == createdBy
                ? _value.createdBy
                : createdBy // ignore: cast_nullable_to_non_nullable
                      as String?,
            createdAt: freezed == createdAt
                ? _value.createdAt
                : createdAt // ignore: cast_nullable_to_non_nullable
                      as String?,
            updatedAt: freezed == updatedAt
                ? _value.updatedAt
                : updatedAt // ignore: cast_nullable_to_non_nullable
                      as String?,
            exerciseIds: null == exerciseIds
                ? _value.exerciseIds
                : exerciseIds // ignore: cast_nullable_to_non_nullable
                      as List<String>,
            exercises: null == exercises
                ? _value.exercises
                : exercises // ignore: cast_nullable_to_non_nullable
                      as List<SetExercise>,
            exerciseQty: null == exerciseQty
                ? _value.exerciseQty
                : exerciseQty // ignore: cast_nullable_to_non_nullable
                      as int,
            durationExecSum: null == durationExecSum
                ? _value.durationExecSum
                : durationExecSum // ignore: cast_nullable_to_non_nullable
                      as double,
            durationRestSum: null == durationRestSum
                ? _value.durationRestSum
                : durationRestSum // ignore: cast_nullable_to_non_nullable
                      as double,
            durationSum: null == durationSum
                ? _value.durationSum
                : durationSum // ignore: cast_nullable_to_non_nullable
                      as double,
            caloriesOutSum: null == caloriesOutSum
                ? _value.caloriesOutSum
                : caloriesOutSum // ignore: cast_nullable_to_non_nullable
                      as double,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$ExerciseSetImplCopyWith<$Res>
    implements $ExerciseSetCopyWith<$Res> {
  factory _$$ExerciseSetImplCopyWith(
    _$ExerciseSetImpl value,
    $Res Function(_$ExerciseSetImpl) then,
  ) = __$$ExerciseSetImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    String name,
    String? levelTrainingId,
    String? levelName,
    String? description,
    String? note,
    bool isPublic,
    double? calorieMultiplier,
    String? createdByName,
    String? archivedAt,
    String? createdBy,
    String? createdAt,
    String? updatedAt,
    List<String> exerciseIds,
    List<SetExercise> exercises,
    int exerciseQty,
    double durationExecSum,
    double durationRestSum,
    double durationSum,
    double caloriesOutSum,
  });
}

/// @nodoc
class __$$ExerciseSetImplCopyWithImpl<$Res>
    extends _$ExerciseSetCopyWithImpl<$Res, _$ExerciseSetImpl>
    implements _$$ExerciseSetImplCopyWith<$Res> {
  __$$ExerciseSetImplCopyWithImpl(
    _$ExerciseSetImpl _value,
    $Res Function(_$ExerciseSetImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of ExerciseSet
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? levelTrainingId = freezed,
    Object? levelName = freezed,
    Object? description = freezed,
    Object? note = freezed,
    Object? isPublic = null,
    Object? calorieMultiplier = freezed,
    Object? createdByName = freezed,
    Object? archivedAt = freezed,
    Object? createdBy = freezed,
    Object? createdAt = freezed,
    Object? updatedAt = freezed,
    Object? exerciseIds = null,
    Object? exercises = null,
    Object? exerciseQty = null,
    Object? durationExecSum = null,
    Object? durationRestSum = null,
    Object? durationSum = null,
    Object? caloriesOutSum = null,
  }) {
    return _then(
      _$ExerciseSetImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        name: null == name
            ? _value.name
            : name // ignore: cast_nullable_to_non_nullable
                  as String,
        levelTrainingId: freezed == levelTrainingId
            ? _value.levelTrainingId
            : levelTrainingId // ignore: cast_nullable_to_non_nullable
                  as String?,
        levelName: freezed == levelName
            ? _value.levelName
            : levelName // ignore: cast_nullable_to_non_nullable
                  as String?,
        description: freezed == description
            ? _value.description
            : description // ignore: cast_nullable_to_non_nullable
                  as String?,
        note: freezed == note
            ? _value.note
            : note // ignore: cast_nullable_to_non_nullable
                  as String?,
        isPublic: null == isPublic
            ? _value.isPublic
            : isPublic // ignore: cast_nullable_to_non_nullable
                  as bool,
        calorieMultiplier: freezed == calorieMultiplier
            ? _value.calorieMultiplier
            : calorieMultiplier // ignore: cast_nullable_to_non_nullable
                  as double?,
        createdByName: freezed == createdByName
            ? _value.createdByName
            : createdByName // ignore: cast_nullable_to_non_nullable
                  as String?,
        archivedAt: freezed == archivedAt
            ? _value.archivedAt
            : archivedAt // ignore: cast_nullable_to_non_nullable
                  as String?,
        createdBy: freezed == createdBy
            ? _value.createdBy
            : createdBy // ignore: cast_nullable_to_non_nullable
                  as String?,
        createdAt: freezed == createdAt
            ? _value.createdAt
            : createdAt // ignore: cast_nullable_to_non_nullable
                  as String?,
        updatedAt: freezed == updatedAt
            ? _value.updatedAt
            : updatedAt // ignore: cast_nullable_to_non_nullable
                  as String?,
        exerciseIds: null == exerciseIds
            ? _value._exerciseIds
            : exerciseIds // ignore: cast_nullable_to_non_nullable
                  as List<String>,
        exercises: null == exercises
            ? _value._exercises
            : exercises // ignore: cast_nullable_to_non_nullable
                  as List<SetExercise>,
        exerciseQty: null == exerciseQty
            ? _value.exerciseQty
            : exerciseQty // ignore: cast_nullable_to_non_nullable
                  as int,
        durationExecSum: null == durationExecSum
            ? _value.durationExecSum
            : durationExecSum // ignore: cast_nullable_to_non_nullable
                  as double,
        durationRestSum: null == durationRestSum
            ? _value.durationRestSum
            : durationRestSum // ignore: cast_nullable_to_non_nullable
                  as double,
        durationSum: null == durationSum
            ? _value.durationSum
            : durationSum // ignore: cast_nullable_to_non_nullable
                  as double,
        caloriesOutSum: null == caloriesOutSum
            ? _value.caloriesOutSum
            : caloriesOutSum // ignore: cast_nullable_to_non_nullable
                  as double,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$ExerciseSetImpl implements _ExerciseSet {
  const _$ExerciseSetImpl({
    required this.id,
    required this.name,
    this.levelTrainingId,
    this.levelName,
    this.description,
    this.note,
    this.isPublic = true,
    this.calorieMultiplier,
    this.createdByName,
    this.archivedAt,
    this.createdBy,
    this.createdAt,
    this.updatedAt,
    final List<String> exerciseIds = const [],
    final List<SetExercise> exercises = const [],
    this.exerciseQty = 0,
    this.durationExecSum = 0,
    this.durationRestSum = 0,
    this.durationSum = 0,
    this.caloriesOutSum = 0,
  }) : _exerciseIds = exerciseIds,
       _exercises = exercises;

  factory _$ExerciseSetImpl.fromJson(Map<String, dynamic> json) =>
      _$$ExerciseSetImplFromJson(json);

  @override
  final String id;
  @override
  final String name;
  @override
  final String? levelTrainingId;
  @override
  final String? levelName;
  @override
  final String? description;
  @override
  final String? note;
  @override
  @JsonKey()
  final bool isPublic;
  @override
  final double? calorieMultiplier;
  @override
  final String? createdByName;
  @override
  final String? archivedAt;
  @override
  final String? createdBy;
  @override
  final String? createdAt;
  @override
  final String? updatedAt;
  final List<String> _exerciseIds;
  @override
  @JsonKey()
  List<String> get exerciseIds {
    if (_exerciseIds is EqualUnmodifiableListView) return _exerciseIds;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_exerciseIds);
  }

  final List<SetExercise> _exercises;
  @override
  @JsonKey()
  List<SetExercise> get exercises {
    if (_exercises is EqualUnmodifiableListView) return _exercises;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_exercises);
  }

  @override
  @JsonKey()
  final int exerciseQty;
  @override
  @JsonKey()
  final double durationExecSum;
  @override
  @JsonKey()
  final double durationRestSum;
  @override
  @JsonKey()
  final double durationSum;
  @override
  @JsonKey()
  final double caloriesOutSum;

  @override
  String toString() {
    return 'ExerciseSet(id: $id, name: $name, levelTrainingId: $levelTrainingId, levelName: $levelName, description: $description, note: $note, isPublic: $isPublic, calorieMultiplier: $calorieMultiplier, createdByName: $createdByName, archivedAt: $archivedAt, createdBy: $createdBy, createdAt: $createdAt, updatedAt: $updatedAt, exerciseIds: $exerciseIds, exercises: $exercises, exerciseQty: $exerciseQty, durationExecSum: $durationExecSum, durationRestSum: $durationRestSum, durationSum: $durationSum, caloriesOutSum: $caloriesOutSum)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$ExerciseSetImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.name, name) || other.name == name) &&
            (identical(other.levelTrainingId, levelTrainingId) ||
                other.levelTrainingId == levelTrainingId) &&
            (identical(other.levelName, levelName) ||
                other.levelName == levelName) &&
            (identical(other.description, description) ||
                other.description == description) &&
            (identical(other.note, note) || other.note == note) &&
            (identical(other.isPublic, isPublic) ||
                other.isPublic == isPublic) &&
            (identical(other.calorieMultiplier, calorieMultiplier) ||
                other.calorieMultiplier == calorieMultiplier) &&
            (identical(other.createdByName, createdByName) ||
                other.createdByName == createdByName) &&
            (identical(other.archivedAt, archivedAt) ||
                other.archivedAt == archivedAt) &&
            (identical(other.createdBy, createdBy) ||
                other.createdBy == createdBy) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt) &&
            (identical(other.updatedAt, updatedAt) ||
                other.updatedAt == updatedAt) &&
            const DeepCollectionEquality().equals(
              other._exerciseIds,
              _exerciseIds,
            ) &&
            const DeepCollectionEquality().equals(
              other._exercises,
              _exercises,
            ) &&
            (identical(other.exerciseQty, exerciseQty) ||
                other.exerciseQty == exerciseQty) &&
            (identical(other.durationExecSum, durationExecSum) ||
                other.durationExecSum == durationExecSum) &&
            (identical(other.durationRestSum, durationRestSum) ||
                other.durationRestSum == durationRestSum) &&
            (identical(other.durationSum, durationSum) ||
                other.durationSum == durationSum) &&
            (identical(other.caloriesOutSum, caloriesOutSum) ||
                other.caloriesOutSum == caloriesOutSum));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hashAll([
    runtimeType,
    id,
    name,
    levelTrainingId,
    levelName,
    description,
    note,
    isPublic,
    calorieMultiplier,
    createdByName,
    archivedAt,
    createdBy,
    createdAt,
    updatedAt,
    const DeepCollectionEquality().hash(_exerciseIds),
    const DeepCollectionEquality().hash(_exercises),
    exerciseQty,
    durationExecSum,
    durationRestSum,
    durationSum,
    caloriesOutSum,
  ]);

  /// Create a copy of ExerciseSet
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$ExerciseSetImplCopyWith<_$ExerciseSetImpl> get copyWith =>
      __$$ExerciseSetImplCopyWithImpl<_$ExerciseSetImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$ExerciseSetImplToJson(this);
  }
}

abstract class _ExerciseSet implements ExerciseSet {
  const factory _ExerciseSet({
    required final String id,
    required final String name,
    final String? levelTrainingId,
    final String? levelName,
    final String? description,
    final String? note,
    final bool isPublic,
    final double? calorieMultiplier,
    final String? createdByName,
    final String? archivedAt,
    final String? createdBy,
    final String? createdAt,
    final String? updatedAt,
    final List<String> exerciseIds,
    final List<SetExercise> exercises,
    final int exerciseQty,
    final double durationExecSum,
    final double durationRestSum,
    final double durationSum,
    final double caloriesOutSum,
  }) = _$ExerciseSetImpl;

  factory _ExerciseSet.fromJson(Map<String, dynamic> json) =
      _$ExerciseSetImpl.fromJson;

  @override
  String get id;
  @override
  String get name;
  @override
  String? get levelTrainingId;
  @override
  String? get levelName;
  @override
  String? get description;
  @override
  String? get note;
  @override
  bool get isPublic;
  @override
  double? get calorieMultiplier;
  @override
  String? get createdByName;
  @override
  String? get archivedAt;
  @override
  String? get createdBy;
  @override
  String? get createdAt;
  @override
  String? get updatedAt;
  @override
  List<String> get exerciseIds;
  @override
  List<SetExercise> get exercises;
  @override
  int get exerciseQty;
  @override
  double get durationExecSum;
  @override
  double get durationRestSum;
  @override
  double get durationSum;
  @override
  double get caloriesOutSum;

  /// Create a copy of ExerciseSet
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$ExerciseSetImplCopyWith<_$ExerciseSetImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

SetExercise _$SetExerciseFromJson(Map<String, dynamic> json) {
  return _SetExercise.fromJson(json);
}

/// @nodoc
mixin _$SetExercise {
  String get exerciseId => throw _privateConstructorUsedError;
  String? get exerciseName => throw _privateConstructorUsedError;
  int? get repeatQty => throw _privateConstructorUsedError;
  double? get durationExec => throw _privateConstructorUsedError;
  double? get durationRest => throw _privateConstructorUsedError;
  double? get caloriesOut => throw _privateConstructorUsedError;

  /// Serializes this SetExercise to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of SetExercise
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $SetExerciseCopyWith<SetExercise> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $SetExerciseCopyWith<$Res> {
  factory $SetExerciseCopyWith(
    SetExercise value,
    $Res Function(SetExercise) then,
  ) = _$SetExerciseCopyWithImpl<$Res, SetExercise>;
  @useResult
  $Res call({
    String exerciseId,
    String? exerciseName,
    int? repeatQty,
    double? durationExec,
    double? durationRest,
    double? caloriesOut,
  });
}

/// @nodoc
class _$SetExerciseCopyWithImpl<$Res, $Val extends SetExercise>
    implements $SetExerciseCopyWith<$Res> {
  _$SetExerciseCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of SetExercise
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? exerciseId = null,
    Object? exerciseName = freezed,
    Object? repeatQty = freezed,
    Object? durationExec = freezed,
    Object? durationRest = freezed,
    Object? caloriesOut = freezed,
  }) {
    return _then(
      _value.copyWith(
            exerciseId: null == exerciseId
                ? _value.exerciseId
                : exerciseId // ignore: cast_nullable_to_non_nullable
                      as String,
            exerciseName: freezed == exerciseName
                ? _value.exerciseName
                : exerciseName // ignore: cast_nullable_to_non_nullable
                      as String?,
            repeatQty: freezed == repeatQty
                ? _value.repeatQty
                : repeatQty // ignore: cast_nullable_to_non_nullable
                      as int?,
            durationExec: freezed == durationExec
                ? _value.durationExec
                : durationExec // ignore: cast_nullable_to_non_nullable
                      as double?,
            durationRest: freezed == durationRest
                ? _value.durationRest
                : durationRest // ignore: cast_nullable_to_non_nullable
                      as double?,
            caloriesOut: freezed == caloriesOut
                ? _value.caloriesOut
                : caloriesOut // ignore: cast_nullable_to_non_nullable
                      as double?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$SetExerciseImplCopyWith<$Res>
    implements $SetExerciseCopyWith<$Res> {
  factory _$$SetExerciseImplCopyWith(
    _$SetExerciseImpl value,
    $Res Function(_$SetExerciseImpl) then,
  ) = __$$SetExerciseImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String exerciseId,
    String? exerciseName,
    int? repeatQty,
    double? durationExec,
    double? durationRest,
    double? caloriesOut,
  });
}

/// @nodoc
class __$$SetExerciseImplCopyWithImpl<$Res>
    extends _$SetExerciseCopyWithImpl<$Res, _$SetExerciseImpl>
    implements _$$SetExerciseImplCopyWith<$Res> {
  __$$SetExerciseImplCopyWithImpl(
    _$SetExerciseImpl _value,
    $Res Function(_$SetExerciseImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of SetExercise
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? exerciseId = null,
    Object? exerciseName = freezed,
    Object? repeatQty = freezed,
    Object? durationExec = freezed,
    Object? durationRest = freezed,
    Object? caloriesOut = freezed,
  }) {
    return _then(
      _$SetExerciseImpl(
        exerciseId: null == exerciseId
            ? _value.exerciseId
            : exerciseId // ignore: cast_nullable_to_non_nullable
                  as String,
        exerciseName: freezed == exerciseName
            ? _value.exerciseName
            : exerciseName // ignore: cast_nullable_to_non_nullable
                  as String?,
        repeatQty: freezed == repeatQty
            ? _value.repeatQty
            : repeatQty // ignore: cast_nullable_to_non_nullable
                  as int?,
        durationExec: freezed == durationExec
            ? _value.durationExec
            : durationExec // ignore: cast_nullable_to_non_nullable
                  as double?,
        durationRest: freezed == durationRest
            ? _value.durationRest
            : durationRest // ignore: cast_nullable_to_non_nullable
                  as double?,
        caloriesOut: freezed == caloriesOut
            ? _value.caloriesOut
            : caloriesOut // ignore: cast_nullable_to_non_nullable
                  as double?,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$SetExerciseImpl implements _SetExercise {
  const _$SetExerciseImpl({
    required this.exerciseId,
    this.exerciseName,
    this.repeatQty,
    this.durationExec,
    this.durationRest,
    this.caloriesOut,
  });

  factory _$SetExerciseImpl.fromJson(Map<String, dynamic> json) =>
      _$$SetExerciseImplFromJson(json);

  @override
  final String exerciseId;
  @override
  final String? exerciseName;
  @override
  final int? repeatQty;
  @override
  final double? durationExec;
  @override
  final double? durationRest;
  @override
  final double? caloriesOut;

  @override
  String toString() {
    return 'SetExercise(exerciseId: $exerciseId, exerciseName: $exerciseName, repeatQty: $repeatQty, durationExec: $durationExec, durationRest: $durationRest, caloriesOut: $caloriesOut)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$SetExerciseImpl &&
            (identical(other.exerciseId, exerciseId) ||
                other.exerciseId == exerciseId) &&
            (identical(other.exerciseName, exerciseName) ||
                other.exerciseName == exerciseName) &&
            (identical(other.repeatQty, repeatQty) ||
                other.repeatQty == repeatQty) &&
            (identical(other.durationExec, durationExec) ||
                other.durationExec == durationExec) &&
            (identical(other.durationRest, durationRest) ||
                other.durationRest == durationRest) &&
            (identical(other.caloriesOut, caloriesOut) ||
                other.caloriesOut == caloriesOut));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    exerciseId,
    exerciseName,
    repeatQty,
    durationExec,
    durationRest,
    caloriesOut,
  );

  /// Create a copy of SetExercise
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$SetExerciseImplCopyWith<_$SetExerciseImpl> get copyWith =>
      __$$SetExerciseImplCopyWithImpl<_$SetExerciseImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$SetExerciseImplToJson(this);
  }
}

abstract class _SetExercise implements SetExercise {
  const factory _SetExercise({
    required final String exerciseId,
    final String? exerciseName,
    final int? repeatQty,
    final double? durationExec,
    final double? durationRest,
    final double? caloriesOut,
  }) = _$SetExerciseImpl;

  factory _SetExercise.fromJson(Map<String, dynamic> json) =
      _$SetExerciseImpl.fromJson;

  @override
  String get exerciseId;
  @override
  String? get exerciseName;
  @override
  int? get repeatQty;
  @override
  double? get durationExec;
  @override
  double? get durationRest;
  @override
  double? get caloriesOut;

  /// Create a copy of SetExercise
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$SetExerciseImplCopyWith<_$SetExerciseImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

TrainingPlanTemplate _$TrainingPlanTemplateFromJson(Map<String, dynamic> json) {
  return _TrainingPlanTemplate.fromJson(json);
}

/// @nodoc
mixin _$TrainingPlanTemplate {
  String get id => throw _privateConstructorUsedError;
  String get name => throw _privateConstructorUsedError;
  String? get goalTrainingId => throw _privateConstructorUsedError;
  String? get goalName => throw _privateConstructorUsedError;
  String? get description => throw _privateConstructorUsedError;
  int get trainingFormat => throw _privateConstructorUsedError;
  int get planningHorizon => throw _privateConstructorUsedError;
  String? get note => throw _privateConstructorUsedError;
  bool get isPublic => throw _privateConstructorUsedError;
  String? get createdByName => throw _privateConstructorUsedError;
  String? get archivedAt => throw _privateConstructorUsedError;
  String? get createdBy => throw _privateConstructorUsedError;
  String? get createdAt => throw _privateConstructorUsedError;
  String? get updatedAt => throw _privateConstructorUsedError;
  List<String> get setIds => throw _privateConstructorUsedError;
  int get setQty => throw _privateConstructorUsedError;
  int get exerciseQty => throw _privateConstructorUsedError;
  double get durationExecSum => throw _privateConstructorUsedError;
  double get durationRestSum => throw _privateConstructorUsedError;
  double get durationSum => throw _privateConstructorUsedError;
  double get caloriesOutSum => throw _privateConstructorUsedError;

  /// Serializes this TrainingPlanTemplate to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of TrainingPlanTemplate
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $TrainingPlanTemplateCopyWith<TrainingPlanTemplate> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $TrainingPlanTemplateCopyWith<$Res> {
  factory $TrainingPlanTemplateCopyWith(
    TrainingPlanTemplate value,
    $Res Function(TrainingPlanTemplate) then,
  ) = _$TrainingPlanTemplateCopyWithImpl<$Res, TrainingPlanTemplate>;
  @useResult
  $Res call({
    String id,
    String name,
    String? goalTrainingId,
    String? goalName,
    String? description,
    int trainingFormat,
    int planningHorizon,
    String? note,
    bool isPublic,
    String? createdByName,
    String? archivedAt,
    String? createdBy,
    String? createdAt,
    String? updatedAt,
    List<String> setIds,
    int setQty,
    int exerciseQty,
    double durationExecSum,
    double durationRestSum,
    double durationSum,
    double caloriesOutSum,
  });
}

/// @nodoc
class _$TrainingPlanTemplateCopyWithImpl<
  $Res,
  $Val extends TrainingPlanTemplate
>
    implements $TrainingPlanTemplateCopyWith<$Res> {
  _$TrainingPlanTemplateCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of TrainingPlanTemplate
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? goalTrainingId = freezed,
    Object? goalName = freezed,
    Object? description = freezed,
    Object? trainingFormat = null,
    Object? planningHorizon = null,
    Object? note = freezed,
    Object? isPublic = null,
    Object? createdByName = freezed,
    Object? archivedAt = freezed,
    Object? createdBy = freezed,
    Object? createdAt = freezed,
    Object? updatedAt = freezed,
    Object? setIds = null,
    Object? setQty = null,
    Object? exerciseQty = null,
    Object? durationExecSum = null,
    Object? durationRestSum = null,
    Object? durationSum = null,
    Object? caloriesOutSum = null,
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
            goalTrainingId: freezed == goalTrainingId
                ? _value.goalTrainingId
                : goalTrainingId // ignore: cast_nullable_to_non_nullable
                      as String?,
            goalName: freezed == goalName
                ? _value.goalName
                : goalName // ignore: cast_nullable_to_non_nullable
                      as String?,
            description: freezed == description
                ? _value.description
                : description // ignore: cast_nullable_to_non_nullable
                      as String?,
            trainingFormat: null == trainingFormat
                ? _value.trainingFormat
                : trainingFormat // ignore: cast_nullable_to_non_nullable
                      as int,
            planningHorizon: null == planningHorizon
                ? _value.planningHorizon
                : planningHorizon // ignore: cast_nullable_to_non_nullable
                      as int,
            note: freezed == note
                ? _value.note
                : note // ignore: cast_nullable_to_non_nullable
                      as String?,
            isPublic: null == isPublic
                ? _value.isPublic
                : isPublic // ignore: cast_nullable_to_non_nullable
                      as bool,
            createdByName: freezed == createdByName
                ? _value.createdByName
                : createdByName // ignore: cast_nullable_to_non_nullable
                      as String?,
            archivedAt: freezed == archivedAt
                ? _value.archivedAt
                : archivedAt // ignore: cast_nullable_to_non_nullable
                      as String?,
            createdBy: freezed == createdBy
                ? _value.createdBy
                : createdBy // ignore: cast_nullable_to_non_nullable
                      as String?,
            createdAt: freezed == createdAt
                ? _value.createdAt
                : createdAt // ignore: cast_nullable_to_non_nullable
                      as String?,
            updatedAt: freezed == updatedAt
                ? _value.updatedAt
                : updatedAt // ignore: cast_nullable_to_non_nullable
                      as String?,
            setIds: null == setIds
                ? _value.setIds
                : setIds // ignore: cast_nullable_to_non_nullable
                      as List<String>,
            setQty: null == setQty
                ? _value.setQty
                : setQty // ignore: cast_nullable_to_non_nullable
                      as int,
            exerciseQty: null == exerciseQty
                ? _value.exerciseQty
                : exerciseQty // ignore: cast_nullable_to_non_nullable
                      as int,
            durationExecSum: null == durationExecSum
                ? _value.durationExecSum
                : durationExecSum // ignore: cast_nullable_to_non_nullable
                      as double,
            durationRestSum: null == durationRestSum
                ? _value.durationRestSum
                : durationRestSum // ignore: cast_nullable_to_non_nullable
                      as double,
            durationSum: null == durationSum
                ? _value.durationSum
                : durationSum // ignore: cast_nullable_to_non_nullable
                      as double,
            caloriesOutSum: null == caloriesOutSum
                ? _value.caloriesOutSum
                : caloriesOutSum // ignore: cast_nullable_to_non_nullable
                      as double,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$TrainingPlanTemplateImplCopyWith<$Res>
    implements $TrainingPlanTemplateCopyWith<$Res> {
  factory _$$TrainingPlanTemplateImplCopyWith(
    _$TrainingPlanTemplateImpl value,
    $Res Function(_$TrainingPlanTemplateImpl) then,
  ) = __$$TrainingPlanTemplateImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    String name,
    String? goalTrainingId,
    String? goalName,
    String? description,
    int trainingFormat,
    int planningHorizon,
    String? note,
    bool isPublic,
    String? createdByName,
    String? archivedAt,
    String? createdBy,
    String? createdAt,
    String? updatedAt,
    List<String> setIds,
    int setQty,
    int exerciseQty,
    double durationExecSum,
    double durationRestSum,
    double durationSum,
    double caloriesOutSum,
  });
}

/// @nodoc
class __$$TrainingPlanTemplateImplCopyWithImpl<$Res>
    extends _$TrainingPlanTemplateCopyWithImpl<$Res, _$TrainingPlanTemplateImpl>
    implements _$$TrainingPlanTemplateImplCopyWith<$Res> {
  __$$TrainingPlanTemplateImplCopyWithImpl(
    _$TrainingPlanTemplateImpl _value,
    $Res Function(_$TrainingPlanTemplateImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of TrainingPlanTemplate
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? goalTrainingId = freezed,
    Object? goalName = freezed,
    Object? description = freezed,
    Object? trainingFormat = null,
    Object? planningHorizon = null,
    Object? note = freezed,
    Object? isPublic = null,
    Object? createdByName = freezed,
    Object? archivedAt = freezed,
    Object? createdBy = freezed,
    Object? createdAt = freezed,
    Object? updatedAt = freezed,
    Object? setIds = null,
    Object? setQty = null,
    Object? exerciseQty = null,
    Object? durationExecSum = null,
    Object? durationRestSum = null,
    Object? durationSum = null,
    Object? caloriesOutSum = null,
  }) {
    return _then(
      _$TrainingPlanTemplateImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        name: null == name
            ? _value.name
            : name // ignore: cast_nullable_to_non_nullable
                  as String,
        goalTrainingId: freezed == goalTrainingId
            ? _value.goalTrainingId
            : goalTrainingId // ignore: cast_nullable_to_non_nullable
                  as String?,
        goalName: freezed == goalName
            ? _value.goalName
            : goalName // ignore: cast_nullable_to_non_nullable
                  as String?,
        description: freezed == description
            ? _value.description
            : description // ignore: cast_nullable_to_non_nullable
                  as String?,
        trainingFormat: null == trainingFormat
            ? _value.trainingFormat
            : trainingFormat // ignore: cast_nullable_to_non_nullable
                  as int,
        planningHorizon: null == planningHorizon
            ? _value.planningHorizon
            : planningHorizon // ignore: cast_nullable_to_non_nullable
                  as int,
        note: freezed == note
            ? _value.note
            : note // ignore: cast_nullable_to_non_nullable
                  as String?,
        isPublic: null == isPublic
            ? _value.isPublic
            : isPublic // ignore: cast_nullable_to_non_nullable
                  as bool,
        createdByName: freezed == createdByName
            ? _value.createdByName
            : createdByName // ignore: cast_nullable_to_non_nullable
                  as String?,
        archivedAt: freezed == archivedAt
            ? _value.archivedAt
            : archivedAt // ignore: cast_nullable_to_non_nullable
                  as String?,
        createdBy: freezed == createdBy
            ? _value.createdBy
            : createdBy // ignore: cast_nullable_to_non_nullable
                  as String?,
        createdAt: freezed == createdAt
            ? _value.createdAt
            : createdAt // ignore: cast_nullable_to_non_nullable
                  as String?,
        updatedAt: freezed == updatedAt
            ? _value.updatedAt
            : updatedAt // ignore: cast_nullable_to_non_nullable
                  as String?,
        setIds: null == setIds
            ? _value._setIds
            : setIds // ignore: cast_nullable_to_non_nullable
                  as List<String>,
        setQty: null == setQty
            ? _value.setQty
            : setQty // ignore: cast_nullable_to_non_nullable
                  as int,
        exerciseQty: null == exerciseQty
            ? _value.exerciseQty
            : exerciseQty // ignore: cast_nullable_to_non_nullable
                  as int,
        durationExecSum: null == durationExecSum
            ? _value.durationExecSum
            : durationExecSum // ignore: cast_nullable_to_non_nullable
                  as double,
        durationRestSum: null == durationRestSum
            ? _value.durationRestSum
            : durationRestSum // ignore: cast_nullable_to_non_nullable
                  as double,
        durationSum: null == durationSum
            ? _value.durationSum
            : durationSum // ignore: cast_nullable_to_non_nullable
                  as double,
        caloriesOutSum: null == caloriesOutSum
            ? _value.caloriesOutSum
            : caloriesOutSum // ignore: cast_nullable_to_non_nullable
                  as double,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$TrainingPlanTemplateImpl implements _TrainingPlanTemplate {
  const _$TrainingPlanTemplateImpl({
    required this.id,
    required this.name,
    this.goalTrainingId,
    this.goalName,
    this.description,
    this.trainingFormat = 0,
    this.planningHorizon = 1,
    this.note,
    this.isPublic = true,
    this.createdByName,
    this.archivedAt,
    this.createdBy,
    this.createdAt,
    this.updatedAt,
    final List<String> setIds = const [],
    this.setQty = 0,
    this.exerciseQty = 0,
    this.durationExecSum = 0,
    this.durationRestSum = 0,
    this.durationSum = 0,
    this.caloriesOutSum = 0,
  }) : _setIds = setIds;

  factory _$TrainingPlanTemplateImpl.fromJson(Map<String, dynamic> json) =>
      _$$TrainingPlanTemplateImplFromJson(json);

  @override
  final String id;
  @override
  final String name;
  @override
  final String? goalTrainingId;
  @override
  final String? goalName;
  @override
  final String? description;
  @override
  @JsonKey()
  final int trainingFormat;
  @override
  @JsonKey()
  final int planningHorizon;
  @override
  final String? note;
  @override
  @JsonKey()
  final bool isPublic;
  @override
  final String? createdByName;
  @override
  final String? archivedAt;
  @override
  final String? createdBy;
  @override
  final String? createdAt;
  @override
  final String? updatedAt;
  final List<String> _setIds;
  @override
  @JsonKey()
  List<String> get setIds {
    if (_setIds is EqualUnmodifiableListView) return _setIds;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_setIds);
  }

  @override
  @JsonKey()
  final int setQty;
  @override
  @JsonKey()
  final int exerciseQty;
  @override
  @JsonKey()
  final double durationExecSum;
  @override
  @JsonKey()
  final double durationRestSum;
  @override
  @JsonKey()
  final double durationSum;
  @override
  @JsonKey()
  final double caloriesOutSum;

  @override
  String toString() {
    return 'TrainingPlanTemplate(id: $id, name: $name, goalTrainingId: $goalTrainingId, goalName: $goalName, description: $description, trainingFormat: $trainingFormat, planningHorizon: $planningHorizon, note: $note, isPublic: $isPublic, createdByName: $createdByName, archivedAt: $archivedAt, createdBy: $createdBy, createdAt: $createdAt, updatedAt: $updatedAt, setIds: $setIds, setQty: $setQty, exerciseQty: $exerciseQty, durationExecSum: $durationExecSum, durationRestSum: $durationRestSum, durationSum: $durationSum, caloriesOutSum: $caloriesOutSum)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$TrainingPlanTemplateImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.name, name) || other.name == name) &&
            (identical(other.goalTrainingId, goalTrainingId) ||
                other.goalTrainingId == goalTrainingId) &&
            (identical(other.goalName, goalName) ||
                other.goalName == goalName) &&
            (identical(other.description, description) ||
                other.description == description) &&
            (identical(other.trainingFormat, trainingFormat) ||
                other.trainingFormat == trainingFormat) &&
            (identical(other.planningHorizon, planningHorizon) ||
                other.planningHorizon == planningHorizon) &&
            (identical(other.note, note) || other.note == note) &&
            (identical(other.isPublic, isPublic) ||
                other.isPublic == isPublic) &&
            (identical(other.createdByName, createdByName) ||
                other.createdByName == createdByName) &&
            (identical(other.archivedAt, archivedAt) ||
                other.archivedAt == archivedAt) &&
            (identical(other.createdBy, createdBy) ||
                other.createdBy == createdBy) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt) &&
            (identical(other.updatedAt, updatedAt) ||
                other.updatedAt == updatedAt) &&
            const DeepCollectionEquality().equals(other._setIds, _setIds) &&
            (identical(other.setQty, setQty) || other.setQty == setQty) &&
            (identical(other.exerciseQty, exerciseQty) ||
                other.exerciseQty == exerciseQty) &&
            (identical(other.durationExecSum, durationExecSum) ||
                other.durationExecSum == durationExecSum) &&
            (identical(other.durationRestSum, durationRestSum) ||
                other.durationRestSum == durationRestSum) &&
            (identical(other.durationSum, durationSum) ||
                other.durationSum == durationSum) &&
            (identical(other.caloriesOutSum, caloriesOutSum) ||
                other.caloriesOutSum == caloriesOutSum));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hashAll([
    runtimeType,
    id,
    name,
    goalTrainingId,
    goalName,
    description,
    trainingFormat,
    planningHorizon,
    note,
    isPublic,
    createdByName,
    archivedAt,
    createdBy,
    createdAt,
    updatedAt,
    const DeepCollectionEquality().hash(_setIds),
    setQty,
    exerciseQty,
    durationExecSum,
    durationRestSum,
    durationSum,
    caloriesOutSum,
  ]);

  /// Create a copy of TrainingPlanTemplate
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$TrainingPlanTemplateImplCopyWith<_$TrainingPlanTemplateImpl>
  get copyWith =>
      __$$TrainingPlanTemplateImplCopyWithImpl<_$TrainingPlanTemplateImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$TrainingPlanTemplateImplToJson(this);
  }
}

abstract class _TrainingPlanTemplate implements TrainingPlanTemplate {
  const factory _TrainingPlanTemplate({
    required final String id,
    required final String name,
    final String? goalTrainingId,
    final String? goalName,
    final String? description,
    final int trainingFormat,
    final int planningHorizon,
    final String? note,
    final bool isPublic,
    final String? createdByName,
    final String? archivedAt,
    final String? createdBy,
    final String? createdAt,
    final String? updatedAt,
    final List<String> setIds,
    final int setQty,
    final int exerciseQty,
    final double durationExecSum,
    final double durationRestSum,
    final double durationSum,
    final double caloriesOutSum,
  }) = _$TrainingPlanTemplateImpl;

  factory _TrainingPlanTemplate.fromJson(Map<String, dynamic> json) =
      _$TrainingPlanTemplateImpl.fromJson;

  @override
  String get id;
  @override
  String get name;
  @override
  String? get goalTrainingId;
  @override
  String? get goalName;
  @override
  String? get description;
  @override
  int get trainingFormat;
  @override
  int get planningHorizon;
  @override
  String? get note;
  @override
  bool get isPublic;
  @override
  String? get createdByName;
  @override
  String? get archivedAt;
  @override
  String? get createdBy;
  @override
  String? get createdAt;
  @override
  String? get updatedAt;
  @override
  List<String> get setIds;
  @override
  int get setQty;
  @override
  int get exerciseQty;
  @override
  double get durationExecSum;
  @override
  double get durationRestSum;
  @override
  double get durationSum;
  @override
  double get caloriesOutSum;

  /// Create a copy of TrainingPlanTemplate
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$TrainingPlanTemplateImplCopyWith<_$TrainingPlanTemplateImpl>
  get copyWith => throw _privateConstructorUsedError;
}

EmployeeDuty _$EmployeeDutyFromJson(Map<String, dynamic> json) {
  return _EmployeeDuty.fromJson(json);
}

/// @nodoc
mixin _$EmployeeDuty {
  String get id => throw _privateConstructorUsedError;
  String get userId => throw _privateConstructorUsedError;
  String? get userName => throw _privateConstructorUsedError;
  String? get dutyStartAt => throw _privateConstructorUsedError;
  String? get dutyFinishAt => throw _privateConstructorUsedError;
  String? get note => throw _privateConstructorUsedError;
  String? get archivedAt => throw _privateConstructorUsedError;
  String? get createdBy => throw _privateConstructorUsedError;
  String? get createdAt => throw _privateConstructorUsedError;
  String? get updatedAt => throw _privateConstructorUsedError;

  /// Serializes this EmployeeDuty to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of EmployeeDuty
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $EmployeeDutyCopyWith<EmployeeDuty> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $EmployeeDutyCopyWith<$Res> {
  factory $EmployeeDutyCopyWith(
    EmployeeDuty value,
    $Res Function(EmployeeDuty) then,
  ) = _$EmployeeDutyCopyWithImpl<$Res, EmployeeDuty>;
  @useResult
  $Res call({
    String id,
    String userId,
    String? userName,
    String? dutyStartAt,
    String? dutyFinishAt,
    String? note,
    String? archivedAt,
    String? createdBy,
    String? createdAt,
    String? updatedAt,
  });
}

/// @nodoc
class _$EmployeeDutyCopyWithImpl<$Res, $Val extends EmployeeDuty>
    implements $EmployeeDutyCopyWith<$Res> {
  _$EmployeeDutyCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of EmployeeDuty
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? userId = null,
    Object? userName = freezed,
    Object? dutyStartAt = freezed,
    Object? dutyFinishAt = freezed,
    Object? note = freezed,
    Object? archivedAt = freezed,
    Object? createdBy = freezed,
    Object? createdAt = freezed,
    Object? updatedAt = freezed,
  }) {
    return _then(
      _value.copyWith(
            id: null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                      as String,
            userId: null == userId
                ? _value.userId
                : userId // ignore: cast_nullable_to_non_nullable
                      as String,
            userName: freezed == userName
                ? _value.userName
                : userName // ignore: cast_nullable_to_non_nullable
                      as String?,
            dutyStartAt: freezed == dutyStartAt
                ? _value.dutyStartAt
                : dutyStartAt // ignore: cast_nullable_to_non_nullable
                      as String?,
            dutyFinishAt: freezed == dutyFinishAt
                ? _value.dutyFinishAt
                : dutyFinishAt // ignore: cast_nullable_to_non_nullable
                      as String?,
            note: freezed == note
                ? _value.note
                : note // ignore: cast_nullable_to_non_nullable
                      as String?,
            archivedAt: freezed == archivedAt
                ? _value.archivedAt
                : archivedAt // ignore: cast_nullable_to_non_nullable
                      as String?,
            createdBy: freezed == createdBy
                ? _value.createdBy
                : createdBy // ignore: cast_nullable_to_non_nullable
                      as String?,
            createdAt: freezed == createdAt
                ? _value.createdAt
                : createdAt // ignore: cast_nullable_to_non_nullable
                      as String?,
            updatedAt: freezed == updatedAt
                ? _value.updatedAt
                : updatedAt // ignore: cast_nullable_to_non_nullable
                      as String?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$EmployeeDutyImplCopyWith<$Res>
    implements $EmployeeDutyCopyWith<$Res> {
  factory _$$EmployeeDutyImplCopyWith(
    _$EmployeeDutyImpl value,
    $Res Function(_$EmployeeDutyImpl) then,
  ) = __$$EmployeeDutyImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    String userId,
    String? userName,
    String? dutyStartAt,
    String? dutyFinishAt,
    String? note,
    String? archivedAt,
    String? createdBy,
    String? createdAt,
    String? updatedAt,
  });
}

/// @nodoc
class __$$EmployeeDutyImplCopyWithImpl<$Res>
    extends _$EmployeeDutyCopyWithImpl<$Res, _$EmployeeDutyImpl>
    implements _$$EmployeeDutyImplCopyWith<$Res> {
  __$$EmployeeDutyImplCopyWithImpl(
    _$EmployeeDutyImpl _value,
    $Res Function(_$EmployeeDutyImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of EmployeeDuty
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? userId = null,
    Object? userName = freezed,
    Object? dutyStartAt = freezed,
    Object? dutyFinishAt = freezed,
    Object? note = freezed,
    Object? archivedAt = freezed,
    Object? createdBy = freezed,
    Object? createdAt = freezed,
    Object? updatedAt = freezed,
  }) {
    return _then(
      _$EmployeeDutyImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        userId: null == userId
            ? _value.userId
            : userId // ignore: cast_nullable_to_non_nullable
                  as String,
        userName: freezed == userName
            ? _value.userName
            : userName // ignore: cast_nullable_to_non_nullable
                  as String?,
        dutyStartAt: freezed == dutyStartAt
            ? _value.dutyStartAt
            : dutyStartAt // ignore: cast_nullable_to_non_nullable
                  as String?,
        dutyFinishAt: freezed == dutyFinishAt
            ? _value.dutyFinishAt
            : dutyFinishAt // ignore: cast_nullable_to_non_nullable
                  as String?,
        note: freezed == note
            ? _value.note
            : note // ignore: cast_nullable_to_non_nullable
                  as String?,
        archivedAt: freezed == archivedAt
            ? _value.archivedAt
            : archivedAt // ignore: cast_nullable_to_non_nullable
                  as String?,
        createdBy: freezed == createdBy
            ? _value.createdBy
            : createdBy // ignore: cast_nullable_to_non_nullable
                  as String?,
        createdAt: freezed == createdAt
            ? _value.createdAt
            : createdAt // ignore: cast_nullable_to_non_nullable
                  as String?,
        updatedAt: freezed == updatedAt
            ? _value.updatedAt
            : updatedAt // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$EmployeeDutyImpl implements _EmployeeDuty {
  const _$EmployeeDutyImpl({
    required this.id,
    required this.userId,
    this.userName,
    this.dutyStartAt,
    this.dutyFinishAt,
    this.note,
    this.archivedAt,
    this.createdBy,
    this.createdAt,
    this.updatedAt,
  });

  factory _$EmployeeDutyImpl.fromJson(Map<String, dynamic> json) =>
      _$$EmployeeDutyImplFromJson(json);

  @override
  final String id;
  @override
  final String userId;
  @override
  final String? userName;
  @override
  final String? dutyStartAt;
  @override
  final String? dutyFinishAt;
  @override
  final String? note;
  @override
  final String? archivedAt;
  @override
  final String? createdBy;
  @override
  final String? createdAt;
  @override
  final String? updatedAt;

  @override
  String toString() {
    return 'EmployeeDuty(id: $id, userId: $userId, userName: $userName, dutyStartAt: $dutyStartAt, dutyFinishAt: $dutyFinishAt, note: $note, archivedAt: $archivedAt, createdBy: $createdBy, createdAt: $createdAt, updatedAt: $updatedAt)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$EmployeeDutyImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.userId, userId) || other.userId == userId) &&
            (identical(other.userName, userName) ||
                other.userName == userName) &&
            (identical(other.dutyStartAt, dutyStartAt) ||
                other.dutyStartAt == dutyStartAt) &&
            (identical(other.dutyFinishAt, dutyFinishAt) ||
                other.dutyFinishAt == dutyFinishAt) &&
            (identical(other.note, note) || other.note == note) &&
            (identical(other.archivedAt, archivedAt) ||
                other.archivedAt == archivedAt) &&
            (identical(other.createdBy, createdBy) ||
                other.createdBy == createdBy) &&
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
    userId,
    userName,
    dutyStartAt,
    dutyFinishAt,
    note,
    archivedAt,
    createdBy,
    createdAt,
    updatedAt,
  );

  /// Create a copy of EmployeeDuty
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$EmployeeDutyImplCopyWith<_$EmployeeDutyImpl> get copyWith =>
      __$$EmployeeDutyImplCopyWithImpl<_$EmployeeDutyImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$EmployeeDutyImplToJson(this);
  }
}

abstract class _EmployeeDuty implements EmployeeDuty {
  const factory _EmployeeDuty({
    required final String id,
    required final String userId,
    final String? userName,
    final String? dutyStartAt,
    final String? dutyFinishAt,
    final String? note,
    final String? archivedAt,
    final String? createdBy,
    final String? createdAt,
    final String? updatedAt,
  }) = _$EmployeeDutyImpl;

  factory _EmployeeDuty.fromJson(Map<String, dynamic> json) =
      _$EmployeeDutyImpl.fromJson;

  @override
  String get id;
  @override
  String get userId;
  @override
  String? get userName;
  @override
  String? get dutyStartAt;
  @override
  String? get dutyFinishAt;
  @override
  String? get note;
  @override
  String? get archivedAt;
  @override
  String? get createdBy;
  @override
  String? get createdAt;
  @override
  String? get updatedAt;

  /// Create a copy of EmployeeDuty
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$EmployeeDutyImplCopyWith<_$EmployeeDutyImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

EmployeeQualification _$EmployeeQualificationFromJson(
  Map<String, dynamic> json,
) {
  return _EmployeeQualification.fromJson(json);
}

/// @nodoc
mixin _$EmployeeQualification {
  String get id => throw _privateConstructorUsedError;
  String get userId => throw _privateConstructorUsedError;
  String? get userName => throw _privateConstructorUsedError;
  int get educationLevel => throw _privateConstructorUsedError;
  int get specialization => throw _privateConstructorUsedError;
  String? get qualificationDate => throw _privateConstructorUsedError;
  String? get educationDocument => throw _privateConstructorUsedError;
  String? get note => throw _privateConstructorUsedError;
  String? get archivedAt => throw _privateConstructorUsedError;
  String? get createdBy => throw _privateConstructorUsedError;
  String? get createdAt => throw _privateConstructorUsedError;
  String? get updatedAt => throw _privateConstructorUsedError;

  /// Serializes this EmployeeQualification to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of EmployeeQualification
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $EmployeeQualificationCopyWith<EmployeeQualification> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $EmployeeQualificationCopyWith<$Res> {
  factory $EmployeeQualificationCopyWith(
    EmployeeQualification value,
    $Res Function(EmployeeQualification) then,
  ) = _$EmployeeQualificationCopyWithImpl<$Res, EmployeeQualification>;
  @useResult
  $Res call({
    String id,
    String userId,
    String? userName,
    int educationLevel,
    int specialization,
    String? qualificationDate,
    String? educationDocument,
    String? note,
    String? archivedAt,
    String? createdBy,
    String? createdAt,
    String? updatedAt,
  });
}

/// @nodoc
class _$EmployeeQualificationCopyWithImpl<
  $Res,
  $Val extends EmployeeQualification
>
    implements $EmployeeQualificationCopyWith<$Res> {
  _$EmployeeQualificationCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of EmployeeQualification
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? userId = null,
    Object? userName = freezed,
    Object? educationLevel = null,
    Object? specialization = null,
    Object? qualificationDate = freezed,
    Object? educationDocument = freezed,
    Object? note = freezed,
    Object? archivedAt = freezed,
    Object? createdBy = freezed,
    Object? createdAt = freezed,
    Object? updatedAt = freezed,
  }) {
    return _then(
      _value.copyWith(
            id: null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                      as String,
            userId: null == userId
                ? _value.userId
                : userId // ignore: cast_nullable_to_non_nullable
                      as String,
            userName: freezed == userName
                ? _value.userName
                : userName // ignore: cast_nullable_to_non_nullable
                      as String?,
            educationLevel: null == educationLevel
                ? _value.educationLevel
                : educationLevel // ignore: cast_nullable_to_non_nullable
                      as int,
            specialization: null == specialization
                ? _value.specialization
                : specialization // ignore: cast_nullable_to_non_nullable
                      as int,
            qualificationDate: freezed == qualificationDate
                ? _value.qualificationDate
                : qualificationDate // ignore: cast_nullable_to_non_nullable
                      as String?,
            educationDocument: freezed == educationDocument
                ? _value.educationDocument
                : educationDocument // ignore: cast_nullable_to_non_nullable
                      as String?,
            note: freezed == note
                ? _value.note
                : note // ignore: cast_nullable_to_non_nullable
                      as String?,
            archivedAt: freezed == archivedAt
                ? _value.archivedAt
                : archivedAt // ignore: cast_nullable_to_non_nullable
                      as String?,
            createdBy: freezed == createdBy
                ? _value.createdBy
                : createdBy // ignore: cast_nullable_to_non_nullable
                      as String?,
            createdAt: freezed == createdAt
                ? _value.createdAt
                : createdAt // ignore: cast_nullable_to_non_nullable
                      as String?,
            updatedAt: freezed == updatedAt
                ? _value.updatedAt
                : updatedAt // ignore: cast_nullable_to_non_nullable
                      as String?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$EmployeeQualificationImplCopyWith<$Res>
    implements $EmployeeQualificationCopyWith<$Res> {
  factory _$$EmployeeQualificationImplCopyWith(
    _$EmployeeQualificationImpl value,
    $Res Function(_$EmployeeQualificationImpl) then,
  ) = __$$EmployeeQualificationImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    String userId,
    String? userName,
    int educationLevel,
    int specialization,
    String? qualificationDate,
    String? educationDocument,
    String? note,
    String? archivedAt,
    String? createdBy,
    String? createdAt,
    String? updatedAt,
  });
}

/// @nodoc
class __$$EmployeeQualificationImplCopyWithImpl<$Res>
    extends
        _$EmployeeQualificationCopyWithImpl<$Res, _$EmployeeQualificationImpl>
    implements _$$EmployeeQualificationImplCopyWith<$Res> {
  __$$EmployeeQualificationImplCopyWithImpl(
    _$EmployeeQualificationImpl _value,
    $Res Function(_$EmployeeQualificationImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of EmployeeQualification
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? userId = null,
    Object? userName = freezed,
    Object? educationLevel = null,
    Object? specialization = null,
    Object? qualificationDate = freezed,
    Object? educationDocument = freezed,
    Object? note = freezed,
    Object? archivedAt = freezed,
    Object? createdBy = freezed,
    Object? createdAt = freezed,
    Object? updatedAt = freezed,
  }) {
    return _then(
      _$EmployeeQualificationImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        userId: null == userId
            ? _value.userId
            : userId // ignore: cast_nullable_to_non_nullable
                  as String,
        userName: freezed == userName
            ? _value.userName
            : userName // ignore: cast_nullable_to_non_nullable
                  as String?,
        educationLevel: null == educationLevel
            ? _value.educationLevel
            : educationLevel // ignore: cast_nullable_to_non_nullable
                  as int,
        specialization: null == specialization
            ? _value.specialization
            : specialization // ignore: cast_nullable_to_non_nullable
                  as int,
        qualificationDate: freezed == qualificationDate
            ? _value.qualificationDate
            : qualificationDate // ignore: cast_nullable_to_non_nullable
                  as String?,
        educationDocument: freezed == educationDocument
            ? _value.educationDocument
            : educationDocument // ignore: cast_nullable_to_non_nullable
                  as String?,
        note: freezed == note
            ? _value.note
            : note // ignore: cast_nullable_to_non_nullable
                  as String?,
        archivedAt: freezed == archivedAt
            ? _value.archivedAt
            : archivedAt // ignore: cast_nullable_to_non_nullable
                  as String?,
        createdBy: freezed == createdBy
            ? _value.createdBy
            : createdBy // ignore: cast_nullable_to_non_nullable
                  as String?,
        createdAt: freezed == createdAt
            ? _value.createdAt
            : createdAt // ignore: cast_nullable_to_non_nullable
                  as String?,
        updatedAt: freezed == updatedAt
            ? _value.updatedAt
            : updatedAt // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$EmployeeQualificationImpl implements _EmployeeQualification {
  const _$EmployeeQualificationImpl({
    required this.id,
    required this.userId,
    this.userName,
    this.educationLevel = 0,
    this.specialization = 0,
    this.qualificationDate,
    this.educationDocument,
    this.note,
    this.archivedAt,
    this.createdBy,
    this.createdAt,
    this.updatedAt,
  });

  factory _$EmployeeQualificationImpl.fromJson(Map<String, dynamic> json) =>
      _$$EmployeeQualificationImplFromJson(json);

  @override
  final String id;
  @override
  final String userId;
  @override
  final String? userName;
  @override
  @JsonKey()
  final int educationLevel;
  @override
  @JsonKey()
  final int specialization;
  @override
  final String? qualificationDate;
  @override
  final String? educationDocument;
  @override
  final String? note;
  @override
  final String? archivedAt;
  @override
  final String? createdBy;
  @override
  final String? createdAt;
  @override
  final String? updatedAt;

  @override
  String toString() {
    return 'EmployeeQualification(id: $id, userId: $userId, userName: $userName, educationLevel: $educationLevel, specialization: $specialization, qualificationDate: $qualificationDate, educationDocument: $educationDocument, note: $note, archivedAt: $archivedAt, createdBy: $createdBy, createdAt: $createdAt, updatedAt: $updatedAt)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$EmployeeQualificationImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.userId, userId) || other.userId == userId) &&
            (identical(other.userName, userName) ||
                other.userName == userName) &&
            (identical(other.educationLevel, educationLevel) ||
                other.educationLevel == educationLevel) &&
            (identical(other.specialization, specialization) ||
                other.specialization == specialization) &&
            (identical(other.qualificationDate, qualificationDate) ||
                other.qualificationDate == qualificationDate) &&
            (identical(other.educationDocument, educationDocument) ||
                other.educationDocument == educationDocument) &&
            (identical(other.note, note) || other.note == note) &&
            (identical(other.archivedAt, archivedAt) ||
                other.archivedAt == archivedAt) &&
            (identical(other.createdBy, createdBy) ||
                other.createdBy == createdBy) &&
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
    userId,
    userName,
    educationLevel,
    specialization,
    qualificationDate,
    educationDocument,
    note,
    archivedAt,
    createdBy,
    createdAt,
    updatedAt,
  );

  /// Create a copy of EmployeeQualification
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$EmployeeQualificationImplCopyWith<_$EmployeeQualificationImpl>
  get copyWith =>
      __$$EmployeeQualificationImplCopyWithImpl<_$EmployeeQualificationImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$EmployeeQualificationImplToJson(this);
  }
}

abstract class _EmployeeQualification implements EmployeeQualification {
  const factory _EmployeeQualification({
    required final String id,
    required final String userId,
    final String? userName,
    final int educationLevel,
    final int specialization,
    final String? qualificationDate,
    final String? educationDocument,
    final String? note,
    final String? archivedAt,
    final String? createdBy,
    final String? createdAt,
    final String? updatedAt,
  }) = _$EmployeeQualificationImpl;

  factory _EmployeeQualification.fromJson(Map<String, dynamic> json) =
      _$EmployeeQualificationImpl.fromJson;

  @override
  String get id;
  @override
  String get userId;
  @override
  String? get userName;
  @override
  int get educationLevel;
  @override
  int get specialization;
  @override
  String? get qualificationDate;
  @override
  String? get educationDocument;
  @override
  String? get note;
  @override
  String? get archivedAt;
  @override
  String? get createdBy;
  @override
  String? get createdAt;
  @override
  String? get updatedAt;

  /// Create a copy of EmployeeQualification
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$EmployeeQualificationImplCopyWith<_$EmployeeQualificationImpl>
  get copyWith => throw _privateConstructorUsedError;
}
