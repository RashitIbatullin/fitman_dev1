import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../utils/export_file_format.dart';
import '../../../utils/pdf_font_loader.dart';

/// Формирует файл отчёта «Посещаемость и прогресс клиентов».
Future<Uint8List> buildClientProgressExport(
  ClientProgressReport report,
  ExportFileFormat format, {
  String? clientName,
  String? trainerName,
}) {
  switch (format) {
    case ExportFileFormat.csv:
      return Future.value(buildClientProgressCsvBytes(report));
    case ExportFileFormat.xlsx:
      return Future.value(
        buildClientProgressXlsx(
          report,
          clientName: clientName,
          trainerName: trainerName,
        ),
      );
    case ExportFileFormat.pdf:
      return buildClientProgressPdf(
        report,
        clientName: clientName,
        trainerName: trainerName,
      );
  }
}

String clientProgressExportFileName(
  ExportFileFormat format,
  DateTime exportedAt,
) {
  return format.fileNameFor(
    'Отчет Посещаемость и прогресс клиентов',
    exportedAt,
  );
}

/// CSV с BOM; сначала сводка, затем месяцы и клиенты.
Uint8List buildClientProgressCsvBytes(ClientProgressReport report) {
  final metrics = report.metrics;
  final rows = <List<Object?>>[
    ['Период', report.periodStart, report.periodEnd],
    [
      'Запланировано занятий',
      metrics.plannedLessons,
      'Проведено занятий',
      metrics.attendedLessons,
      'Пропущено занятий',
      metrics.missedLessons,
    ],
    [
      'Посещаемость, %',
      _decimal(metrics.attendancePercent),
      'Активных клиентов',
      metrics.activeClients,
      'Занятий в неделю на клиента',
      _decimal(metrics.avgLessonsPerWeekPerClient),
    ],
    [
      'Среднее изменение веса, кг',
      _decimalOrEmpty(metrics.avgWeightChange),
      'Среднее изменение талии',
      _decimalOrEmpty(metrics.avgWaistChange),
      'Клиентов с замерами',
      metrics.clientsWithMeasurements,
    ],
    [
      'Потреблено ккал',
      metrics.caloriesConsumed,
      'Затрачено ккал',
      metrics.caloriesBurned,
      'Баланс ккал',
      metrics.calorieBalance,
    ],
    [],
    [
      'Месяц',
      'План занятий',
      'Проведено занятий',
      'Посещаемость, %',
      'Потреблено ккал',
      'Затрачено ккал',
      'Баланс ккал',
    ],
    for (final month in report.chartData)
      [
        month.month,
        month.plannedLessons,
        month.attendedLessons,
        _decimal(month.attendancePercent),
        month.caloriesConsumed,
        month.caloriesBurned,
        month.calorieBalance,
      ],
    [],
    [
      'Клиент',
      'План занятий',
      'Проведено занятий',
      'Пропущено занятий',
      'Посещаемость, %',
      'Вес в начале',
      'Вес в конце',
      'Изменение веса',
      'Изменение талии',
      'Изменение груди',
      'Изменение бёдер',
      'Изменение плеч',
      'Потреблено ккал',
      'Затрачено ккал',
      'Баланс ккал',
    ],
    for (final client in report.clients)
      [
        client.clientName,
        client.plannedLessons,
        client.attendedLessons,
        client.missedLessons,
        _decimal(client.attendancePercent),
        _decimalOrEmpty(client.weightStart),
        _decimalOrEmpty(client.weightEnd),
        _decimalOrEmpty(client.weightChange),
        client.waistChange,
        client.chestChange,
        client.hipsChange,
        client.shouldersChange,
        client.caloriesConsumed,
        client.caloriesBurned,
        client.calorieBalance,
      ],
  ];
  final csv = rows.map((row) => row.map(_csvCell).join(';')).join('\r\n');
  return Uint8List.fromList(utf8.encode('\uFEFF$csv'));
}

