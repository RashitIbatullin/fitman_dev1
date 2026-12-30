import 'dart:convert';
import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../utils/export_file_format.dart';
import '../../../utils/pdf_font_loader.dart';

Future<Uint8List> buildGroupActivityExport(
  GroupActivityReport report,
  ExportFileFormat format,
) {
  switch (format) {
    case ExportFileFormat.csv:
      return Future.value(buildGroupActivityCsvBytes(report));
    case ExportFileFormat.xlsx:
      return Future.value(buildGroupActivityXlsx(report));
    case ExportFileFormat.pdf:
      return buildGroupActivityPdf(report);
  }
}

String groupActivityExportFileName(
  ExportFileFormat format,
  DateTime exportedAt,
) {
  return format.fileNameFor('Отчет Группы состав и посещаемость', exportedAt);
}

Uint8List buildGroupActivityCsvBytes(GroupActivityReport report) {
  final m = report.metrics;
  final rows = <List<Object?>>[
    ['Период', report.periodStart, report.periodEnd],
    [
      'Групп',
      m.totalGroups,
      'Участников',
      m.totalMembers,
      'Мест',
      m.totalSeats,
      'Средняя заполненность, %',
      _decimal(m.averageFillPercent),
    ],
    [
      'Занятий',
      m.totalLessons,
      'Проведено',
      m.completedLessons,
      'Посещений',
      m.attendedCount,
      'Посещаемость, %',
      _decimal(m.attendancePercent),
    ],
    [],
    [
      'Группа',
      'Участники',
      'Мест',
      'Заполненность, %',
      'Занятий',
      'Проведено',
      'Посещений',
      'Посещаемость, %',
      'Вступило',
      'Вышло',
    ],
    for (final item in report.groups)
      [
        item.groupName,
        item.membersCount,
        item.maxParticipants,
        _decimal(item.fillPercent),
        item.lessonCount,
        item.completedLessons,
        item.attendedCount,
        _decimal(item.attendancePercent),
        item.joinedCount,
        item.leftCount,
      ],
  ];
  final csv = rows.map((row) => row.map(_csvCell).join(';')).join('\r\n');
  return Uint8List.fromList(utf8.encode('\uFEFF$csv'));
}

Uint8List buildGroupActivityXlsx(GroupActivityReport report) {
  final excel = Excel.createExcel();
  final defaultSheet = excel.getDefaultSheet() ?? 'Sheet1';
  if (defaultSheet != 'Группы') excel.rename(defaultSheet, 'Группы');
  final sheet = excel['Группы'];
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
    sheet.setColumnWidth(i, i == 0 ? 34 : 18);
  }

  setCell(
    0,
    0,
    TextCellValue('Группы: состав и посещаемость'),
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
      'Групп: ${m.totalGroups} · Участников: ${m.totalMembers} · '
      'Мест: ${m.totalSeats} · Средняя заполненность: '
      '${_decimal(m.averageFillPercent)}% · Занятий: ${m.totalLessons} · '
      'Проведено: ${m.completedLessons} · Посещений: ${m.attendedCount} · '
      'Посещаемость: ${_decimal(m.attendancePercent)}%',
    ),
    style: noteStyle,
  );

  var rowIndex = 4;
  final headers = [
    'Группа',
    'Участники',
    'Мест',
    'Заполненность, %',
    'Занятий',
    'Проведено',
    'Посещений',
    'Посещаемость, %',
    'Вступило',
    'Вышло',
  ];
  for (var i = 0; i < headers.length; i++) {
    setCell(rowIndex, i, TextCellValue(headers[i]), style: headerStyle);
  }
  rowIndex++;
  for (final item in report.groups) {
    setCell(rowIndex, 0, TextCellValue(item.groupName));
    setCell(rowIndex, 1, IntCellValue(item.membersCount));
    setCell(rowIndex, 2, IntCellValue(item.maxParticipants));
    setCell(rowIndex, 3, DoubleCellValue(item.fillPercent));
    setCell(rowIndex, 4, IntCellValue(item.lessonCount));
    setCell(rowIndex, 5, IntCellValue(item.completedLessons));
    setCell(rowIndex, 6, IntCellValue(item.attendedCount));
    setCell(rowIndex, 7, DoubleCellValue(item.attendancePercent));
    setCell(rowIndex, 8, IntCellValue(item.joinedCount));
    setCell(rowIndex, 9, IntCellValue(item.leftCount));
    rowIndex++;
  }

  final bytes = excel.encode();
  if (bytes == null) throw StateError('Не удалось сформировать XLSX.');
  return Uint8List.fromList(bytes);
}

Future<Uint8List> buildGroupActivityPdf(GroupActivityReport report) async {
  final regularData = await loadAppPdfFont('DejaVuSans.ttf');
  final boldData = await loadAppPdfFont('DejaVuSans-Bold.ttf');
  final regular = pw.Font.ttf(regularData);
  final bold = pw.Font.ttf(boldData);
  final document = pw.Document(
    theme: pw.ThemeData.withFont(base: regular, bold: bold),
    title: 'Группы: состав и посещаемость',
  );
  final blue = PdfColor.fromInt(0xFF1976D2);
  final m = report.metrics;
  final data = <List<Object?>>[
    for (final item in report.groups)
      [
        item.groupName,
        item.membersCount,
        item.maxParticipants,
        '${_decimal(item.fillPercent)} %',
        item.completedLessons,
        item.attendedCount,
        '${_decimal(item.attendancePercent)} %',
      ],
  ];
  const headers = [
    'Группа',
    'Участники',
    'Мест',
    'Заполненность, %',
    'Проведено',
    'Посещений',
    'Посещаемость, %',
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
          'Группы: состав и посещаемость',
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
          'Групп: ${m.totalGroups} · Участников: ${m.totalMembers} · '
          'Мест: ${m.totalSeats} · Средняя заполненность: '
          '${_decimal(m.averageFillPercent)}% · Занятий: ${m.totalLessons} · '
          'Проведено: ${m.completedLessons} · Посещений: ${m.attendedCount} · '
          'Посещаемость: ${_decimal(m.attendancePercent)}%',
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
            for (var i = 1; i < headers.length; i++)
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
