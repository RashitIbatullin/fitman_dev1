import 'dart:convert';
import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../utils/export_file_format.dart';
import '../../../utils/pdf_font_loader.dart';

Future<Uint8List> buildPayrollExport(
  PayrollReport report,
  ExportFileFormat format,
) {
  switch (format) {
    case ExportFileFormat.csv:
      return Future.value(buildPayrollCsvBytes(report));
    case ExportFileFormat.xlsx:
      return Future.value(buildPayrollXlsx(report));
    case ExportFileFormat.pdf:
      return buildPayrollPdf(report);
  }
}

String payrollExportFileName(ExportFileFormat format, DateTime exportedAt) {
  return format.fileNameFor('Отчет Табель для расчета зарплаты', exportedAt);
}

Uint8List buildPayrollCsvBytes(PayrollReport report) {
  final metrics = report.metrics;
  final rows = <List<Object?>>[
    ['Период', report.periodStart, report.periodEnd],
    [
      'Сотрудников',
      metrics.totalEmployees,
      'Занятий',
      metrics.totalLessons,
      'Индивидуальных',
      metrics.totalIndividualLessons,
      'Групповых',
      metrics.totalGroupLessons,
      'Отработано минут',
      metrics.totalWorkedMinutes,
      'Отработано часов',
      _decimal(metrics.totalWorkedMinutes / 60),
    ],
    [],
    [
      'Сотрудник',
      'Индивидуальных',
      'Групповых',
      'Всего занятий',
      'Часы',
      'Минуты',
      'Доля, %',
    ],
    for (final employee in report.employees)
      [
        employee.employeeName,
        employee.individualLessons,
        employee.groupLessons,
        employee.lessonCount,
        _decimal(employee.workedMinutes / 60),
        employee.workedMinutes,
        _decimal(employee.sharePercent),
      ],
  ];
  final csv = rows.map((row) => row.map(_csvCell).join(';')).join('\r\n');
  return Uint8List.fromList(utf8.encode('\uFEFF$csv'));
}

Uint8List buildPayrollXlsx(PayrollReport report) {
  final excel = Excel.createExcel();
  final defaultSheet = excel.getDefaultSheet() ?? 'Sheet1';
  if (defaultSheet != 'Табель') excel.rename(defaultSheet, 'Табель');
  final sheet = excel['Табель'];
  final metrics = report.metrics;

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

  for (var i = 0; i < 7; i++) {
    sheet.setColumnWidth(i, i == 0 ? 38 : 20);
  }

  setCell(
    0,
    0,
    TextCellValue('Табель для расчёта зарплаты'),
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
    TextCellValue(
      'Сотрудников: ${metrics.totalEmployees} · '
      'Занятий: ${metrics.totalLessons} · '
      'Индивидуальных: ${metrics.totalIndividualLessons} · '
      'Групповых: ${metrics.totalGroupLessons} · '
      'Отработано часов: ${_decimal(metrics.totalWorkedMinutes / 60)} · '
      'Минут: ${metrics.totalWorkedMinutes}',
    ),
    style: noteStyle,
  );

  var rowIndex = 4;
  final headers = [
    'Сотрудник',
    'Индивидуальных',
    'Групповых',
    'Всего занятий',
    'Часы',
    'Минуты',
    'Доля, %',
  ];
  for (var i = 0; i < headers.length; i++) {
    setCell(rowIndex, i, TextCellValue(headers[i]), style: headerStyle);
  }
  rowIndex++;
  for (final employee in report.employees) {
    setCell(rowIndex, 0, TextCellValue(employee.employeeName));
    setCell(rowIndex, 1, IntCellValue(employee.individualLessons));
    setCell(rowIndex, 2, IntCellValue(employee.groupLessons));
    setCell(rowIndex, 3, IntCellValue(employee.lessonCount));
    setCell(rowIndex, 4, DoubleCellValue(employee.workedMinutes / 60));
    setCell(rowIndex, 5, IntCellValue(employee.workedMinutes));
    setCell(rowIndex, 6, DoubleCellValue(employee.sharePercent));
    rowIndex++;
  }
  setCell(rowIndex, 0, TextCellValue('Итого'), style: totalStyle);
  setCell(
    rowIndex,
    1,
    IntCellValue(metrics.totalIndividualLessons),
    style: totalStyle,
  );
  setCell(
    rowIndex,
    2,
    IntCellValue(metrics.totalGroupLessons),
    style: totalStyle,
  );
  setCell(rowIndex, 3, IntCellValue(metrics.totalLessons), style: totalStyle);
  setCell(
    rowIndex,
    4,
    DoubleCellValue(metrics.totalWorkedMinutes / 60),
    style: totalStyle,
  );
  setCell(
    rowIndex,
    5,
    IntCellValue(metrics.totalWorkedMinutes),
    style: totalStyle,
  );
  setCell(rowIndex, 6, DoubleCellValue(100), style: totalStyle);

  final bytes = excel.encode();
  if (bytes == null) throw StateError('Не удалось сформировать XLSX.');
  return Uint8List.fromList(bytes);
}