/// XLSX с одним листом «Прогресс»: сводка, клиенты, месяцы и график.
Uint8List buildClientProgressXlsx(
  ClientProgressReport report, {
  String? clientName,
  String? trainerName,
}) {
  final excel = Excel.createExcel();
  final defaultSheet = excel.getDefaultSheet() ?? 'Sheet1';
  if (defaultSheet != 'Прогресс') {
    excel.rename(defaultSheet, 'Прогресс');
  }
  final sheet = excel['Прогресс'];
  final metrics = report.metrics;

  final titleStyle = CellStyle(
    bold: true,
    fontSize: 14,
    fontColorHex: ExcelColor.fromHexString('FF1976D2'),
  );
  final noteStyle = CellStyle(fontSize: 10, fontColorHex: ExcelColor.black54);
  final sectionStyle = CellStyle(
    bold: true,
    fontSize: 12,
    fontColorHex: ExcelColor.fromHexString('FF1976D2'),
  );
  final headerStyle = CellStyle(
    bold: true,
    fontColorHex: ExcelColor.white,
    backgroundColorHex: ExcelColor.fromHexString('FF1976D2'),
    horizontalAlign: HorizontalAlign.Center,
    verticalAlign: VerticalAlign.Center,
    textWrapping: TextWrapping.WrapText,
  );
  final totalStyle = CellStyle(
    bold: true,
    backgroundColorHex: ExcelColor.fromHexString('FFE3F2FD'),
  );
  final consumedBarStyle = CellStyle(
    bold: true,
    fontSize: 10,
    fontColorHex: ExcelColor.fromHexString('FF1976D2'),
  );
  final burnedBarStyle = CellStyle(
    bold: true,
    fontSize: 10,
    fontColorHex: ExcelColor.fromHexString('FFEF6C00'),
  );

  void setCell(int row, int column, CellValue value, {CellStyle? style}) {
    final cell = sheet.cell(
      CellIndex.indexByColumnRow(columnIndex: column, rowIndex: row),
    );
    cell.value = value;
    if (style != null) cell.cellStyle = style;
  }

  for (var i = 0; i < 15; i++) {
    sheet.setColumnWidth(i, i == 0 ? 28 : 15);
  }

  setCell(
    0,
    0,
    TextCellValue('Посещаемость и прогресс клиентов'),
    style: titleStyle,
  );
  setCell(
    1,
    0,
    TextCellValue('Период: ${report.periodStart} — ${report.periodEnd}'),
    style: noteStyle,
  );
  setCell(
    2,
    0,
    TextCellValue(_filtersLine(clientName, trainerName)),
    style: noteStyle,
  );
  setCell(
    3,
    0,
    TextCellValue(
      'Проведено занятий: ${metrics.attendedLessons} · '
      'План: ${metrics.plannedLessons} · '
      'Посещаемость: ${_decimal(metrics.attendancePercent)}% · '
      'Активных клиентов: ${metrics.activeClients} · '
      'Занятий в неделю на клиента: '
      '${_decimal(metrics.avgLessonsPerWeekPerClient)} · '
      'Баланс калорий: ${metrics.calorieBalance}',
    ),
    style: noteStyle,
  );

  var rowIndex = 5;
  setCell(rowIndex, 0, TextCellValue('По клиентам'), style: sectionStyle);
  rowIndex++;
  final clientHeaders = [
    'Клиент',
    'План занятий',
    'Проведено занятий',
    'Пропущено занятий',
    'Посещаемость, %',
    'Вес в начале',
    'Вес в конце',
    'Изменение веса',
    'Изменение талии',
    'Изменение груди',
    'Изменение бёдер',
    'Изменение плеч',
    'Потреблено ккал',
    'Затрачено ккал',
    'Баланс ккал',
  ];
  for (var i = 0; i < clientHeaders.length; i++) {
    setCell(rowIndex, i, TextCellValue(clientHeaders[i]), style: headerStyle);
  }
  rowIndex++;
  for (final client in report.clients) {
    setCell(rowIndex, 0, TextCellValue(client.clientName));
    setCell(rowIndex, 1, IntCellValue(client.plannedLessons));
    setCell(rowIndex, 2, IntCellValue(client.attendedLessons));
    setCell(rowIndex, 3, IntCellValue(client.missedLessons));
    setCell(rowIndex, 4, DoubleCellValue(client.attendancePercent));
    if (client.weightStart != null) {
      setCell(rowIndex, 5, DoubleCellValue(client.weightStart!));
    }
    if (client.weightEnd != null) {
      setCell(rowIndex, 6, DoubleCellValue(client.weightEnd!));
    }
    if (client.weightChange != null) {
      setCell(rowIndex, 7, DoubleCellValue(client.weightChange!));
    }
    if (client.waistChange != null) {
      setCell(rowIndex, 8, IntCellValue(client.waistChange!));
    }
    if (client.chestChange != null) {
      setCell(rowIndex, 9, IntCellValue(client.chestChange!));
    }
    if (client.hipsChange != null) {
      setCell(rowIndex, 10, IntCellValue(client.hipsChange!));
    }
    if (client.shouldersChange != null) {
      setCell(rowIndex, 11, IntCellValue(client.shouldersChange!));
    }
    setCell(rowIndex, 12, IntCellValue(client.caloriesConsumed));
    setCell(rowIndex, 13, IntCellValue(client.caloriesBurned));
    setCell(rowIndex, 14, IntCellValue(client.calorieBalance));
    rowIndex++;
  }

  if (report.clients.isNotEmpty) {
    setCell(rowIndex, 0, TextCellValue('Итого'), style: totalStyle);
    setCell(
      rowIndex,
      1,
      IntCellValue(metrics.plannedLessons),
      style: totalStyle,
    );
    setCell(
      rowIndex,
      2,
      IntCellValue(metrics.attendedLessons),
      style: totalStyle,
    );
    setCell(
      rowIndex,
      3,
      IntCellValue(metrics.missedLessons),
      style: totalStyle,
    );
    setCell(
      rowIndex,
      4,
      DoubleCellValue(metrics.attendancePercent),
      style: totalStyle,
    );
    setCell(
      rowIndex,
      12,
      IntCellValue(metrics.caloriesConsumed),
      style: totalStyle,
    );
    setCell(
      rowIndex,
      13,
      IntCellValue(metrics.caloriesBurned),
      style: totalStyle,
    );
    setCell(
      rowIndex,
      14,
      IntCellValue(metrics.calorieBalance),
      style: totalStyle,
    );
    rowIndex++;
  }

  rowIndex++;
  setCell(rowIndex, 0, TextCellValue('По месяцам'), style: sectionStyle);
  rowIndex++;
  final monthHeaders = [
    'Месяц',
    'План занятий',
    'Проведено занятий',
    'Посещаемость, %',
    'Потреблено ккал',
    'Затрачено ккал',
    'Баланс ккал',
  ];
  for (var i = 0; i < monthHeaders.length; i++) {
    setCell(rowIndex, i, TextCellValue(monthHeaders[i]), style: headerStyle);
  }
  rowIndex++;
  for (final month in report.chartData) {
    setCell(rowIndex, 0, TextCellValue(month.month));
    setCell(rowIndex, 1, IntCellValue(month.plannedLessons));
    setCell(rowIndex, 2, IntCellValue(month.attendedLessons));
    setCell(rowIndex, 3, DoubleCellValue(month.attendancePercent));
    setCell(rowIndex, 4, IntCellValue(month.caloriesConsumed));
    setCell(rowIndex, 5, IntCellValue(month.caloriesBurned));
    setCell(rowIndex, 6, IntCellValue(month.calorieBalance));
    rowIndex++;
  }

  rowIndex++;
  setCell(
    rowIndex,
    0,
    TextCellValue('График калорий по месяцам'),
    style: sectionStyle,
  );
  rowIndex++;
  if (report.chartData.isEmpty) {
    setCell(rowIndex, 0, TextCellValue('Нет данных для графика.'));
  } else {
    setCell(rowIndex, 0, TextCellValue('Месяц'), style: headerStyle);
    setCell(rowIndex, 1, TextCellValue('Показатель'), style: headerStyle);
    setCell(rowIndex, 2, TextCellValue('ккал'), style: headerStyle);
    setCell(rowIndex, 3, TextCellValue('График'), style: headerStyle);
    rowIndex++;
    var maxValue = 1;
    for (final month in report.chartData) {
      maxValue = math.max(maxValue, month.caloriesConsumed);
      maxValue = math.max(maxValue, month.caloriesBurned);
    }
    for (final month in report.chartData) {
      setCell(rowIndex, 0, TextCellValue(month.month));
      setCell(rowIndex, 1, TextCellValue('Потреблено'));
      setCell(rowIndex, 2, IntCellValue(month.caloriesConsumed));
      setCell(
        rowIndex,
        3,
        TextCellValue(_bar(month.caloriesConsumed, maxValue)),
        style: consumedBarStyle,
      );
      rowIndex++;
      setCell(rowIndex, 1, TextCellValue('Затрачено'));
      setCell(rowIndex, 2, IntCellValue(month.caloriesBurned));
      setCell(
        rowIndex,
        3,
        TextCellValue(_bar(month.caloriesBurned, maxValue)),
        style: burnedBarStyle,
      );
      rowIndex++;
    }
  }

  final bytes = excel.encode();
  if (bytes == null) {
    throw StateError('Не удалось сформировать XLSX.');
  }
  return Uint8List.fromList(bytes);
}

