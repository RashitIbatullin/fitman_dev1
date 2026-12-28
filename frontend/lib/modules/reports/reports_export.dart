import 'dart:convert';
import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../utils/center_time.dart';
import '../../../utils/export_file_format.dart';
import '../../../utils/pdf_font_loader.dart';
import 'reports_csv.dart';

export '../../../utils/export_file_format.dart' show ExportFileFormat;

extension ReportExportFileName on ExportFileFormat {
  /// Имя файла: «Отчет Загрузка тренеров» + дата и время выгрузки.
  String fileName(DateTime exportedAt) {
    return fileNameFor('Отчет Загрузка тренеров', exportedAt);
  }
}

/// Собирает файл выбранного формата для сохранения.
Future<Uint8List> buildTrainerLoadExport(
  TrainerLoadReport report,
  ExportFileFormat format,
) {
  switch (format) {
    case ExportFileFormat.csv:
      return Future.value(buildTrainerLoadCsvBytes(report));
    case ExportFileFormat.xlsx:
      return Future.value(buildTrainerLoadXlsx(report));
    case ExportFileFormat.pdf:
      return buildTrainerLoadPdf(report);
  }
}

/// CSV с BOM для корректной кириллицы в Excel.
Uint8List buildTrainerLoadCsvBytes(TrainerLoadReport report) {
  return Uint8List.fromList(
    utf8.encode('\uFEFF${buildTrainerLoadCsv(report)}'),
  );
}

/// XLSX с листом показателей и листом пояснений.
Uint8List buildTrainerLoadXlsx(TrainerLoadReport report) {
  final excel = Excel.createExcel();
  final defaultSheet = excel.getDefaultSheet() ?? 'Sheet1';
  if (defaultSheet != 'Тренеры') {
    excel.rename(defaultSheet, 'Тренеры');
  }
  final sheet = excel['Тренеры'];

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

  sheet.setColumnWidth(0, 28);
  for (var i = 1; i < trainerLoadHeaders.length; i++) {
    sheet.setColumnWidth(i, i >= 10 && i <= 13 ? 18 : 14);
  }

  setCell(
    0,
    0,
    TextCellValue('Загрузка тренеров — ${report.month}'),
    style: titleStyle,
  );
  setCell(
    1,
    0,
    TextCellValue(
      'Период: ${report.periodStart} — ${report.periodEnd}. '
      '${report.isProvisional ? 'Предварительные данные' : 'Закрытый месяц'}.',
    ),
    style: noteStyle,
  );

  const headerRow = 3;
  for (var i = 0; i < trainerLoadHeaders.length; i++) {
    setCell(
      headerRow,
      i,
      TextCellValue(trainerLoadHeaders[i]),
      style: headerStyle,
    );
  }

  var rowIndex = headerRow + 1;
  for (final row in report.rows) {
    final name = row.archived ? '${row.trainerName} (архив)' : row.trainerName;
    setCell(rowIndex, 0, TextCellValue(name));
    setCell(rowIndex, 1, IntCellValue(row.completedLessons));
    setCell(rowIndex, 2, DoubleCellValue(row.completedHours));
    setCell(rowIndex, 3, IntCellValue(row.plannedLessons));
    setCell(rowIndex, 4, IntCellValue(row.cancelledLessons));
    setCell(rowIndex, 5, IntCellValue(row.individualLessons));
    setCell(rowIndex, 6, IntCellValue(row.groupLessons));
    setCell(rowIndex, 7, IntCellValue(row.clientsStart));
    setCell(rowIndex, 8, IntCellValue(row.clientsEnd));
    setCell(rowIndex, 9, IntCellValue(row.activeClients));
    setCell(rowIndex, 10, DoubleCellValue(row.serviceRevenue));
    setCell(rowIndex, 11, DoubleCellValue(row.clubCardRevenue));
    setCell(rowIndex, 12, DoubleCellValue(row.totalRevenue));
    setCell(rowIndex, 13, DoubleCellValue(row.avgRevenuePerClient));
    setCell(rowIndex, 14, DoubleCellValue(row.loadPercent));
    rowIndex++;
  }

  final totals = report.totals;
  setCell(rowIndex, 0, TextCellValue('Итого'), style: totalStyle);
  setCell(
    rowIndex,
    1,
    IntCellValue(totals.completedLessons),
    style: totalStyle,
  );
  setCell(
    rowIndex,
    2,
    DoubleCellValue(totals.completedMinutes / 60),
    style: totalStyle,
  );
  setCell(rowIndex, 3, IntCellValue(totals.plannedLessons), style: totalStyle);
  setCell(
    rowIndex,
    4,
    IntCellValue(totals.cancelledLessons),
    style: totalStyle,
  );
  setCell(
    rowIndex,
    5,
    IntCellValue(totals.individualLessons),
    style: totalStyle,
  );
  setCell(rowIndex, 6, IntCellValue(totals.groupLessons), style: totalStyle);
  setCell(rowIndex, 7, IntCellValue(totals.clientsStart), style: totalStyle);
  setCell(rowIndex, 8, IntCellValue(totals.clientsEnd), style: totalStyle);
  setCell(rowIndex, 9, IntCellValue(totals.activeClients), style: totalStyle);
  setCell(
    rowIndex,
    10,
    DoubleCellValue(totals.serviceRevenue),
    style: totalStyle,
  );
  setCell(
    rowIndex,
    11,
    DoubleCellValue(totals.clubCardRevenue),
    style: totalStyle,
  );
  setCell(
    rowIndex,
    12,
    DoubleCellValue(totals.totalRevenue),
    style: totalStyle,
  );
  setCell(
    rowIndex,
    13,
    DoubleCellValue(totals.avgRevenuePerClient),
    style: totalStyle,
  );

  // encode() не запускает браузерную загрузку с шаблонным именем
  // «FlutterExcel.xlsx»: файл сохраняет FilePicker под своим именем.
  final bytes = excel.encode();
  if (bytes == null) {
    throw StateError('Не удалось сформировать XLSX.');
  }
  return Uint8List.fromList(bytes);
}

