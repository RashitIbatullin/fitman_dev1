// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'trainer_load_report.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

TrainerLoadRow _$TrainerLoadRowFromJson(Map<String, dynamic> json) {
  return _TrainerLoadRow.fromJson(json);
}

/// @nodoc
mixin _$TrainerLoadRow {
  String get trainerId => throw _privateConstructorUsedError;
  String get trainerName => throw _privateConstructorUsedError;
  bool get archived => throw _privateConstructorUsedError;
  int get completedLessons => throw _privateConstructorUsedError;
  int get completedMinutes => throw _privateConstructorUsedError;
  int get plannedLessons => throw _privateConstructorUsedError;
  int get cancelledLessons => throw _privateConstructorUsedError;
  int get individualLessons => throw _privateConstructorUsedError;
  int get groupLessons => throw _privateConstructorUsedError;
  int get clientsStart => throw _privateConstructorUsedError;
  int get clientsEnd => throw _privateConstructorUsedError;
  int get activeClients => throw _privateConstructorUsedError;
  double get serviceRevenue => throw _privateConstructorUsedError;
  double get clubCardRevenue => throw _privateConstructorUsedError;
  double get totalRevenue => throw _privateConstructorUsedError;
  double get avgRevenuePerClient => throw _privateConstructorUsedError;

  /// Serializes this TrainerLoadRow to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of TrainerLoadRow
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $TrainerLoadRowCopyWith<TrainerLoadRow> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $TrainerLoadRowCopyWith<$Res> {
  factory $TrainerLoadRowCopyWith(
    TrainerLoadRow value,
    $Res Function(TrainerLoadRow) then,
  ) = _$TrainerLoadRowCopyWithImpl<$Res, TrainerLoadRow>;
  @useResult
  $Res call({
    String trainerId,
    String trainerName,
    bool archived,
    int completedLessons,
    int completedMinutes,
    int plannedLessons,
    int cancelledLessons,
    int individualLessons,
    int groupLessons,
    int clientsStart,
    int clientsEnd,
    int activeClients,
    double serviceRevenue,
    double clubCardRevenue,
    double totalRevenue,
    double avgRevenuePerClient,
  });
}

/// @nodoc
class _$TrainerLoadRowCopyWithImpl<$Res, $Val extends TrainerLoadRow>
    implements $TrainerLoadRowCopyWith<$Res> {
  _$TrainerLoadRowCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of TrainerLoadRow
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? trainerId = null,
    Object? trainerName = null,
    Object? archived = null,
    Object? completedLessons = null,
    Object? completedMinutes = null,
    Object? plannedLessons = null,
    Object? cancelledLessons = null,
    Object? individualLessons = null,
    Object? groupLessons = null,
    Object? clientsStart = null,
    Object? clientsEnd = null,
    Object? activeClients = null,
    Object? serviceRevenue = null,
    Object? clubCardRevenue = null,
    Object? totalRevenue = null,
    Object? avgRevenuePerClient = null,
  }) {
    return _then(
      _value.copyWith(
            trainerId: null == trainerId
                ? _value.trainerId
                : trainerId // ignore: cast_nullable_to_non_nullable
                      as String,
            trainerName: null == trainerName
                ? _value.trainerName
                : trainerName // ignore: cast_nullable_to_non_nullable
                      as String,
            archived: null == archived
                ? _value.archived
                : archived // ignore: cast_nullable_to_non_nullable
                      as bool,
            completedLessons: null == completedLessons
                ? _value.completedLessons
                : completedLessons // ignore: cast_nullable_to_non_nullable
                      as int,
            completedMinutes: null == completedMinutes
                ? _value.completedMinutes
                : completedMinutes // ignore: cast_nullable_to_non_nullable
                      as int,
            plannedLessons: null == plannedLessons
                ? _value.plannedLessons
                : plannedLessons // ignore: cast_nullable_to_non_nullable
                      as int,
            cancelledLessons: null == cancelledLessons
                ? _value.cancelledLessons
                : cancelledLessons // ignore: cast_nullable_to_non_nullable
                      as int,
            individualLessons: null == individualLessons
                ? _value.individualLessons
                : individualLessons // ignore: cast_nullable_to_non_nullable
                      as int,
            groupLessons: null == groupLessons
                ? _value.groupLessons
                : groupLessons // ignore: cast_nullable_to_non_nullable
                      as int,
            clientsStart: null == clientsStart
                ? _value.clientsStart
                : clientsStart // ignore: cast_nullable_to_non_nullable
                      as int,
            clientsEnd: null == clientsEnd
                ? _value.clientsEnd
                : clientsEnd // ignore: cast_nullable_to_non_nullable
                      as int,
            activeClients: null == activeClients
                ? _value.activeClients
                : activeClients // ignore: cast_nullable_to_non_nullable
                      as int,
            serviceRevenue: null == serviceRevenue
                ? _value.serviceRevenue
                : serviceRevenue // ignore: cast_nullable_to_non_nullable
                      as double,
            clubCardRevenue: null == clubCardRevenue
                ? _value.clubCardRevenue
                : clubCardRevenue // ignore: cast_nullable_to_non_nullable
                      as double,
            totalRevenue: null == totalRevenue
                ? _value.totalRevenue
                : totalRevenue // ignore: cast_nullable_to_non_nullable
                      as double,
            avgRevenuePerClient: null == avgRevenuePerClient
                ? _value.avgRevenuePerClient
                : avgRevenuePerClient // ignore: cast_nullable_to_non_nullable
                      as double,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$TrainerLoadRowImplCopyWith<$Res>
    implements $TrainerLoadRowCopyWith<$Res> {
  factory _$$TrainerLoadRowImplCopyWith(
    _$TrainerLoadRowImpl value,
    $Res Function(_$TrainerLoadRowImpl) then,
  ) = __$$TrainerLoadRowImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String trainerId,
    String trainerName,
    bool archived,
    int completedLessons,
    int completedMinutes,
    int plannedLessons,
    int cancelledLessons,
    int individualLessons,
    int groupLessons,
    int clientsStart,
    int clientsEnd,
    int activeClients,
    double serviceRevenue,
    double clubCardRevenue,
    double totalRevenue,
    double avgRevenuePerClient,
  });
}

/// @nodoc
class __$$TrainerLoadRowImplCopyWithImpl<$Res>
    extends _$TrainerLoadRowCopyWithImpl<$Res, _$TrainerLoadRowImpl>
    implements _$$TrainerLoadRowImplCopyWith<$Res> {
  __$$TrainerLoadRowImplCopyWithImpl(
    _$TrainerLoadRowImpl _value,
    $Res Function(_$TrainerLoadRowImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of TrainerLoadRow
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? trainerId = null,
    Object? trainerName = null,
    Object? archived = null,
    Object? completedLessons = null,
    Object? completedMinutes = null,
    Object? plannedLessons = null,
    Object? cancelledLessons = null,
    Object? individualLessons = null,
    Object? groupLessons = null,
    Object? clientsStart = null,
    Object? clientsEnd = null,
    Object? activeClients = null,
    Object? serviceRevenue = null,
    Object? clubCardRevenue = null,
    Object? totalRevenue = null,
    Object? avgRevenuePerClient = null,
  }) {
    return _then(
      _$TrainerLoadRowImpl(
        trainerId: null == trainerId
            ? _value.trainerId
            : trainerId // ignore: cast_nullable_to_non_nullable
                  as String,
        trainerName: null == trainerName
            ? _value.trainerName
            : trainerName // ignore: cast_nullable_to_non_nullable
                  as String,
        archived: null == archived
            ? _value.archived
            : archived // ignore: cast_nullable_to_non_nullable
                  as bool,
        completedLessons: null == completedLessons
            ? _value.completedLessons
            : completedLessons // ignore: cast_nullable_to_non_nullable
                  as int,
        completedMinutes: null == completedMinutes
            ? _value.completedMinutes
            : completedMinutes // ignore: cast_nullable_to_non_nullable
                  as int,
        plannedLessons: null == plannedLessons
            ? _value.plannedLessons
            : plannedLessons // ignore: cast_nullable_to_non_nullable
                  as int,
        cancelledLessons: null == cancelledLessons
            ? _value.cancelledLessons
            : cancelledLessons // ignore: cast_nullable_to_non_nullable
                  as int,
        individualLessons: null == individualLessons
            ? _value.individualLessons
            : individualLessons // ignore: cast_nullable_to_non_nullable
                  as int,
        groupLessons: null == groupLessons
            ? _value.groupLessons
            : groupLessons // ignore: cast_nullable_to_non_nullable
                  as int,
        clientsStart: null == clientsStart
            ? _value.clientsStart
            : clientsStart // ignore: cast_nullable_to_non_nullable
                  as int,
        clientsEnd: null == clientsEnd
            ? _value.clientsEnd
            : clientsEnd // ignore: cast_nullable_to_non_nullable
                  as int,
        activeClients: null == activeClients
            ? _value.activeClients
            : activeClients // ignore: cast_nullable_to_non_nullable
                  as int,
        serviceRevenue: null == serviceRevenue
            ? _value.serviceRevenue
            : serviceRevenue // ignore: cast_nullable_to_non_nullable
                  as double,
        clubCardRevenue: null == clubCardRevenue
            ? _value.clubCardRevenue
            : clubCardRevenue // ignore: cast_nullable_to_non_nullable
                  as double,
        totalRevenue: null == totalRevenue
            ? _value.totalRevenue
            : totalRevenue // ignore: cast_nullable_to_non_nullable
                  as double,
        avgRevenuePerClient: null == avgRevenuePerClient
            ? _value.avgRevenuePerClient
            : avgRevenuePerClient // ignore: cast_nullable_to_non_nullable
                  as double,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$TrainerLoadRowImpl extends _TrainerLoadRow {
  const _$TrainerLoadRowImpl({
    required this.trainerId,
    required this.trainerName,
    this.archived = false,
    this.completedLessons = 0,
    this.completedMinutes = 0,
    this.plannedLessons = 0,
    this.cancelledLessons = 0,
    this.individualLessons = 0,
    this.groupLessons = 0,
    this.clientsStart = 0,
    this.clientsEnd = 0,
    this.activeClients = 0,
    this.serviceRevenue = 0.0,
    this.clubCardRevenue = 0.0,
    this.totalRevenue = 0.0,
    this.avgRevenuePerClient = 0.0,
  }) : super._();

  factory _$TrainerLoadRowImpl.fromJson(Map<String, dynamic> json) =>
      _$$TrainerLoadRowImplFromJson(json);

  @override
  final String trainerId;
  @override
  final String trainerName;
  @override
  @JsonKey()
  final bool archived;
  @override
  @JsonKey()
  final int completedLessons;
  @override
  @JsonKey()
  final int completedMinutes;
  @override
  @JsonKey()
  final int plannedLessons;
  @override
  @JsonKey()
  final int cancelledLessons;
  @override
  @JsonKey()
  final int individualLessons;
  @override
  @JsonKey()
  final int groupLessons;
  @override
  @JsonKey()
  final int clientsStart;
  @override
  @JsonKey()
  final int clientsEnd;
  @override
  @JsonKey()
  final int activeClients;
  @override
  @JsonKey()
  final double serviceRevenue;
  @override
  @JsonKey()
  final double clubCardRevenue;
  @override
  @JsonKey()
  final double totalRevenue;
  @override
  @JsonKey()
  final double avgRevenuePerClient;

  @override
  String toString() {
    return 'TrainerLoadRow(trainerId: $trainerId, trainerName: $trainerName, archived: $archived, completedLessons: $completedLessons, completedMinutes: $completedMinutes, plannedLessons: $plannedLessons, cancelledLessons: $cancelledLessons, individualLessons: $individualLessons, groupLessons: $groupLessons, clientsStart: $clientsStart, clientsEnd: $clientsEnd, activeClients: $activeClients, serviceRevenue: $serviceRevenue, clubCardRevenue: $clubCardRevenue, totalRevenue: $totalRevenue, avgRevenuePerClient: $avgRevenuePerClient)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$TrainerLoadRowImpl &&
            (identical(other.trainerId, trainerId) ||
                other.trainerId == trainerId) &&
            (identical(other.trainerName, trainerName) ||
                other.trainerName == trainerName) &&
            (identical(other.archived, archived) ||
                other.archived == archived) &&
            (identical(other.completedLessons, completedLessons) ||
                other.completedLessons == completedLessons) &&
            (identical(other.completedMinutes, completedMinutes) ||
                other.completedMinutes == completedMinutes) &&
            (identical(other.plannedLessons, plannedLessons) ||
                other.plannedLessons == plannedLessons) &&
            (identical(other.cancelledLessons, cancelledLessons) ||
                other.cancelledLessons == cancelledLessons) &&
            (identical(other.individualLessons, individualLessons) ||
                other.individualLessons == individualLessons) &&
            (identical(other.groupLessons, groupLessons) ||
                other.groupLessons == groupLessons) &&
            (identical(other.clientsStart, clientsStart) ||
                other.clientsStart == clientsStart) &&
            (identical(other.clientsEnd, clientsEnd) ||
                other.clientsEnd == clientsEnd) &&
            (identical(other.activeClients, activeClients) ||
                other.activeClients == activeClients) &&
            (identical(other.serviceRevenue, serviceRevenue) ||
                other.serviceRevenue == serviceRevenue) &&
            (identical(other.clubCardRevenue, clubCardRevenue) ||
                other.clubCardRevenue == clubCardRevenue) &&
            (identical(other.totalRevenue, totalRevenue) ||
                other.totalRevenue == totalRevenue) &&
            (identical(other.avgRevenuePerClient, avgRevenuePerClient) ||
                other.avgRevenuePerClient == avgRevenuePerClient));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    trainerId,
    trainerName,
    archived,
    completedLessons,
    completedMinutes,
    plannedLessons,
    cancelledLessons,
    individualLessons,
    groupLessons,
    clientsStart,
    clientsEnd,
    activeClients,
    serviceRevenue,
    clubCardRevenue,
    totalRevenue,
    avgRevenuePerClient,
  );

  /// Create a copy of TrainerLoadRow
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$TrainerLoadRowImplCopyWith<_$TrainerLoadRowImpl> get copyWith =>
      __$$TrainerLoadRowImplCopyWithImpl<_$TrainerLoadRowImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$TrainerLoadRowImplToJson(this);
  }
}

abstract class _TrainerLoadRow extends TrainerLoadRow {
  const factory _TrainerLoadRow({
    required final String trainerId,
    required final String trainerName,
    final bool archived,
    final int completedLessons,
    final int completedMinutes,
    final int plannedLessons,
    final int cancelledLessons,
    final int individualLessons,
    final int groupLessons,
    final int clientsStart,
    final int clientsEnd,
    final int activeClients,
    final double serviceRevenue,
    final double clubCardRevenue,
    final double totalRevenue,
    final double avgRevenuePerClient,
  }) = _$TrainerLoadRowImpl;
  const _TrainerLoadRow._() : super._();

  factory _TrainerLoadRow.fromJson(Map<String, dynamic> json) =
      _$TrainerLoadRowImpl.fromJson;

  @override
  String get trainerId;
  @override
  String get trainerName;
  @override
  bool get archived;
  @override
  int get completedLessons;
  @override
  int get completedMinutes;
  @override
  int get plannedLessons;
  @override
  int get cancelledLessons;
  @override
  int get individualLessons;
  @override
  int get groupLessons;
  @override
  int get clientsStart;
  @override
  int get clientsEnd;
  @override
  int get activeClients;
  @override
  double get serviceRevenue;
  @override
  double get clubCardRevenue;
  @override
  double get totalRevenue;
  @override
  double get avgRevenuePerClient;

  /// Create a copy of TrainerLoadRow
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$TrainerLoadRowImplCopyWith<_$TrainerLoadRowImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

TrainerLoadTotals _$TrainerLoadTotalsFromJson(Map<String, dynamic> json) {
  return _TrainerLoadTotals.fromJson(json);
}

/// @nodoc
mixin _$TrainerLoadTotals {
  int get trainers => throw _privateConstructorUsedError;
  int get completedLessons => throw _privateConstructorUsedError;
  int get completedMinutes => throw _privateConstructorUsedError;
  int get plannedLessons => throw _privateConstructorUsedError;
  int get cancelledLessons => throw _privateConstructorUsedError;
  int get individualLessons => throw _privateConstructorUsedError;
  int get groupLessons => throw _privateConstructorUsedError;
  int get clientsStart => throw _privateConstructorUsedError;
  int get clientsEnd => throw _privateConstructorUsedError;
  int get activeClients => throw _privateConstructorUsedError;
  double get serviceRevenue => throw _privateConstructorUsedError;
  double get clubCardRevenue => throw _privateConstructorUsedError;
  double get totalRevenue => throw _privateConstructorUsedError;
  double get avgRevenuePerClient => throw _privateConstructorUsedError;

  /// Serializes this TrainerLoadTotals to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of TrainerLoadTotals
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $TrainerLoadTotalsCopyWith<TrainerLoadTotals> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $TrainerLoadTotalsCopyWith<$Res> {
  factory $TrainerLoadTotalsCopyWith(
    TrainerLoadTotals value,
    $Res Function(TrainerLoadTotals) then,
  ) = _$TrainerLoadTotalsCopyWithImpl<$Res, TrainerLoadTotals>;
  @useResult
  $Res call({
    int trainers,
    int completedLessons,
    int completedMinutes,
    int plannedLessons,
    int cancelledLessons,
    int individualLessons,
    int groupLessons,
    int clientsStart,
    int clientsEnd,
    int activeClients,
    double serviceRevenue,
    double clubCardRevenue,
    double totalRevenue,
    double avgRevenuePerClient,
  });
}

/// @nodoc
class _$TrainerLoadTotalsCopyWithImpl<$Res, $Val extends TrainerLoadTotals>
    implements $TrainerLoadTotalsCopyWith<$Res> {
  _$TrainerLoadTotalsCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of TrainerLoadTotals
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? trainers = null,
    Object? completedLessons = null,
    Object? completedMinutes = null,
    Object? plannedLessons = null,
    Object? cancelledLessons = null,
    Object? individualLessons = null,
    Object? groupLessons = null,
    Object? clientsStart = null,
    Object? clientsEnd = null,
    Object? activeClients = null,
    Object? serviceRevenue = null,
    Object? clubCardRevenue = null,
    Object? totalRevenue = null,
    Object? avgRevenuePerClient = null,
  }) {
    return _then(
      _value.copyWith(
            trainers: null == trainers
                ? _value.trainers
                : trainers // ignore: cast_nullable_to_non_nullable
                      as int,
            completedLessons: null == completedLessons
                ? _value.completedLessons
                : completedLessons // ignore: cast_nullable_to_non_nullable
                      as int,
            completedMinutes: null == completedMinutes
                ? _value.completedMinutes
                : completedMinutes // ignore: cast_nullable_to_non_nullable
                      as int,
            plannedLessons: null == plannedLessons
                ? _value.plannedLessons
                : plannedLessons // ignore: cast_nullable_to_non_nullable
                      as int,
            cancelledLessons: null == cancelledLessons
                ? _value.cancelledLessons
                : cancelledLessons // ignore: cast_nullable_to_non_nullable
                      as int,
            individualLessons: null == individualLessons
                ? _value.individualLessons
                : individualLessons // ignore: cast_nullable_to_non_nullable
                      as int,
            groupLessons: null == groupLessons
                ? _value.groupLessons
                : groupLessons // ignore: cast_nullable_to_non_nullable
                      as int,
            clientsStart: null == clientsStart
                ? _value.clientsStart
                : clientsStart // ignore: cast_nullable_to_non_nullable
                      as int,
            clientsEnd: null == clientsEnd
                ? _value.clientsEnd
                : clientsEnd // ignore: cast_nullable_to_non_nullable
                      as int,
            activeClients: null == activeClients
                ? _value.activeClients
                : activeClients // ignore: cast_nullable_to_non_nullable
                      as int,
            serviceRevenue: null == serviceRevenue
                ? _value.serviceRevenue
                : serviceRevenue // ignore: cast_nullable_to_non_nullable
                      as double,
            clubCardRevenue: null == clubCardRevenue
                ? _value.clubCardRevenue
                : clubCardRevenue // ignore: cast_nullable_to_non_nullable
                      as double,
            totalRevenue: null == totalRevenue
                ? _value.totalRevenue
                : totalRevenue // ignore: cast_nullable_to_non_nullable
                      as double,
            avgRevenuePerClient: null == avgRevenuePerClient
                ? _value.avgRevenuePerClient
                : avgRevenuePerClient // ignore: cast_nullable_to_non_nullable
                      as double,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$TrainerLoadTotalsImplCopyWith<$Res>
    implements $TrainerLoadTotalsCopyWith<$Res> {
  factory _$$TrainerLoadTotalsImplCopyWith(
    _$TrainerLoadTotalsImpl value,
    $Res Function(_$TrainerLoadTotalsImpl) then,
  ) = __$$TrainerLoadTotalsImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    int trainers,
    int completedLessons,
    int completedMinutes,
    int plannedLessons,
    int cancelledLessons,
    int individualLessons,
    int groupLessons,
    int clientsStart,
    int clientsEnd,
    int activeClients,
    double serviceRevenue,
    double clubCardRevenue,
    double totalRevenue,
    double avgRevenuePerClient,
  });
}

/// @nodoc
class __$$TrainerLoadTotalsImplCopyWithImpl<$Res>
    extends _$TrainerLoadTotalsCopyWithImpl<$Res, _$TrainerLoadTotalsImpl>
    implements _$$TrainerLoadTotalsImplCopyWith<$Res> {
  __$$TrainerLoadTotalsImplCopyWithImpl(
    _$TrainerLoadTotalsImpl _value,
    $Res Function(_$TrainerLoadTotalsImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of TrainerLoadTotals
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? trainers = null,
    Object? completedLessons = null,
    Object? completedMinutes = null,
    Object? plannedLessons = null,
    Object? cancelledLessons = null,
    Object? individualLessons = null,
    Object? groupLessons = null,
    Object? clientsStart = null,
    Object? clientsEnd = null,
    Object? activeClients = null,
    Object? serviceRevenue = null,
    Object? clubCardRevenue = null,
    Object? totalRevenue = null,
    Object? avgRevenuePerClient = null,
  }) {
    return _then(
      _$TrainerLoadTotalsImpl(
        trainers: null == trainers
            ? _value.trainers
            : trainers // ignore: cast_nullable_to_non_nullable
                  as int,
        completedLessons: null == completedLessons
            ? _value.completedLessons
            : completedLessons // ignore: cast_nullable_to_non_nullable
                  as int,
        completedMinutes: null == completedMinutes
            ? _value.completedMinutes
            : completedMinutes // ignore: cast_nullable_to_non_nullable
                  as int,
        plannedLessons: null == plannedLessons
            ? _value.plannedLessons
            : plannedLessons // ignore: cast_nullable_to_non_nullable
                  as int,
        cancelledLessons: null == cancelledLessons
            ? _value.cancelledLessons
            : cancelledLessons // ignore: cast_nullable_to_non_nullable
                  as int,
        individualLessons: null == individualLessons
            ? _value.individualLessons
            : individualLessons // ignore: cast_nullable_to_non_nullable
                  as int,
        groupLessons: null == groupLessons
            ? _value.groupLessons
            : groupLessons // ignore: cast_nullable_to_non_nullable
                  as int,
        clientsStart: null == clientsStart
            ? _value.clientsStart
            : clientsStart // ignore: cast_nullable_to_non_nullable
                  as int,
        clientsEnd: null == clientsEnd
            ? _value.clientsEnd
            : clientsEnd // ignore: cast_nullable_to_non_nullable
                  as int,
        activeClients: null == activeClients
            ? _value.activeClients
            : activeClients // ignore: cast_nullable_to_non_nullable
                  as int,
        serviceRevenue: null == serviceRevenue
            ? _value.serviceRevenue
            : serviceRevenue // ignore: cast_nullable_to_non_nullable
                  as double,
        clubCardRevenue: null == clubCardRevenue
            ? _value.clubCardRevenue
            : clubCardRevenue // ignore: cast_nullable_to_non_nullable
                  as double,
        totalRevenue: null == totalRevenue
            ? _value.totalRevenue
            : totalRevenue // ignore: cast_nullable_to_non_nullable
                  as double,
        avgRevenuePerClient: null == avgRevenuePerClient
            ? _value.avgRevenuePerClient
            : avgRevenuePerClient // ignore: cast_nullable_to_non_nullable
                  as double,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$TrainerLoadTotalsImpl implements _TrainerLoadTotals {
  const _$TrainerLoadTotalsImpl({
    this.trainers = 0,
    this.completedLessons = 0,
    this.completedMinutes = 0,
    this.plannedLessons = 0,
    this.cancelledLessons = 0,
    this.individualLessons = 0,
    this.groupLessons = 0,
    this.clientsStart = 0,
    this.clientsEnd = 0,
    this.activeClients = 0,
    this.serviceRevenue = 0.0,
    this.clubCardRevenue = 0.0,
    this.totalRevenue = 0.0,
    this.avgRevenuePerClient = 0.0,
  });

  factory _$TrainerLoadTotalsImpl.fromJson(Map<String, dynamic> json) =>
      _$$TrainerLoadTotalsImplFromJson(json);

  @override
  @JsonKey()
  final int trainers;
  @override
  @JsonKey()
  final int completedLessons;
  @override
  @JsonKey()
  final int completedMinutes;
  @override
  @JsonKey()
  final int plannedLessons;
  @override
  @JsonKey()
  final int cancelledLessons;
  @override
  @JsonKey()
  final int individualLessons;
  @override
  @JsonKey()
  final int groupLessons;
  @override
  @JsonKey()
  final int clientsStart;
  @override
  @JsonKey()
  final int clientsEnd;
  @override
  @JsonKey()
  final int activeClients;
  @override
  @JsonKey()
  final double serviceRevenue;
  @override
  @JsonKey()
  final double clubCardRevenue;
  @override
  @JsonKey()
  final double totalRevenue;
  @override
  @JsonKey()
  final double avgRevenuePerClient;

  @override
  String toString() {
    return 'TrainerLoadTotals(trainers: $trainers, completedLessons: $completedLessons, completedMinutes: $completedMinutes, plannedLessons: $plannedLessons, cancelledLessons: $cancelledLessons, individualLessons: $individualLessons, groupLessons: $groupLessons, clientsStart: $clientsStart, clientsEnd: $clientsEnd, activeClients: $activeClients, serviceRevenue: $serviceRevenue, clubCardRevenue: $clubCardRevenue, totalRevenue: $totalRevenue, avgRevenuePerClient: $avgRevenuePerClient)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$TrainerLoadTotalsImpl &&
            (identical(other.trainers, trainers) ||
                other.trainers == trainers) &&
            (identical(other.completedLessons, completedLessons) ||
                other.completedLessons == completedLessons) &&
            (identical(other.completedMinutes, completedMinutes) ||
                other.completedMinutes == completedMinutes) &&
            (identical(other.plannedLessons, plannedLessons) ||
                other.plannedLessons == plannedLessons) &&
            (identical(other.cancelledLessons, cancelledLessons) ||
                other.cancelledLessons == cancelledLessons) &&
            (identical(other.individualLessons, individualLessons) ||
                other.individualLessons == individualLessons) &&
            (identical(other.groupLessons, groupLessons) ||
                other.groupLessons == groupLessons) &&
            (identical(other.clientsStart, clientsStart) ||
                other.clientsStart == clientsStart) &&
            (identical(other.clientsEnd, clientsEnd) ||
                other.clientsEnd == clientsEnd) &&
            (identical(other.activeClients, activeClients) ||
                other.activeClients == activeClients) &&
            (identical(other.serviceRevenue, serviceRevenue) ||
                other.serviceRevenue == serviceRevenue) &&
            (identical(other.clubCardRevenue, clubCardRevenue) ||
                other.clubCardRevenue == clubCardRevenue) &&
            (identical(other.totalRevenue, totalRevenue) ||
                other.totalRevenue == totalRevenue) &&
            (identical(other.avgRevenuePerClient, avgRevenuePerClient) ||
                other.avgRevenuePerClient == avgRevenuePerClient));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    trainers,
    completedLessons,
    completedMinutes,
    plannedLessons,
    cancelledLessons,
    individualLessons,
    groupLessons,
    clientsStart,
    clientsEnd,
    activeClients,
    serviceRevenue,
    clubCardRevenue,
    totalRevenue,
    avgRevenuePerClient,
  );

  /// Create a copy of TrainerLoadTotals
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$TrainerLoadTotalsImplCopyWith<_$TrainerLoadTotalsImpl> get copyWith =>
      __$$TrainerLoadTotalsImplCopyWithImpl<_$TrainerLoadTotalsImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$TrainerLoadTotalsImplToJson(this);
  }
}

abstract class _TrainerLoadTotals implements TrainerLoadTotals {
  const factory _TrainerLoadTotals({
    final int trainers,
    final int completedLessons,
    final int completedMinutes,
    final int plannedLessons,
    final int cancelledLessons,
    final int individualLessons,
    final int groupLessons,
    final int clientsStart,
    final int clientsEnd,
    final int activeClients,
    final double serviceRevenue,
    final double clubCardRevenue,
    final double totalRevenue,
    final double avgRevenuePerClient,
  }) = _$TrainerLoadTotalsImpl;

  factory _TrainerLoadTotals.fromJson(Map<String, dynamic> json) =
      _$TrainerLoadTotalsImpl.fromJson;

  @override
  int get trainers;
  @override
  int get completedLessons;
  @override
  int get completedMinutes;
  @override
  int get plannedLessons;
  @override
  int get cancelledLessons;
  @override
  int get individualLessons;
  @override
  int get groupLessons;
  @override
  int get clientsStart;
  @override
  int get clientsEnd;
  @override
  int get activeClients;
  @override
  double get serviceRevenue;
  @override
  double get clubCardRevenue;
  @override
  double get totalRevenue;
  @override
  double get avgRevenuePerClient;

  /// Create a copy of TrainerLoadTotals
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$TrainerLoadTotalsImplCopyWith<_$TrainerLoadTotalsImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

TrainerLoadReport _$TrainerLoadReportFromJson(Map<String, dynamic> json) {
  return _TrainerLoadReport.fromJson(json);
}

/// @nodoc
mixin _$TrainerLoadReport {
  /// Месяц в формате `YYYY-MM`.
  String get month => throw _privateConstructorUsedError;

  /// Первый день месяца включительно (`YYYY-MM-DD`).
  String get periodStart => throw _privateConstructorUsedError;

  /// Последний день месяца включительно (`YYYY-MM-DD`).
  String get periodEnd => throw _privateConstructorUsedError;

  /// Часовой пояс центра, в котором считались границы месяца.
  String get timezone => throw _privateConstructorUsedError;

  /// Когда построен снимок.
  DateTime get generatedAt => throw _privateConstructorUsedError;

  /// Кто построил снимок; `null` — системный фоновый расчёт.
  String? get generatedBy => throw _privateConstructorUsedError;

  /// Текущий месяц ещё не закрыт, данные предварительные.
  bool get isProvisional => throw _privateConstructorUsedError;

  /// Пользователь может пересчитать снимок (`reports.create`).
  bool get canRebuild => throw _privateConstructorUsedError;
  List<TrainerLoadRow> get rows => throw _privateConstructorUsedError;
  TrainerLoadTotals get totals => throw _privateConstructorUsedError;

  /// Serializes this TrainerLoadReport to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of TrainerLoadReport
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $TrainerLoadReportCopyWith<TrainerLoadReport> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $TrainerLoadReportCopyWith<$Res> {
  factory $TrainerLoadReportCopyWith(
    TrainerLoadReport value,
    $Res Function(TrainerLoadReport) then,
  ) = _$TrainerLoadReportCopyWithImpl<$Res, TrainerLoadReport>;
  @useResult
  $Res call({
    String month,
    String periodStart,
    String periodEnd,
    String timezone,
    DateTime generatedAt,
    String? generatedBy,
    bool isProvisional,
    bool canRebuild,
    List<TrainerLoadRow> rows,
    TrainerLoadTotals totals,
  });

  $TrainerLoadTotalsCopyWith<$Res> get totals;
}

/// @nodoc
class _$TrainerLoadReportCopyWithImpl<$Res, $Val extends TrainerLoadReport>
    implements $TrainerLoadReportCopyWith<$Res> {
  _$TrainerLoadReportCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of TrainerLoadReport
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? month = null,
    Object? periodStart = null,
    Object? periodEnd = null,
    Object? timezone = null,
    Object? generatedAt = null,
    Object? generatedBy = freezed,
    Object? isProvisional = null,
    Object? canRebuild = null,
    Object? rows = null,
    Object? totals = null,
  }) {
    return _then(
      _value.copyWith(
            month: null == month
                ? _value.month
                : month // ignore: cast_nullable_to_non_nullable
                      as String,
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
            generatedBy: freezed == generatedBy
                ? _value.generatedBy
                : generatedBy // ignore: cast_nullable_to_non_nullable
                      as String?,
            isProvisional: null == isProvisional
                ? _value.isProvisional
                : isProvisional // ignore: cast_nullable_to_non_nullable
                      as bool,
            canRebuild: null == canRebuild
                ? _value.canRebuild
                : canRebuild // ignore: cast_nullable_to_non_nullable
                      as bool,
            rows: null == rows
                ? _value.rows
                : rows // ignore: cast_nullable_to_non_nullable
                      as List<TrainerLoadRow>,
            totals: null == totals
                ? _value.totals
                : totals // ignore: cast_nullable_to_non_nullable
                      as TrainerLoadTotals,
          )
          as $Val,
    );
  }

  /// Create a copy of TrainerLoadReport
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $TrainerLoadTotalsCopyWith<$Res> get totals {
    return $TrainerLoadTotalsCopyWith<$Res>(_value.totals, (value) {
      return _then(_value.copyWith(totals: value) as $Val);
    });
  }
}

/// @nodoc
abstract class _$$TrainerLoadReportImplCopyWith<$Res>
    implements $TrainerLoadReportCopyWith<$Res> {
  factory _$$TrainerLoadReportImplCopyWith(
    _$TrainerLoadReportImpl value,
    $Res Function(_$TrainerLoadReportImpl) then,
  ) = __$$TrainerLoadReportImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String month,
    String periodStart,
    String periodEnd,
    String timezone,
    DateTime generatedAt,
    String? generatedBy,
    bool isProvisional,
    bool canRebuild,
    List<TrainerLoadRow> rows,
    TrainerLoadTotals totals,
  });

  @override
  $TrainerLoadTotalsCopyWith<$Res> get totals;
}

/// @nodoc
class __$$TrainerLoadReportImplCopyWithImpl<$Res>
    extends _$TrainerLoadReportCopyWithImpl<$Res, _$TrainerLoadReportImpl>
    implements _$$TrainerLoadReportImplCopyWith<$Res> {
  __$$TrainerLoadReportImplCopyWithImpl(
    _$TrainerLoadReportImpl _value,
    $Res Function(_$TrainerLoadReportImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of TrainerLoadReport
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? month = null,
    Object? periodStart = null,
    Object? periodEnd = null,
    Object? timezone = null,
    Object? generatedAt = null,
    Object? generatedBy = freezed,
    Object? isProvisional = null,
    Object? canRebuild = null,
    Object? rows = null,
    Object? totals = null,
  }) {
    return _then(
      _$TrainerLoadReportImpl(
        month: null == month
            ? _value.month
            : month // ignore: cast_nullable_to_non_nullable
                  as String,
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
        generatedBy: freezed == generatedBy
            ? _value.generatedBy
            : generatedBy // ignore: cast_nullable_to_non_nullable
                  as String?,
        isProvisional: null == isProvisional
            ? _value.isProvisional
            : isProvisional // ignore: cast_nullable_to_non_nullable
                  as bool,
        canRebuild: null == canRebuild
            ? _value.canRebuild
            : canRebuild // ignore: cast_nullable_to_non_nullable
                  as bool,
        rows: null == rows
            ? _value._rows
            : rows // ignore: cast_nullable_to_non_nullable
                  as List<TrainerLoadRow>,
        totals: null == totals
            ? _value.totals
            : totals // ignore: cast_nullable_to_non_nullable
                  as TrainerLoadTotals,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$TrainerLoadReportImpl implements _TrainerLoadReport {
  const _$TrainerLoadReportImpl({
    required this.month,
    required this.periodStart,
    required this.periodEnd,
    required this.timezone,
    required this.generatedAt,
    this.generatedBy,
    this.isProvisional = false,
    this.canRebuild = false,
    final List<TrainerLoadRow> rows = const <TrainerLoadRow>[],
    required this.totals,
  }) : _rows = rows;

  factory _$TrainerLoadReportImpl.fromJson(Map<String, dynamic> json) =>
      _$$TrainerLoadReportImplFromJson(json);

  /// Месяц в формате `YYYY-MM`.
  @override
  final String month;

  /// Первый день месяца включительно (`YYYY-MM-DD`).
  @override
  final String periodStart;

  /// Последний день месяца включительно (`YYYY-MM-DD`).
  @override
  final String periodEnd;

  /// Часовой пояс центра, в котором считались границы месяца.
  @override
  final String timezone;

  /// Когда построен снимок.
  @override
  final DateTime generatedAt;

  /// Кто построил снимок; `null` — системный фоновый расчёт.
  @override
  final String? generatedBy;

  /// Текущий месяц ещё не закрыт, данные предварительные.
  @override
  @JsonKey()
  final bool isProvisional;

  /// Пользователь может пересчитать снимок (`reports.create`).
  @override
  @JsonKey()
  final bool canRebuild;
  final List<TrainerLoadRow> _rows;
  @override
  @JsonKey()
  List<TrainerLoadRow> get rows {
    if (_rows is EqualUnmodifiableListView) return _rows;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_rows);
  }

  @override
  final TrainerLoadTotals totals;

  @override
  String toString() {
    return 'TrainerLoadReport(month: $month, periodStart: $periodStart, periodEnd: $periodEnd, timezone: $timezone, generatedAt: $generatedAt, generatedBy: $generatedBy, isProvisional: $isProvisional, canRebuild: $canRebuild, rows: $rows, totals: $totals)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$TrainerLoadReportImpl &&
            (identical(other.month, month) || other.month == month) &&
            (identical(other.periodStart, periodStart) ||
                other.periodStart == periodStart) &&
            (identical(other.periodEnd, periodEnd) ||
                other.periodEnd == periodEnd) &&
            (identical(other.timezone, timezone) ||
                other.timezone == timezone) &&
            (identical(other.generatedAt, generatedAt) ||
                other.generatedAt == generatedAt) &&
            (identical(other.generatedBy, generatedBy) ||
                other.generatedBy == generatedBy) &&
            (identical(other.isProvisional, isProvisional) ||
                other.isProvisional == isProvisional) &&
            (identical(other.canRebuild, canRebuild) ||
                other.canRebuild == canRebuild) &&
            const DeepCollectionEquality().equals(other._rows, _rows) &&
            (identical(other.totals, totals) || other.totals == totals));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    month,
    periodStart,
    periodEnd,
    timezone,
    generatedAt,
    generatedBy,
    isProvisional,
    canRebuild,
    const DeepCollectionEquality().hash(_rows),
    totals,
  );

  /// Create a copy of TrainerLoadReport
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$TrainerLoadReportImplCopyWith<_$TrainerLoadReportImpl> get copyWith =>
      __$$TrainerLoadReportImplCopyWithImpl<_$TrainerLoadReportImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$TrainerLoadReportImplToJson(this);
  }
}

abstract class _TrainerLoadReport implements TrainerLoadReport {
  const factory _TrainerLoadReport({
    required final String month,
    required final String periodStart,
    required final String periodEnd,
    required final String timezone,
    required final DateTime generatedAt,
    final String? generatedBy,
    final bool isProvisional,
    final bool canRebuild,
    final List<TrainerLoadRow> rows,
    required final TrainerLoadTotals totals,
  }) = _$TrainerLoadReportImpl;

  factory _TrainerLoadReport.fromJson(Map<String, dynamic> json) =
      _$TrainerLoadReportImpl.fromJson;

  /// Месяц в формате `YYYY-MM`.
  @override
  String get month;

  /// Первый день месяца включительно (`YYYY-MM-DD`).
  @override
  String get periodStart;

  /// Последний день месяца включительно (`YYYY-MM-DD`).
  @override
  String get periodEnd;

  /// Часовой пояс центра, в котором считались границы месяца.
  @override
  String get timezone;

  /// Когда построен снимок.
  @override
  DateTime get generatedAt;

  /// Кто построил снимок; `null` — системный фоновый расчёт.
  @override
  String? get generatedBy;

  /// Текущий месяц ещё не закрыт, данные предварительные.
  @override
  bool get isProvisional;

  /// Пользователь может пересчитать снимок (`reports.create`).
  @override
  bool get canRebuild;
  @override
  List<TrainerLoadRow> get rows;
  @override
  TrainerLoadTotals get totals;

  /// Create a copy of TrainerLoadReport
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$TrainerLoadReportImplCopyWith<_$TrainerLoadReportImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
