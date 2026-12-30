import 'dart:convert';
import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../utils/export_file_format.dart';
import '../../../utils/pdf_font_loader.dart';

Future<Uint8List> buildEquipmentUsageExport(
  EquipmentUsageReport report,
  ExportFileFormat format, {
  String? typeName,
}) {
  switch (format) {
    case ExportFileFormat.csv:
      return Future.value(
        buildEquipmentUsageCsvBytes(report, typeName: typeName),
      );
    case ExportFileFormat.xlsx:
      return Future.value(buildEquipmentUsageXlsx(report, typeName: typeName));
    case ExportFileFormat.pdf:
      return buildEquipmentUsagePdf(report, typeName: typeName);
  }
}

String equipmentUsageExportFileName(
  ExportFileFormat format,
  DateTime exportedAt,
) {
  return format.fileNameFor(
    'Отчет Анализ использования оборудования',
    exportedAt,
  );
}

Uint8List buildEquipmentUsageCsvBytes(
  EquipmentUsageReport report, {
  String? typeName,
}) {
  final m = report.metrics;
  final rows = <List<Object?>>[
    ['Период', report.periodStart, report.periodEnd],
    ['Фильтр: тип оборудования', typeName ?? 'Все типы'],
    [
      'Типов оборудования',
      m.totalTypes,
      'Единиц оборудования',
      m.totalItems,
      'Доступно для брони',
      m.totalBookable,
      'Наработка, ч',
      m.totalUsageHours,
    ],
    [
      'Бронирований',
      m.totalBookingCount,
      'Часов бронирования',
      _decimal(m.totalBookingHours),
      'Обслуживаний',
      m.totalMaintenanceCount,
      'Часов обслуживания',
      _decimal(m.totalMaintenanceHours),
    ],
    ['Среднее состояние', _decimal(m.averageCondition)],
    [],
    [
      'Тип оборудования',
      'Единиц',
      'Для брони',
      'Наработка, ч',
      'Состояние',
      'Бронирований',
      'Часов брони',
      'Обслуживаний',
      'Часов обслуживания',
    ],
    for (final type in report.types)
      [
        type.typeName,
        type.itemsCount,
        type.bookableCount,
        type.usageHours,
        _decimal(type.averageCondition),
        type.bookingCount,
        _decimal(type.bookingHours),
        type.maintenanceCount,
        _decimal(type.maintenanceHours),
      ],
  ];
  final csv = rows.map((row) => row.map(_csvCell).join(';')).join('\r\n');
  return Uint8List.fromList(utf8.encode('\uFEFF$csv'));
}

