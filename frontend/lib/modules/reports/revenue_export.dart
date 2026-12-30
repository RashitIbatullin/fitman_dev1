import 'dart:convert';
import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../utils/export_file_format.dart';
import '../../../utils/pdf_font_loader.dart';

/// Формирует файл отчёта «Выручка и платежи».
Future<Uint8List> buildRevenueExport(
  RevenueReport report,
  ExportFileFormat format,
) {
  switch (format) {
    case ExportFileFormat.csv:
      return Future.value(buildRevenueCsvBytes(report));
    case ExportFileFormat.xlsx:
      return Future.value(buildRevenueXlsx(report));
    case ExportFileFormat.pdf:
      return buildRevenuePdf(report);
  }
}

String revenueExportFileName(ExportFileFormat format, DateTime exportedAt) {
  return format.fileNameFor('Отчет Выручка и платежи', exportedAt);
}

/// CSV с BOM: сводка, месяцы и структура выручки.
Uint8List buildRevenueCsvBytes(RevenueReport report) {
  final metrics = report.metrics;
  final rows = <List<Object?>>[
    ['Период', report.periodStart, report.periodEnd],
    [
      'Выручка',
      _money(metrics.totalRevenue),
      'Выручка услуг',
      _money(metrics.serviceRevenue),
      'Выручка клубных карт',
      _money(metrics.clubCardRevenue),
    ],
    [
      'Оплаченных продаж',
      metrics.paidSalesCount,
      'Продаж услуг',
      metrics.serviceSalesCount,
      'Продаж клубных карт',
      metrics.clubCardSalesCount,
    ],
    [
      'Средний чек',
      _money(metrics.averageCheck),
      'Выручка предыдущего периода',
      _money(metrics.previousPeriodRevenue),
      'Динамика',
      _growth(metrics.revenueGrowthPercent),
    ],
    [],
    ['Месяц', 'Выручка услуг', 'Клубные карты', 'Итого', 'Оплаченных продаж'],
    for (final month in report.monthly)
      [
        month.month,
        _money(month.serviceRevenue),
        _money(month.clubCardRevenue),
        _money(month.totalRevenue),
        month.paidSalesCount,
      ],
    [],
    ['Тип услуги', 'Выручка', 'Продаж', 'Доля, %'],
    for (final item in report.breakdown)
      [
        item.label,
        _money(item.amount),
        item.count,
        _decimal(item.sharePercent),
      ],
  ];
  final csv = rows.map((row) => row.map(_csvCell).join(';')).join('\r\n');
  return Uint8List.fromList(utf8.encode('\uFEFF$csv'));
}

