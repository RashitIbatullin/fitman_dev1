// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'room_zone_inventory.model.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

RoomZoneInventory _$RoomZoneInventoryFromJson(Map<String, dynamic> json) {
  return _RoomZoneInventory.fromJson(json);
}

/// @nodoc
mixin _$RoomZoneInventory {
  String get id => throw _privateConstructorUsedError;
  String? get zoneId => throw _privateConstructorUsedError;
  String? get roomId => throw _privateConstructorUsedError;
  String get equipmentTypeId => throw _privateConstructorUsedError;
  String? get equipmentTypeName => throw _privateConstructorUsedError;
  int get quantity => throw _privateConstructorUsedError;
  String? get notes => throw _privateConstructorUsedError;
  DateTime? get createdAt => throw _privateConstructorUsedError;
  DateTime? get updatedAt => throw _privateConstructorUsedError;

  /// Serializes this RoomZoneInventory to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of RoomZoneInventory
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $RoomZoneInventoryCopyWith<RoomZoneInventory> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $RoomZoneInventoryCopyWith<$Res> {
  factory $RoomZoneInventoryCopyWith(
    RoomZoneInventory value,
    $Res Function(RoomZoneInventory) then,
  ) = _$RoomZoneInventoryCopyWithImpl<$Res, RoomZoneInventory>;
  @useResult
  $Res call({
    String id,
    String? zoneId,
    String? roomId,
    String equipmentTypeId,
    String? equipmentTypeName,
    int quantity,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
  });
}

/// @nodoc
class _$RoomZoneInventoryCopyWithImpl<$Res, $Val extends RoomZoneInventory>
    implements $RoomZoneInventoryCopyWith<$Res> {
  _$RoomZoneInventoryCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of RoomZoneInventory
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? zoneId = freezed,
    Object? roomId = freezed,
    Object? equipmentTypeId = null,
    Object? equipmentTypeName = freezed,
    Object? quantity = null,
    Object? notes = freezed,
    Object? createdAt = freezed,
    Object? updatedAt = freezed,
  }) {
    return _then(
      _value.copyWith(
            id: null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                      as String,
            zoneId: freezed == zoneId
                ? _value.zoneId
                : zoneId // ignore: cast_nullable_to_non_nullable
                      as String?,
            roomId: freezed == roomId
                ? _value.roomId
                : roomId // ignore: cast_nullable_to_non_nullable
                      as String?,
            equipmentTypeId: null == equipmentTypeId
                ? _value.equipmentTypeId
                : equipmentTypeId // ignore: cast_nullable_to_non_nullable
                      as String,
            equipmentTypeName: freezed == equipmentTypeName
                ? _value.equipmentTypeName
                : equipmentTypeName // ignore: cast_nullable_to_non_nullable
                      as String?,
            quantity: null == quantity
                ? _value.quantity
                : quantity // ignore: cast_nullable_to_non_nullable
                      as int,
            notes: freezed == notes
                ? _value.notes
                : notes // ignore: cast_nullable_to_non_nullable
                      as String?,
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
abstract class _$$RoomZoneInventoryImplCopyWith<$Res>
    implements $RoomZoneInventoryCopyWith<$Res> {
  factory _$$RoomZoneInventoryImplCopyWith(
    _$RoomZoneInventoryImpl value,
    $Res Function(_$RoomZoneInventoryImpl) then,
  ) = __$$RoomZoneInventoryImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    String? zoneId,
    String? roomId,
    String equipmentTypeId,
    String? equipmentTypeName,
    int quantity,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
  });
}

/// @nodoc
class __$$RoomZoneInventoryImplCopyWithImpl<$Res>
    extends _$RoomZoneInventoryCopyWithImpl<$Res, _$RoomZoneInventoryImpl>
    implements _$$RoomZoneInventoryImplCopyWith<$Res> {
  __$$RoomZoneInventoryImplCopyWithImpl(
    _$RoomZoneInventoryImpl _value,
    $Res Function(_$RoomZoneInventoryImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of RoomZoneInventory
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? zoneId = freezed,
    Object? roomId = freezed,
    Object? equipmentTypeId = null,
    Object? equipmentTypeName = freezed,
    Object? quantity = null,
    Object? notes = freezed,
    Object? createdAt = freezed,
    Object? updatedAt = freezed,
  }) {
    return _then(
      _$RoomZoneInventoryImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        zoneId: freezed == zoneId
            ? _value.zoneId
            : zoneId // ignore: cast_nullable_to_non_nullable
                  as String?,
        roomId: freezed == roomId
            ? _value.roomId
            : roomId // ignore: cast_nullable_to_non_nullable
                  as String?,
        equipmentTypeId: null == equipmentTypeId
            ? _value.equipmentTypeId
            : equipmentTypeId // ignore: cast_nullable_to_non_nullable
                  as String,
        equipmentTypeName: freezed == equipmentTypeName
            ? _value.equipmentTypeName
            : equipmentTypeName // ignore: cast_nullable_to_non_nullable
                  as String?,
        quantity: null == quantity
            ? _value.quantity
            : quantity // ignore: cast_nullable_to_non_nullable
                  as int,
        notes: freezed == notes
            ? _value.notes
            : notes // ignore: cast_nullable_to_non_nullable
                  as String?,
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
class _$RoomZoneInventoryImpl implements _RoomZoneInventory {
  const _$RoomZoneInventoryImpl({
    required this.id,
    this.zoneId,
    this.roomId,
    required this.equipmentTypeId,
    this.equipmentTypeName,
    required this.quantity,
    this.notes,
    this.createdAt,
    this.updatedAt,
  });

  factory _$RoomZoneInventoryImpl.fromJson(Map<String, dynamic> json) =>
      _$$RoomZoneInventoryImplFromJson(json);

  @override
  final String id;
  @override
  final String? zoneId;
  @override
  final String? roomId;
  @override
  final String equipmentTypeId;
  @override
  final String? equipmentTypeName;
  @override
  final int quantity;
  @override
  final String? notes;
  @override
  final DateTime? createdAt;
  @override
  final DateTime? updatedAt;

  @override
  String toString() {
    return 'RoomZoneInventory(id: $id, zoneId: $zoneId, roomId: $roomId, equipmentTypeId: $equipmentTypeId, equipmentTypeName: $equipmentTypeName, quantity: $quantity, notes: $notes, createdAt: $createdAt, updatedAt: $updatedAt)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$RoomZoneInventoryImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.zoneId, zoneId) || other.zoneId == zoneId) &&
            (identical(other.roomId, roomId) || other.roomId == roomId) &&
            (identical(other.equipmentTypeId, equipmentTypeId) ||
                other.equipmentTypeId == equipmentTypeId) &&
            (identical(other.equipmentTypeName, equipmentTypeName) ||
                other.equipmentTypeName == equipmentTypeName) &&
            (identical(other.quantity, quantity) ||
                other.quantity == quantity) &&
            (identical(other.notes, notes) || other.notes == notes) &&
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
    zoneId,
    roomId,
    equipmentTypeId,
    equipmentTypeName,
    quantity,
    notes,
    createdAt,
    updatedAt,
  );

  /// Create a copy of RoomZoneInventory
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$RoomZoneInventoryImplCopyWith<_$RoomZoneInventoryImpl> get copyWith =>
      __$$RoomZoneInventoryImplCopyWithImpl<_$RoomZoneInventoryImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$RoomZoneInventoryImplToJson(this);
  }
}

abstract class _RoomZoneInventory implements RoomZoneInventory {
  const factory _RoomZoneInventory({
    required final String id,
    final String? zoneId,
    final String? roomId,
    required final String equipmentTypeId,
    final String? equipmentTypeName,
    required final int quantity,
    final String? notes,
    final DateTime? createdAt,
    final DateTime? updatedAt,
  }) = _$RoomZoneInventoryImpl;

  factory _RoomZoneInventory.fromJson(Map<String, dynamic> json) =
      _$RoomZoneInventoryImpl.fromJson;

  @override
  String get id;
  @override
  String? get zoneId;
  @override
  String? get roomId;
  @override
  String get equipmentTypeId;
  @override
  String? get equipmentTypeName;
  @override
  int get quantity;
  @override
  String? get notes;
  @override
  DateTime? get createdAt;
  @override
  DateTime? get updatedAt;

  /// Create a copy of RoomZoneInventory
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$RoomZoneInventoryImplCopyWith<_$RoomZoneInventoryImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
