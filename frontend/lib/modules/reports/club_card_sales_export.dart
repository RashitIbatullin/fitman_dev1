import 'dart:convert';
import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../utils/export_file_format.dart';
import '../../../utils/pdf_font_loader.dart';

Future<Uint8List> buildClubCardSalesExport(
  ClubCardSalesReport report,
  ExportFileFormat format,
) {
  switch (format) {
    case ExportFileFormat.csv:
      return Future.value(buildClubCardSalesCsvBytes(report));
    case ExportFileFormat.xlsx:
      return Future.value(buildClubCardSalesXlsx(report));
    case ExportFileFormat.pdf:
      return buildClubCardSalesPdf(report);
  }
}

String clubCardSalesExportFileName(
  ExportFileFormat format,
  DateTime exportedAt,
) {
  return format.fileNameFor('Отчет Продажи клубных карт', exportedAt);
}

Uint8List buildClubCardSalesCsvBytes(ClubCardSalesReport report) {
  final m = report.metrics;
  final rows = <List<Object?>>[
    ['Период', report.periodStart, report.periodEnd],
    [
      'Продано карт',
      m.totalSold,
      'Оплачено',
      m.totalPaid,
      'Выручка',
      _decimal(m.totalRevenue),
      'Средний чек',
      _decimal(m.averagePrice),
    ],
    [],
    ['Тариф', 'Продано', 'Оплачено', 'Выручка', 'Доля, %'],
    for (final item in report.tariffs)
      [
        item.tariffName,
        item.soldCount,
        item.paidCount,
        _decimal(item.revenue),
        _decimal(item.sharePercent),
      ],
    [],
    ['Месяц', 'Продано', 'Оплачено', 'Выручка'],
    for (final month in report.monthly)
      [month.month, month.soldCount, month.paidCount, _decimal(month.revenue)],
  ];
  final csv = rows.map((row) => row.map(_csvCell).join(';')).join('\r\n');
  return Uint8List.fromList(utf8.encode('\uFEFF$csv'));
}

Uint8List buildClubCardSalesXlsx(ClubCardSalesReport report) {
  final excel = Excel.createExcel();
  final defaultSheet = excel.getDefaultSheet() ?? 'Sheet1';
  if (defaultSheet != 'Клубные карты') {
    excel.rename(defaultSheet, 'Клубные карты');
  }
  final sheet = excel['Клубные карты'];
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

  for (var i = 0; i < 5; i++) {
    sheet.setColumnWidth(i, i == 0 ? 34 : 18);
  }

  setCell(0, 0, TextCellValue('Продажи клубных карт'), style: titleStyle);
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
      'Средний чек: ${_decimal(m.averagePrice)} ₽',
    ),
    style: noteStyle,
  );

  var rowIndex = 4;
  setCell(rowIndex, 0, TextCellValue('По тарифам'), style: titleStyle);
  rowIndex++;
  for (final header in const [
    'Тариф',
    'Продано',
    'Оплачено',
    'Выручка',
    'Доля, %',
  ]) {
    final column = const [
      'Тариф',
      'Продано',
      'Оплачено',
      'Выручка',
      'Доля, %',
    ].indexOf(header);
    setCell(rowIndex, column, TextCellValue(header), style: headerStyle);
  }
  rowIndex++;
  for (final item in report.tariffs) {
    setCell(rowIndex, 0, TextCellValue(item.tariffName));
    setCell(rowIndex, 1, IntCellValue(item.soldCount));
    setCell(rowIndex, 2, IntCellValue(item.paidCount));
    setCell(rowIndex, 3, DoubleCellValue(item.revenue));
    setCell(rowIndex, 4, DoubleCellValue(item.sharePercent));
    rowIndex++;
  }

  rowIndex++;
  setCell(rowIndex, 0, TextCellValue('По месяцам'), style: titleStyle);
  rowIndex++;
  for (final header in const ['Месяц', 'Продано', 'Оплачено', 'Выручка']) {
    final column = const [
      'Месяц',
      'Продано',
      'Оплачено',
      'Выручка',
    ].indexOf(header);
    setCell(rowIndex, column, TextCellValue(header), style: headerStyle);
  }
  rowIndex++;
  for (final month in report.monthly) {
    setCell(rowIndex, 0, TextCellValue(month.month));
    setCell(rowIndex, 1, IntCellValue(month.soldCount));
    setCell(rowIndex, 2, IntCellValue(month.paidCount));
    setCell(rowIndex, 3, DoubleCellValue(month.revenue));
    rowIndex++;
  }

  final bytes = excel.encode();
  if (bytes == null) throw StateError('Не удалось сформировать XLSX.');
  return Uint8List.fromList(bytes);
}

