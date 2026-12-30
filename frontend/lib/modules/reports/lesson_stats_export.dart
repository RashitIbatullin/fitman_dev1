import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../utils/export_file_format.dart';
import '../../../utils/pdf_font_loader.dart';

/// Формирует файл отчёта «Статистика занятий».
Future<Uint8List> buildLessonStatsExport(
  LessonStatsReport report,
  ExportFileFormat format, {
  String? formatLabel,
  String? roomName,
}) {
  switch (format) {
    case ExportFileFormat.csv:
      return Future.value(buildLessonStatsCsvBytes(report));
    case ExportFileFormat.xlsx:
      return Future.value(
        buildLessonStatsXlsx(
          report,
          formatLabel: formatLabel,
          roomName: roomName,
        ),
      );
    case ExportFileFormat.pdf:
      return buildLessonStatsPdf(
        report,
        formatLabel: formatLabel,
        roomName: roomName,
      );
  }
}

String lessonStatsExportFileName(ExportFileFormat format, DateTime exportedAt) {
  return format.fileNameFor('Отчет Статистика занятий', exportedAt);
}

/// CSV с BOM: сводка, типы, направления и тепловая карта.
Uint8List buildLessonStatsCsvBytes(LessonStatsReport report) {
  final metrics = report.metrics;
  final rows = <List<Object?>>[
    ['Период', report.periodStart, report.periodEnd],
    [
      'Всего занятий',
      metrics.totalLessons,
      'Отменено',
      metrics.canceledLessons,
      'Перенесено',
      metrics.rescheduledLessons,
      'Отменено или перенесено',
      metrics.canceledOrRescheduledLessons,
      'Процент отмен/переносов',
      _decimal(metrics.canceledOrRescheduledPercent),
    ],
    [
      'Завершённых групповых занятий',
      metrics.completedGroupLessons,
      'Участников в группах',
      metrics.groupParticipants,
      'Среднее участников',
      _decimal(metrics.averageGroupParticipants),
    ],
    [],
    ['Тип занятия', 'Количество', 'Доля, %'],
    for (final item in report.formatDistribution)
      [item.label, item.count, _decimal(item.sharePercent)],
    [],
    ['Направление', 'Количество', 'Доля, %'],
    for (final item in report.goalDistribution)
      [item.label, item.count, _decimal(item.sharePercent)],
    [],
    ['День недели', 'Утро 06–12', 'День 12–17', 'Вечер 17–22', 'Ночь 22–06'],
    for (final row in _heatmapRows(report.heatmap)) [row.label, ...row.values],
  ];
  final csv = rows.map((row) => row.map(_csvCell).join(';')).join('\r\n');
  return Uint8List.fromList(utf8.encode('\uFEFF$csv'));
}

