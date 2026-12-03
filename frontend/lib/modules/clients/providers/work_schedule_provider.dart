import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:fitman_common/fitman_common.dart';
import '../../../../services/api_service.dart';

final workScheduleProvider =
    StateNotifierProvider<WorkScheduleNotifier, AsyncValue<List<WorkSchedule>>>(
      (ref) {
        return WorkScheduleNotifier();
      },
    );

/// Параметры загрузки предпочтений: чьи предпочтения и каким маршрутом.
typedef ClientPreferencesArgs = ({String clientId, bool self});

/// Предпочтения клиента по времени занятий.
///
/// `self: true` — свой кабинет (маршрут клиента), `self: false` — карточка
/// клиента для сотрудника с правом просмотра.
final clientPreferencesProvider =
    FutureProvider.family<
      List<ClientSchedulePreference>,
      ClientPreferencesArgs
    >((ref, args) async {
      final response = await ApiService.getClientPreferences(
        clientId: args.self ? null : args.clientId,
      );
      final data = response['preferences'] as List? ?? const [];
      return data
          .map(
            (item) =>
                ClientSchedulePreference.fromJson(item as Map<String, dynamic>),
          )
          .toList();
    });

class WorkScheduleNotifier
    extends StateNotifier<AsyncValue<List<WorkSchedule>>> {
  WorkScheduleNotifier() : super(const AsyncValue.loading()) {
    _fetchWorkSchedules();
  }

  Future<void> _fetchWorkSchedules() async {
    try {
      final schedulesJson = await ApiService.getWorkSchedules();
      final schedules = schedulesJson
          .map((json) => WorkSchedule.fromJson(json as Map<String, dynamic>))
          .toList();
      state = AsyncValue.data(schedules);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> updateWorkSchedule(WorkSchedule schedule) async {
    await ApiService.updateWorkSchedule(schedule.toJson());
    await _fetchWorkSchedules();
  }

  /// Сохраняет несколько дней подряд и обновляет список один раз.
  Future<void> updateWorkSchedules(List<WorkSchedule> schedules) async {
    for (final schedule in schedules) {
      await ApiService.updateWorkSchedule(schedule.toJson());
    }
    await _fetchWorkSchedules();
  }
}
