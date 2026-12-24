import 'dart:convert';
import 'package:fitman_backend/security/access_policy.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:shelf/shelf.dart';
import '../../../config/database.dart';
import '../../../errors/app_exception.dart';

class DashboardController {
  static const _headers = {'Content-Type': 'application/json'};

  static Future<Response> getClientDashboardData(
      Request request, String userId) async {
    try {
      final authenticatedUser = request.context['user'] as User?;
      if (authenticatedUser == null) {
        return Response.forbidden(jsonEncode({'error': 'Not authenticated.'}));
      }
      final authenticatedUserId = authenticatedUser.id;

      // Свои данные или сотрудник с правом просмотра клиентов.
      final canAccess = authenticatedUserId == userId ||
          AccessPolicy.isManagerOrAdmin(authenticatedUser);

      if (!canAccess) {
        return Response.forbidden(jsonEncode({
          'error': 'You do not have permission to view this dashboard.'
        }));
      }

      final clientRepository = Database().clients;

      // Замеры антропометрии: все нужны для прогресса по весу,
      // последние семь — для графика.
      final measurements =
          await clientRepository.getAnthropometryMeasurements(userId);
      final stats = await clientRepository.getDashboardStats(userId);

      // Посещаемость считаем по состоявшимся занятиям: пришёл или не пришёл.
      final heldTrainings = stats.completedTrainings + stats.missedTrainings;
      final attendance = heldTrainings == 0
          ? 0
          : (stats.completedTrainings * 100 / heldTrainings).round();

      final goalName = stats.goalName?.trim();
      final goalProgress = goalName == null || goalName.isEmpty
          ? null
          : GoalProgress(
              goal: goalName,
              currentWeight:
                  measurements.isEmpty ? null : measurements.first.weight,
              startWeight:
                  measurements.isEmpty ? null : measurements.last.weight,
              // Целевой вес и дефицит калорий в системе пока не хранятся.
              targetWeight: null,
              avgDeficit: null,
            );

      final nextTrainingTitle = stats.nextTrainingTitle;
      final nextTrainingTime = stats.nextTrainingTime;
      final dashboardData = DashboardData(
        nextTraining: nextTrainingTitle == null || nextTrainingTime == null
            ? null
            : NextTraining(title: nextTrainingTitle, time: nextTrainingTime),
        trainingProgress: TrainingProgress(
          completed: stats.completedTrainings,
          total: stats.totalTrainings,
          caloriesBurned: stats.caloriesBurned,
          attendance: attendance,
        ),
        goalProgress: goalProgress,
        achievements: _buildAchievements(stats.completedTrainings),
        recentMeasurements: measurements.take(7).toList(),
      );

      return Response.ok(jsonEncode(dashboardData.toJson()), headers: _headers);
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  /// Достижения вычисляются по реальному числу завершённых тренировок.
  static List<Achievement> _buildAchievements(int completedTrainings) {
    return [
      if (completedTrainings >= 1)
        const Achievement(
          icon: 'fitness_center',
          color: 'blue',
          title: 'Первая тренировка',
        ),
      if (completedTrainings >= 5)
        const Achievement(
          icon: 'local_fire_department',
          color: 'red',
          title: '5 тренировок',
        ),
      if (completedTrainings >= 10)
        const Achievement(
          icon: 'star',
          color: 'amber',
          title: '10 тренировок',
        ),
      if (completedTrainings >= 25)
        const Achievement(
          icon: 'emoji_events',
          color: 'amber',
          title: '25 тренировок',
        ),
      if (completedTrainings >= 50)
        const Achievement(
          icon: 'military_tech',
          color: 'amber',
          title: '50 тренировок',
        ),
    ];
  }
}
