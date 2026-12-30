import 'package:fitman_app/services/api_service.dart';
import 'package:fitman_common/modules/equipment/booking/equipment_booking.model.dart';

/// Фасад бронирования оборудования для экранов модуля.
class BookingService {
  const BookingService();

  Future<List<EquipmentBooking>> getAllBookings({
    String? equipmentItemId,
  }) => ApiService.getEquipmentBookings(equipmentItemId: equipmentItemId);

  Future<EquipmentBookingAvailability> checkAvailability({
    required String equipmentItemId,
    required DateTime startTime,
    required DateTime endTime,
    String? excludeBookingId,
  }) => ApiService.checkEquipmentBookingAvailability(
    equipmentItemId: equipmentItemId,
    startTime: startTime,
    endTime: endTime,
    excludeBookingId: excludeBookingId,
  );

  Future<EquipmentBooking> create(
    EquipmentBooking booking, {
    bool allowQueue = false,
  }) => ApiService.createEquipmentBooking(
    booking,
    allowQueue: allowQueue,
  );

  Future<EquipmentBooking> update(
    EquipmentBooking booking, {
    bool allowQueue = false,
  }) => ApiService.updateEquipmentBooking(
    booking,
    allowQueue: allowQueue,
  );

  Future<EquipmentBooking> cancel(String id) =>
      ApiService.cancelEquipmentBooking(id);

  Future<EquipmentBooking> complete(String id) =>
      ApiService.completeEquipmentBooking(id);
}
