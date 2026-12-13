// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'room_zone_inventory_check.model.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

RoomZoneInventoryCheckItem _$RoomZoneInventoryCheckItemFromJson(
  Map<String, dynamic> json,
) {
  return _RoomZoneInventoryCheckItem.fromJson(json);
}

/// @nodoc
mixin _$RoomZoneInventoryCheckItem {
  String get equipmentTypeId => throw _privateConstructorUsedError;
  String? get equipmentTypeName => throw _privateConstructorUsedError;
  int get expectedQuantity => throw _privateConstructorUsedError;
  int get actualQuantity => throw _privateConstructorUsedError;
  String? get notes => throw _privateConstructorUsedError;

  /// Serializes this RoomZoneInventoryCheckItem to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of RoomZoneInventoryCheckItem
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $RoomZoneInventoryCheckItemCopyWith<RoomZoneInventoryCheckItem>
  get copyWith => throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $RoomZoneInventoryCheckItemCopyWith<$Res> {
  factory $RoomZoneInventoryCheckItemCopyWith(
    RoomZoneInventoryCheckItem value,
    $Res Function(RoomZoneInventoryCheckItem) then,
  ) =
      _$RoomZoneInventoryCheckItemCopyWithImpl<
        $Res,
        RoomZoneInventoryCheckItem
      >;
  @useResult
  $Res call({
    String equipmentTypeId,
    String? equipmentTypeName,
    int expectedQuantity,
    int actualQuantity,
    String? notes,
  });
}

/// @nodoc
class _$RoomZoneInventoryCheckItemCopyWithImpl<
  $Res,
  $Val extends RoomZoneInventoryCheckItem
>
    implements $RoomZoneInventoryCheckItemCopyWith<$Res> {
  _$RoomZoneInventoryCheckItemCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of RoomZoneInventoryCheckItem
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? equipmentTypeId = null,
    Object? equipmentTypeName = freezed,
    Object? expectedQuantity = null,
    Object? actualQuantity = null,
    Object? notes = freezed,
  }) {
    return _then(
      _value.copyWith(
            equipmentTypeId: null == equipmentTypeId
                ? _value.equipmentTypeId
                : equipmentTypeId // ignore: cast_nullable_to_non_nullable
                      as String,
            equipmentTypeName: freezed == equipmentTypeName
                ? _value.equipmentTypeName
                : equipmentTypeName // ignore: cast_nullable_to_non_nullable
                      as String?,
            expectedQuantity: null == expectedQuantity
                ? _value.expectedQuantity
                : expectedQuantity // ignore: cast_nullable_to_non_nullable
                      as int,
            actualQuantity: null == actualQuantity
                ? _value.actualQuantity
                : actualQuantity // ignore: cast_nullable_to_non_nullable
                      as int,
            notes: freezed == notes
                ? _value.notes
                : notes // ignore: cast_nullable_to_non_nullable
                      as String?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$RoomZoneInventoryCheckItemImplCopyWith<$Res>
    implements $RoomZoneInventoryCheckItemCopyWith<$Res> {
  factory _$$RoomZoneInventoryCheckItemImplCopyWith(
    _$RoomZoneInventoryCheckItemImpl value,
    $Res Function(_$RoomZoneInventoryCheckItemImpl) then,
  ) = __$$RoomZoneInventoryCheckItemImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String equipmentTypeId,
    String? equipmentTypeName,
    int expectedQuantity,
    int actualQuantity,
    String? notes,
  });
}

/// @nodoc
class __$$RoomZoneInventoryCheckItemImplCopyWithImpl<$Res>
    extends
        _$RoomZoneInventoryCheckItemCopyWithImpl<
          $Res,
          _$RoomZoneInventoryCheckItemImpl
        >
    implements _$$RoomZoneInventoryCheckItemImplCopyWith<$Res> {
  __$$RoomZoneInventoryCheckItemImplCopyWithImpl(
    _$RoomZoneInventoryCheckItemImpl _value,
    $Res Function(_$RoomZoneInventoryCheckItemImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of RoomZoneInventoryCheckItem
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? equipmentTypeId = null,
    Object? equipmentTypeName = freezed,
    Object? expectedQuantity = null,
    Object? actualQuantity = null,
    Object? notes = freezed,
  }) {
    return _then(
      _$RoomZoneInventoryCheckItemImpl(
        equipmentTypeId: null == equipmentTypeId
            ? _value.equipmentTypeId
            : equipmentTypeId // ignore: cast_nullable_to_non_nullable
                  as String,
        equipmentTypeName: freezed == equipmentTypeName
            ? _value.equipmentTypeName
            : equipmentTypeName // ignore: cast_nullable_to_non_nullable
                  as String?,
        expectedQuantity: null == expectedQuantity
            ? _value.expectedQuantity
            : expectedQuantity // ignore: cast_nullable_to_non_nullable
                  as int,
        actualQuantity: null == actualQuantity
            ? _value.actualQuantity
            : actualQuantity // ignore: cast_nullable_to_non_nullable
                  as int,
        notes: freezed == notes
            ? _value.notes
            : notes // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$RoomZoneInventoryCheckItemImpl implements _RoomZoneInventoryCheckItem {
  const _$RoomZoneInventoryCheckItemImpl({
    required this.equipmentTypeId,
    this.equipmentTypeName,
    required this.expectedQuantity,
    required this.actualQuantity,
    this.notes,
  });

  factory _$RoomZoneInventoryCheckItemImpl.fromJson(
    Map<String, dynamic> json,
  ) => _$$RoomZoneInventoryCheckItemImplFromJson(json);

  @override
  final String equipmentTypeId;
  @override
  final String? equipmentTypeName;
  @override
  final int expectedQuantity;
  @override
  final int actualQuantity;
  @override
  final String? notes;

  @override
  String toString() {
    return 'RoomZoneInventoryCheckItem(equipmentTypeId: $equipmentTypeId, equipmentTypeName: $equipmentTypeName, expectedQuantity: $expectedQuantity, actualQuantity: $actualQuantity, notes: $notes)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$RoomZoneInventoryCheckItemImpl &&
            (identical(other.equipmentTypeId, equipmentTypeId) ||
                other.equipmentTypeId == equipmentTypeId) &&
            (identical(other.equipmentTypeName, equipmentTypeName) ||
                other.equipmentTypeName == equipmentTypeName) &&
            (identical(other.expectedQuantity, expectedQuantity) ||
                other.expectedQuantity == expectedQuantity) &&
            (identical(other.actualQuantity, actualQuantity) ||
                other.actualQuantity == actualQuantity) &&
            (identical(other.notes, notes) || other.notes == notes));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    equipmentTypeId,
    equipmentTypeName,
    expectedQuantity,
    actualQuantity,
    notes,
  );

  /// Create a copy of RoomZoneInventoryCheckItem
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$RoomZoneInventoryCheckItemImplCopyWith<_$RoomZoneInventoryCheckItemImpl>
  get copyWith =>
      __$$RoomZoneInventoryCheckItemImplCopyWithImpl<
        _$RoomZoneInventoryCheckItemImpl
      >(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$RoomZoneInventoryCheckItemImplToJson(this);
  }
}

abstract class _RoomZoneInventoryCheckItem
    implements RoomZoneInventoryCheckItem {
  const factory _RoomZoneInventoryCheckItem({
    required final String equipmentTypeId,
    final String? equipmentTypeName,
    required final int expectedQuantity,
    required final int actualQuantity,
    final String? notes,
  }) = _$RoomZoneInventoryCheckItemImpl;

  factory _RoomZoneInventoryCheckItem.fromJson(Map<String, dynamic> json) =
      _$RoomZoneInventoryCheckItemImpl.fromJson;

  @override
  String get equipmentTypeId;
  @override
  String? get equipmentTypeName;
  @override
  int get expectedQuantity;
  @override
  int get actualQuantity;
  @override
  String? get notes;

  /// Create a copy of RoomZoneInventoryCheckItem
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$RoomZoneInventoryCheckItemImplCopyWith<_$RoomZoneInventoryCheckItemImpl>
  get copyWith => throw _privateConstructorUsedError;
}

RoomZoneInventoryCheck _$RoomZoneInventoryCheckFromJson(
  Map<String, dynamic> json,
) {
  return _RoomZoneInventoryCheck.fromJson(json);
}

/// @nodoc
mixin _$RoomZoneInventoryCheck {
  String get id => throw _privateConstructorUsedError;
  String? get zoneId => throw _privateConstructorUsedError;
  String? get roomId => throw _privateConstructorUsedError;
  String? get checkedBy => throw _privateConstructorUsedError;
  String? get checkedByName => throw _privateConstructorUsedError;
  DateTime? get checkedAt => throw _privateConstructorUsedError;
  String? get notes => throw _privateConstructorUsedError;
  List<RoomZoneInventoryCheckItem> get items =>
      throw _privateConstructorUsedError;

  /// Serializes this RoomZoneInventoryCheck to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of RoomZoneInventoryCheck
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $RoomZoneInventoryCheckCopyWith<RoomZoneInventoryCheck> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $RoomZoneInventoryCheckCopyWith<$Res> {
  factory $RoomZoneInventoryCheckCopyWith(
    RoomZoneInventoryCheck value,
    $Res Function(RoomZoneInventoryCheck) then,
  ) = _$RoomZoneInventoryCheckCopyWithImpl<$Res, RoomZoneInventoryCheck>;
  @useResult
  $Res call({
    String id,
    String? zoneId,
    String? roomId,
    String? checkedBy,
    String? checkedByName,
    DateTime? checkedAt,
    String? notes,
    List<RoomZoneInventoryCheckItem> items,
  });
}

/// @nodoc
class _$RoomZoneInventoryCheckCopyWithImpl<
  $Res,
  $Val extends RoomZoneInventoryCheck
>
    implements $RoomZoneInventoryCheckCopyWith<$Res> {
  _$RoomZoneInventoryCheckCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of RoomZoneInventoryCheck
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? zoneId = freezed,
    Object? roomId = freezed,
    Object? checkedBy = freezed,
    Object? checkedByName = freezed,
    Object? checkedAt = freezed,
    Object? notes = freezed,
    Object? items = null,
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
            checkedBy: freezed == checkedBy
                ? _value.checkedBy
                : checkedBy // ignore: cast_nullable_to_non_nullable
                      as String?,
            checkedByName: freezed == checkedByName
                ? _value.checkedByName
                : checkedByName // ignore: cast_nullable_to_non_nullable
                      as String?,
            checkedAt: freezed == checkedAt
                ? _value.checkedAt
                : checkedAt // ignore: cast_nullable_to_non_nullable
                      as DateTime?,
            notes: freezed == notes
                ? _value.notes
                : notes // ignore: cast_nullable_to_non_nullable
                      as String?,
            items: null == items
                ? _value.items
                : items // ignore: cast_nullable_to_non_nullable
                      as List<RoomZoneInventoryCheckItem>,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$RoomZoneInventoryCheckImplCopyWith<$Res>
    implements $RoomZoneInventoryCheckCopyWith<$Res> {
  factory _$$RoomZoneInventoryCheckImplCopyWith(
    _$RoomZoneInventoryCheckImpl value,
    $Res Function(_$RoomZoneInventoryCheckImpl) then,
  ) = __$$RoomZoneInventoryCheckImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    String? zoneId,
    String? roomId,
    String? checkedBy,
    String? checkedByName,
    DateTime? checkedAt,
    String? notes,
    List<RoomZoneInventoryCheckItem> items,
  });
}

/// @nodoc
class __$$RoomZoneInventoryCheckImplCopyWithImpl<$Res>
    extends
        _$RoomZoneInventoryCheckCopyWithImpl<$Res, _$RoomZoneInventoryCheckImpl>
    implements _$$RoomZoneInventoryCheckImplCopyWith<$Res> {
  __$$RoomZoneInventoryCheckImplCopyWithImpl(
    _$RoomZoneInventoryCheckImpl _value,
    $Res Function(_$RoomZoneInventoryCheckImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of RoomZoneInventoryCheck
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? zoneId = freezed,
    Object? roomId = freezed,
    Object? checkedBy = freezed,
    Object? checkedByName = freezed,
    Object? checkedAt = freezed,
    Object? notes = freezed,
    Object? items = null,
  }) {
    return _then(
      _$RoomZoneInventoryCheckImpl(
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
        checkedBy: freezed == checkedBy
            ? _value.checkedBy
            : checkedBy // ignore: cast_nullable_to_non_nullable
                  as String?,
        checkedByName: freezed == checkedByName
            ? _value.checkedByName
            : checkedByName // ignore: cast_nullable_to_non_nullable
                  as String?,
        checkedAt: freezed == checkedAt
            ? _value.checkedAt
            : checkedAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        notes: freezed == notes
            ? _value.notes
            : notes // ignore: cast_nullable_to_non_nullable
                  as String?,
        items: null == items
            ? _value._items
            : items // ignore: cast_nullable_to_non_nullable
                  as List<RoomZoneInventoryCheckItem>,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$RoomZoneInventoryCheckImpl implements _RoomZoneInventoryCheck {
  const _$RoomZoneInventoryCheckImpl({
    required this.id,
    this.zoneId,
    this.roomId,
    this.checkedBy,
    this.checkedByName,
    this.checkedAt,
    this.notes,
    final List<RoomZoneInventoryCheckItem> items = const [],
  }) : _items = items;

  factory _$RoomZoneInventoryCheckImpl.fromJson(Map<String, dynamic> json) =>
      _$$RoomZoneInventoryCheckImplFromJson(json);

  @override
  final String id;
  @override
  final String? zoneId;
  @override
  final String? roomId;
  @override
  final String? checkedBy;
  @override
  final String? checkedByName;
  @override
  final DateTime? checkedAt;
  @override
  final String? notes;
  final List<RoomZoneInventoryCheckItem> _items;
  @override
  @JsonKey()
  List<RoomZoneInventoryCheckItem> get items {
    if (_items is EqualUnmodifiableListView) return _items;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_items);
  }

  @override
  String toString() {
    return 'RoomZoneInventoryCheck(id: $id, zoneId: $zoneId, roomId: $roomId, checkedBy: $checkedBy, checkedByName: $checkedByName, checkedAt: $checkedAt, notes: $notes, items: $items)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$RoomZoneInventoryCheckImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.zoneId, zoneId) || other.zoneId == zoneId) &&
            (identical(other.roomId, roomId) || other.roomId == roomId) &&
            (identical(other.checkedBy, checkedBy) ||
                other.checkedBy == checkedBy) &&
            (identical(other.checkedByName, checkedByName) ||
                other.checkedByName == checkedByName) &&
            (identical(other.checkedAt, checkedAt) ||
                other.checkedAt == checkedAt) &&
            (identical(other.notes, notes) || other.notes == notes) &&
            const DeepCollectionEquality().equals(other._items, _items));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    id,
    zoneId,
    roomId,
    checkedBy,
    checkedByName,
    checkedAt,
    notes,
    const DeepCollectionEquality().hash(_items),
  );

  /// Create a copy of RoomZoneInventoryCheck
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$RoomZoneInventoryCheckImplCopyWith<_$RoomZoneInventoryCheckImpl>
  get copyWith =>
      __$$RoomZoneInventoryCheckImplCopyWithImpl<_$RoomZoneInventoryCheckImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$RoomZoneInventoryCheckImplToJson(this);
  }
}

abstract class _RoomZoneInventoryCheck implements RoomZoneInventoryCheck {
  const factory _RoomZoneInventoryCheck({
    required final String id,
    final String? zoneId,
    final String? roomId,
    final String? checkedBy,
    final String? checkedByName,
    final DateTime? checkedAt,
    final String? notes,
    final List<RoomZoneInventoryCheckItem> items,
  }) = _$RoomZoneInventoryCheckImpl;

  factory _RoomZoneInventoryCheck.fromJson(Map<String, dynamic> json) =
      _$RoomZoneInventoryCheckImpl.fromJson;

  @override
  String get id;
  @override
  String? get zoneId;
  @override
  String? get roomId;
  @override
  String? get checkedBy;
  @override
  String? get checkedByName;
  @override
  DateTime? get checkedAt;
  @override
  String? get notes;
  @override
  List<RoomZoneInventoryCheckItem> get items;

  /// Create a copy of RoomZoneInventoryCheck
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$RoomZoneInventoryCheckImplCopyWith<_$RoomZoneInventoryCheckImpl>
  get copyWith => throw _privateConstructorUsedError;
}