/// PDF в альбомной ориентации со шрифтом DejaVu Sans (кириллица).
Future<Uint8List> buildTrainerLoadPdf(TrainerLoadReport report) async {
  final regularData = await loadAppPdfFont('DejaVuSans.ttf');
  final boldData = await loadAppPdfFont('DejaVuSans-Bold.ttf');
  final regular = pw.Font.ttf(regularData);
  final bold = pw.Font.ttf(boldData);
  final document = pw.Document(
    theme: pw.ThemeData.withFont(base: regular, bold: bold),
    title: 'Загрузка тренеров — ${report.month}',
  );

  final blue = PdfColor.fromInt(0xFF1976D2);
  final generated = CenterTime.from(report.generatedAt);
  final generatedText =
      '${generated.day.toString().padLeft(2, '0')}.'
      '${generated.month.toString().padLeft(2, '0')}.${generated.year} '
      '${generated.hour.toString().padLeft(2, '0')}:'
      '${generated.minute.toString().padLeft(2, '0')}';
  final totals = report.totals;

  const headers = [
    'Тренер',
    'Занятий',
    'Часов',
    'План',
    'Отмен',
    'Инд./гр.',
    'Клиенты нач./кон.',
    'Активных',
    'Выручка от продаж, ₽',
    'Средний доход, ₽',
    'Загрузка, %',
  ];
  final data = <List<Object?>>[
    for (final row in report.rows)
      [
        row.archived ? '${row.trainerName} (архив)' : row.trainerName,
        row.completedLessons,
        _pdfNumber(row.completedHours),
        row.plannedLessons,
        row.cancelledLessons,
        '${row.individualLessons} / ${row.groupLessons}',
        '${row.clientsStart} / ${row.clientsEnd}',
        row.activeClients,
        _pdfMoney(row.totalRevenue),
        _pdfMoney(row.avgRevenuePerClient),
        '${row.loadPercent.round()}%',
      ],
    [
      'Итого',
      totals.completedLessons,
      _pdfNumber(totals.completedMinutes / 60),
      totals.plannedLessons,
      totals.cancelledLessons,
      '${totals.individualLessons} / ${totals.groupLessons}',
      '${totals.clientsStart} / ${totals.clientsEnd}',
      totals.activeClients,
      _pdfMoney(totals.totalRevenue),
      _pdfMoney(totals.avgRevenuePerClient),
      '',
    ],
  ];

  document.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4.landscape,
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
          'Загрузка тренеров — ${report.month}',
          style: pw.TextStyle(
            fontSize: 18,
            fontWeight: pw.FontWeight.bold,
            color: blue,
          ),
        ),
        pw.SizedBox(height: 4),
        pw.Text(
          'Период: ${report.periodStart} — ${report.periodEnd} · '
          '${report.isProvisional ? 'предварительные данные' : 'закрытый месяц'}',
          style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
        ),
        pw.Text(
          'Снимок построен: $generatedText',
          style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
        ),
        pw.SizedBox(height: 10),
        pw.Text(
          'Тренеров: ${totals.trainers} · Проведено занятий: '
          '${totals.completedLessons} · Часов по табелю: '
          '${_pdfNumber(totals.completedMinutes / 60)} · '
          'Выручка от продаж: ${_pdfMoney(totals.totalRevenue)} ₽ · '
          'Средний доход с клиента: '
          '${_pdfMoney(totals.avgRevenuePerClient)} ₽',
          style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 12),
        pw.TableHelper.fromTextArray(
          headers: headers,
          data: data,
          headerStyle: pw.TextStyle(
            fontSize: 7,
            fontWeight: pw.FontWeight.bold,
            color: PdfColors.white,
          ),
          headerDecoration: pw.BoxDecoration(color: blue),
          headerAlignment: pw.Alignment.center,
          cellStyle: const pw.TextStyle(fontSize: 7),
          cellAlignment: pw.Alignment.centerLeft,
          cellAlignments: {
            for (var i = 1; i < headers.length; i++)
              i: pw.Alignment.centerRight,
          },
          oddRowDecoration: const pw.BoxDecoration(color: PdfColors.grey100),
          border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.4),
          cellPadding: const pw.EdgeInsets.symmetric(
            horizontal: 3,
            vertical: 4,
          ),
        ),
      ],
    ),
  );
  return Uint8List.fromList(await document.save());
}

String _pdfNumber(double value) {
  if (value == value.roundToDouble()) return value.round().toString();
  return value.toStringAsFixed(1).replaceAll('.', ',');
}

String _pdfMoney(double value) {
  final fixed = value.toStringAsFixed(2);
  final parts = fixed.split('.');
  final sign = value < 0 ? '-' : '';
  final digits = parts[0].startsWith('-') ? parts[0].substring(1) : parts[0];
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(' ');
    buffer.write(digits[i]);
  }
  return '$sign$buffer,${parts[1]}';
}
