import 'dart:convert';
import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../utils/export_file_format.dart';
import '../../../utils/pdf_font_loader.dart';
import 'timesheet_csv.dart';

/// Собирает файл табеля в выбранном формате.
Future<Uint8List> buildTimesheetExport(
  TimesheetData data,
  ExportFileFormat format,
) {
  switch (format) {
    case ExportFileFormat.csv:
      return Future.value(buildTimesheetCsvBytes(data));
    case ExportFileFormat.xlsx:
      return Future.value(buildTimesheetXlsx(data));
    case ExportFileFormat.pdf:
      return buildTimesheetPdf(data);
  }
}

/// CSV с BOM для корректной кириллицы в Excel.
Uint8List buildTimesheetCsvBytes(TimesheetData data) {
  return Uint8List.fromList(utf8.encode('\uFEFF${buildTimesheetCsv(data)}'));
}

/// Имя файла табеля: период + дата и время выгрузки.
String timesheetExportFileName(
  TimesheetData data,
  ExportFileFormat format,
  DateTime exportedAt,
) {
  final period = data.from == data.to ? data.from : '${data.from}_${data.to}';
  return format.fileNameFor('Табель $period', exportedAt);
}

/// XLSX с листом «Табель».
Uint8List buildTimesheetXlsx(TimesheetData data) {
  final excel = Excel.createExcel();
  final defaultSheet = excel.getDefaultSheet() ?? 'Sheet1';
  if (defaultSheet != 'Табель') {
    excel.rename(defaultSheet, 'Табель');
  }
  final sheet = excel['Табель'];
  final headers = _exportHeaders(data);

  final titleStyle = CellStyle(
    bold: true,
    fontSize: 14,
    fontColorHex: ExcelColor.fromHexString('FF1976D2'),
  );
  final noteStyle = CellStyle(fontSize: 10, fontColorHex: ExcelColor.black54);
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

  void setCell(int row, int column, CellValue value, {CellStyle? style}) {
    final cell = sheet.cell(
      CellIndex.indexByColumnRow(columnIndex: column, rowIndex: row),
    );
    cell.value = value;
    if (style != null) cell.cellStyle = style;
  }

  sheet.setColumnWidth(0, data.mode == 'single' ? 26 : 24);
  sheet.setColumnWidth(1, 16);
  for (var i = 2; i < headers.length; i++) {
    sheet.setColumnWidth(i, i >= headers.length - 2 ? 14 : 11);
  }

  setCell(0, 0, TextCellValue(_exportTitle(data)), style: titleStyle);
  setCell(
    1,
    0,
    TextCellValue(
      'Период: ${data.from} — ${data.to}. '
      'Сетка: ${_gridLabel(data.grid)}. '
      'Часов: ${_formatMinutes(data.totalMinutes)}. '
      'Занятий: ${data.totalLessons}.',
    ),
    style: noteStyle,
  );

  const headerRow = 3;
  for (var i = 0; i < headers.length; i++) {
    setCell(headerRow, i, TextCellValue(headers[i]), style: headerStyle);
  }

  var rowIndex = headerRow + 1;
  for (final row in data.rows) {
    setCell(rowIndex, 0, TextCellValue(row.title));
    setCell(rowIndex, 1, TextCellValue(row.subtitle ?? ''));
    for (var c = 0; c < data.columns.length; c++) {
      setCell(
        rowIndex,
        2 + c,
        IntCellValue(row.cells[data.columns[c].key] ?? 0),
      );
    }
    setCell(rowIndex, headers.length - 2, IntCellValue(row.totalMinutes));
    setCell(rowIndex, headers.length - 1, IntCellValue(row.lessonCount));
    rowIndex++;
  }

  setCell(rowIndex, 0, TextCellValue('Всего'), style: totalStyle);
  setCell(rowIndex, 1, TextCellValue(''), style: totalStyle);
  for (var c = 0; c < data.columns.length; c++) {
    setCell(
      rowIndex,
      2 + c,
      IntCellValue(data.columnTotals[data.columns[c].key] ?? 0),
      style: totalStyle,
    );
  }
  setCell(
    rowIndex,
    headers.length - 2,
    IntCellValue(data.totalMinutes),
    style: totalStyle,
  );
  setCell(
    rowIndex,
    headers.length - 1,
    IntCellValue(data.totalLessons),
    style: totalStyle,
  );

  final bytes = excel.encode();
  if (bytes == null) {
    throw StateError('Не удалось сформировать XLSX.');
  }
  return Uint8List.fromList(bytes);
}

