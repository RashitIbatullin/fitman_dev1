/// Уровень квалификации сотрудника (хранится в employee_profiles).
enum QualificationLevel {
  trainee(0, 'Стажёр'),
  experienced(1, 'Опытный'),
  master(2, 'Мастер');

  const QualificationLevel(this.code, this.displayName);

  /// Код для хранения в SMALLINT.
  final int code;

  /// Подпись для интерфейса.
  final String displayName;

  static QualificationLevel fromCode(int? code) {
    for (final level in QualificationLevel.values) {
      if (level.code == code) return level;
    }
    return QualificationLevel.experienced;
  }
}