/// PDF в альбомной ориентации A3: сводка, клиенты, месяцы и график внизу.
Future<Uint8List> buildClientProgressPdf(
  ClientProgressReport report, {
  String? clientName,
  String? trainerName,
}) async {
  final regularData = await loadAppPdfFont('DejaVuSans.ttf');
  final boldData = await loadAppPdfFont('DejaVuSans-Bold.ttf');
  final regular = pw.Font.ttf(regularData);
  final bold = pw.Font.ttf(boldData);
  final document = pw.Document(
    theme: pw.ThemeData.withFont(base: regular, bold: bold),
    title: 'Посещаемость и прогресс клиентов',
  );
  final blue = PdfColor.fromInt(0xFF1976D2);
  final orange = PdfColor.fromInt(0xFFEF6C00);
  final metrics = report.metrics;

  final monthHeaders = [
    'Месяц',
    'План занятий',
    'Проведено занятий',
    'Посещаемость, %',
    'Потреблено ккал',
    'Затрачено ккал',
    'Баланс ккал',
  ];
  final monthData = <List<Object?>>[
    for (final month in report.chartData)
      [
        month.month,
        month.plannedLessons,
        month.attendedLessons,
        _decimal(month.attendancePercent),
        month.caloriesConsumed,
        month.caloriesBurned,
        month.calorieBalance,
      ],
  ];
  final clientHeaders = [
    'Клиент',
    'Проведено / план',
    'Посещаемость, %',
    'Вес нач.',
    'Вес кон.',
    'Δ веса',
    'Δ талии',
    'Δ груди',
    'Δ бёдер',
    'Баланс ккал',
  ];
  final clientData = <List<Object?>>[
    for (final client in report.clients)
      [
        client.clientName,
        '${client.attendedLessons} / ${client.plannedLessons}',
        _decimal(client.attendancePercent),
        _decimalOrDash(client.weightStart),
        _decimalOrDash(client.weightEnd),
        _decimalOrDash(client.weightChange),
        _intOrDash(client.waistChange),
        _intOrDash(client.chestChange),
        _intOrDash(client.hipsChange),
        client.calorieBalance,
      ],
  ];

  document.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a3.landscape,
      margin: const pw.EdgeInsets.fromLTRB(24, 24, 24, 18),
      footer: (context) => pw.Container(
        alignment: pw.Alignment.centerRight,
        padding: const pw.EdgeInsets.only(top: 6),
        child: pw.Text(
          'Стр. ${context.pageNumber} из ${context.pagesCount}',
          style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
        ),
      ),
      build: (context) => [
        pw.Text(
          'Посещаемость и прогресс клиентов',
          style: pw.TextStyle(
            fontSize: 18,
            fontWeight: pw.FontWeight.bold,
            color: blue,
          ),
        ),
        pw.SizedBox(height: 4),
        pw.Text(
          'Период: ${report.periodStart} — ${report.periodEnd}',
          style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
        ),
        pw.SizedBox(height: 3),
        pw.Text(
          _filtersLine(clientName, trainerName),
          style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
        ),
        pw.SizedBox(height: 10),
        pw.Text(
          'Проведено занятий: ${metrics.attendedLessons} · '
          'План: ${metrics.plannedLessons} · '
          'Посещаемость: ${_decimal(metrics.attendancePercent)}% · '
          'Активных клиентов: ${metrics.activeClients} · '
          'Занятий в неделю на клиента: '
          '${_decimal(metrics.avgLessonsPerWeekPerClient)} · '
          'Баланс калорий: ${metrics.calorieBalance}',
          style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 12),
        pw.Text(
          'По клиентам',
          style: pw.TextStyle(
            fontSize: 12,
            fontWeight: pw.FontWeight.bold,
            color: blue,
          ),
        ),
        pw.SizedBox(height: 4),
        if (clientData.isEmpty)
          pw.Text('Нет данных за период.')
        else
          _pdfTable(headers: clientHeaders, data: clientData, color: blue),
        pw.SizedBox(height: 14),
        pw.Text(
          'По месяцам',
          style: pw.TextStyle(
            fontSize: 12,
            fontWeight: pw.FontWeight.bold,
            color: blue,
          ),
        ),
        pw.SizedBox(height: 4),
        _pdfTable(headers: monthHeaders, data: monthData, color: blue),
        pw.SizedBox(height: 14),
        pw.Text(
          'График калорий по месяцам',
          style: pw.TextStyle(
            fontSize: 12,
            fontWeight: pw.FontWeight.bold,
            color: blue,
          ),
        ),
        pw.SizedBox(height: 5),
        _pdfCaloriesChart(
          report.chartData,
          consumedColor: blue,
          burnedColor: orange,
        ),
      ],
    ),
  );
  return Uint8List.fromList(await document.save());
}

