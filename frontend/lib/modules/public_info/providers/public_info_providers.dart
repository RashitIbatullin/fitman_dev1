import 'package:fitman_common/fitman_common.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/api_service.dart';

/// Текущая загрузка центра на странице входа.
final publicCenterLoadProvider = FutureProvider.autoDispose<CenterLoad>(
  (ref) => ApiService.getPublicCenterLoad(),
);

/// Публичное расписание на сегодня.
final publicTodayScheduleProvider =
    FutureProvider.autoDispose<PublicTodaySchedule>(
      (ref) => ApiService.getPublicTodaySchedule(),
    );
