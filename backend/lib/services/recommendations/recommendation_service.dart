import 'package:fitman_common/fitman_common.dart';

import '../../config/database.dart';
import 'somatotype_helper.dart';
import 'package:fitman_backend/logging/app_logger.dart';

/// Градации WHtR, которые формирует сервис и ожидает сид рекомендаций.
abstract final class WhtrGradations {
  static const String riskOfExhaustion = 'Риск истощения';
  static const String normal = 'Норма';
  static const String overweight = 'Избыточный вес';
  static const String obesity = 'Ожирение';
  static const String unknown = 'Не определен';
}

// Helper data classes for clarity
class _ClientData {
  final User user;
  final AnthropometryMeasurement? measurement;
  final AnthropometryFixed? fixedData;
  // final Map<String, dynamic> bioimpedance;

  _ClientData({
    required this.user,
    this.measurement,
    this.fixedData,
    // required this.bioimpedance,
  });
}



class RecommendationService {
  final db = Database();

  Future<SomatotypeProfile?> getSomatotypeProfileForUser(String userId) async {
    final clientData = await _getClientData(userId);
    if (clientData?.fixedData == null) {
      appLog.info('[RecommendationService] Could not get fixed data for somatotype profile.');
      return null;
    }
    final rules = await db.recommendations.getSomatotypeRules();
    final profile = _determineSomatotype(clientData!, rules);
    return profile;
  }

  Future<String> getBodyShapeForUser(String userId) async {
    final clientData = await _getClientData(userId);
    if (clientData == null || clientData.measurement == null) {
      return 'Не определен';
    }
    return _determineBodyShape(clientData.measurement!);
  }

  /// Calculates the WHtR profile for a single, specific measurement.
  ///
  /// This is used to get a consistent WHtR value for a measurement across
  /// different parts of the app (e.g., Analysis and Recommendations).
  Future<WhtrProfile?> getWhtrForMeasurement(String measurementId) async {
    final measurement =
        await db.clients.getAnthropometryMeasurementById(measurementId);
    if (measurement == null) return null;

    final clientData =
        await _getClientData(measurement.userId, measurementId: measurementId);
    if (clientData?.fixedData == null) return null;

    return _determineWhtrProfile(clientData!);
  }

  Future<WhtrProfiles?> getWhtrProfilesForUser(String userId) async {
    final measurements = await db.clients.getAnthropometryMeasurements(userId);
    if (measurements.isEmpty) {
      appLog.info('[RecommendationService] Could not get measurements for WHtR profiles.');
      return null;
    }
    final startId = measurements.last.id;
    final finishId = measurements.first.id;
    if (startId == null || finishId == null) return null;
    final startData = await _getClientData(userId, measurementId: startId);
    final finishData = await _getClientData(userId, measurementId: finishId);
    if (startData?.fixedData == null ||
        startData?.measurement == null ||
        finishData?.fixedData == null ||
        finishData?.measurement == null) {
      appLog.info('[RecommendationService] Could not get client data for WHtR profiles.');
      return null;
    }
    return WhtrProfiles(
      start: _determineWhtrProfile(startData!),
      finish: _determineWhtrProfile(finishData!),
    );
  }

  Future<MetabolicProfile?> calculateMetabolicRate(
    String userId,
    String measurementId,
  ) async {
    final clientData = await _getClientData(userId, measurementId: measurementId);

    if (clientData?.measurement?.fatPercentage == null) {
      appLog.info('[RecommendationService] Not enough data to calculate BMR/TDEE: fat percentage is null.');
      return null;
    }
    
    if (clientData?.measurement?.weight == null) {
       appLog.info('[RecommendationService] Not enough data to calculate BMR/TDEE: weight is null.');
      return null;
    }

    final coeffActivity = clientData?.user.clientProfile?.coeffActivity;
    if (coeffActivity == null) {
       appLog.info('[RecommendationService] Not enough data to calculate BMR/TDEE: coeffActivity is null.');
      return null;
    }

    final weight = clientData!.measurement!.weight;
    final fatPercentage = clientData.measurement!.fatPercentage!;

    // Katch-McArdle Formula
    final lbm = weight * (1 - (fatPercentage / 100));
    if (lbm <= 0) {
      appLog.info('[RecommendationService] Calculated LBM is zero or negative, cannot calculate BMR.');
      return null;
    }
    final bmr = 370 + (21.6 * lbm);
    final tdee = bmr * coeffActivity;

    return MetabolicProfile(bmr: bmr, tdee: tdee);
  }

