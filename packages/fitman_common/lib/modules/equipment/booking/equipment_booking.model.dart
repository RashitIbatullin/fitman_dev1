import 'package:freezed_annotation/freezed_annotation.dart';
import 'booking_status.enum.dart';

part 'equipment_booking.model.freezed.dart';
part 'equipment_booking.model.g.dart';

@freezed
class EquipmentBooking with _$EquipmentBooking {
  const factory EquipmentBooking({
    @Default('') String id,
    required String equipmentItemId,
    @Default('') String bookedById,
    required DateTime startTime,
    required DateTime endTime,
    String? lessonId,
    String? trainingGroupId,
    required String purpose,
    @Default(BookingStatus.confirmed) BookingStatus status,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) = _EquipmentBooking;

  factory EquipmentBooking.fromJson(Map<String, dynamic> json) =>
      _$EquipmentBookingFromJson(json);
}

/// Результат проверки доступности оборудования на период.
@JsonSerializable()
class EquipmentBookingAvailability {
  const EquipmentBookingAvailability({
    required this.available,
    required this.canQueue,
    this.reasons = const [],
    this.conflicts = const [],
  });

  final bool available;
  final bool canQueue;
  final List<String> reasons;
  final List<EquipmentBooking> conflicts;

  factory EquipmentBookingAvailability.fromJson(Map<String, dynamic> json) =>
      _$EquipmentBookingAvailabilityFromJson(json);

  Map<String, dynamic> toJson() =>
      _$EquipmentBookingAvailabilityToJson(this);
}
