import 'dart:convert';
import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../utils/export_file_format.dart';
import '../../../utils/pdf_font_loader.dart';

Future<Uint8List> buildServiceSalesExport(
  ServiceSalesReport report,
  ExportFileFormat format,
) {
  switch (format) {
    case ExportFileFormat.csv:
      return Future.value(buildServiceSalesCsvBytes(report));
    case ExportFileFormat.xlsx:
      return Future.value(buildServiceSalesXlsx(report));
    case ExportFileFormat.pdf:
      return buildServiceSalesPdf(report);
  }
}

String serviceSalesExportFileName(
  ExportFileFormat format,
  DateTime exportedAt,
) {
  return format.fileNameFor('Отчет Услуги и пакеты', exportedAt);
}

Uint8List buildServiceSalesCsvBytes(ServiceSalesReport report) {
  final m = report.metrics;
  final rows = <List<Object?>>[
    ['Период', report.periodStart, report.periodEnd],
    [
      'Продано',
      m.totalSold,
      'Оплачено',
      m.totalPaid,
      'Выручка',
      _decimal(m.totalRevenue),
      'Средний чек',
      _decimal(m.averagePrice),
    ],
    [
      'Всего посещений',
      m.totalUses,
      'Использовано',
      m.usedUses,
      'Осталось',
      m.remainingUses,
      'Использовано, %',
      _decimal(m.utilizationPercent),
    ],
    [],
    [
      'Услуга',
      'Тип услуги',
      'Продано',
      'Оплачено',
      'Выручка',
      'Всего посещений',
      'Использовано',
      'Осталось',
      'Использовано, %',
      'Доля выручки, %',
    ],
    for (final item in report.services)
      [
        item.serviceName,
        item.serviceType,
        item.soldCount,
        item.paidCount,
        _decimal(item.revenue),
        item.totalUses,
        item.usedUses,
        item.remainingUses,
        _decimal(item.utilizationPercent),
        _decimal(item.sharePercent),
      ],
  ];
  final csv = rows.map((row) => row.map(_csvCell).join(';')).join('\r\n');
  return Uint8List.fromList(utf8.encode('\uFEFF$csv'));
}

Uint8List buildServiceSalesXlsx(ServiceSalesReport report) {
  final excel = Excel.createExcel();
  final defaultSheet = excel.getDefaultSheet() ?? 'Sheet1';
  if (defaultSheet != 'Услуги') excel.rename(defaultSheet, 'Услуги');
  final sheet = excel['Услуги'];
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

  void setCell(int row, int column, CellValue value, {CellStyle? style}) {
    final cell = sheet.cell(
      CellIndex.indexByColumnRow(columnIndex: column, rowIndex: row),
    );
    cell.value = value;
    if (style != null) cell.cellStyle = style;
  }

  for (var i = 0; i < 10; i++) {
    sheet.setColumnWidth(i, i < 2 ? 34 : 18);
  }

  setCell(0, 0, TextCellValue('Услуги и пакеты'), style: titleStyle);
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
      'Продано: ${m.totalSold} · Оплачено: ${m.totalPaid} · '
      'Выручка: ${_decimal(m.totalRevenue)} ₽ · '
      'Средний чек: ${_decimal(m.averagePrice)} ₽ · '
      'Осталось посещений: ${m.remainingUses} · '
      'Использовано: ${_decimal(m.utilizationPercent)}%',
    ),
    style: noteStyle,
  );

  var rowIndex = 4;
  final headers = [
    'Услуга',
    'Тип услуги',
    'Продано',
    'Оплачено',
    'Выручка',
    'Всего посещений',
    'Использовано',
    'Осталось',
    'Использовано, %',
    'Доля выручки, %',
  ];
  for (var i = 0; i < headers.length; i++) {
    setCell(rowIndex, i, TextCellValue(headers[i]), style: headerStyle);
  }
  rowIndex++;
  for (final item in report.services) {
    setCell(rowIndex, 0, TextCellValue(item.serviceName));
    setCell(rowIndex, 1, TextCellValue(item.serviceType));
    setCell(rowIndex, 2, IntCellValue(item.soldCount));
    setCell(rowIndex, 3, IntCellValue(item.paidCount));
    setCell(rowIndex, 4, DoubleCellValue(item.revenue));
    setCell(rowIndex, 5, IntCellValue(item.totalUses));
    setCell(rowIndex, 6, IntCellValue(item.usedUses));
    setCell(rowIndex, 7, IntCellValue(item.remainingUses));
    setCell(rowIndex, 8, DoubleCellValue(item.utilizationPercent));
    setCell(rowIndex, 9, DoubleCellValue(item.sharePercent));
    rowIndex++;
  }

  final bytes = excel.encode();
  if (bytes == null) throw StateError('Не удалось сформировать XLSX.');
  return Uint8List.fromList(bytes);
}

Future<Uint8List> buildServiceSalesPdf(ServiceSalesReport report) async {
  final regularData = await loadAppPdfFont('DejaVuSans.ttf');
  final boldData = await loadAppPdfFont('DejaVuSans-Bold.ttf');
  final regular = pw.Font.ttf(regularData);
  final bold = pw.Font.ttf(boldData);
  final document = pw.Document(
    theme: pw.ThemeData.withFont(base: regular, bold: bold),
    title: 'Услуги и пакеты',
  );
  final blue = PdfColor.fromInt(0xFF1976D2);
  final m = report.metrics;
  final data = <List<Object?>>[
    for (final item in report.services)
      [
        item.serviceName,
        item.serviceType,
        item.soldCount,
        item.paidCount,
        '${_decimal(item.revenue)} ₽',
        item.remainingUses,
        '${_decimal(item.utilizationPercent)} %',
      ],
  ];
  const headers = [
    'Услуга',
    'Тип услуги',
    'Продано',
    'Оплачено',
    'Выручка',
    'Осталось',
    'Использовано, %',
  ];

  document.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a3.landscape,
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
          'Услуги и пакеты',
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
          'Продано: ${m.totalSold} · Оплачено: ${m.totalPaid} · '
          'Выручка: ${_decimal(m.totalRevenue)} ₽ · '
          'Средний чек: ${_decimal(m.averagePrice)} ₽ · '
          'Осталось посещений: ${m.remainingUses} · '
          'Использовано: ${_decimal(m.utilizationPercent)}%',
          style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 12),
        pw.TableHelper.fromTextArray(
          headers: headers,
          data: data,
          headerStyle: pw.TextStyle(
            fontSize: 7.5,
            fontWeight: pw.FontWeight.bold,
            color: PdfColors.white,
          ),
          headerDecoration: pw.BoxDecoration(color: blue),
          headerAlignment: pw.Alignment.center,
          cellStyle: const pw.TextStyle(fontSize: 7.5),
          cellAlignments: {
            for (var i = 2; i < headers.length; i++)
              i: pw.Alignment.centerRight,
          },
          oddRowDecoration: const pw.BoxDecoration(color: PdfColors.grey100),
          border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.4),
          cellPadding: const pw.EdgeInsets.symmetric(
            horizontal: 4,
            vertical: 4,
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