/// XLSX с одним листом «Занятия»: сводка, распределения и тепловая карта.
Uint8List buildLessonStatsXlsx(
  LessonStatsReport report, {
  String? formatLabel,
  String? roomName,
}) {
  final excel = Excel.createExcel();
  final defaultSheet = excel.getDefaultSheet() ?? 'Sheet1';
  if (defaultSheet != 'Занятия') {
    excel.rename(defaultSheet, 'Занятия');
  }
  final sheet = excel['Занятия'];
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

  setCell(0, 0, TextCellValue('Статистика занятий'), style: titleStyle);
  setCell(
    1,
    0,
    TextCellValue('Период: ${report.periodStart} — ${report.periodEnd}'),
    style: noteStyle,
  );
  setCell(
    2,
    0,
    TextCellValue(_filtersLine(formatLabel, roomName)),
    style: noteStyle,
  );
  setCell(
    3,
    0,
    TextCellValue(
      'Всего занятий: ${metrics.totalLessons} · '
      'Отменено: ${metrics.canceledLessons} · '
      'Перенесено: ${metrics.rescheduledLessons} · '
      'Отмен/переносов: '
      '${_decimal(metrics.canceledOrRescheduledPercent)}% · '
      'Среднее участников: '
      '${_decimal(metrics.averageGroupParticipants)}',
    ),
    style: noteStyle,
  );

  var rowIndex = 5;
  setCell(rowIndex, 0, TextCellValue('По типам занятий'), style: sectionStyle);
  rowIndex++;
  for (final header in const ['Тип занятия', 'Количество', 'Доля, %']) {
    setCell(
      rowIndex,
      const ['Тип занятия', 'Количество', 'Доля, %'].indexOf(header),
      TextCellValue(header),
      style: headerStyle,
    );
  }
  rowIndex++;
  for (final item in report.formatDistribution) {
    setCell(rowIndex, 0, TextCellValue(item.label));
    setCell(rowIndex, 1, IntCellValue(item.count));
    setCell(rowIndex, 2, DoubleCellValue(item.sharePercent));
    rowIndex++;
  }

  rowIndex++;
  setCell(rowIndex, 0, TextCellValue('По направлениям'), style: sectionStyle);
  rowIndex++;
  for (final header in const ['Направление', 'Количество', 'Доля, %']) {
    setCell(
      rowIndex,
      const ['Направление', 'Количество', 'Доля, %'].indexOf(header),
      TextCellValue(header),
      style: headerStyle,
    );
  }
  rowIndex++;
  for (final item in report.goalDistribution) {
    setCell(rowIndex, 0, TextCellValue(item.label));
    setCell(rowIndex, 1, IntCellValue(item.count));
    setCell(rowIndex, 2, DoubleCellValue(item.sharePercent));
    rowIndex++;
  }
  if (report.goalDistribution.isNotEmpty) {
    setCell(rowIndex, 0, TextCellValue('Итого'), style: totalStyle);
    setCell(rowIndex, 1, IntCellValue(metrics.totalLessons), style: totalStyle);
    setCell(rowIndex, 2, DoubleCellValue(100), style: totalStyle);
    rowIndex++;
  }

  rowIndex++;
  setCell(
    rowIndex,
    0,
    TextCellValue('Загрузка по дням недели и времени суток'),
    style: sectionStyle,
  );
  rowIndex++;
  const heatHeaders = [
    'День недели',
    'Утро 06–12',
    'День 12–17',
    'Вечер 17–22',
    'Ночь 22–06',
  ];
  for (var i = 0; i < heatHeaders.length; i++) {
    setCell(rowIndex, i, TextCellValue(heatHeaders[i]), style: headerStyle);
  }
  rowIndex++;
  final heatRows = _heatmapRows(report.heatmap);
  var maxHeat = 1;
  for (final row in heatRows) {
    for (final value in row.values) {
      maxHeat = math.max(maxHeat, value);
    }
  }
  for (final row in heatRows) {
    setCell(rowIndex, 0, TextCellValue(row.label));
    for (var slot = 0; slot < 4; slot++) {
      final value = row.values[slot];
      final ratio = value / maxHeat;
      final style = value == 0
          ? CellStyle(
              horizontalAlign: HorizontalAlign.Center,
              fontColorHex: ExcelColor.black54,
            )
          : CellStyle(
              bold: true,
              horizontalAlign: HorizontalAlign.Center,
              backgroundColorHex: ExcelColor.fromHexString(
                ratio > 0.55 ? 'FF64B5F6' : 'FFBBDEFB',
              ),
            );
      setCell(rowIndex, slot + 1, IntCellValue(value), style: style);
    }
    rowIndex++;
  }

  final bytes = excel.encode();
  if (bytes == null) {
    throw StateError('Не удалось сформировать XLSX.');
  }
  return Uint8List.fromList(bytes);
}

/// PDF в альбомной ориентации A4: сводка, распределения и тепловая карта.
Future<Uint8List> buildLessonStatsPdf(
  LessonStatsReport report, {
  String? formatLabel,
  String? roomName,
}) async {
  final regularData = await loadAppPdfFont('DejaVuSans.ttf');
  final boldData = await loadAppPdfFont('DejaVuSans-Bold.ttf');
  final regular = pw.Font.ttf(regularData);
  final bold = pw.Font.ttf(boldData);
  final document = pw.Document(
    theme: pw.ThemeData.withFont(base: regular, bold: bold),
    title: 'Статистика занятий',
  );
  final blue = PdfColor.fromInt(0xFF1976D2);
  final metrics = report.metrics;

  final formatData = <List<Object?>>[
    for (final item in report.formatDistribution)
      [item.label, item.count, _decimal(item.sharePercent)],
  ];
  final goalData = <List<Object?>>[
    for (final item in report.goalDistribution)
      [item.label, item.count, _decimal(item.sharePercent)],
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
          'Статистика занятий',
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
          _filtersLine(formatLabel, roomName),
          style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
        ),
        pw.SizedBox(height: 10),
        pw.Text(
          'Всего занятий: ${metrics.totalLessons} · '
          'Отменено: ${metrics.canceledLessons} · '
          'Перенесено: ${metrics.rescheduledLessons} · '
          'Отмен/переносов: '
          '${_decimal(metrics.canceledOrRescheduledPercent)}% · '
          'Среднее участников: '
          '${_decimal(metrics.averageGroupParticipants)}',
          style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 12),
        pw.Text(
          'По типам занятий',
          style: pw.TextStyle(
            fontSize: 12,
            fontWeight: pw.FontWeight.bold,
            color: blue,
          ),
        ),
        pw.SizedBox(height: 4),
        _pdfTable(
          headers: const ['Тип занятия', 'Количество', 'Доля, %'],
          data: formatData,
          color: blue,
        ),
        pw.SizedBox(height: 12),
        pw.Text(
          'По направлениям',
          style: pw.TextStyle(
            fontSize: 12,
            fontWeight: pw.FontWeight.bold,
            color: blue,
          ),
        ),
        pw.SizedBox(height: 4),
        _pdfTable(
          headers: const ['Направление', 'Количество', 'Доля, %'],
          data: goalData,
          color: blue,
        ),
        pw.SizedBox(height: 14),
        pw.Text(
          'Загрузка по дням недели и времени суток',
          style: pw.TextStyle(
            fontSize: 12,
            fontWeight: pw.FontWeight.bold,
            color: blue,
          ),
        ),
        pw.SizedBox(height: 4),
        _pdfHeatmap(report.heatmap, blue),
      ],
    ),
  );
  return Uint8List.fromList(await document.save());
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

