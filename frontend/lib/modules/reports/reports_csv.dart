import 'package:fitman_common/fitman_common.dart';

/// Заголовки столбцов отчёта для CSV/XLSX.
const List<String> trainerLoadHeaders = [
  'Тренер',
  'Проведено занятий',
  'Часов',
  'План занятий',
  'Отменено',
  'Индивидуальных',
  'Групповых',
  'Клиентов на начало',
  'Клиентов на конец',
  'Активных клиентов',
  'Выручка услуг',
  'Выручка клубных карт',
  'Выручка от продаж',
  'Средний доход с клиента',
  'Загрузка, %',
];

/// CSV отчёта «Загрузка тренеров» (разделитель `;`, без BOM).
String buildTrainerLoadCsv(TrainerLoadReport report) {
  final rows = <List<Object?>>[
    [
      'Месяц',
      report.month,
      report.isProvisional ? 'предварительные данные' : 'закрытый месяц',
    ],
    trainerLoadHeaders,
    for (final row in report.rows)
      [
        row.trainerName,
        row.completedLessons,
        _decimal(row.completedHours),
        row.plannedLessons,
        row.cancelledLessons,
        row.individualLessons,
        row.groupLessons,
        row.clientsStart,
        row.clientsEnd,
        row.activeClients,
        _decimal(row.serviceRevenue),
        _decimal(row.clubCardRevenue),
        _decimal(row.totalRevenue),
        _decimal(row.avgRevenuePerClient),
        _decimal(row.loadPercent),
      ],
    [
      'Итого',
      report.totals.completedLessons,
      _decimal(report.totals.completedMinutes / 60),
      report.totals.plannedLessons,
      report.totals.cancelledLessons,
      report.totals.individualLessons,
      report.totals.groupLessons,
      report.totals.clientsStart,
      report.totals.clientsEnd,
      report.totals.activeClients,
      _decimal(report.totals.serviceRevenue),
      _decimal(report.totals.clubCardRevenue),
      _decimal(report.totals.totalRevenue),
      _decimal(report.totals.avgRevenuePerClient),
      '',
    ],
  ];
  return rows.map((row) => row.map(_csvCell).join(';')).join('\r\n');
}

String _decimal(double value) => value.toStringAsFixed(2).replaceAll('.', ',');

String _csvCell(Object? value) {
  final text = value?.toString() ?? '';
  if (text.contains(';') || text.contains('"') || text.contains('\n')) {
    return '"${text.replaceAll('"', '""')}"';
  }
  return text;
}
