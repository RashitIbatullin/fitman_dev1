class ClientProfile {
  final String? goalTrainingId;
  final String? levelTrainingId;
  final bool trackCalories;
  final double coeffActivity;
  final String note;
  /// Назначенный клиенту менеджер (обязательное поле при сохранении карточки).
  final String? managerId;
  /// Назначенный клиенту тренер (необязательное поле).
  final String? trainerId;
  /// Назначенный клиенту инструктор (необязательное поле).
  final String? instructorId;

  ClientProfile({
    this.goalTrainingId,
    this.levelTrainingId,
    required this.trackCalories,
    required this.coeffActivity,
    this.note = '',
    this.managerId,
    this.trainerId,
    this.instructorId,
  });

  factory ClientProfile.fromMap(Map<String, dynamic> map) =>
      ClientProfile.fromJson(map);

  factory ClientProfile.fromJson(Map<String, dynamic> json) {
    return ClientProfile(
      goalTrainingId: json['goal_training_id']?.toString(),
      levelTrainingId: json['level_training_id']?.toString(),
      trackCalories: json['track_calories'] ?? true,
      coeffActivity: (json['coeff_activity'] as num?)?.toDouble() ?? 1.2,
      note: json['note']?.toString() ?? '',
      managerId: json['manager_id']?.toString(),
      trainerId: json['trainer_id']?.toString(),
      instructorId: json['instructor_id']?.toString(),
    );
  }

  ClientProfile copyWith({
    String? goalTrainingId,
    String? levelTrainingId,
    bool? trackCalories,
    double? coeffActivity,
    String? note,
    String? managerId,
    String? trainerId,
    String? instructorId,
    bool clearManagerId = false,
    bool clearTrainerId = false,
    bool clearInstructorId = false,
  }) {
    return ClientProfile(
      goalTrainingId: goalTrainingId ?? this.goalTrainingId,
      levelTrainingId: levelTrainingId ?? this.levelTrainingId,
      trackCalories: trackCalories ?? this.trackCalories,
      coeffActivity: coeffActivity ?? this.coeffActivity,
      note: note ?? this.note,
      managerId: clearManagerId ? null : managerId ?? this.managerId,
      trainerId: clearTrainerId ? null : trainerId ?? this.trainerId,
      instructorId: clearInstructorId ? null : instructorId ?? this.instructorId,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'goal_training_id': goalTrainingId,
      'level_training_id': levelTrainingId,
      'track_calories': trackCalories,
      'coeff_activity': coeffActivity,
      'note': note,
      'manager_id': managerId,
      'trainer_id': trainerId,
      'instructor_id': instructorId,
    };
  }
}