/// XLSX с одним листом «Выручка»: сводка, месяцы и структура.
Uint8List buildRevenueXlsx(RevenueReport report) {
  final excel = Excel.createExcel();
  final defaultSheet = excel.getDefaultSheet() ?? 'Sheet1';
  if (defaultSheet != 'Выручка') excel.rename(defaultSheet, 'Выручка');
  final sheet = excel['Выручка'];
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
  final barStyle = CellStyle(
    bold: true,
    fontColorHex: ExcelColor.fromHexString('FF1976D2'),
  );

  void setCell(int row, int column, CellValue value, {CellStyle? style}) {
    final cell = sheet.cell(
      CellIndex.indexByColumnRow(columnIndex: column, rowIndex: row),
    );
    cell.value = value;
    if (style != null) cell.cellStyle = style;
  }

  for (var i = 0; i < 7; i++) {
    sheet.setColumnWidth(i, i == 0 ? 36 : 20);
  }

  setCell(0, 0, TextCellValue('Выручка и платежи'), style: titleStyle);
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
      'Выручка: ${_money(metrics.totalRevenue)} · '
      'Услуги: ${_money(metrics.serviceRevenue)} · '
      'Клубные карты: ${_money(metrics.clubCardRevenue)} · '
      'Продаж: ${metrics.paidSalesCount} · '
      'Средний чек: ${_money(metrics.averageCheck)} · '
      'Динамика: ${_growth(metrics.revenueGrowthPercent)}',
    ),
    style: noteStyle,
  );

  var rowIndex = 4;
  setCell(rowIndex, 0, TextCellValue('По месяцам'), style: sectionStyle);
  rowIndex++;
  final monthHeaders = [
    'Месяц',
    'Выручка услуг',
    'Клубные карты',
    'Итого',
    'Оплаченных продаж',
  ];
  for (var i = 0; i < monthHeaders.length; i++) {
    setCell(rowIndex, i, TextCellValue(monthHeaders[i]), style: headerStyle);
  }
  rowIndex++;
  for (final month in report.monthly) {
    setCell(rowIndex, 0, TextCellValue(month.month));
    setCell(rowIndex, 1, DoubleCellValue(month.serviceRevenue));
    setCell(rowIndex, 2, DoubleCellValue(month.clubCardRevenue));
    setCell(rowIndex, 3, DoubleCellValue(month.totalRevenue));
    setCell(rowIndex, 4, IntCellValue(month.paidSalesCount));
    rowIndex++;
  }
  if (report.monthly.isNotEmpty) {
    setCell(rowIndex, 0, TextCellValue('Итого'), style: totalStyle);
    setCell(
      rowIndex,
      1,
      DoubleCellValue(metrics.serviceRevenue),
      style: totalStyle,
    );
    setCell(
      rowIndex,
      2,
      DoubleCellValue(metrics.clubCardRevenue),
      style: totalStyle,
    );
    setCell(
      rowIndex,
      3,
      DoubleCellValue(metrics.totalRevenue),
      style: totalStyle,
    );
    setCell(
      rowIndex,
      4,
      IntCellValue(metrics.paidSalesCount),
      style: totalStyle,
    );
    rowIndex++;
  }

  rowIndex++;
  setCell(rowIndex, 0, TextCellValue('Структура выручки'), style: sectionStyle);
  rowIndex++;
  final breakdownHeaders = [
    'Тип услуги',
    'Выручка',
    'Продаж',
    'Доля, %',
    'Диаграмма',
  ];
  for (var i = 0; i < breakdownHeaders.length; i++) {
    setCell(
      rowIndex,
      i,
      TextCellValue(breakdownHeaders[i]),
      style: headerStyle,
    );
  }
  rowIndex++;
  for (final item in report.breakdown) {
    setCell(rowIndex, 0, TextCellValue(item.label));
    setCell(rowIndex, 1, DoubleCellValue(item.amount));
    setCell(rowIndex, 2, IntCellValue(item.count));
    setCell(rowIndex, 3, DoubleCellValue(item.sharePercent));
    final blocks = item.sharePercent <= 0
        ? 0
        : (item.sharePercent / 5).ceil().clamp(1, 20).toInt();
    setCell(rowIndex, 4, TextCellValue('█' * blocks), style: barStyle);
    rowIndex++;
  }
  if (report.breakdown.isNotEmpty) {
    setCell(rowIndex, 0, TextCellValue('Итого'), style: totalStyle);
    setCell(
      rowIndex,
      1,
      DoubleCellValue(metrics.totalRevenue),
      style: totalStyle,
    );
    setCell(
      rowIndex,
      2,
      IntCellValue(metrics.paidSalesCount),
      style: totalStyle,
    );
    setCell(rowIndex, 3, DoubleCellValue(100), style: totalStyle);
    rowIndex++;
  }

  final bytes = excel.encode();
  if (bytes == null) throw StateError('Не удалось сформировать XLSX.');
  return Uint8List.fromList(bytes);
}

