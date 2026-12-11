// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'room_model.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

Room _$RoomFromJson(Map<String, dynamic> json) {
  return _Room.fromJson(json);
}

/// @nodoc
mixin _$Room {
  String get id => throw _privateConstructorUsedError;
  String get name => throw _privateConstructorUsedError;
  String? get description => throw _privateConstructorUsedError;
  String? get roomNumber => throw _privateConstructorUsedError;
  @RoomTypeConverter()
  RoomType get type => throw _privateConstructorUsedError;
  int? get floor => throw _privateConstructorUsedError;
  String get buildingId => throw _privateConstructorUsedError;
  String? get buildingName => throw _privateConstructorUsedError;
  int get maxCapacity => throw _privateConstructorUsedError;
  double? get area => throw _privateConstructorUsedError;
  int get maxParallelLessons => throw _privateConstructorUsedError;
  int get maxOccupancyPercent => throw _privateConstructorUsedError;
  double? get areaPerPerson => throw _privateConstructorUsedError;
  bool get isLoadTracked => throw _privateConstructorUsedError;
  bool get isActive => throw _privateConstructorUsedError;
  String? get deactivateReason => throw _privateConstructorUsedError;
  DateTime? get deactivateAt => throw _privateConstructorUsedError;
  String? get deactivateBy => throw _privateConstructorUsedError;
  List<String> get photoUrls => throw _privateConstructorUsedError;
  String? get floorPlanUrl => throw _privateConstructorUsedError;
  String? get note => throw _privateConstructorUsedError;
  DateTime? get archivedAt => throw _privateConstructorUsedError;
  String? get archivedReason => throw _privateConstructorUsedError;
  String? get updatedBy => throw _privateConstructorUsedError;
  String? get archivedBy => throw _privateConstructorUsedError;
  String? get archivedByName => throw _privateConstructorUsedError;

  /// Serializes this Room to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of Room
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $RoomCopyWith<Room> get copyWith => throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $RoomCopyWith<$Res> {
  factory $RoomCopyWith(Room value, $Res Function(Room) then) =
      _$RoomCopyWithImpl<$Res, Room>;
  @useResult
  $Res call({
    String id,
    String name,
    String? description,
    String? roomNumber,
    @RoomTypeConverter() RoomType type,
    int? floor,
    String buildingId,
    String? buildingName,
    int maxCapacity,
    double? area,
    int maxParallelLessons,
    int maxOccupancyPercent,
    double? areaPerPerson,
    bool isLoadTracked,
    bool isActive,
    String? deactivateReason,
    DateTime? deactivateAt,
    String? deactivateBy,
    List<String> photoUrls,
    String? floorPlanUrl,
    String? note,
    DateTime? archivedAt,
    String? archivedReason,
    String? updatedBy,
    String? archivedBy,
    String? archivedByName,
  });
}

/// @nodoc
class _$RoomCopyWithImpl<$Res, $Val extends Room>
    implements $RoomCopyWith<$Res> {
  _$RoomCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of Room
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? description = freezed,
    Object? roomNumber = freezed,
    Object? type = null,
    Object? floor = freezed,
    Object? buildingId = null,
    Object? buildingName = freezed,
    Object? maxCapacity = null,
    Object? area = freezed,
    Object? maxParallelLessons = null,
    Object? maxOccupancyPercent = null,
    Object? areaPerPerson = freezed,
    Object? isLoadTracked = null,
    Object? isActive = null,
    Object? deactivateReason = freezed,
    Object? deactivateAt = freezed,
    Object? deactivateBy = freezed,
    Object? photoUrls = null,
    Object? floorPlanUrl = freezed,
    Object? note = freezed,
    Object? archivedAt = freezed,
    Object? archivedReason = freezed,
    Object? updatedBy = freezed,
    Object? archivedBy = freezed,
    Object? archivedByName = freezed,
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
            description: freezed == description
                ? _value.description
                : description // ignore: cast_nullable_to_non_nullable
                      as String?,
            roomNumber: freezed == roomNumber
                ? _value.roomNumber
                : roomNumber // ignore: cast_nullable_to_non_nullable
                      as String?,
            type: null == type
                ? _value.type
                : type // ignore: cast_nullable_to_non_nullable
                      as RoomType,
            floor: freezed == floor
                ? _value.floor
                : floor // ignore: cast_nullable_to_non_nullable
                      as int?,
            buildingId: null == buildingId
                ? _value.buildingId
                : buildingId // ignore: cast_nullable_to_non_nullable
                      as String,
            buildingName: freezed == buildingName
                ? _value.buildingName
                : buildingName // ignore: cast_nullable_to_non_nullable
                      as String?,
            maxCapacity: null == maxCapacity
                ? _value.maxCapacity
                : maxCapacity // ignore: cast_nullable_to_non_nullable
                      as int,
            area: freezed == area
                ? _value.area
                : area // ignore: cast_nullable_to_non_nullable
                      as double?,
            maxParallelLessons: null == maxParallelLessons
                ? _value.maxParallelLessons
                : maxParallelLessons // ignore: cast_nullable_to_non_nullable
                      as int,
            maxOccupancyPercent: null == maxOccupancyPercent
                ? _value.maxOccupancyPercent
                : maxOccupancyPercent // ignore: cast_nullable_to_non_nullable
                      as int,
            areaPerPerson: freezed == areaPerPerson
                ? _value.areaPerPerson
                : areaPerPerson // ignore: cast_nullable_to_non_nullable
                      as double?,
            isLoadTracked: null == isLoadTracked
                ? _value.isLoadTracked
                : isLoadTracked // ignore: cast_nullable_to_non_nullable
                      as bool,
            isActive: null == isActive
                ? _value.isActive
                : isActive // ignore: cast_nullable_to_non_nullable
                      as bool,
            deactivateReason: freezed == deactivateReason
                ? _value.deactivateReason
                : deactivateReason // ignore: cast_nullable_to_non_nullable
                      as String?,
            deactivateAt: freezed == deactivateAt
                ? _value.deactivateAt
                : deactivateAt // ignore: cast_nullable_to_non_nullable
                      as DateTime?,
            deactivateBy: freezed == deactivateBy
                ? _value.deactivateBy
                : deactivateBy // ignore: cast_nullable_to_non_nullable
                      as String?,
            photoUrls: null == photoUrls
                ? _value.photoUrls
                : photoUrls // ignore: cast_nullable_to_non_nullable
                      as List<String>,
            floorPlanUrl: freezed == floorPlanUrl
                ? _value.floorPlanUrl
                : floorPlanUrl // ignore: cast_nullable_to_non_nullable
                      as String?,
            note: freezed == note
                ? _value.note
                : note // ignore: cast_nullable_to_non_nullable
                      as String?,
            archivedAt: freezed == archivedAt
                ? _value.archivedAt
                : archivedAt // ignore: cast_nullable_to_non_nullable
                      as DateTime?,
            archivedReason: freezed == archivedReason
                ? _value.archivedReason
                : archivedReason // ignore: cast_nullable_to_non_nullable
                      as String?,
            updatedBy: freezed == updatedBy
                ? _value.updatedBy
                : updatedBy // ignore: cast_nullable_to_non_nullable
                      as String?,
            archivedBy: freezed == archivedBy
                ? _value.archivedBy
                : archivedBy // ignore: cast_nullable_to_non_nullable
                      as String?,
            archivedByName: freezed == archivedByName
                ? _value.archivedByName
                : archivedByName // ignore: cast_nullable_to_non_nullable
                      as String?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$RoomImplCopyWith<$Res> implements $RoomCopyWith<$Res> {
  factory _$$RoomImplCopyWith(
    _$RoomImpl value,
    $Res Function(_$RoomImpl) then,
  ) = __$$RoomImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    String name,
    String? description,
    String? roomNumber,
    @RoomTypeConverter() RoomType type,
    int? floor,
    String buildingId,
    String? buildingName,
    int maxCapacity,
    double? area,
    int maxParallelLessons,
    int maxOccupancyPercent,
    double? areaPerPerson,
    bool isLoadTracked,
    bool isActive,
    String? deactivateReason,
    DateTime? deactivateAt,
    String? deactivateBy,
    List<String> photoUrls,
    String? floorPlanUrl,
    String? note,
    DateTime? archivedAt,
    String? archivedReason,
    String? updatedBy,
    String? archivedBy,
    String? archivedByName,
  });
}

