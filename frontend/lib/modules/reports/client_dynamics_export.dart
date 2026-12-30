import 'dart:convert';
import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../utils/export_file_format.dart';
import '../../../utils/pdf_font_loader.dart';

/// Формирует файл отчёта «Динамика клиентской базы».
Future<Uint8List> buildClientDynamicsExport(
  ClientDynamicsReport report,
  ExportFileFormat format,
) {
  switch (format) {
    case ExportFileFormat.csv:
      return Future.value(buildClientDynamicsCsvBytes(report));
    case ExportFileFormat.xlsx:
      return Future.value(buildClientDynamicsXlsx(report));
    case ExportFileFormat.pdf:
      return buildClientDynamicsPdf(report);
  }
}

String clientDynamicsExportFileName(
  ExportFileFormat format,
  DateTime exportedAt,
) {
  return format.fileNameFor('Отчет Динамика клиентской базы', exportedAt);
}

/// CSV с BOM и разделителем `;`.
Uint8List buildClientDynamicsCsvBytes(ClientDynamicsReport report) {
  final rows = <List<Object?>>[
    ['Период', report.periodStart, report.periodEnd],
    [
      'Месяц',
      'Новые клиенты',
      'Активные клиенты',
      'Ушедшие клиенты',
      'Клиентов на конец',
    ],
    for (final month in report.chartData)
      [
        month.month,
        month.newClients,
        month.activeClients,
        month.churnedClients,
        month.totalClientsEnd,
      ],
    [
      'За период',
      report.metrics.newClients,
      report.metrics.activeClients,
      report.metrics.churnedClients,
      report.metrics.totalClientsEnd,
    ],
  ];
  final csv = rows.map((row) => row.map(_csvCell).join(';')).join('\r\n');
  return Uint8List.fromList(utf8.encode('\uFEFF$csv'));
}

/// XLSX с одним листом «Динамика».
Uint8List buildClientDynamicsXlsx(ClientDynamicsReport report) {
  final excel = Excel.createExcel();
  final defaultSheet = excel.getDefaultSheet() ?? 'Sheet1';
  if (defaultSheet != 'Динамика') {
    excel.rename(defaultSheet, 'Динамика');
  }
  final sheet = excel['Динамика'];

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

  sheet.setColumnWidth(0, 20);
  sheet.setColumnWidth(1, 18);
  sheet.setColumnWidth(2, 18);
  sheet.setColumnWidth(3, 18);
  sheet.setColumnWidth(4, 20);

  setCell(0, 0, TextCellValue('Динамика клиентской базы'), style: titleStyle);
  setCell(
    1,
    0,
    TextCellValue(
      'Период: ${report.periodStart} — ${report.periodEnd}. '
      'Порог ухода: ${report.churnDays} дней.',
    ),
    style: noteStyle,
  );

  const headerRow = 3;
  final headers = [
    'Месяц',
    'Новые клиенты',
    'Активные клиенты',
    'Ушедшие клиенты',
    'Клиентов на конец',
  ];
  for (var i = 0; i < headers.length; i++) {
    setCell(headerRow, i, TextCellValue(headers[i]), style: headerStyle);
  }

  var rowIndex = headerRow + 1;
  for (final month in report.chartData) {
    setCell(rowIndex, 0, TextCellValue(month.month));
    setCell(rowIndex, 1, IntCellValue(month.newClients));
    setCell(rowIndex, 2, IntCellValue(month.activeClients));
    setCell(rowIndex, 3, IntCellValue(month.churnedClients));
    setCell(rowIndex, 4, IntCellValue(month.totalClientsEnd));
    rowIndex++;
  }

  setCell(rowIndex, 0, TextCellValue('За период'), style: totalStyle);
  setCell(
    rowIndex,
    1,
    IntCellValue(report.metrics.newClients),
    style: totalStyle,
  );
  setCell(
    rowIndex,
    2,
    IntCellValue(report.metrics.activeClients),
    style: totalStyle,
  );
  setCell(
    rowIndex,
    3,
    IntCellValue(report.metrics.churnedClients),
    style: totalStyle,
  );
  setCell(
    rowIndex,
    4,
    IntCellValue(report.metrics.totalClientsEnd),
    style: totalStyle,
  );

  final bytes = excel.encode();
  if (bytes == null) {
    throw StateError('Не удалось сформировать XLSX.');
  }
  return Uint8List.fromList(bytes);
}

/// PDF в альбомной ориентации с таблицей по месяцам.
Future<Uint8List> buildClientDynamicsPdf(ClientDynamicsReport report) async {
  final regularData = await loadAppPdfFont('DejaVuSans.ttf');
  final boldData = await loadAppPdfFont('DejaVuSans-Bold.ttf');
  final regular = pw.Font.ttf(regularData);
  final bold = pw.Font.ttf(boldData);
  final document = pw.Document(
    theme: pw.ThemeData.withFont(base: regular, bold: bold),
    title: 'Динамика клиентской базы',
  );
  final blue = PdfColor.fromInt(0xFF1976D2);
  final headers = [
    'Месяц',
    'Новые клиенты',
    'Активные клиенты',
    'Ушедшие клиенты',
    'Клиентов на конец',
  ];
  final tableData = <List<Object?>>[
    for (final month in report.chartData)
      [
        month.month,
        month.newClients,
        month.activeClients,
        month.churnedClients,
        month.totalClientsEnd,
      ],
    [
      'За период',
      report.metrics.newClients,
      report.metrics.activeClients,
      report.metrics.churnedClients,
      report.metrics.totalClientsEnd,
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
          'Динамика клиентской базы',
          style: pw.TextStyle(
            fontSize: 18,
            fontWeight: pw.FontWeight.bold,
            color: blue,
          ),
        ),
        pw.SizedBox(height: 4),
        pw.Text(
          'Период: ${report.periodStart} — ${report.periodEnd} · '
          'Порог ухода: ${report.churnDays} дней',
          style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
        ),
        pw.SizedBox(height: 10),
        pw.Text(
          'Новые за период: ${report.metrics.newClients} · '
          'Активные за период: ${report.metrics.activeClients} · '
          'Ушедшие: ${report.metrics.churnedClients} · '
          'Клиентов на конец: ${report.metrics.totalClientsEnd}',
          style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 12),
        pw.TableHelper.fromTextArray(
          headers: headers,
          data: tableData,
          headerStyle: pw.TextStyle(
            fontSize: 8,
            fontWeight: pw.FontWeight.bold,
            color: PdfColors.white,
          ),
          headerDecoration: pw.BoxDecoration(color: blue),
          headerAlignment: pw.Alignment.center,
          cellStyle: const pw.TextStyle(fontSize: 8),
          cellAlignments: {
            for (var i = 1; i < headers.length; i++)
              i: pw.Alignment.centerRight,
          },
          oddRowDecoration: const pw.BoxDecoration(color: PdfColors.grey100),
          border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.4),
          cellPadding: const pw.EdgeInsets.symmetric(
            horizontal: 5,
            vertical: 5,
          ),
        ),
      ],
    ),
  );
  return Uint8List.fromList(await document.save());
}

String _csvCell(Object? value) {
  final text = value?.toString() ?? '';
  if (text.contains(';') || text.contains('"') || text.contains('\n')) {
    return '"${text.replaceAll('"', '""')}"';
  }
  return text;
}