  /// Generates a personalized recommendation for a user.
  ///
  /// Can generate a recommendation for a [measurementId]. If null, it will
  /// use the latest available measurement for that user.
  Future<Map<String, String?>> generateRecommendation(String userId, {String? measurementId}) async {
    appLog.info(
        '[RecommendationService] Starting recommendation generation for userId: $userId, measurementId: $measurementId');

    final clientData = await _getClientData(userId, measurementId: measurementId);
    if (clientData?.measurement == null || clientData?.fixedData == null) {
      appLog.info(
          '[RecommendationService] ERROR: Failed to get client data or client has no anthropometry.');
      return {
        'client_recommendation':
            'Недостаточно данных для генерации рекомендации.',
        'trainer_recommendation':
            'Клиент не найден или у него отсутствуют антропометрические данные.',
      };
    }

    final rules = await db.recommendations.getSomatotypeRules();
    final baseRecommendations =
        await db.recommendations.getBodyShapeRecommendations();
    final whtrRefinements = await db.recommendations.getWhtrRefinements();

    appLog.info(
        '[RecommendationService] Fetched ${baseRecommendations.length} base recommendations and ${whtrRefinements.length} WHtR refinements.');

    final somatotype = _determineSomatotype(clientData!, rules);
    final bodyShape = _determineBodyShape(clientData.measurement!);
    final whtrProfile = _determineWhtrProfile(clientData);

    appLog.info('[RecommendationService] Calculated values:');
    appLog.info('  - Goal ID: ${clientData.user.clientProfile?.goalTrainingId}');
    appLog.info('  - Level ID: ${clientData.user.clientProfile?.levelTrainingId}');
    appLog.info('  - Somatotype: $somatotype');
    appLog.info('  - Body Shape: $bodyShape');
    appLog.info(
        '  - WHtR: ${whtrProfile.ratio.toStringAsFixed(2)} (${whtrProfile.gradation})');

    var recommendation = _buildFinalRecommendation(
      bodyShape: bodyShape,
      whtrGradation: whtrProfile.gradation,
      goalId: clientData.user.clientProfile?.goalTrainingId,
      levelId: clientData.user.clientProfile?.levelTrainingId,
      baseRecommendations: baseRecommendations,
      whtrRefinements: whtrRefinements,
    );

    if (recommendation == null) {
      appLog.info(
          '[RecommendationService] ERROR: No matching recommendation found in the database.');
      final goalId = clientData.user.clientProfile?.goalTrainingId;
      final levelId = clientData.user.clientProfile?.levelTrainingId;
      if (goalId == null || levelId == null) {
        return {
          'client_recommendation':
              'Не удалось подобрать индивидуальную рекомендацию. Обратитесь к тренеру.',
          'trainer_recommendation':
              'Не найдено подходящей рекомендации в базе. Проверьте каталоги body_shape_recommendations и whtr_refinements.',
        };
      }
      // Общий текст на случай пустой или неполной матрицы рекомендаций.
      recommendation = {
        'client_recommendation':
            'Для вашего сочетания цели и уровня пока нет детального текста. '
            'Придерживайтесь регулярной посильной активности: около 150 минут '
            'умеренной нагрузки в неделю, силовые 2 раза в неделю и растяжка. '
            'Увеличивайте нагрузку постепенно и согласуйте её с тренером.',
        'trainer_recommendation':
            'Точного текста для сочетания типа фигуры, цели и уровня нет. '
            'Базовая схема: аэробная активность около 150 минут в неделю, '
            'силовые 2 раза в неделю, растяжка. Подбирайте нагрузку по '
            'состоянию клиента.',
      };
    }

    appLog.info('[RecommendationService] Successfully built a combined recommendation.');

    final methodologyExplanation = '''
Рекомендации сформированы на основе комплексного анализа Вашего последнего замера:
*   **Тип фигуры:** $bodyShape
*   **Индекс WHtR:** ${whtrProfile.gradation} (коэф. ${whtrProfile.ratio.toStringAsFixed(2)})

Эти данные, а также ваш соматотип, цели и уровень подготовки, используются для подбора индивидуального плана.
''';

    final clientBaseRec = recommendation['client_recommendation'] ?? '';
    final trainerBaseRec = recommendation['trainer_recommendation'] ?? '';
    final somatotypeHelp = getSomatotypeHelpTextForRecommendation(somatotype);

    final enrichedClientRecommendation =
        methodologyExplanation + clientBaseRec + somatotypeHelp;
    final enrichedTrainerRecommendation =
        methodologyExplanation + trainerBaseRec + somatotypeHelp;

    return {
      'client_recommendation': enrichedClientRecommendation,
      'trainer_recommendation': enrichedTrainerRecommendation,
    };
  }