Uint8List buildEquipmentUsageXlsx(
  EquipmentUsageReport report, {
  String? typeName,
}) {
  final excel = Excel.createExcel();
  final defaultSheet = excel.getDefaultSheet() ?? 'Sheet1';
  if (defaultSheet != 'Оборудование') {
    excel.rename(defaultSheet, 'Оборудование');
  }
  final sheet = excel['Оборудование'];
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

  CellStyle? heatStyle(num value, num max, {bool condition = false}) {
    if (value <= 0) return null;
    if (condition) {
      if (value >= 4) {
        return CellStyle(
          bold: true,
          backgroundColorHex: ExcelColor.fromHexString('FFC8E6C9'),
        );
      }
      if (value >= 3) {
        return CellStyle(
          backgroundColorHex: ExcelColor.fromHexString('FFF5F5F5'),
        );
      }
      return CellStyle(
        bold: true,
        backgroundColorHex: ExcelColor.fromHexString('FFFFCDD2'),
      );
    }
    if (max <= 0) return null;
    final ratio = value / max;
    if (ratio >= 0.67) {
      return CellStyle(
        bold: true,
        backgroundColorHex: ExcelColor.fromHexString('FFBBDEFB'),
      );
    }
    return CellStyle(backgroundColorHex: ExcelColor.fromHexString('FFE3F2FD'));
  }

  num maxOf(num Function(EquipmentUsageTypeRow) getter) {
    num value = 0;
    for (final type in report.types) {
      final current = getter(type);
      if (current > value) value = current;
    }
    return value;
  }

  final maxItems = maxOf((type) => type.itemsCount);
  final maxBookable = maxOf((type) => type.bookableCount);
  final maxUsage = maxOf((type) => type.usageHours);
  final maxBookings = maxOf((type) => type.bookingCount);
  final maxBookingHours = maxOf((type) => type.bookingHours);
  final maxMaintenance = maxOf((type) => type.maintenanceCount);
  final maxMaintenanceHours = maxOf((type) => type.maintenanceHours);

  for (var i = 0; i < 9; i++) {
    sheet.setColumnWidth(i, i == 0 ? 34 : 18);
  }

  setCell(
    0,
    0,
    TextCellValue('Анализ использования оборудования'),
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
    TextCellValue('Фильтр: тип оборудования — ${typeName ?? 'Все типы'}'),
    style: noteStyle,
  );
  setCell(
    3,
    0,
    TextCellValue(
      'Единиц: ${m.totalItems} · Для брони: ${m.totalBookable} · '
      'Наработка: ${m.totalUsageHours} ч · Состояние: '
      '${_decimal(m.averageCondition)} · Брони: ${m.totalBookingCount} '
      '(${_decimal(m.totalBookingHours)} ч) · Обслуживание: '
      '${m.totalMaintenanceCount} (${_decimal(m.totalMaintenanceHours)} ч)',
    ),
    style: noteStyle,
  );

  var rowIndex = 4;
  final headers = [
    'Тип оборудования',
    'Единиц',
    'Для брони',
    'Наработка, ч',
    'Состояние',
    'Бронирований',
    'Часов брони',
    'Обслуживаний',
    'Часов обслуживания',
  ];
  for (var i = 0; i < headers.length; i++) {
    setCell(rowIndex, i, TextCellValue(headers[i]), style: headerStyle);
  }
  rowIndex++;
  for (final type in report.types) {
    setCell(rowIndex, 0, TextCellValue(type.typeName));
    setCell(
      rowIndex,
      1,
      IntCellValue(type.itemsCount),
      style: heatStyle(type.itemsCount, maxItems),
    );
    setCell(
      rowIndex,
      2,
      IntCellValue(type.bookableCount),
      style: heatStyle(type.bookableCount, maxBookable),
    );
    setCell(
      rowIndex,
      3,
      IntCellValue(type.usageHours),
      style: heatStyle(type.usageHours, maxUsage),
    );
    setCell(
      rowIndex,
      4,
      DoubleCellValue(type.averageCondition),
      style: heatStyle(type.averageCondition, 5, condition: true),
    );
    setCell(
      rowIndex,
      5,
      IntCellValue(type.bookingCount),
      style: heatStyle(type.bookingCount, maxBookings),
    );
    setCell(
      rowIndex,
      6,
      DoubleCellValue(type.bookingHours),
      style: heatStyle(type.bookingHours, maxBookingHours),
    );
    setCell(
      rowIndex,
      7,
      IntCellValue(type.maintenanceCount),
      style: heatStyle(type.maintenanceCount, maxMaintenance),
    );
    setCell(
      rowIndex,
      8,
      DoubleCellValue(type.maintenanceHours),
      style: heatStyle(type.maintenanceHours, maxMaintenanceHours),
    );
    rowIndex++;
  }
  setCell(rowIndex, 0, TextCellValue('Итого'), style: totalStyle);
  setCell(rowIndex, 1, IntCellValue(m.totalItems), style: totalStyle);
  setCell(rowIndex, 2, IntCellValue(m.totalBookable), style: totalStyle);
  setCell(rowIndex, 3, IntCellValue(m.totalUsageHours), style: totalStyle);
  setCell(rowIndex, 4, DoubleCellValue(m.averageCondition), style: totalStyle);
  setCell(rowIndex, 5, IntCellValue(m.totalBookingCount), style: totalStyle);
  setCell(rowIndex, 6, DoubleCellValue(m.totalBookingHours), style: totalStyle);
  setCell(
    rowIndex,
    7,
    IntCellValue(m.totalMaintenanceCount),
    style: totalStyle,
  );
  setCell(
    rowIndex,
    8,
    DoubleCellValue(m.totalMaintenanceHours),
    style: totalStyle,
  );

  final bytes = excel.encode();
  if (bytes == null) throw StateError('Не удалось сформировать XLSX.');
  return Uint8List.fromList(bytes);
}