/// @nodoc
class __$$RoomImplCopyWithImpl<$Res>
    extends _$RoomCopyWithImpl<$Res, _$RoomImpl>
    implements _$$RoomImplCopyWith<$Res> {
  __$$RoomImplCopyWithImpl(_$RoomImpl _value, $Res Function(_$RoomImpl) _then)
    : super(_value, _then);

  /// Create a copy of Room
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? description = freezed,
    Object? roomNumber = freezed,
    Object? type = null,
    Object? floor = freezed,
    Object? buildingId = null,
    Object? buildingName = freezed,
    Object? maxCapacity = null,
    Object? area = freezed,
    Object? maxParallelLessons = null,
    Object? maxOccupancyPercent = null,
    Object? areaPerPerson = freezed,
    Object? isLoadTracked = null,
    Object? isActive = null,
    Object? deactivateReason = freezed,
    Object? deactivateAt = freezed,
    Object? deactivateBy = freezed,
    Object? photoUrls = null,
    Object? floorPlanUrl = freezed,
    Object? note = freezed,
    Object? archivedAt = freezed,
    Object? archivedReason = freezed,
    Object? updatedBy = freezed,
    Object? archivedBy = freezed,
    Object? archivedByName = freezed,
  }) {
    return _then(
      _$RoomImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        name: null == name
            ? _value.name
            : name // ignore: cast_nullable_to_non_nullable
                  as String,
        description: freezed == description
            ? _value.description
            : description // ignore: cast_nullable_to_non_nullable
                  as String?,
        roomNumber: freezed == roomNumber
            ? _value.roomNumber
            : roomNumber // ignore: cast_nullable_to_non_nullable
                  as String?,
        type: null == type
            ? _value.type
            : type // ignore: cast_nullable_to_non_nullable
                  as RoomType,
        floor: freezed == floor
            ? _value.floor
            : floor // ignore: cast_nullable_to_non_nullable
                  as int?,
        buildingId: null == buildingId
            ? _value.buildingId
            : buildingId // ignore: cast_nullable_to_non_nullable
                  as String,
        buildingName: freezed == buildingName
            ? _value.buildingName
            : buildingName // ignore: cast_nullable_to_non_nullable
                  as String?,
        maxCapacity: null == maxCapacity
            ? _value.maxCapacity
            : maxCapacity // ignore: cast_nullable_to_non_nullable
                  as int,
        area: freezed == area
            ? _value.area
            : area // ignore: cast_nullable_to_non_nullable
                  as double?,
        maxParallelLessons: null == maxParallelLessons
            ? _value.maxParallelLessons
            : maxParallelLessons // ignore: cast_nullable_to_non_nullable
                  as int,
        maxOccupancyPercent: null == maxOccupancyPercent
            ? _value.maxOccupancyPercent
            : maxOccupancyPercent // ignore: cast_nullable_to_non_nullable
                  as int,
        areaPerPerson: freezed == areaPerPerson
            ? _value.areaPerPerson
            : areaPerPerson // ignore: cast_nullable_to_non_nullable
                  as double?,
        isLoadTracked: null == isLoadTracked
            ? _value.isLoadTracked
            : isLoadTracked // ignore: cast_nullable_to_non_nullable
                  as bool,
        isActive: null == isActive
            ? _value.isActive
            : isActive // ignore: cast_nullable_to_non_nullable
                  as bool,
        deactivateReason: freezed == deactivateReason
            ? _value.deactivateReason
            : deactivateReason // ignore: cast_nullable_to_non_nullable
                  as String?,
        deactivateAt: freezed == deactivateAt
            ? _value.deactivateAt
            : deactivateAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        deactivateBy: freezed == deactivateBy
            ? _value.deactivateBy
            : deactivateBy // ignore: cast_nullable_to_non_nullable
                  as String?,
        photoUrls: null == photoUrls
            ? _value._photoUrls
            : photoUrls // ignore: cast_nullable_to_non_nullable
                  as List<String>,
        floorPlanUrl: freezed == floorPlanUrl
            ? _value.floorPlanUrl
            : floorPlanUrl // ignore: cast_nullable_to_non_nullable
                  as String?,
        note: freezed == note
            ? _value.note
            : note // ignore: cast_nullable_to_non_nullable
                  as String?,
        archivedAt: freezed == archivedAt
            ? _value.archivedAt
            : archivedAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        archivedReason: freezed == archivedReason
            ? _value.archivedReason
            : archivedReason // ignore: cast_nullable_to_non_nullable
                  as String?,
        updatedBy: freezed == updatedBy
            ? _value.updatedBy
            : updatedBy // ignore: cast_nullable_to_non_nullable
                  as String?,
        archivedBy: freezed == archivedBy
            ? _value.archivedBy
            : archivedBy // ignore: cast_nullable_to_non_nullable
                  as String?,
        archivedByName: freezed == archivedByName
            ? _value.archivedByName
            : archivedByName // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$RoomImpl implements _Room {
  const _$RoomImpl({
    required this.id,
    required this.name,
    this.description,
    this.roomNumber,
    @RoomTypeConverter() required this.type,
    this.floor,
    required this.buildingId,
    this.buildingName,
    this.maxCapacity = 30,
    this.area,
    this.maxParallelLessons = 1,
    this.maxOccupancyPercent = 100,
    this.areaPerPerson,
    this.isLoadTracked = true,
    this.isActive = true,
    this.deactivateReason,
    this.deactivateAt,
    this.deactivateBy,
    final List<String> photoUrls = const [],
    this.floorPlanUrl,
    this.note,
    this.archivedAt,
    this.archivedReason,
    this.updatedBy,
    this.archivedBy,
    this.archivedByName,
  }) : _photoUrls = photoUrls;

  factory _$RoomImpl.fromJson(Map<String, dynamic> json) =>
      _$$RoomImplFromJson(json);

  @override
  final String id;
  @override
  final String name;
  @override
  final String? description;
  @override
  final String? roomNumber;
  @override
  @RoomTypeConverter()
  final RoomType type;
  @override
  final int? floor;
  @override
  final String buildingId;
  @override
  final String? buildingName;
  @override
  @JsonKey()
  final int maxCapacity;
  @override
  final double? area;
  @override
  @JsonKey()
  final int maxParallelLessons;
  @override
  @JsonKey()
  final int maxOccupancyPercent;
  @override
  final double? areaPerPerson;
  @override
  @JsonKey()
  final bool isLoadTracked;
  @override
  @JsonKey()
  final bool isActive;
  @override
  final String? deactivateReason;
  @override
  final DateTime? deactivateAt;
  @override
  final String? deactivateBy;
  final List<String> _photoUrls;
  @override
  @JsonKey()
  List<String> get photoUrls {
    if (_photoUrls is EqualUnmodifiableListView) return _photoUrls;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_photoUrls);
  }

  @override
  final String? floorPlanUrl;
  @override
  final String? note;
  @override
  final DateTime? archivedAt;
  @override
  final String? archivedReason;
  @override
  final String? updatedBy;
  @override
  final String? archivedBy;
  @override
  final String? archivedByName;

  @override
  String toString() {
    return 'Room(id: $id, name: $name, description: $description, roomNumber: $roomNumber, type: $type, floor: $floor, buildingId: $buildingId, buildingName: $buildingName, maxCapacity: $maxCapacity, area: $area, maxParallelLessons: $maxParallelLessons, maxOccupancyPercent: $maxOccupancyPercent, areaPerPerson: $areaPerPerson, isLoadTracked: $isLoadTracked, isActive: $isActive, deactivateReason: $deactivateReason, deactivateAt: $deactivateAt, deactivateBy: $deactivateBy, photoUrls: $photoUrls, floorPlanUrl: $floorPlanUrl, note: $note, archivedAt: $archivedAt, archivedReason: $archivedReason, updatedBy: $updatedBy, archivedBy: $archivedBy, archivedByName: $archivedByName)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$RoomImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.name, name) || other.name == name) &&
            (identical(other.description, description) ||
                other.description == description) &&
            (identical(other.roomNumber, roomNumber) ||
                other.roomNumber == roomNumber) &&
            (identical(other.type, type) || other.type == type) &&
            (identical(other.floor, floor) || other.floor == floor) &&
            (identical(other.buildingId, buildingId) ||
                other.buildingId == buildingId) &&
            (identical(other.buildingName, buildingName) ||
                other.buildingName == buildingName) &&
            (identical(other.maxCapacity, maxCapacity) ||
                other.maxCapacity == maxCapacity) &&
            (identical(other.area, area) || other.area == area) &&
            (identical(other.maxParallelLessons, maxParallelLessons) ||
                other.maxParallelLessons == maxParallelLessons) &&
            (identical(other.maxOccupancyPercent, maxOccupancyPercent) ||
                other.maxOccupancyPercent == maxOccupancyPercent) &&
            (identical(other.areaPerPerson, areaPerPerson) ||
                other.areaPerPerson == areaPerPerson) &&
            (identical(other.isLoadTracked, isLoadTracked) ||
                other.isLoadTracked == isLoadTracked) &&
            (identical(other.isActive, isActive) ||
                other.isActive == isActive) &&
            (identical(other.deactivateReason, deactivateReason) ||
                other.deactivateReason == deactivateReason) &&
            (identical(other.deactivateAt, deactivateAt) ||
                other.deactivateAt == deactivateAt) &&
            (identical(other.deactivateBy, deactivateBy) ||
                other.deactivateBy == deactivateBy) &&
            const DeepCollectionEquality().equals(
              other._photoUrls,
              _photoUrls,
            ) &&
            (identical(other.floorPlanUrl, floorPlanUrl) ||
                other.floorPlanUrl == floorPlanUrl) &&
            (identical(other.note, note) || other.note == note) &&
            (identical(other.archivedAt, archivedAt) ||
                other.archivedAt == archivedAt) &&
            (identical(other.archivedReason, archivedReason) ||
                other.archivedReason == archivedReason) &&
            (identical(other.updatedBy, updatedBy) ||
                other.updatedBy == updatedBy) &&
            (identical(other.archivedBy, archivedBy) ||
                other.archivedBy == archivedBy) &&
            (identical(other.archivedByName, archivedByName) ||
                other.archivedByName == archivedByName));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hashAll([
    runtimeType,
    id,
    name,
    description,
    roomNumber,
    type,
    floor,
    buildingId,
    buildingName,
    maxCapacity,
    area,
    maxParallelLessons,
    maxOccupancyPercent,
    areaPerPerson,
    isLoadTracked,
    isActive,
    deactivateReason,
    deactivateAt,
    deactivateBy,
    const DeepCollectionEquality().hash(_photoUrls),
    floorPlanUrl,
    note,
    archivedAt,
    archivedReason,
    updatedBy,
    archivedBy,
    archivedByName,
  ]);

  /// Create a copy of Room
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$RoomImplCopyWith<_$RoomImpl> get copyWith =>
      __$$RoomImplCopyWithImpl<_$RoomImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$RoomImplToJson(this);
  }
}

