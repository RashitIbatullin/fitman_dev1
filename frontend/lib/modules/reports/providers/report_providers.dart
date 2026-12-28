import 'package:fitman_common/fitman_common.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/api_service.dart';

/// Параметры отчёта «Загрузка тренеров»; равенство нужно для кэша family.
class TrainerLoadQuery {
  const TrainerLoadQuery({required this.month, this.trainerId});

  /// Месяц в формате `YYYY-MM`.
  final String month;
  final String? trainerId;

  @override
  bool operator ==(Object other) {
    return other is TrainerLoadQuery &&
        other.month == month &&
        other.trainerId == trainerId;
  }

  @override
  int get hashCode => Object.hash(month, trainerId);
}

final trainerLoadReportProvider = FutureProvider.autoDispose
    .family<TrainerLoadReport, TrainerLoadQuery>((ref, query) {
      return ApiService.getTrainerLoadReport(
        month: query.month,
        trainerId: query.trainerId,
      );
    });