  /// Internal helper to fetch all necessary data for a client.
  ///
  /// If [measurementId] is provided, it fetches that specific measurement.
  /// Otherwise, it fetches the latest available measurement.
  Future<_ClientData?> _getClientData(String userId, {String? measurementId}) async {
    final user = await db.users.getUserById(userId);
    if (user == null) return null;

    AnthropometryMeasurement? finalMeasurement;
    if (measurementId != null) {
      finalMeasurement = await db.clients.getAnthropometryMeasurementById(measurementId);
    } else {
      final measurements = await db.clients.getAnthropometryMeasurements(userId);
      finalMeasurement = measurements.isNotEmpty ? measurements.first : null;
    }

    final fixedData = await db.clients.getFixedAnthropometry(userId);

    return _ClientData(
      user: user,
      measurement: finalMeasurement,
      fixedData: fixedData,
    );
  }


  SomatotypeProfile _determineSomatotype(
      _ClientData data, List<Map<String, dynamic>> rules) {
    final gender = data.user.gender == 'мужской' ? 'M' : 'Ж';
    final wristCirc = data.fixedData!.wristCirc.toDouble();
    final ankleCirc = data.fixedData!.ankleCirc.toDouble();

    final scores = <String, double>{};
    final relevantRules = rules
        .where((r) => r['gender'] == gender || r['gender'] == 'ALL')
        .toList();

    for (final rule in relevantRules) {
      final typeName = rule['name'] as String;
      final wristMin = (rule['wrist_min'] as num?)?.toDouble();
      final wristMax = (rule['wrist_max'] as num?)?.toDouble();
      final ankleMin = (rule['ankle_min'] as num?)?.toDouble();
      final ankleMax = (rule['ankle_max'] as num?)?.toDouble();
      final wristScore = _calculateScore(wristCirc, wristMin, wristMax);

      final ankleScore = _calculateScore(ankleCirc, ankleMin, ankleMax);
      scores[typeName] = (wristScore + ankleScore) / 2;
    }

    final totalScore = scores.values.fold(0.0, (sum, val) => sum + val);
    if (totalScore == 0) return SomatotypeProfile();

    final ecto = (scores['Эктоморф'] ?? 0) / totalScore * 100;
    final meso = (scores['Мезоморф'] ?? 0) / totalScore * 100;
    final endo = (scores['Эндоморф'] ?? 0) / totalScore * 100;

    return SomatotypeProfile(ectomorph: ecto, mesomorph: meso, endomorph: endo);
  }

  double _calculateScore(double value, double? min, double? max) {
    const falloffRange = 2.0;
    const falloffFactor = 100 / falloffRange;

    if (min != null && max != null) {
      if (value >= min && value <= max) return 100;
      if (value > max && value <= max + falloffRange) return 100 - (value - max) * falloffFactor;
      if (value < min && value >= min - falloffRange) return 100 - (min - value) * falloffFactor;
    } else if (min == null && max != null) {
      if (value <= max) return 100;
      if (value > max && value <= max + falloffRange) return 100 - (value - max) * falloffFactor;
    } else if (min != null && max == null) {
      if (value >= min) return 100;
      if (value < min && value >= min - falloffRange) return 100 - (min - value) * falloffFactor;
    }
    return 0;
  }

  String _determineBodyShape(AnthropometryMeasurement measurement) {
    final shoulders = measurement.shouldersCirc.toDouble();
    final waist = measurement.waistCirc.toDouble();
    final hips = measurement.hipsCirc.toDouble();

    if (shoulders == 0 || waist == 0 || hips == 0) {
      return 'Не определен';
    }

    final waistToHips = waist / hips;
    final shouldersToHips = (shoulders / hips).abs();

    if (waistToHips >= 0.85 && waist > shoulders && waist > hips) return 'Яблоко';
    if (hips > shoulders * 1.05) return 'Груша';
    if (shouldersToHips >= 0.95 && shouldersToHips <= 1.05) {
      if ((waist / shoulders) < 0.75) return 'Песочные часы';
      return 'Прямоугольник';
    }
    if (shoulders > hips * 1.05) return 'Перевернутый треугольник';

    return 'Не определен';
  }

