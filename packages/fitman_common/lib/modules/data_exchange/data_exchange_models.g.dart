// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'data_exchange_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$DataExchangeColumnInfoImpl _$$DataExchangeColumnInfoImplFromJson(
  Map<String, dynamic> json,
) => _$DataExchangeColumnInfoImpl(
  key: json['key'] as String,
  label: json['label'] as String,
  required: json['required'] as bool? ?? false,
  note: json['note'] as String?,
);

Map<String, dynamic> _$$DataExchangeColumnInfoImplToJson(
  _$DataExchangeColumnInfoImpl instance,
) => <String, dynamic>{
  'key': instance.key,
  'label': instance.label,
  'required': instance.required,
  'note': instance.note,
};

_$DataExchangeEntityInfoImpl _$$DataExchangeEntityInfoImplFromJson(
  Map<String, dynamic> json,
) => _$DataExchangeEntityInfoImpl(
  entity: $enumDecode(_$DataExchangeEntityCodeEnumMap, json['entity']),
  title: json['title'] as String,
  description: json['description'] as String,
  columns:
      (json['columns'] as List<dynamic>?)
          ?.map(
            (e) => DataExchangeColumnInfo.fromJson(e as Map<String, dynamic>),
          )
          .toList() ??
      const <DataExchangeColumnInfo>[],
);

Map<String, dynamic> _$$DataExchangeEntityInfoImplToJson(
  _$DataExchangeEntityInfoImpl instance,
) => <String, dynamic>{
  'entity': _$DataExchangeEntityCodeEnumMap[instance.entity]!,
  'title': instance.title,
  'description': instance.description,
  'columns': instance.columns,
};

const _$DataExchangeEntityCodeEnumMap = {
  DataExchangeEntityCode.clients: 'clients',
  DataExchangeEntityCode.employees: 'employees',
  DataExchangeEntityCode.equipment: 'equipment',
};

_$DataExchangeRowErrorImpl _$$DataExchangeRowErrorImplFromJson(
  Map<String, dynamic> json,
) => _$DataExchangeRowErrorImpl(
  rowNumber: (json['row_number'] as num).toInt(),
  message: json['message'] as String,
);

Map<String, dynamic> _$$DataExchangeRowErrorImplToJson(
  _$DataExchangeRowErrorImpl instance,
) => <String, dynamic>{
  'row_number': instance.rowNumber,
  'message': instance.message,
};

_$DataExchangeImportResultImpl _$$DataExchangeImportResultImplFromJson(
  Map<String, dynamic> json,
) => _$DataExchangeImportResultImpl(
  entity: $enumDecode(_$DataExchangeEntityCodeEnumMap, json['entity']),
  dryRun: json['dry_run'] as bool? ?? false,
  totalRows: (json['total_rows'] as num?)?.toInt() ?? 0,
  created: (json['created'] as num?)?.toInt() ?? 0,
  updated: (json['updated'] as num?)?.toInt() ?? 0,
  skipped: (json['skipped'] as num?)?.toInt() ?? 0,
  errors:
      (json['errors'] as List<dynamic>?)
          ?.map((e) => DataExchangeRowError.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <DataExchangeRowError>[],
  warnings:
      (json['warnings'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      const <String>[],
  importId: json['import_id'] as String?,
);

Map<String, dynamic> _$$DataExchangeImportResultImplToJson(
  _$DataExchangeImportResultImpl instance,
) => <String, dynamic>{
  'entity': _$DataExchangeEntityCodeEnumMap[instance.entity]!,
  'dry_run': instance.dryRun,
  'total_rows': instance.totalRows,
  'created': instance.created,
  'updated': instance.updated,
  'skipped': instance.skipped,
  'errors': instance.errors,
  'warnings': instance.warnings,
  'import_id': instance.importId,
};