pw.Widget _pdfTable({
  required List<String> headers,
  required List<List<Object?>> data,
  required PdfColor color,
}) {
  return pw.TableHelper.fromTextArray(
    headers: headers,
    data: data,
    headerStyle: pw.TextStyle(
      fontSize: 7.5,
      fontWeight: pw.FontWeight.bold,
      color: PdfColors.white,
    ),
    headerDecoration: pw.BoxDecoration(color: color),
    headerAlignment: pw.Alignment.center,
    cellStyle: const pw.TextStyle(fontSize: 7.5),
    cellAlignments: {
      for (var i = 1; i < headers.length; i++) i: pw.Alignment.centerRight,
    },
    oddRowDecoration: const pw.BoxDecoration(color: PdfColors.grey100),
    border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.4),
    cellPadding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 4),
  );
}

String _filtersLine(String? clientName, String? trainerName) {
  return 'Фильтры: клиент — ${clientName ?? 'Все клиенты'}; '
      'тренер — ${trainerName ?? 'Все тренеры'}';
}

String _bar(int value, int maxValue) {
  if (value <= 0) return '';
  final length = ((value / maxValue) * 24).ceil().clamp(1, 24).toInt();
  return '█' * length;
}

String _exportMonthLabel(String month) {
  if (month.length < 7) return month;
  final monthNumber = int.tryParse(month.substring(5, 7)) ?? 0;
  const names = [
    'янв',
    'фев',
    'мар',
    'апр',
    'май',
    'июн',
    'июл',
    'авг',
    'сен',
    'окт',
    'ноя',
    'дек',
  ];
  if (monthNumber < 1 || monthNumber > 12) return month;
  return '${names[monthNumber - 1]} ${month.substring(2, 4)}';
}