Future<Uint8List> buildClubCardSalesPdf(ClubCardSalesReport report) async {
  final regularData = await loadAppPdfFont('DejaVuSans.ttf');
  final boldData = await loadAppPdfFont('DejaVuSans-Bold.ttf');
  final regular = pw.Font.ttf(regularData);
  final bold = pw.Font.ttf(boldData);
  final document = pw.Document(
    theme: pw.ThemeData.withFont(base: regular, bold: bold),
    title: 'Продажи клубных карт',
  );
  final blue = PdfColor.fromInt(0xFF1976D2);
  final m = report.metrics;
  final tariffData = <List<Object?>>[
    for (final item in report.tariffs)
      [
        item.tariffName,
        item.soldCount,
        item.paidCount,
        '${_decimal(item.revenue)} ₽',
        '${_decimal(item.sharePercent)} %',
      ],
  ];
  final monthData = <List<Object?>>[
    for (final month in report.monthly)
      [
        month.month,
        month.soldCount,
        month.paidCount,
        '${_decimal(month.revenue)} ₽',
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
          'Продажи клубных карт',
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
          'Средний чек: ${_decimal(m.averagePrice)} ₽',
          style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 12),
        pw.Text(
          'По тарифам',
          style: pw.TextStyle(
            fontSize: 12,
            fontWeight: pw.FontWeight.bold,
            color: blue,
          ),
        ),
        pw.SizedBox(height: 4),
        pw.TableHelper.fromTextArray(
          headers: const ['Тариф', 'Продано', 'Оплачено', 'Выручка', 'Доля, %'],
          data: tariffData,
          headerStyle: pw.TextStyle(
            fontSize: 8.5,
            fontWeight: pw.FontWeight.bold,
            color: PdfColors.white,
          ),
          headerDecoration: pw.BoxDecoration(color: blue),
          headerAlignment: pw.Alignment.center,
          cellStyle: const pw.TextStyle(fontSize: 8.5),
          cellAlignments: {
            for (var i = 1; i < 5; i++) i: pw.Alignment.centerRight,
          },
          oddRowDecoration: const pw.BoxDecoration(color: PdfColors.grey100),
          border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.4),
          cellPadding: const pw.EdgeInsets.symmetric(
            horizontal: 5,
            vertical: 5,
          ),
        ),
        pw.SizedBox(height: 12),
        pw.Text(
          'По месяцам',
          style: pw.TextStyle(
            fontSize: 12,
            fontWeight: pw.FontWeight.bold,
            color: blue,
          ),
        ),
        pw.SizedBox(height: 4),
        pw.TableHelper.fromTextArray(
          headers: const ['Месяц', 'Продано', 'Оплачено', 'Выручка'],
          data: monthData,
          headerStyle: pw.TextStyle(
            fontSize: 8.5,
            fontWeight: pw.FontWeight.bold,
            color: PdfColors.white,
          ),
          headerDecoration: pw.BoxDecoration(color: blue),
          headerAlignment: pw.Alignment.center,
          cellStyle: const pw.TextStyle(fontSize: 8.5),
          cellAlignments: {
            for (var i = 1; i < 4; i++) i: pw.Alignment.centerRight,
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
