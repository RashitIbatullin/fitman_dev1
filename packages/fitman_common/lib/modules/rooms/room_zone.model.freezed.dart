// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'room_zone.model.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

RoomZone _$RoomZoneFromJson(Map<String, dynamic> json) {
  return _RoomZone.fromJson(json);
}

/// @nodoc
mixin _$RoomZone {
  String get id => throw _privateConstructorUsedError;
  String get roomId => throw _privateConstructorUsedError;
  String get name => throw _privateConstructorUsedError;
  @RoomZoneTypeConverter()
  RoomZoneType get zoneType => throw _privateConstructorUsedError;
  int? get capacity => throw _privateConstructorUsedError;
  double? get area => throw _privateConstructorUsedError;
  int get noiseLevel => throw _privateConstructorUsedError;
  bool get isActive => throw _privateConstructorUsedError;
  DateTime? get archivedAt => throw _privateConstructorUsedError;
  DateTime? get createdAt => throw _privateConstructorUsedError;
  DateTime? get updatedAt => throw _privateConstructorUsedError;

  /// Serializes this RoomZone to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of RoomZone
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $RoomZoneCopyWith<RoomZone> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $RoomZoneCopyWith<$Res> {
  factory $RoomZoneCopyWith(RoomZone value, $Res Function(RoomZone) then) =
      _$RoomZoneCopyWithImpl<$Res, RoomZone>;
  @useResult
  $Res call({
    String id,
    String roomId,
    String name,
    @RoomZoneTypeConverter() RoomZoneType zoneType,
    int? capacity,
    double? area,
    int noiseLevel,
    bool isActive,
    DateTime? archivedAt,
    DateTime? createdAt,
    DateTime? updatedAt,
  });
}

/// @nodoc
class _$RoomZoneCopyWithImpl<$Res, $Val extends RoomZone>
    implements $RoomZoneCopyWith<$Res> {
  _$RoomZoneCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of RoomZone
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? roomId = null,
    Object? name = null,
    Object? zoneType = null,
    Object? capacity = freezed,
    Object? area = freezed,
    Object? noiseLevel = null,
    Object? isActive = null,
    Object? archivedAt = freezed,
    Object? createdAt = freezed,
    Object? updatedAt = freezed,
  }) {
    return _then(
      _value.copyWith(
            id: null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                      as String,
            roomId: null == roomId
                ? _value.roomId
                : roomId // ignore: cast_nullable_to_non_nullable
                      as String,
            name: null == name
                ? _value.name
                : name // ignore: cast_nullable_to_non_nullable
                      as String,
            zoneType: null == zoneType
                ? _value.zoneType
                : zoneType // ignore: cast_nullable_to_non_nullable
                      as RoomZoneType,
            capacity: freezed == capacity
                ? _value.capacity
                : capacity // ignore: cast_nullable_to_non_nullable
                      as int?,
            area: freezed == area
                ? _value.area
                : area // ignore: cast_nullable_to_non_nullable
                      as double?,
            noiseLevel: null == noiseLevel
                ? _value.noiseLevel
                : noiseLevel // ignore: cast_nullable_to_non_nullable
                      as int,
            isActive: null == isActive
                ? _value.isActive
                : isActive // ignore: cast_nullable_to_non_nullable
                      as bool,
            archivedAt: freezed == archivedAt
                ? _value.archivedAt
                : archivedAt // ignore: cast_nullable_to_non_nullable
                      as DateTime?,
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
abstract class _$$RoomZoneImplCopyWith<$Res>
    implements $RoomZoneCopyWith<$Res> {
  factory _$$RoomZoneImplCopyWith(
    _$RoomZoneImpl value,
    $Res Function(_$RoomZoneImpl) then,
  ) = __$$RoomZoneImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    String roomId,
    String name,
    @RoomZoneTypeConverter() RoomZoneType zoneType,
    int? capacity,
    double? area,
    int noiseLevel,
    bool isActive,
    DateTime? archivedAt,
    DateTime? createdAt,
    DateTime? updatedAt,
  });
}

/// @nodoc
class __$$RoomZoneImplCopyWithImpl<$Res>
    extends _$RoomZoneCopyWithImpl<$Res, _$RoomZoneImpl>
    implements _$$RoomZoneImplCopyWith<$Res> {
  __$$RoomZoneImplCopyWithImpl(
    _$RoomZoneImpl _value,
    $Res Function(_$RoomZoneImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of RoomZone
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? roomId = null,
    Object? name = null,
    Object? zoneType = null,
    Object? capacity = freezed,
    Object? area = freezed,
    Object? noiseLevel = null,
    Object? isActive = null,
    Object? archivedAt = freezed,
    Object? createdAt = freezed,
    Object? updatedAt = freezed,
  }) {
    return _then(
      _$RoomZoneImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        roomId: null == roomId
            ? _value.roomId
            : roomId // ignore: cast_nullable_to_non_nullable
                  as String,
        name: null == name
            ? _value.name
            : name // ignore: cast_nullable_to_non_nullable
                  as String,
        zoneType: null == zoneType
            ? _value.zoneType
            : zoneType // ignore: cast_nullable_to_non_nullable
                  as RoomZoneType,
        capacity: freezed == capacity
            ? _value.capacity
            : capacity // ignore: cast_nullable_to_non_nullable
                  as int?,
        area: freezed == area
            ? _value.area
            : area // ignore: cast_nullable_to_non_nullable
                  as double?,
        noiseLevel: null == noiseLevel
            ? _value.noiseLevel
            : noiseLevel // ignore: cast_nullable_to_non_nullable
                  as int,
        isActive: null == isActive
            ? _value.isActive
            : isActive // ignore: cast_nullable_to_non_nullable
                  as bool,
        archivedAt: freezed == archivedAt
            ? _value.archivedAt
            : archivedAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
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
class _$RoomZoneImpl implements _RoomZone {
  const _$RoomZoneImpl({
    required this.id,
    required this.roomId,
    required this.name,
    @RoomZoneTypeConverter() this.zoneType = RoomZoneType.other,
    this.capacity,
    this.area,
    this.noiseLevel = 2,
    this.isActive = true,
    this.archivedAt,
    this.createdAt,
    this.updatedAt,
  });

  factory _$RoomZoneImpl.fromJson(Map<String, dynamic> json) =>
      _$$RoomZoneImplFromJson(json);

  @override
  final String id;
  @override
  final String roomId;
  @override
  final String name;
  @override
  @JsonKey()
  @RoomZoneTypeConverter()
  final RoomZoneType zoneType;
  @override
  final int? capacity;
  @override
  final double? area;
  @override
  @JsonKey()
  final int noiseLevel;
  @override
  @JsonKey()
  final bool isActive;
  @override
  final DateTime? archivedAt;
  @override
  final DateTime? createdAt;
  @override
  final DateTime? updatedAt;

  @override
  String toString() {
    return 'RoomZone(id: $id, roomId: $roomId, name: $name, zoneType: $zoneType, capacity: $capacity, area: $area, noiseLevel: $noiseLevel, isActive: $isActive, archivedAt: $archivedAt, createdAt: $createdAt, updatedAt: $updatedAt)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$RoomZoneImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.roomId, roomId) || other.roomId == roomId) &&
            (identical(other.name, name) || other.name == name) &&
            (identical(other.zoneType, zoneType) ||
                other.zoneType == zoneType) &&
            (identical(other.capacity, capacity) ||
                other.capacity == capacity) &&
            (identical(other.area, area) || other.area == area) &&
            (identical(other.noiseLevel, noiseLevel) ||
                other.noiseLevel == noiseLevel) &&
            (identical(other.isActive, isActive) ||
                other.isActive == isActive) &&
            (identical(other.archivedAt, archivedAt) ||
                other.archivedAt == archivedAt) &&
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
    roomId,
    name,
    zoneType,
    capacity,
    area,
    noiseLevel,
    isActive,
    archivedAt,
    createdAt,
    updatedAt,
  );

  /// Create a copy of RoomZone
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$RoomZoneImplCopyWith<_$RoomZoneImpl> get copyWith =>
      __$$RoomZoneImplCopyWithImpl<_$RoomZoneImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$RoomZoneImplToJson(this);
  }
}

abstract class _RoomZone implements RoomZone {
  const factory _RoomZone({
    required final String id,
    required final String roomId,
    required final String name,
    @RoomZoneTypeConverter() final RoomZoneType zoneType,
    final int? capacity,
    final double? area,
    final int noiseLevel,
    final bool isActive,
    final DateTime? archivedAt,
    final DateTime? createdAt,
    final DateTime? updatedAt,
  }) = _$RoomZoneImpl;

  factory _RoomZone.fromJson(Map<String, dynamic> json) =
      _$RoomZoneImpl.fromJson;

  @override
  String get id;
  @override
  String get roomId;
  @override
  String get name;
  @override
  @RoomZoneTypeConverter()
  RoomZoneType get zoneType;
  @override
  int? get capacity;
  @override
  double? get area;
  @override
  int get noiseLevel;
  @override
  bool get isActive;
  @override
  DateTime? get archivedAt;
  @override
  DateTime? get createdAt;
  @override
  DateTime? get updatedAt;

  /// Create a copy of RoomZone
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$RoomZoneImplCopyWith<_$RoomZoneImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