pw.Widget _pdfCaloriesChart(
  List<ClientProgressChartPoint> data, {
  required PdfColor consumedColor,
  required PdfColor burnedColor,
}) {
  if (data.isEmpty) {
    return pw.Text('Нет данных для графика.');
  }
  var maxValue = 1;
  for (final point in data) {
    maxValue = math.max(maxValue, point.caloriesConsumed);
    maxValue = math.max(maxValue, point.caloriesBurned);
  }
  return pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.stretch,
    children: [
      pw.Row(
        children: [
          _pdfLegend(color: consumedColor, title: 'Потреблено'),
          pw.SizedBox(width: 14),
          _pdfLegend(color: burnedColor, title: 'Затрачено'),
        ],
      ),
      pw.SizedBox(height: 6),
      pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.end,
        children: [
          for (final point in data)
            pw.Expanded(
              child: pw.Column(
                mainAxisAlignment: pw.MainAxisAlignment.end,
                children: [
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.center,
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Container(
                        width: 12,
                        height: point.caloriesConsumed == 0
                            ? 0
                            : math.max(
                                2,
                                110 * point.caloriesConsumed / maxValue,
                              ),
                        color: consumedColor,
                      ),
                      pw.SizedBox(width: 4),
                      pw.Container(
                        width: 12,
                        height: point.caloriesBurned == 0
                            ? 0
                            : math.max(
                                2,
                                110 * point.caloriesBurned / maxValue,
                              ),
                        color: burnedColor,
                      ),
                    ],
                  ),
                  pw.SizedBox(height: 3),
                  pw.Text(
                    _exportMonthLabel(point.month),
                    style: const pw.TextStyle(fontSize: 7),
                  ),
                ],
              ),
            ),
        ],
      ),
    ],
  );
}

pw.Widget _pdfLegend({required PdfColor color, required String title}) {
  return pw.Row(
    mainAxisSize: pw.MainAxisSize.min,
    children: [
      pw.Container(width: 9, height: 9, color: color),
      pw.SizedBox(width: 4),
      pw.Text(title, style: const pw.TextStyle(fontSize: 8)),
    ],
  );
}

String _decimal(double value) => value.toStringAsFixed(1).replaceAll('.', ',');

String _decimalOrEmpty(double? value) => value == null ? '' : _decimal(value);

String _decimalOrDash(double? value) =>
    value == null ? '—' : value.toStringAsFixed(1).replaceAll('.', ',');

String _intOrDash(int? value) => value == null ? '—' : value.toString();

String _csvCell(Object? value) {
  final text = value?.toString() ?? '';
  if (text.contains(';') || text.contains('"') || text.contains('\n')) {
    return '"${text.replaceAll('"', '""')}"';
  }
  return text;
}
