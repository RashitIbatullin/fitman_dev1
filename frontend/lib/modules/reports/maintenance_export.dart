import 'dart:convert';
import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../utils/export_file_format.dart';
import '../../../utils/pdf_font_loader.dart';

Future<Uint8List> buildMaintenanceExport(
  MaintenanceReport report,
  ExportFileFormat format,
) {
  switch (format) {
    case ExportFileFormat.csv:
      return Future.value(buildMaintenanceCsvBytes(report));
    case ExportFileFormat.xlsx:
      return Future.value(buildMaintenanceXlsx(report));
    case ExportFileFormat.pdf:
      return buildMaintenancePdf(report);
  }
}

String maintenanceExportFileName(ExportFileFormat format, DateTime exportedAt) {
  return format.fileNameFor('Отчет Обслуживание оборудования', exportedAt);
}

Uint8List buildMaintenanceCsvBytes(MaintenanceReport report) {
  final m = report.metrics;
  final rows = <List<Object?>>[
    ['Период', report.periodStart, report.periodEnd],
    [
      'Обслуживаний',
      m.totalCount,
      'Завершено',
      m.completedCount,
      'Часы работ',
      _decimal(m.actualHours),
      'Плановые часы',
      _decimal(m.standardHours),
      'Часы простоя',
      _decimal(m.downtimeHours),
    ],
    [],
    [
      'Тип оборудования',
      'Обслуживаний',
      'Завершено',
      'Часы работ',
      'Плановые часы',
      'Часы простоя',
    ],
    for (final type in report.types)
      [
        type.typeName,
        type.maintenanceCount,
        type.completedCount,
        _decimal(type.actualHours),
        _decimal(type.standardHours),
        _decimal(type.downtimeHours),
      ],
  ];
  final csv = rows.map((row) => row.map(_csvCell).join(';')).join('\r\n');
  return Uint8List.fromList(utf8.encode('\uFEFF$csv'));
}

Uint8List buildMaintenanceXlsx(MaintenanceReport report) {
  final excel = Excel.createExcel();
  final defaultSheet = excel.getDefaultSheet() ?? 'Sheet1';
  if (defaultSheet != 'Обслуживание') {
    excel.rename(defaultSheet, 'Обслуживание');
  }
  final sheet = excel['Обслуживание'];
  final m = report.metrics;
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

  for (var i = 0; i < 6; i++) {
    sheet.setColumnWidth(i, i == 0 ? 34 : 18);
  }

  setCell(0, 0, TextCellValue('Обслуживание оборудования'), style: titleStyle);
  setCell(
    1,
    0,
    TextCellValue('Период: ${report.periodStart} — ${report.periodEnd}'),
    style: noteStyle,
  );
  setCell(
    2,
    0,
    TextCellValue(
      'Обслуживаний: ${m.totalCount} · Завершено: ${m.completedCount} · '
      'Часы работ: ${_decimal(m.actualHours)} · '
      'Плановые часы: ${_decimal(m.standardHours)} · '
      'Простои: ${_decimal(m.downtimeHours)} ч',
    ),
    style: noteStyle,
  );

  var rowIndex = 4;
  final headers = [
    'Тип оборудования',
    'Обслуживаний',
    'Завершено',
    'Часы работ',
    'Плановые часы',
    'Часы простоя',
  ];
  for (var i = 0; i < headers.length; i++) {
    setCell(rowIndex, i, TextCellValue(headers[i]), style: headerStyle);
  }
  rowIndex++;
  for (final type in report.types) {
    setCell(rowIndex, 0, TextCellValue(type.typeName));
    setCell(rowIndex, 1, IntCellValue(type.maintenanceCount));
    setCell(rowIndex, 2, IntCellValue(type.completedCount));
    setCell(rowIndex, 3, DoubleCellValue(type.actualHours));
    setCell(rowIndex, 4, DoubleCellValue(type.standardHours));
    setCell(rowIndex, 5, DoubleCellValue(type.downtimeHours));
    rowIndex++;
  }
  setCell(rowIndex, 0, TextCellValue('Итого'), style: totalStyle);
  setCell(rowIndex, 1, IntCellValue(m.totalCount), style: totalStyle);
  setCell(rowIndex, 2, IntCellValue(m.completedCount), style: totalStyle);
  setCell(rowIndex, 3, DoubleCellValue(m.actualHours), style: totalStyle);
  setCell(rowIndex, 4, DoubleCellValue(m.standardHours), style: totalStyle);
  setCell(rowIndex, 5, DoubleCellValue(m.downtimeHours), style: totalStyle);

  final bytes = excel.encode();
  if (bytes == null) throw StateError('Не удалось сформировать XLSX.');
  return Uint8List.fromList(bytes);
}

Future<Uint8List> buildMaintenancePdf(MaintenanceReport report) async {
  final regularData = await loadAppPdfFont('DejaVuSans.ttf');
  final boldData = await loadAppPdfFont('DejaVuSans-Bold.ttf');
  final regular = pw.Font.ttf(regularData);
  final bold = pw.Font.ttf(boldData);
  final document = pw.Document(
    theme: pw.ThemeData.withFont(base: regular, bold: bold),
    title: 'Обслуживание оборудования',
  );
  final blue = PdfColor.fromInt(0xFF1976D2);
  final m = report.metrics;
  final data = <List<Object?>>[
    for (final type in report.types)
      [
        type.typeName,
        type.maintenanceCount,
        type.completedCount,
        _decimal(type.actualHours),
        _decimal(type.standardHours),
        _decimal(type.downtimeHours),
      ],
  ];
  const headers = [
    'Тип оборудования',
    'Обслуживаний',
    'Завершено',
    'Часы работ',
    'Плановые часы',
    'Часы простоя',
  ];

  document.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4.landscape,
      margin: const pw.EdgeInsets.fromLTRB(22, 22, 22, 16),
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
          'Обслуживание оборудования',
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
        pw.SizedBox(height: 10),
        pw.Text(
          'Обслуживаний: ${m.totalCount} · Завершено: ${m.completedCount} · '
          'Часы работ: ${_decimal(m.actualHours)} · '
          'Плановые часы: ${_decimal(m.standardHours)} · '
          'Простои: ${_decimal(m.downtimeHours)} ч',
          style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 12),
        if (report.types.isEmpty)
          pw.Text('Нет данных за период.')
        else
          pw.TableHelper.fromTextArray(
            headers: headers,
            data: data,
            headerStyle: pw.TextStyle(
              fontSize: 8.5,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.white,
            ),
            headerDecoration: pw.BoxDecoration(color: blue),
            headerAlignment: pw.Alignment.center,
            cellStyle: const pw.TextStyle(fontSize: 8.5),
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

String _decimal(double value) => value.toStringAsFixed(1).replaceAll('.', ',');

String _csvCell(Object? value) {
  final text = value?.toString() ?? '';
  if (text.contains(';') || text.contains('"') || text.contains('\n')) {
    return '"${text.replaceAll('"', '""')}"';
  }
  return text;
}
