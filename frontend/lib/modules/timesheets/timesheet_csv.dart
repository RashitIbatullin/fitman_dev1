import 'package:fitman_common/fitman_common.dart';

/// Формирует CSV текущего табеля (разделитель `;`, без BOM).
///
/// Значения времени — в минутах, чтобы файл удобно считался в Excel.
String buildTimesheetCsv(TimesheetData data) {
  final nameHeader = data.mode == 'single' ? 'Клиент' : 'Сотрудник';
  final rows = <List<Object?>>[
    [
      nameHeader,
      data.mode == 'single' ? 'Телефон' : 'Роль',
      for (final column in data.columns) column.label,
      'Итого, мин',
      'Занятий',
    ],
    for (final row in data.rows)
      [
        row.title,
        row.subtitle ?? '',
        for (final column in data.columns) row.cells[column.key] ?? 0,
        row.totalMinutes,
        row.lessonCount,
      ],
    [
      'Всего',
      '',
      for (final column in data.columns) data.columnTotals[column.key] ?? 0,
      data.totalMinutes,
      data.totalLessons,
    ],
  ];
  return rows.map((row) => row.map(_csvCell).join(';')).join('\r\n');
}

String _csvCell(Object? value) {
  final text = value?.toString() ?? '';
  if (text.contains(';') || text.contains('"') || text.contains('\n')) {
    return '"${text.replaceAll('"', '""')}"';
  }
  return text;
}
