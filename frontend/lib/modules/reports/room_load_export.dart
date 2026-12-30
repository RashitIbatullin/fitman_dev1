import 'dart:convert';
import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../utils/export_file_format.dart';
import '../../../utils/pdf_font_loader.dart';

/// Формирует файл отчёта «Загрузка залов».
Future<Uint8List> buildRoomLoadExport(
  RoomLoadReport report,
  ExportFileFormat format, {
  String? roomName,
}) {
  switch (format) {
    case ExportFileFormat.csv:
      return Future.value(buildRoomLoadCsvBytes(report));
    case ExportFileFormat.xlsx:
      return Future.value(buildRoomLoadXlsx(report, roomName: roomName));
    case ExportFileFormat.pdf:
      return buildRoomLoadPdf(report, roomName: roomName);
  }
}

String roomLoadExportFileName(ExportFileFormat format, DateTime exportedAt) {
  return format.fileNameFor('Отчет Загрузка залов', exportedAt);
}

Uint8List buildRoomLoadCsvBytes(RoomLoadReport report) {
  final metrics = report.metrics;
  final rows = <List<Object?>>[
    ['Период', report.periodStart, report.periodEnd],
    [
      'Занято часов',
      _decimal(metrics.totalMinutes / 60),
      'Занятий',
      metrics.totalLessons,
      'Участников',
      metrics.totalParticipants,
    ],
    [
      'Средняя заполняемость, %',
      _decimal(metrics.averageOccupancyPercent),
      'Залов задействовано',
      metrics.roomsUsed,
      'Всего залов',
      metrics.roomsTotal,
    ],
    [],
    [
      'Зал',
      'Вместимость',
      'Занятий',
      'Часов',
      'Участников',
      'Заполняемость, %',
      'Доля часов, %',
    ],
    for (final room in report.rooms)
      [
        room.roomName,
        room.capacity,
        room.lessonCount,
        _decimal(room.lessonMinutes / 60),
        room.participants,
        _decimal(room.occupancyPercent),
        _decimal(room.sharePercent),
      ],
  ];
  final csv = rows.map((row) => row.map(_csvCell).join(';')).join('\r\n');
  return Uint8List.fromList(utf8.encode('\uFEFF$csv'));
}

Uint8List buildRoomLoadXlsx(RoomLoadReport report, {String? roomName}) {
  final excel = Excel.createExcel();
  final defaultSheet = excel.getDefaultSheet() ?? 'Sheet1';
  if (defaultSheet != 'Загрузка залов') {
    excel.rename(defaultSheet, 'Загрузка залов');
  }
  final sheet = excel['Загрузка залов'];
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
  void setCell(int row, int column, CellValue value, {CellStyle? style}) {
    final cell = sheet.cell(
      CellIndex.indexByColumnRow(columnIndex: column, rowIndex: row),
    );
    cell.value = value;
    if (style != null) cell.cellStyle = style;
  }

  for (var i = 0; i < 8; i++) {
    sheet.setColumnWidth(i, i == 0 ? 34 : 18);
  }

  setCell(0, 0, TextCellValue('Загрузка залов'), style: titleStyle);
  setCell(
    1,
    0,
    TextCellValue('Период: ${report.periodStart} — ${report.periodEnd}'),
    style: noteStyle,
  );
  setCell(
    2,
    0,
    TextCellValue('Фильтр: зал — ${roomName ?? 'Все залы'}'),
    style: noteStyle,
  );
  setCell(
    3,
    0,
    TextCellValue(
      'Занято часов: ${_decimal(metrics.totalMinutes / 60)} · '
      'Занятий: ${metrics.totalLessons} · '
      'Участников: ${metrics.totalParticipants} · '
      'Средняя заполняемость: '
      '${_decimal(metrics.averageOccupancyPercent)}% · '
      'Залов задействовано: ${metrics.roomsUsed} из ${metrics.roomsTotal}',
    ),
    style: noteStyle,
  );

  var rowIndex = 5;
  setCell(rowIndex, 0, TextCellValue('По залам'), style: sectionStyle);
  rowIndex++;
  final headers = [
    'Зал',
    'Вместимость',
    'Занятий',
    'Часов',
    'Участников',
    'Заполняемость, %',
    'Доля часов, %',
  ];
  for (var i = 0; i < headers.length; i++) {
    setCell(rowIndex, i, TextCellValue(headers[i]), style: headerStyle);
  }
  rowIndex++;
  for (final room in report.rooms) {
    setCell(rowIndex, 0, TextCellValue(room.roomName));
    setCell(rowIndex, 1, IntCellValue(room.capacity));
    setCell(rowIndex, 2, IntCellValue(room.lessonCount));
    setCell(rowIndex, 3, DoubleCellValue(room.lessonMinutes / 60));
    setCell(rowIndex, 4, IntCellValue(room.participants));
    setCell(rowIndex, 5, DoubleCellValue(room.occupancyPercent));
    setCell(rowIndex, 6, DoubleCellValue(room.sharePercent));
    rowIndex++;
  }
  if (report.rooms.isNotEmpty) {
    setCell(rowIndex, 0, TextCellValue('Итого'), style: totalStyle);
    setCell(rowIndex, 2, IntCellValue(metrics.totalLessons), style: totalStyle);
    setCell(
      rowIndex,
      3,
      DoubleCellValue(metrics.totalMinutes / 60),
      style: totalStyle,
    );
    setCell(
      rowIndex,
      4,
      IntCellValue(metrics.totalParticipants),
      style: totalStyle,
    );
    setCell(
      rowIndex,
      5,
      DoubleCellValue(metrics.averageOccupancyPercent),
      style: totalStyle,
    );
    setCell(rowIndex, 6, DoubleCellValue(100), style: totalStyle);
  }

  final bytes = excel.encode();
  if (bytes == null) throw StateError('Не удалось сформировать XLSX.');
  return Uint8List.fromList(bytes);
}

