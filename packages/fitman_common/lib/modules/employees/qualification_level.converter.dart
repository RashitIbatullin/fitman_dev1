import 'package:json_annotation/json_annotation.dart';

import 'qualification_level.enum.dart';

/// Преобразует SMALLINT уровня квалификации в enum и обратно.
class QualificationLevelConverter
    implements JsonConverter<QualificationLevel, int?> {
  const QualificationLevelConverter();

  @override
  QualificationLevel fromJson(int? json) => QualificationLevel.fromCode(json);

  @override
  int? toJson(QualificationLevel object) => object.code;
}