abstract class _Room implements Room {
  const factory _Room({
    required final String id,
    required final String name,
    final String? description,
    final String? roomNumber,
    @RoomTypeConverter() required final RoomType type,
    final int? floor,
    required final String buildingId,
    final String? buildingName,
    final int maxCapacity,
    final double? area,
    final int maxParallelLessons,
    final int maxOccupancyPercent,
    final double? areaPerPerson,
    final bool isLoadTracked,
    final bool isActive,
    final String? deactivateReason,
    final DateTime? deactivateAt,
    final String? deactivateBy,
    final List<String> photoUrls,
    final String? floorPlanUrl,
    final String? note,
    final DateTime? archivedAt,
    final String? archivedReason,
    final String? updatedBy,
    final String? archivedBy,
    final String? archivedByName,
  }) = _$RoomImpl;

  factory _Room.fromJson(Map<String, dynamic> json) = _$RoomImpl.fromJson;

  @override
  String get id;
  @override
  String get name;
  @override
  String? get description;
  @override
  String? get roomNumber;
  @override
  @RoomTypeConverter()
  RoomType get type;
  @override
  int? get floor;
  @override
  String get buildingId;
  @override
  String? get buildingName;
  @override
  int get maxCapacity;
  @override
  double? get area;
  @override
  int get maxParallelLessons;
  @override
  int get maxOccupancyPercent;
  @override
  double? get areaPerPerson;
  @override
  bool get isLoadTracked;
  @override
  bool get isActive;
  @override
  String? get deactivateReason;
  @override
  DateTime? get deactivateAt;
  @override
  String? get deactivateBy;
  @override
  List<String> get photoUrls;
  @override
  String? get floorPlanUrl;
  @override
  String? get note;
  @override
  DateTime? get archivedAt;
  @override
  String? get archivedReason;
  @override
  String? get updatedBy;
  @override
  String? get archivedBy;
  @override
  String? get archivedByName;

  /// Create a copy of Room
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$RoomImplCopyWith<_$RoomImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