  WhtrProfile _determineWhtrProfile(_ClientData data) {
    appLog.info('--- DETERMINING WHTR PROFILE ---');
    // Callers of this method (_determineWhtrProfile) guarantee that
    // clientData.fixedData and clientData.measurement are not null.
    final height = data.fixedData!.height.toDouble();
    final waist = data.measurement!.waistCirc.toDouble();
    final age = data.user.age;

    appLog.info('Input data: age=$age, height=$height, waist=$waist');

    if (height == 0) {
      appLog.info('Result: Incomplete data.');
      return WhtrProfile(
        ratio: 0,
        gradation: WhtrGradations.unknown,
      );
    }

    final ratio = waist / height;
    appLog.info('Calculated ratio: $ratio');
    String gradation;

    if (age == null) {
      gradation = WhtrGradations.unknown;
    } else {
      double upperBound;
      if (age <= 40) {
        upperBound = 0.50;
      } else if (age <= 60) {
        upperBound = 0.53;
      } else {
        upperBound = 0.55;
      }
      appLog.info('Determined upperBound for age $age: $upperBound');

      if (ratio < 0.4) {
        gradation = WhtrGradations.riskOfExhaustion;
      } else if (ratio >= 0.4 && ratio <= upperBound) {
        gradation = WhtrGradations.normal;
      } else if (ratio > upperBound && ratio <= upperBound + 0.1) {
        gradation = WhtrGradations.overweight;
      } else {
        gradation = WhtrGradations.obesity;
      }
    }

    appLog.info('Final gradation: $gradation');
    appLog.info('--- END WHTR PROFILE ---');
    return WhtrProfile(ratio: ratio, gradation: gradation);
  }

  Map<String, String>? _buildFinalRecommendation({
    required String bodyShape,
    required String whtrGradation,
    required String? goalId,
    required String? levelId,
    required List<Map<String, dynamic>> baseRecommendations,
    required List<Map<String, dynamic>> whtrRefinements,
  }) {
    if (goalId == null || levelId == null) {
      appLog.error('[_buildFinalRecommendation] Error: goalId or levelId is null.');
      return null;
    }

    // Сначала ищем точное сочетание, затем постепенно снимаем уточнения:
    // тип фигуры + цель, цель + уровень, только цель. Это позволяет
    // выдавать рекомендацию даже при неполной матрице сида.
    Map<String, dynamic> findBase(bool Function(Map<String, dynamic>) matches) {
      for (final rec in baseRecommendations) {
        if (matches(rec)) return rec;
      }
      return <String, dynamic>{};
    }

    var baseRec = findBase(
      (rec) =>
          rec['body_type'] == bodyShape &&
          rec['goal_training_id'] == goalId &&
          rec['level_training_id'] == levelId,
    );
    if (baseRec.isEmpty) {
      baseRec = findBase(
        (rec) =>
            rec['body_type'] == bodyShape &&
            rec['goal_training_id'] == goalId,
      );
    }
    if (baseRec.isEmpty) {
      baseRec = findBase(
        (rec) =>
            rec['goal_training_id'] == goalId &&
            rec['level_training_id'] == levelId,
      );
    }
    if (baseRec.isEmpty) {
      baseRec = findBase((rec) => rec['goal_training_id'] == goalId);
    }

    if (baseRec.isEmpty) {
      appLog.info('[_buildFinalRecommendation] Could not find any base recommendation for goal_id: $goalId.');
      return null;
    }

    final refinement = whtrRefinements.firstWhere(
      (ref) =>
          ref['whtr_gradation'] == whtrGradation &&
          ref['goal_training_id'] == goalId,
      orElse: () => <String, dynamic>{},
    );

    final clientText = (baseRec['recommendation_text_client'] ?? '') +
        (refinement['refinement_text_client'] ?? '');

    final trainerText = (baseRec['recommendation_text_trainer'] ?? '') +
        (refinement['refinement_text_trainer'] ?? '');

    return {
      'client_recommendation': clientText,
      'trainer_recommendation': trainerText,
    };
  }
}
