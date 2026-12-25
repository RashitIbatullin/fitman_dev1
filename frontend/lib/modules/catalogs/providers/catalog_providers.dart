import 'package:fitman_common/fitman_common.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/api/auth_api.dart';
import '../../../services/api/catalog_admin_api.dart';
import '../../users/providers/auth_provider.dart';

/// HTTP-клиент каталогов.
final catalogAdminApiProvider = Provider<CatalogAdminApiService>(
  (ref) => CatalogAdminApiService(),
);

/// Сотрудники для выбора в дежурствах и квалификациях.
final catalogUsersProvider = FutureProvider<List<User>>((ref) {
  return AuthApiService().getUsers();
});

Future<List<T>> _load<T>(
  Ref ref,
  String path,
  T Function(Map<String, dynamic> json) parse,
  bool archived,
) {
  // Кэш каталога привязан к текущему пользователю: при смене роли
  // или аккаунта список должен загрузиться заново с правами нового пользователя.
  ref.watch(authProvider.select((auth) => auth.value?.user?.id));
  return ref.read(catalogAdminApiProvider).list(
        path,
        parse,
        archived: archived,
      );
}

final goalsCatalogProvider =
    FutureProvider.family<List<GoalTraining>, bool>((ref, archived) {
  return _load(ref, 'goals-training', GoalTraining.fromJson, archived);
});

final levelsCatalogProvider =
    FutureProvider.family<List<LevelTraining>, bool>((ref, archived) {
  return _load(ref, 'levels-training', LevelTraining.fromJson, archived);
});

final exerciseKindsCatalogProvider =
    FutureProvider.family<List<ExerciseKind>, bool>((ref, archived) {
  return _load(ref, 'exercise-kinds', ExerciseKind.fromJson, archived);
});

final exerciseTypesCatalogProvider =
    FutureProvider.family<List<ExerciseType>, bool>((ref, archived) {
  return _load(ref, 'exercise-types', ExerciseType.fromJson, archived);
});

final exercisesCatalogProvider =
    FutureProvider.family<List<ExerciseTemplate>, bool>((ref, archived) {
  return _load(ref, 'exercises', ExerciseTemplate.fromJson, archived);
});

final exerciseSetsCatalogProvider =
    FutureProvider.family<List<ExerciseSet>, bool>((ref, archived) {
  return _load(ref, 'exercise-sets', ExerciseSet.fromJson, archived);
});

final trainingPlansCatalogProvider =
    FutureProvider.family<List<TrainingPlanTemplate>, bool>((ref, archived) {
  return _load(ref, 'training-plans', TrainingPlanTemplate.fromJson, archived);
});

final dutyScheduleCatalogProvider =
    FutureProvider.family<List<EmployeeDuty>, bool>((ref, archived) {
  return _load(ref, 'duty-schedule', EmployeeDuty.fromJson, archived);
});

final qualificationsCatalogProvider =
    FutureProvider.family<List<EmployeeQualification>, bool>((ref, archived) {
  return _load(ref, 'qualifications', EmployeeQualification.fromJson, archived);
});
