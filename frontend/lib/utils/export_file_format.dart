/// Форматы экспорта табличных отчётов и табелей.
enum ExportFileFormat {
  pdf('PDF', 'pdf', 'application/pdf'),
  xlsx(
    'XLSX',
    'xlsx',
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
  ),
  csv('CSV', 'csv', 'text/csv');

  const ExportFileFormat(this.label, this.extension, this.mimeType);

  final String label;
  final String extension;
  final String mimeType;

  /// Имя файла: префикс + дата и время выгрузки.
  ///
  /// Разделители времени — дефисы: двоеточие недопустимо в имени файла
  /// Windows, а расширение должно остаться последним.
  String fileNameFor(String prefix, DateTime exportedAt) {
    return '$prefix ${formatExportTimestamp(exportedAt)}.$extension';
  }
}

/// Дата и время выгрузки в безопасном для имени файла виде.
String formatExportTimestamp(DateTime at) {
  return '${at.year.toString().padLeft(4, '0')}-'
      '${at.month.toString().padLeft(2, '0')}-'
      '${at.day.toString().padLeft(2, '0')} '
      '${at.hour.toString().padLeft(2, '0')}-'
      '${at.minute.toString().padLeft(2, '0')}-'
      '${at.second.toString().padLeft(2, '0')}';
}
