// ignore_for_file: depend_on_referenced_packages


// The _SomatotypeProfile class is moved here to be self-contained.
class SomatotypeProfile {
  final double ectomorph;
  final double mesomorph;
  final double endomorph;

  SomatotypeProfile({
    this.ectomorph = 0,
    this.mesomorph = 0,
    this.endomorph = 0,
  });

  /// Returns the dominant somatotype if its value is above a certain threshold.
  /// Otherwise, returns null, indicating a mixed type.
  String? getDominantTypeWithThreshold({double threshold = 70.0}) {
    if (ectomorph >= threshold) return 'Эктоморф';
    if (mesomorph >= threshold) return 'Мезоморф';
    if (endomorph >= threshold) return 'Эндоморф';
    return null;
  }

  @override
  String toString() {
    return 'Эктоморф (астеник): ${ectomorph.toStringAsFixed(0)}%, Мезоморф (нормостеник): ${mesomorph.toStringAsFixed(0)}%, Эндоморф (гиперстеник): ${endomorph.toStringAsFixed(0)}%';
  }
}


String getSomatotypeHelpTextForRecommendation(SomatotypeProfile profile) {
  final dominantType = profile.getDominantTypeWithThreshold();

  // If all scores are 0, it means input data was insufficient or resulted in zero scores.
  if (profile.ectomorph == 0 && profile.mesomorph == 0 && profile.endomorph == 0) {
    return ''; // No somatotype text if data was missing or insufficient
  }

  if (dominantType == null) {
    return '''

---
Ориентировочная оценка соматотипа: выраженного преобладания одного типа (больше 70%) нет — сочетаются черты разных типов телосложения. Оценка основана на обхватах запястья и лодыжки и не является медицинским диагнозом.
''';
  }

  String header = '';
  String characteristics = '';

  switch (dominantType) {
    case 'Эктоморф':
      header = '**Ориентировочная оценка соматотипа: Эктоморф**';
      characteristics = '''
      **Характеристики:**
      - **Телосложение:** Худощавое, тонкие кости, узкие плечи.
      - **Что учесть:** При наборе массы важно достаточное питание и восстановление.
      ''';
      break;
    case 'Мезоморф':
      header = '**Ориентировочная оценка соматотипа: Мезоморф**';
      characteristics = '''
      **Характеристики:**
      - **Телосложение:** Атлетическое, хорошо выраженная мускулатура.
      - **Что учесть:** Подходит разнообразная силовая и функциональная нагрузка.
      ''';
      break;
    case 'Эндоморф':
      header = '**Ориентировочная оценка соматотипа: Эндоморф**';
      characteristics = '''
      **Характеристики:**
      - **Телосложение:** Округлые формы, крупное телосложение, широкие кости.
      - **Что учесть:** Регулярная кардио- и силовая нагрузка, контроль питания и восстановление.
      ''';
      break;
    default:
      // This case is now unlikely but kept for safety.
      return '';
  }

  return '''

---
$header
$characteristics
Оценка ориентировочная: основана на обхватах запястья и лодыжки и не является медицинским диагнозом.
''';
}
