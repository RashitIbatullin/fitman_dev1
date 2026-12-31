import 'package:freezed_annotation/freezed_annotation.dart';

part 'data_exchange_models.freezed.dart';
part 'data_exchange_models.g.dart';

/// Основные таблицы, для которых доступен файловый импорт/экспорт XLSX.
enum DataExchangeEntityCode {
  clients,
  employees,
  equipment;

  String get wire => name;
}

/// Описание колонки шаблона XLSX.
@freezed
class DataExchangeColumnInfo with _$DataExchangeColumnInfo {
  const factory DataExchangeColumnInfo({
    required String key,
    required String label,
    @Default(false) bool required,
    String? note,
  }) = _DataExchangeColumnInfo;

  factory DataExchangeColumnInfo.fromJson(Map<String, dynamic> json) =>
      _$DataExchangeColumnInfoFromJson(json);
}

/// Описание сущности для экрана импорта/экспорта.
@freezed
class DataExchangeEntityInfo with _$DataExchangeEntityInfo {
  const factory DataExchangeEntityInfo({
    required DataExchangeEntityCode entity,
    required String title,
    required String description,
    @Default(<DataExchangeColumnInfo>[])
    List<DataExchangeColumnInfo> columns,
  }) = _DataExchangeEntityInfo;

  factory DataExchangeEntityInfo.fromJson(Map<String, dynamic> json) =>
      _$DataExchangeEntityInfoFromJson(json);
}

/// Ошибка конкретной строки импорта.
@freezed
class DataExchangeRowError with _$DataExchangeRowError {
  const factory DataExchangeRowError({
    required int rowNumber,
    required String message,
  }) = _DataExchangeRowError;

  factory DataExchangeRowError.fromJson(Map<String, dynamic> json) =>
      _$DataExchangeRowErrorFromJson(json);
}

/// Результат импорта XLSX. Импорт атомарный: при ошибках данные не меняются.
@freezed
class DataExchangeImportResult with _$DataExchangeImportResult {
  const factory DataExchangeImportResult({
    required DataExchangeEntityCode entity,
    @Default(false) bool dryRun,
    @Default(0) int totalRows,
    @Default(0) int created,
    @Default(0) int updated,
    @Default(0) int skipped,
    @Default(<DataExchangeRowError>[]) List<DataExchangeRowError> errors,
    @Default(<String>[]) List<String> warnings,
    String? importId,
  }) = _DataExchangeImportResult;

  factory DataExchangeImportResult.fromJson(Map<String, dynamic> json) =>
      _$DataExchangeImportResultFromJson(json);
}