Future<Uint8List> buildEquipmentUsagePdf(
  EquipmentUsageReport report, {
  String? typeName,
}) async {
  final regularData = await loadAppPdfFont('DejaVuSans.ttf');
  final boldData = await loadAppPdfFont('DejaVuSans-Bold.ttf');
  final regular = pw.Font.ttf(regularData);
  final bold = pw.Font.ttf(boldData);
  final document = pw.Document(
    theme: pw.ThemeData.withFont(base: regular, bold: bold),
    title: 'Анализ использования оборудования',
  );
  final blue = PdfColor.fromInt(0xFF1976D2);
  final m = report.metrics;
  final data = <List<Object?>>[
    for (final type in report.types)
      [
        type.typeName,
        type.itemsCount,
        type.bookableCount,
        type.usageHours,
        _decimal(type.averageCondition),
        type.bookingCount,
        _decimal(type.bookingHours),
        type.maintenanceCount,
        _decimal(type.maintenanceHours),
      ],
  ];
  const headers = [
    'Тип оборудования',
    'Единиц',
    'Для брони',
    'Наработка, ч',
    'Состояние',
    'Бронирований',
    'Часов брони',
    'Обслуживаний',
    'Часов обслуживания',
  ];
  double maxOf(num Function(EquipmentUsageTypeRow) getter) {
    var value = 0.0;
    for (final type in report.types) {
      final current = getter(type);
      if (current > value) value = current.toDouble();
    }
    return value;
  }

  final maxItems = maxOf((type) => type.itemsCount);
  final maxBookable = maxOf((type) => type.bookableCount);
  final maxUsage = maxOf((type) => type.usageHours);
  final maxBookings = maxOf((type) => type.bookingCount);
  final maxBookingHours = maxOf((type) => type.bookingHours);
  final maxMaintenance = maxOf((type) => type.maintenanceCount);
  final maxMaintenanceHours = maxOf((type) => type.maintenanceHours);

  pw.BoxDecoration heat(
    int column,
    EquipmentUsageTypeRow type, {
    bool condition = false,
  }) {
    if (column == 0) return const pw.BoxDecoration();
    final double value;
    final double max;
    switch (column) {
      case 1:
        value = type.itemsCount.toDouble();
        max = maxItems;
      case 2:
        value = type.bookableCount.toDouble();
        max = maxBookable;
      case 3:
        value = type.usageHours.toDouble();
        max = maxUsage;
      case 4:
        value = type.averageCondition;
        condition = true;
        max = 5;
      case 5:
        value = type.bookingCount.toDouble();
        max = maxBookings;
      case 6:
        value = type.bookingHours;
        max = maxBookingHours;
      case 7:
        value = type.maintenanceCount.toDouble();
        max = maxMaintenance;
      case 8:
        value = type.maintenanceHours;
        max = maxMaintenanceHours;
      default:
        return const pw.BoxDecoration();
    }
    if (value <= 0) return const pw.BoxDecoration();
    if (condition) {
      if (value >= 4) {
        return pw.BoxDecoration(color: PdfColor.fromInt(0xFFC8E6C9));
      }
      if (value >= 3) {
        return pw.BoxDecoration(color: PdfColor.fromInt(0xFFF5F5F5));
      }
      return pw.BoxDecoration(color: PdfColor.fromInt(0xFFFFCDD2));
    }
    if (max <= 0) return const pw.BoxDecoration();
    final ratio = value / max;
    final color = ratio >= 0.67
        ? 0xFF90CAF9
        : ratio >= 0.34
        ? 0xFFBBDEFB
        : 0xFFE3F2FD;
    return pw.BoxDecoration(color: PdfColor.fromInt(color));
  }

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
          'Анализ использования оборудования',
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
          'Фильтр: тип оборудования — ${typeName ?? 'Все типы'}',
          style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
        ),
        pw.SizedBox(height: 10),
        pw.Text(
          'Единиц: ${m.totalItems} · Для брони: ${m.totalBookable} · '
          'Наработка: ${m.totalUsageHours} ч · Состояние: '
          '${_decimal(m.averageCondition)} · Брони: ${m.totalBookingCount} '
          '(${_decimal(m.totalBookingHours)} ч) · Обслуживание: '
          '${m.totalMaintenanceCount} (${_decimal(m.totalMaintenanceHours)} ч)',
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
          cellDecoration: (column, cell, rowNum) {
            if (rowNum <= 0 || rowNum > report.types.length) {
              return const pw.BoxDecoration();
            }
            return heat(column, report.types[rowNum - 1]);
          },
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
