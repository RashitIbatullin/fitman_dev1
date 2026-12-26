// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'schedule_item.model.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

ScheduleItem _$ScheduleItemFromJson(Map<String, dynamic> json) {
  return _ScheduleItem.fromJson(json);
}

/// @nodoc
mixin _$ScheduleItem {
  String get id => throw _privateConstructorUsedError;
  String get trainingPlanName => throw _privateConstructorUsedError;
  int get caloriesOut => throw _privateConstructorUsedError;
  DateTime get startTime => throw _privateConstructorUsedError;
  DateTime get endTime => throw _privateConstructorUsedError;
  String get status => throw _privateConstructorUsedError;
  String get trainerName => throw _privateConstructorUsedError;
  int get format => throw _privateConstructorUsedError;
  String get formatTitle => throw _privateConstructorUsedError;
  String get statusTitle => throw _privateConstructorUsedError;
  String? get roomName => throw _privateConstructorUsedError;
  String? get zoneName => throw _privateConstructorUsedError;
  String? get groupName => throw _privateConstructorUsedError;
  String? get instructorName => throw _privateConstructorUsedError;
  String? get clientName => throw _privateConstructorUsedError;
  List<String> get participantNames => throw _privateConstructorUsedError;
  int get participantsCount => throw _privateConstructorUsedError;
  bool get isDraft => throw _privateConstructorUsedError;
  String? get cancelReasonTitle => throw _privateConstructorUsedError;
  DateTime? get rescheduledFrom => throw _privateConstructorUsedError;
  String? get rescheduleReason => throw _privateConstructorUsedError;
  String? get rescheduleReasonTitle => throw _privateConstructorUsedError;

  /// Serializes this ScheduleItem to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of ScheduleItem
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $ScheduleItemCopyWith<ScheduleItem> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $ScheduleItemCopyWith<$Res> {
  factory $ScheduleItemCopyWith(
    ScheduleItem value,
    $Res Function(ScheduleItem) then,
  ) = _$ScheduleItemCopyWithImpl<$Res, ScheduleItem>;
  @useResult
  $Res call({
    String id,
    String trainingPlanName,
    int caloriesOut,
    DateTime startTime,
    DateTime endTime,
    String status,
    String trainerName,
    int format,
    String formatTitle,
    String statusTitle,
    String? roomName,
    String? zoneName,
    String? groupName,
    String? instructorName,
    String? clientName,
    List<String> participantNames,
    int participantsCount,
    bool isDraft,
    String? cancelReasonTitle,
    DateTime? rescheduledFrom,
    String? rescheduleReason,
    String? rescheduleReasonTitle,
  });
}

/// @nodoc
class _$ScheduleItemCopyWithImpl<$Res, $Val extends ScheduleItem>
    implements $ScheduleItemCopyWith<$Res> {
  _$ScheduleItemCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of ScheduleItem
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? trainingPlanName = null,
    Object? caloriesOut = null,
    Object? startTime = null,
    Object? endTime = null,
    Object? status = null,
    Object? trainerName = null,
    Object? format = null,
    Object? formatTitle = null,
    Object? statusTitle = null,
    Object? roomName = freezed,
    Object? zoneName = freezed,
    Object? groupName = freezed,
    Object? instructorName = freezed,
    Object? clientName = freezed,
    Object? participantNames = null,
    Object? participantsCount = null,
    Object? isDraft = null,
    Object? cancelReasonTitle = freezed,
    Object? rescheduledFrom = freezed,
    Object? rescheduleReason = freezed,
    Object? rescheduleReasonTitle = freezed,
  }) {
    return _then(
      _value.copyWith(
            id: null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                      as String,
            trainingPlanName: null == trainingPlanName
                ? _value.trainingPlanName
                : trainingPlanName // ignore: cast_nullable_to_non_nullable
                      as String,
            caloriesOut: null == caloriesOut
                ? _value.caloriesOut
                : caloriesOut // ignore: cast_nullable_to_non_nullable
                      as int,
            startTime: null == startTime
                ? _value.startTime
                : startTime // ignore: cast_nullable_to_non_nullable
                      as DateTime,
            endTime: null == endTime
                ? _value.endTime
                : endTime // ignore: cast_nullable_to_non_nullable
                      as DateTime,
            status: null == status
                ? _value.status
                : status // ignore: cast_nullable_to_non_nullable
                      as String,
            trainerName: null == trainerName
                ? _value.trainerName
                : trainerName // ignore: cast_nullable_to_non_nullable
                      as String,
            format: null == format
                ? _value.format
                : format // ignore: cast_nullable_to_non_nullable
                      as int,
            formatTitle: null == formatTitle
                ? _value.formatTitle
                : formatTitle // ignore: cast_nullable_to_non_nullable
                      as String,
            statusTitle: null == statusTitle
                ? _value.statusTitle
                : statusTitle // ignore: cast_nullable_to_non_nullable
                      as String,
            roomName: freezed == roomName
                ? _value.roomName
                : roomName // ignore: cast_nullable_to_non_nullable
                      as String?,
            zoneName: freezed == zoneName
                ? _value.zoneName
                : zoneName // ignore: cast_nullable_to_non_nullable
                      as String?,
            groupName: freezed == groupName
                ? _value.groupName
                : groupName // ignore: cast_nullable_to_non_nullable
                      as String?,
            instructorName: freezed == instructorName
                ? _value.instructorName
                : instructorName // ignore: cast_nullable_to_non_nullable
                      as String?,
            clientName: freezed == clientName
                ? _value.clientName
                : clientName // ignore: cast_nullable_to_non_nullable
                      as String?,
            participantNames: null == participantNames
                ? _value.participantNames
                : participantNames // ignore: cast_nullable_to_non_nullable
                      as List<String>,
            participantsCount: null == participantsCount
                ? _value.participantsCount
                : participantsCount // ignore: cast_nullable_to_non_nullable
                      as int,
            isDraft: null == isDraft
                ? _value.isDraft
                : isDraft // ignore: cast_nullable_to_non_nullable
                      as bool,
            cancelReasonTitle: freezed == cancelReasonTitle
                ? _value.cancelReasonTitle
                : cancelReasonTitle // ignore: cast_nullable_to_non_nullable
                      as String?,
            rescheduledFrom: freezed == rescheduledFrom
                ? _value.rescheduledFrom
                : rescheduledFrom // ignore: cast_nullable_to_non_nullable
                      as DateTime?,
            rescheduleReason: freezed == rescheduleReason
                ? _value.rescheduleReason
                : rescheduleReason // ignore: cast_nullable_to_non_nullable
                      as String?,
            rescheduleReasonTitle: freezed == rescheduleReasonTitle
                ? _value.rescheduleReasonTitle
                : rescheduleReasonTitle // ignore: cast_nullable_to_non_nullable
                      as String?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$ScheduleItemImplCopyWith<$Res>
    implements $ScheduleItemCopyWith<$Res> {
  factory _$$ScheduleItemImplCopyWith(
    _$ScheduleItemImpl value,
    $Res Function(_$ScheduleItemImpl) then,
  ) = __$$ScheduleItemImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    String trainingPlanName,
    int caloriesOut,
    DateTime startTime,
    DateTime endTime,
    String status,
    String trainerName,
    int format,
    String formatTitle,
    String statusTitle,
    String? roomName,
    String? zoneName,
    String? groupName,
    String? instructorName,
    String? clientName,
    List<String> participantNames,
    int participantsCount,
    bool isDraft,
    String? cancelReasonTitle,
    DateTime? rescheduledFrom,
    String? rescheduleReason,
    String? rescheduleReasonTitle,
  });
}

/// @nodoc
class __$$ScheduleItemImplCopyWithImpl<$Res>
    extends _$ScheduleItemCopyWithImpl<$Res, _$ScheduleItemImpl>
    implements _$$ScheduleItemImplCopyWith<$Res> {
  __$$ScheduleItemImplCopyWithImpl(
    _$ScheduleItemImpl _value,
    $Res Function(_$ScheduleItemImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of ScheduleItem
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? trainingPlanName = null,
    Object? caloriesOut = null,
    Object? startTime = null,
    Object? endTime = null,
    Object? status = null,
    Object? trainerName = null,
    Object? format = null,
    Object? formatTitle = null,
    Object? statusTitle = null,
    Object? roomName = freezed,
    Object? zoneName = freezed,
    Object? groupName = freezed,
    Object? instructorName = freezed,
    Object? clientName = freezed,
    Object? participantNames = null,
    Object? participantsCount = null,
    Object? isDraft = null,
    Object? cancelReasonTitle = freezed,
    Object? rescheduledFrom = freezed,
    Object? rescheduleReason = freezed,
    Object? rescheduleReasonTitle = freezed,
  }) {
    return _then(
      _$ScheduleItemImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        trainingPlanName: null == trainingPlanName
            ? _value.trainingPlanName
            : trainingPlanName // ignore: cast_nullable_to_non_nullable
                  as String,
        caloriesOut: null == caloriesOut
            ? _value.caloriesOut
            : caloriesOut // ignore: cast_nullable_to_non_nullable
                  as int,
        startTime: null == startTime
            ? _value.startTime
            : startTime // ignore: cast_nullable_to_non_nullable
                  as DateTime,
        endTime: null == endTime
            ? _value.endTime
            : endTime // ignore: cast_nullable_to_non_nullable
                  as DateTime,
        status: null == status
            ? _value.status
            : status // ignore: cast_nullable_to_non_nullable
                  as String,
        trainerName: null == trainerName
            ? _value.trainerName
            : trainerName // ignore: cast_nullable_to_non_nullable
                  as String,
        format: null == format
            ? _value.format
            : format // ignore: cast_nullable_to_non_nullable
                  as int,
        formatTitle: null == formatTitle
            ? _value.formatTitle
            : formatTitle // ignore: cast_nullable_to_non_nullable
                  as String,
        statusTitle: null == statusTitle
            ? _value.statusTitle
            : statusTitle // ignore: cast_nullable_to_non_nullable
                  as String,
        roomName: freezed == roomName
            ? _value.roomName
            : roomName // ignore: cast_nullable_to_non_nullable
                  as String?,
        zoneName: freezed == zoneName
            ? _value.zoneName
            : zoneName // ignore: cast_nullable_to_non_nullable
                  as String?,
        groupName: freezed == groupName
            ? _value.groupName
            : groupName // ignore: cast_nullable_to_non_nullable
                  as String?,
        instructorName: freezed == instructorName
            ? _value.instructorName
            : instructorName // ignore: cast_nullable_to_non_nullable
                  as String?,
        clientName: freezed == clientName
            ? _value.clientName
            : clientName // ignore: cast_nullable_to_non_nullable
                  as String?,
        participantNames: null == participantNames
            ? _value._participantNames
            : participantNames // ignore: cast_nullable_to_non_nullable
                  as List<String>,
        participantsCount: null == participantsCount
            ? _value.participantsCount
            : participantsCount // ignore: cast_nullable_to_non_nullable
                  as int,
        isDraft: null == isDraft
            ? _value.isDraft
            : isDraft // ignore: cast_nullable_to_non_nullable
                  as bool,
        cancelReasonTitle: freezed == cancelReasonTitle
            ? _value.cancelReasonTitle
            : cancelReasonTitle // ignore: cast_nullable_to_non_nullable
                  as String?,
        rescheduledFrom: freezed == rescheduledFrom
            ? _value.rescheduledFrom
            : rescheduledFrom // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        rescheduleReason: freezed == rescheduleReason
            ? _value.rescheduleReason
            : rescheduleReason // ignore: cast_nullable_to_non_nullable
                  as String?,
        rescheduleReasonTitle: freezed == rescheduleReasonTitle
            ? _value.rescheduleReasonTitle
            : rescheduleReasonTitle // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$ScheduleItemImpl implements _ScheduleItem {
  const _$ScheduleItemImpl({
    required this.id,
    required this.trainingPlanName,
    this.caloriesOut = 0,
    required this.startTime,
    required this.endTime,
    required this.status,
    required this.trainerName,
    this.format = 1,
    this.formatTitle = 'Индивидуальное',
    this.statusTitle = 'Запланировано',
    this.roomName,
    this.zoneName,
    this.groupName,
    this.instructorName,
    this.clientName,
    final List<String> participantNames = const [],
    this.participantsCount = 0,
    this.isDraft = false,
    this.cancelReasonTitle,
    this.rescheduledFrom,
    this.rescheduleReason,
    this.rescheduleReasonTitle,
  }) : _participantNames = participantNames;

  factory _$ScheduleItemImpl.fromJson(Map<String, dynamic> json) =>
      _$$ScheduleItemImplFromJson(json);

  @override
  final String id;
  @override
  final String trainingPlanName;
  @override
  @JsonKey()
  final int caloriesOut;
  @override
  final DateTime startTime;
  @override
  final DateTime endTime;
  @override
  final String status;
  @override
  final String trainerName;
  @override
  @JsonKey()
  final int format;
  @override
  @JsonKey()
  final String formatTitle;
  @override
  @JsonKey()
  final String statusTitle;
  @override
  final String? roomName;
  @override
  final String? zoneName;
  @override
  final String? groupName;
  @override
  final String? instructorName;
  @override
  final String? clientName;
  final List<String> _participantNames;
  @override
  @JsonKey()
  List<String> get participantNames {
    if (_participantNames is EqualUnmodifiableListView)
      return _participantNames;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_participantNames);
  }

  @override
  @JsonKey()
  final int participantsCount;
  @override
  @JsonKey()
  final bool isDraft;
  @override
  final String? cancelReasonTitle;
  @override
  final DateTime? rescheduledFrom;
  @override
  final String? rescheduleReason;
  @override
  final String? rescheduleReasonTitle;

  @override
  String toString() {
    return 'ScheduleItem(id: $id, trainingPlanName: $trainingPlanName, caloriesOut: $caloriesOut, startTime: $startTime, endTime: $endTime, status: $status, trainerName: $trainerName, format: $format, formatTitle: $formatTitle, statusTitle: $statusTitle, roomName: $roomName, zoneName: $zoneName, groupName: $groupName, instructorName: $instructorName, clientName: $clientName, participantNames: $participantNames, participantsCount: $participantsCount, isDraft: $isDraft, cancelReasonTitle: $cancelReasonTitle, rescheduledFrom: $rescheduledFrom, rescheduleReason: $rescheduleReason, rescheduleReasonTitle: $rescheduleReasonTitle)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$ScheduleItemImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.trainingPlanName, trainingPlanName) ||
                other.trainingPlanName == trainingPlanName) &&
            (identical(other.caloriesOut, caloriesOut) ||
                other.caloriesOut == caloriesOut) &&
            (identical(other.startTime, startTime) ||
                other.startTime == startTime) &&
            (identical(other.endTime, endTime) || other.endTime == endTime) &&
            (identical(other.status, status) || other.status == status) &&
            (identical(other.trainerName, trainerName) ||
                other.trainerName == trainerName) &&
            (identical(other.format, format) || other.format == format) &&
            (identical(other.formatTitle, formatTitle) ||
                other.formatTitle == formatTitle) &&
            (identical(other.statusTitle, statusTitle) ||
                other.statusTitle == statusTitle) &&
            (identical(other.roomName, roomName) ||
                other.roomName == roomName) &&
            (identical(other.zoneName, zoneName) ||
                other.zoneName == zoneName) &&
            (identical(other.groupName, groupName) ||
                other.groupName == groupName) &&
            (identical(other.instructorName, instructorName) ||
                other.instructorName == instructorName) &&
            (identical(other.clientName, clientName) ||
                other.clientName == clientName) &&
            const DeepCollectionEquality().equals(
              other._participantNames,
              _participantNames,
            ) &&
            (identical(other.participantsCount, participantsCount) ||
                other.participantsCount == participantsCount) &&
            (identical(other.isDraft, isDraft) || other.isDraft == isDraft) &&
            (identical(other.cancelReasonTitle, cancelReasonTitle) ||
                other.cancelReasonTitle == cancelReasonTitle) &&
            (identical(other.rescheduledFrom, rescheduledFrom) ||
                other.rescheduledFrom == rescheduledFrom) &&
            (identical(other.rescheduleReason, rescheduleReason) ||
                other.rescheduleReason == rescheduleReason) &&
            (identical(other.rescheduleReasonTitle, rescheduleReasonTitle) ||
                other.rescheduleReasonTitle == rescheduleReasonTitle));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hashAll([
    runtimeType,
    id,
    trainingPlanName,
    caloriesOut,
    startTime,
    endTime,
    status,
    trainerName,
    format,
    formatTitle,
    statusTitle,
    roomName,
    zoneName,
    groupName,
    instructorName,
    clientName,
    const DeepCollectionEquality().hash(_participantNames),
    participantsCount,
    isDraft,
    cancelReasonTitle,
    rescheduledFrom,
    rescheduleReason,
    rescheduleReasonTitle,
  ]);

  /// Create a copy of ScheduleItem
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$ScheduleItemImplCopyWith<_$ScheduleItemImpl> get copyWith =>
      __$$ScheduleItemImplCopyWithImpl<_$ScheduleItemImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$ScheduleItemImplToJson(this);
  }
}

