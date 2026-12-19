import 'package:fitman_app/services/api/trainer_dashboard_api.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// HTTP-клиент сводки тренера.
final trainerDashboardApiProvider = Provider<TrainerDashboardApi>((ref) {
  return TrainerDashboardApi();
});

/// Сводка для вкладки «Главное» тренера.
final trainerDashboardSummaryProvider =
    FutureProvider.autoDispose.family<AdminDashboardSummary, String>((
      ref,
      trainerId,
    ) {
      return ref
          .read(trainerDashboardApiProvider)
          .getSummary(trainerId: trainerId);
    });