pw.Widget _pdfHeatmap(List<LessonStatsHeatCell> cells, PdfColor color) {
  final map = <String, int>{
    for (final cell in cells) '${cell.weekday}:${cell.timeSlot}': cell.lessons,
  };
  var max = 1;
  for (final value in map.values) {
    max = math.max(max, value);
  }
  const weekdays = [
    'Понедельник',
    'Вторник',
    'Среда',
    'Четверг',
    'Пятница',
    'Суббота',
    'Воскресенье',
  ];
  const slots = ['Утро\n06–12', 'День\n12–17', 'Вечер\n17–22', 'Ночь\n22–06'];
  pw.Widget cell(int weekday, int slot) {
    final value = map['$weekday:$slot'] ?? 0;
    final ratio = max <= 0 ? 0.0 : value / max;
    final bg = value == 0
        ? PdfColors.white
        : PdfColor.fromInt(
            0xFFFFFFFF -
                ((0xFFFFFFFF - 0xFFBBDEFB) * (1 - ratio * 0.6)).round(),
          );
    return pw.Container(
      height: 28,
      alignment: pw.Alignment.center,
      decoration: pw.BoxDecoration(
        color: value == 0 ? PdfColors.white : bg,
        border: pw.Border.all(color: PdfColors.grey300, width: 0.4),
      ),
      child: pw.Text(
        value == 0 ? '—' : value.toString(),
        style: pw.TextStyle(
          fontSize: 8.5,
          fontWeight: value == 0 ? pw.FontWeight.normal : pw.FontWeight.bold,
          color: value == 0 ? PdfColors.grey600 : PdfColors.black,
        ),
      ),
    );
  }

  return pw.Table(
    columnWidths: const {
      0: pw.FixedColumnWidth(100),
      1: pw.FlexColumnWidth(),
      2: pw.FlexColumnWidth(),
      3: pw.FlexColumnWidth(),
      4: pw.FlexColumnWidth(),
    },
    children: [
      pw.TableRow(
        children: [
          pw.Container(
            height: 34,
            alignment: pw.Alignment.center,
            decoration: pw.BoxDecoration(color: color),
          ),
          for (final slot in slots)
            pw.Container(
              height: 34,
              alignment: pw.Alignment.center,
              decoration: pw.BoxDecoration(color: color),
              child: pw.Text(
                slot,
                textAlign: pw.TextAlign.center,
                style: pw.TextStyle(
                  fontSize: 8.5,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.white,
                ),
              ),
            ),
        ],
      ),
      for (var weekday = 1; weekday <= 7; weekday++)
        pw.TableRow(
          children: [
            pw.Container(
              height: 28,
              alignment: pw.Alignment.centerLeft,
              padding: const pw.EdgeInsets.only(left: 6),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.grey300, width: 0.4),
              ),
              child: pw.Text(
                weekdays[weekday - 1],
                style: const pw.TextStyle(fontSize: 8.5),
              ),
            ),
            for (var slot = 0; slot < 4; slot++) cell(weekday, slot),
          ],
        ),
    ],
  );
}

String _filtersLine(String? formatLabel, String? roomName) {
  return 'Фильтры: тип — ${formatLabel ?? 'Все типы'}; '
      'зал — ${roomName ?? 'Все залы'}';
}

class _HeatRow {
  const _HeatRow(this.label, this.values);
  final String label;
  final List<int> values;
}

List<_HeatRow> _heatmapRows(List<LessonStatsHeatCell> cells) {
  final map = <String, int>{
    for (final cell in cells) '${cell.weekday}:${cell.timeSlot}': cell.lessons,
  };
  const weekdays = [
    'Понедельник',
    'Вторник',
    'Среда',
    'Четверг',
    'Пятница',
    'Суббота',
    'Воскресенье',
  ];
  return [
    for (var weekday = 1; weekday <= 7; weekday++)
      _HeatRow(weekdays[weekday - 1], [
        for (var slot = 0; slot < 4; slot++) map['$weekday:$slot'] ?? 0,
      ]),
  ];
}

String _decimal(double value) => value.toStringAsFixed(1).replaceAll('.', ',');

String _csvCell(Object? value) {
  final text = value?.toString() ?? '';
  if (text.contains(';') || text.contains('"') || text.contains('\n')) {
    return '"${text.replaceAll('"', '""')}"';
  }
  return text;
}