abstract class _ScheduleItem implements ScheduleItem {
  const factory _ScheduleItem({
    required final String id,
    required final String trainingPlanName,
    final int caloriesOut,
    required final DateTime startTime,
    required final DateTime endTime,
    required final String status,
    required final String trainerName,
    final int format,
    final String formatTitle,
    final String statusTitle,
    final String? roomName,
    final String? zoneName,
    final String? groupName,
    final String? instructorName,
    final String? clientName,
    final List<String> participantNames,
    final int participantsCount,
    final bool isDraft,
    final String? cancelReasonTitle,
    final DateTime? rescheduledFrom,
    final String? rescheduleReason,
    final String? rescheduleReasonTitle,
  }) = _$ScheduleItemImpl;

  factory _ScheduleItem.fromJson(Map<String, dynamic> json) =
      _$ScheduleItemImpl.fromJson;

  @override
  String get id;
  @override
  String get trainingPlanName;
  @override
  int get caloriesOut;
  @override
  DateTime get startTime;
  @override
  DateTime get endTime;
  @override
  String get status;
  @override
  String get trainerName;
  @override
  int get format;
  @override
  String get formatTitle;
  @override
  String get statusTitle;
  @override
  String? get roomName;
  @override
  String? get zoneName;
  @override
  String? get groupName;
  @override
  String? get instructorName;
  @override
  String? get clientName;
  @override
  List<String> get participantNames;
  @override
  int get participantsCount;
  @override
  bool get isDraft;
  @override
  String? get cancelReasonTitle;
  @override
  DateTime? get rescheduledFrom;
  @override
  String? get rescheduleReason;
  @override
  String? get rescheduleReasonTitle;

  /// Create a copy of ScheduleItem
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$ScheduleItemImplCopyWith<_$ScheduleItemImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