/// PDF в альбомной ориентации: A4 для обычного табеля, A3 для длинной сетки.
Future<Uint8List> buildTimesheetPdf(TimesheetData data) async {
  final regularData = await loadAppPdfFont('DejaVuSans.ttf');
  final boldData = await loadAppPdfFont('DejaVuSans-Bold.ttf');
  final regular = pw.Font.ttf(regularData);
  final bold = pw.Font.ttf(boldData);
  final document = pw.Document(
    theme: pw.ThemeData.withFont(base: regular, bold: bold),
    title: _exportTitle(data),
  );

  final headers = _exportHeaders(data);
  final totalColumns = headers.length;
  final pageFormat = totalColumns > 18
      ? PdfPageFormat.a3.landscape
      : PdfPageFormat.a4.landscape;
  final fontSize = totalColumns > 30
      ? 5.0
      : totalColumns > 18
      ? 6.0
      : 8.0;
  final blue = PdfColor.fromInt(0xFF1976D2);

  final tableData = <List<Object?>>[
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

  document.addPage(
    pw.MultiPage(
      pageFormat: pageFormat,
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
          _exportTitle(data),
          style: pw.TextStyle(
            fontSize: 18,
            fontWeight: pw.FontWeight.bold,
            color: blue,
          ),
        ),
        pw.SizedBox(height: 4),
        pw.Text(
          'Период: ${data.from} — ${data.to} · Сетка: ${_gridLabel(data.grid)}',
          style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
        ),
        pw.SizedBox(height: 8),
        pw.Text(
          'Часов: ${_formatMinutes(data.totalMinutes)} · '
          'Занятий: ${data.totalLessons} · '
          '${data.mode == 'single' ? 'Клиентов' : 'Сотрудников'}: '
          '${data.rows.length}',
          style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 12),
        pw.TableHelper.fromTextArray(
          headers: headers,
          data: tableData,
          headerStyle: pw.TextStyle(
            fontSize: fontSize,
            fontWeight: pw.FontWeight.bold,
            color: PdfColors.white,
          ),
          headerDecoration: pw.BoxDecoration(color: blue),
          headerAlignment: pw.Alignment.center,
          cellStyle: pw.TextStyle(fontSize: fontSize),
          cellAlignment: pw.Alignment.centerLeft,
          cellAlignments: {
            for (var i = 2; i < headers.length; i++)
              i: pw.Alignment.centerRight,
          },
          columnWidths: {
            0: const pw.FlexColumnWidth(2.4),
            1: const pw.FlexColumnWidth(1.4),
            for (var i = 2; i < headers.length - 2; i++)
              i: const pw.FlexColumnWidth(1),
            headers.length - 2: const pw.FlexColumnWidth(1.25),
            headers.length - 1: const pw.FlexColumnWidth(1.05),
          },
          oddRowDecoration: const pw.BoxDecoration(color: PdfColors.grey100),
          border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.4),
          cellPadding: const pw.EdgeInsets.symmetric(
            horizontal: 2,
            vertical: 3,
          ),
        ),
      ],
    ),
  );
  return Uint8List.fromList(await document.save());
}

List<String> _exportHeaders(TimesheetData data) {
  final nameHeader = data.mode == 'single' ? 'Клиент' : 'Сотрудник';
  final subtitleHeader = data.mode == 'single' ? 'Телефон' : 'Роль';
  return [
    nameHeader,
    subtitleHeader,
    for (final column in data.columns) column.label,
    'Итого, мин',
    'Занятий',
  ];
}

String _exportTitle(TimesheetData data) {
  if (data.mode == 'single') {
    final name = data.employee?.title.trim();
    return name == null || name.isEmpty ? 'Табель сотрудника' : 'Табель: $name';
  }
  return 'Табели сотрудников';
}

String _gridLabel(String grid) => switch (grid) {
  'day' => 'по дням',
  'week' => 'по неделям',
  'month' => 'по месяцам',
  _ => grid,
};

String _formatMinutes(int minutes) {
  if (minutes <= 0) return '0 ч';
  final hours = minutes ~/ 60;
  final rest = minutes % 60;
  if (hours == 0) return '$rest мин';
  if (rest == 0) return '$hours ч';
  return '$hours ч $rest мин';
}