/// PDF в альбомной ориентации A4: сводка, месяцы, структура и диаграмма.
Future<Uint8List> buildRevenuePdf(RevenueReport report) async {
  final regularData = await loadAppPdfFont('DejaVuSans.ttf');
  final boldData = await loadAppPdfFont('DejaVuSans-Bold.ttf');
  final regular = pw.Font.ttf(regularData);
  final bold = pw.Font.ttf(boldData);
  final document = pw.Document(
    theme: pw.ThemeData.withFont(base: regular, bold: bold),
    title: 'Выручка и платежи',
  );
  final blue = PdfColor.fromInt(0xFF1976D2);
  final metrics = report.metrics;

  final monthData = <List<Object?>>[
    for (final month in report.monthly)
      [
        month.month,
        _money(month.serviceRevenue),
        _money(month.clubCardRevenue),
        _money(month.totalRevenue),
        month.paidSalesCount,
      ],
  ];
  final breakdownData = <List<Object?>>[
    for (final item in report.breakdown)
      [
        item.label,
        _money(item.amount),
        item.count,
        '${_decimal(item.sharePercent)} %',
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
          'Выручка и платежи',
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
          'Выручка: ${_money(metrics.totalRevenue)} · '
          'Услуги: ${_money(metrics.serviceRevenue)} · '
          'Клубные карты: ${_money(metrics.clubCardRevenue)} · '
          'Продаж: ${metrics.paidSalesCount} · '
          'Средний чек: ${_money(metrics.averageCheck)} · '
          'Динамика: ${_growth(metrics.revenueGrowthPercent)}',
          style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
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
        _pdfTable(
          headers: const [
            'Месяц',
            'Выручка услуг',
            'Клубные карты',
            'Итого',
            'Оплаченных продаж',
          ],
          data: monthData,
          color: blue,
        ),
        pw.SizedBox(height: 12),
        pw.Text(
          'Структура выручки',
          style: pw.TextStyle(
            fontSize: 12,
            fontWeight: pw.FontWeight.bold,
            color: blue,
          ),
        ),
        pw.SizedBox(height: 4),
        _pdfTable(
          headers: const ['Тип услуги', 'Выручка', 'Продаж', 'Доля, %'],
          data: breakdownData,
          color: blue,
        ),
        if (report.breakdown.isNotEmpty) ...[
          pw.SizedBox(height: 12),
          pw.Center(
            child: pw.SizedBox(
              width: 220,
              height: 220,
              child: pw.Chart(
                grid: pw.PieGrid(),
                datasets: [
                  for (var i = 0; i < report.breakdown.length; i++)
                    pw.PieDataSet(
                      value: report.breakdown[i].amount,
                      color: _pieColors[i % _pieColors.length],
                    ),
                ],
              ),
            ),
          ),
          pw.SizedBox(height: 10),
          pw.Wrap(
            spacing: 16,
            runSpacing: 6,
            children: [
              for (var i = 0; i < report.breakdown.length; i++)
                pw.Row(
                  mainAxisSize: pw.MainAxisSize.min,
                  children: [
                    pw.Container(
                      width: 9,
                      height: 9,
                      color: _pieColors[i % _pieColors.length],
                    ),
                    pw.SizedBox(width: 4),
                    pw.Text(
                      '${report.breakdown[i].label} — '
                      '${_money(report.breakdown[i].amount)} · '
                      '${_decimal(report.breakdown[i].sharePercent)} %',
                      style: const pw.TextStyle(fontSize: 8.5),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ],
    ),
  );
  return Uint8List.fromList(await document.save());
}

const List<PdfColor> _pieColors = [
  PdfColor.fromInt(0xFF1976D2),
  PdfColor.fromInt(0xFFEF6C00),
  PdfColor.fromInt(0xFF2E7D32),
  PdfColor.fromInt(0xFF6A1B9A),
  PdfColor.fromInt(0xFF00838F),
  PdfColor.fromInt(0xFFC62828),
  PdfColor.fromInt(0xFF5D4037),
  PdfColor.fromInt(0xFF455A64),
];

pw.Widget _pdfTable({
  required List<String> headers,
  required List<List<Object?>> data,
  required PdfColor color,
}) {
  return pw.TableHelper.fromTextArray(
    headers: headers,
    data: data,
    headerStyle: pw.TextStyle(
      fontSize: 8.5,
      fontWeight: pw.FontWeight.bold,
      color: PdfColors.white,
    ),
    headerDecoration: pw.BoxDecoration(color: color),
    headerAlignment: pw.Alignment.center,
    cellStyle: const pw.TextStyle(fontSize: 8.5),
    cellAlignments: {
      for (var i = 1; i < headers.length; i++) i: pw.Alignment.centerRight,
    },
    oddRowDecoration: const pw.BoxDecoration(color: PdfColors.grey100),
    border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.4),
    cellPadding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 5),
  );
}

String _growth(double? value) {
  if (value == null) return '—';
  final text = value.abs().toStringAsFixed(1).replaceAll('.', ',');
  if (value > 0) return '+$text %';
  if (value < 0) return '−$text %';
  return '0,0 %';
}

String _money(double value) => '${_int(value.round())} ₽';

String _int(int value) {
  final sign = value < 0 ? '-' : '';
  final digits = value.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(' ');
    buffer.write(digits[i]);
  }
  return '$sign$buffer';
}

String _decimal(double value) => value.toStringAsFixed(1).replaceAll('.', ',');

String _csvCell(Object? value) {
  final text = value?.toString() ?? '';
  if (text.contains(';') || text.contains('"') || text.contains('\n')) {
    return '"${text.replaceAll('"', '""')}"';
  }
  return text;
}