Future<Uint8List> buildPayrollPdf(PayrollReport report) async {
  final regularData = await loadAppPdfFont('DejaVuSans.ttf');
  final boldData = await loadAppPdfFont('DejaVuSans-Bold.ttf');
  final regular = pw.Font.ttf(regularData);
  final bold = pw.Font.ttf(boldData);
  final document = pw.Document(
    theme: pw.ThemeData.withFont(base: regular, bold: bold),
    title: 'Табель для расчёта зарплаты',
  );
  final blue = PdfColor.fromInt(0xFF1976D2);
  final metrics = report.metrics;
  final data = <List<Object?>>[
    for (final employee in report.employees)
      [
        employee.employeeName,
        employee.individualLessons,
        employee.groupLessons,
        employee.lessonCount,
        _decimal(employee.workedMinutes / 60),
        employee.workedMinutes,
        _decimal(employee.sharePercent),
      ],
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
          'Табель для расчёта зарплаты',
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
          'Сотрудников: ${metrics.totalEmployees} · '
          'Занятий: ${metrics.totalLessons} · '
          'Индивидуальных: ${metrics.totalIndividualLessons} · '
          'Групповых: ${metrics.totalGroupLessons} · '
          'Отработано часов: ${_decimal(metrics.totalWorkedMinutes / 60)} · '
          'Минут: ${metrics.totalWorkedMinutes}',
          style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 12),
        pw.TableHelper.fromTextArray(
          headers: const [
            'Сотрудник',
            'Индивидуальных',
            'Групповых',
            'Всего занятий',
            'Часы',
            'Минуты',
            'Доля, %',
          ],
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
            for (var i = 1; i < 7; i++) i: pw.Alignment.centerRight,
          },
          oddRowDecoration: const pw.BoxDecoration(color: PdfColors.grey100),
          border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.4),
          cellPadding: const pw.EdgeInsets.symmetric(
            horizontal: 5,
            vertical: 5,
          ),
        ),
        pw.SizedBox(height: 14),
        pw.Text(
          'Доля часов по сотрудникам',
          style: pw.TextStyle(
            fontSize: 12,
            fontWeight: pw.FontWeight.bold,
            color: blue,
          ),
        ),
        pw.SizedBox(height: 5),
        _pdfEmployeeShareBars(report),
      ],
    ),
  );
  return Uint8List.fromList(await document.save());
}

pw.Widget _pdfEmployeeShareBars(PayrollReport report) {
  final items = [
    for (final employee in report.employees)
      if (employee.sharePercent > 0) employee,
  ]..sort((a, b) => b.sharePercent.compareTo(a.sharePercent));
  if (items.isEmpty) {
    return pw.Text('Нет данных для диаграммы.');
  }
  var maxValue = 1.0;
  for (final employee in items) {
    if (employee.sharePercent > maxValue) maxValue = employee.sharePercent;
  }
  return pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.stretch,
    children: [
      for (final employee in items)
        pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 2),
          child: pw.Row(
            children: [
              pw.SizedBox(
                width: 170,
                child: pw.Text(
                  employee.employeeName,
                  style: const pw.TextStyle(fontSize: 8),
                ),
              ),
              pw.SizedBox(
                width: 320,
                child: pw.Row(
                  children: [
                    pw.Container(
                      width:
                          320 *
                          (employee.sharePercent / maxValue).clamp(0.0, 1.0),
                      height: 10,
                      color: PdfColor.fromInt(0xFF1976D2),
                    ),
                    pw.Container(
                      width:
                          320 *
                          (1 -
                              (employee.sharePercent / maxValue).clamp(
                                0.0,
                                1.0,
                              )),
                      height: 10,
                      color: PdfColors.grey200,
                    ),
                  ],
                ),
              ),
              pw.SizedBox(width: 8),
              pw.SizedBox(
                width: 50,
                child: pw.Text(
                  '${_decimal(employee.sharePercent)} %',
                  textAlign: pw.TextAlign.right,
                  style: const pw.TextStyle(fontSize: 8),
                ),
              ),
            ],
          ),
        ),
    ],
  );
}

String _decimal(double value) => value.toStringAsFixed(1).replaceAll('.', ',');

String _csvCell(Object? value) {
  final text = value?.toString() ?? '';
  if (text.contains(';') || text.contains('"') || text.contains('\n')) {
    return '"${text.replaceAll('"', '""')}"';
  }
  return text;
}
