import 'package:fitman_common/fitman_common.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/api_service.dart';

/// Текущая загрузка центра на странице входа.
final publicCenterLoadProvider = FutureProvider.autoDispose<CenterLoad>(
  (ref) => ApiService.getPublicCenterLoad(),
);

/// Публичное расписание на выбранную дату (ключ — `YYYY-MM-DD`).
final publicScheduleProvider = FutureProvider.autoDispose
    .family<PublicSchedule, String>(
      (ref, date) => ApiService.getPublicSchedule(DateTime.parse(date)),
    );

final publicDirectionsProvider =
    FutureProvider.autoDispose<List<PublicDirection>>(
      (ref) => ApiService.getPublicDirections(),
    );

final publicUpcomingLessonsProvider =
    FutureProvider.autoDispose<List<PublicScheduleLesson>>(
      (ref) => ApiService.getPublicUpcomingLessons(),
    );

final publicStaffProvider =
    FutureProvider.autoDispose<List<PublicStaffMember>>(
      (ref) => ApiService.getPublicStaff(),
    );

final publicCenterPhotosProvider =
    FutureProvider.autoDispose<List<CenterPhoto>>(
      (ref) => ApiService.getPublicCenterPhotos(),
    );