Future<Uint8List> buildRoomLoadPdf(
  RoomLoadReport report, {
  String? roomName,
}) async {
  final regularData = await loadAppPdfFont('DejaVuSans.ttf');
  final boldData = await loadAppPdfFont('DejaVuSans-Bold.ttf');
  final regular = pw.Font.ttf(regularData);
  final bold = pw.Font.ttf(boldData);
  final document = pw.Document(
    theme: pw.ThemeData.withFont(base: regular, bold: bold),
    title: 'Загрузка залов',
  );
  final blue = PdfColor.fromInt(0xFF1976D2);
  final metrics = report.metrics;
  final data = <List<Object?>>[
    for (final room in report.rooms)
      [
        room.roomName,
        room.capacity,
        room.lessonCount,
        _decimal(room.lessonMinutes / 60),
        room.participants,
        '${_decimal(room.occupancyPercent)} %',
        '${_decimal(room.sharePercent)} %',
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
          'Загрузка залов',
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
          'Фильтр: зал — ${roomName ?? 'Все залы'}',
          style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
        ),
        pw.SizedBox(height: 10),
        pw.Text(
          'Занято часов: ${_decimal(metrics.totalMinutes / 60)} · '
          'Занятий: ${metrics.totalLessons} · '
          'Участников: ${metrics.totalParticipants} · '
          'Средняя заполняемость: '
          '${_decimal(metrics.averageOccupancyPercent)}% · '
          'Залов задействовано: ${metrics.roomsUsed} из ${metrics.roomsTotal}',
          style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 12),
        pw.Text(
          'По залам',
          style: pw.TextStyle(
            fontSize: 12,
            fontWeight: pw.FontWeight.bold,
            color: blue,
          ),
        ),
        pw.SizedBox(height: 4),
        _pdfTable(
          headers: const [
            'Зал',
            'Вместимость',
            'Занятий',
            'Часов',
            'Участников',
            'Заполняемость, %',
            'Доля часов, %',
          ],
          data: data,
          color: blue,
        ),
        if (report.rooms.any((room) => room.occupancyPercent > 0)) ...[
          pw.SizedBox(height: 14),
          pw.Text(
            'Заполняемость по залам',
            style: pw.TextStyle(
              fontSize: 12,
              fontWeight: pw.FontWeight.bold,
              color: blue,
            ),
          ),
          pw.SizedBox(height: 5),
          _pdfRoomPie(report.rooms, occupancy: true),
        ],
        if (report.rooms.any((room) => room.sharePercent > 0)) ...[
          pw.SizedBox(height: 14),
          pw.Text(
            'Доля часов по залам',
            style: pw.TextStyle(
              fontSize: 12,
              fontWeight: pw.FontWeight.bold,
              color: blue,
            ),
          ),
          pw.SizedBox(height: 5),
          _pdfRoomPie(report.rooms, occupancy: false),
        ],
      ],
    ),
  );
  return Uint8List.fromList(await document.save());
}

const List<PdfColor> _roomPieColors = [
  PdfColor.fromInt(0xFF1976D2),
  PdfColor.fromInt(0xFFEF6C00),
  PdfColor.fromInt(0xFF2E7D32),
  PdfColor.fromInt(0xFF6A1B9A),
  PdfColor.fromInt(0xFF00838F),
  PdfColor.fromInt(0xFFC62828),
  PdfColor.fromInt(0xFF5D4037),
  PdfColor.fromInt(0xFF455A64),
];

pw.Widget _pdfRoomPie(List<RoomLoadRoom> rooms, {required bool occupancy}) {
  final entries = [
    for (final room in rooms)
      if ((occupancy ? room.occupancyPercent : room.sharePercent) > 0)
        (
          label: room.roomName,
          value: occupancy ? room.occupancyPercent : room.sharePercent,
        ),
  ];
  if (entries.isEmpty) {
    return pw.Text('Нет данных для диаграммы.');
  }
  return pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.stretch,
    children: [
      pw.Center(
        child: pw.SizedBox(
          width: 190,
          height: 190,
          child: pw.Chart(
            grid: pw.PieGrid(),
            datasets: [
              for (var i = 0; i < entries.length; i++)
                pw.PieDataSet(
                  value: entries[i].value,
                  color: _roomPieColors[i % _roomPieColors.length],
                ),
            ],
          ),
        ),
      ),
      pw.SizedBox(height: 8),
      pw.Wrap(
        spacing: 16,
        runSpacing: 6,
        children: [
          for (var i = 0; i < entries.length; i++)
            pw.Row(
              mainAxisSize: pw.MainAxisSize.min,
              children: [
                pw.Container(
                  width: 9,
                  height: 9,
                  color: _roomPieColors[i % _roomPieColors.length],
                ),
                pw.SizedBox(width: 4),
                pw.Text(
                  '${entries[i].label} — '
                  '${_decimal(entries[i].value)} %',
                  style: const pw.TextStyle(fontSize: 8.5),
                ),
              ],
            ),
        ],
      ),
    ],
  );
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

String _decimal(double value) => value.toStringAsFixed(1).replaceAll('.', ',');

String _csvCell(Object? value) {
  final text = value?.toString() ?? '';
  if (text.contains(';') || text.contains('"') || text.contains('\n')) {
    return '"${text.replaceAll('"', '""')}"';
  }
  return text;
}
