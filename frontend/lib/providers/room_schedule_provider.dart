import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fitman_common/modules/rooms/room_schedule.model.dart';
import 'package:fitman_app/services/api_service.dart';

/// Расписание одного помещения.
///
/// `autoDispose` + семейство по `roomId`: при уходе с экрана состояние
/// выбрасывается, а после правки достаточно `ref.invalidate`, чтобы получить
/// свежие данные. Это убирает «залипшее» расписание при повторном входе.
final roomScheduleProvider =
    FutureProvider.autoDispose.family<List<RoomSchedule>, String>(
  (ref, roomId) async {
    final schedules = await ApiService.getRoomSchedules(roomId);
    final sorted = [...schedules]
      ..sort((a, b) => a.dayOfWeek.compareTo(b.dayOfWeek));
    return sorted;
  },
);
