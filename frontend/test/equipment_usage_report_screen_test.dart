import 'dart:convert';

import 'package:excel/excel.dart';
import 'package:fitman_app/modules/reports/equipment_usage_export.dart';
import 'package:fitman_app/modules/reports/providers/report_providers.dart';
import 'package:fitman_app/modules/reports/screens/equipment_usage_report_screen.dart';
import 'package:fitman_app/utils/center_time.dart';
import 'package:fitman_app/utils/export_file_format.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

EquipmentUsageReport _report({bool isProvisional = false}) {
  return EquipmentUsageReport(
    periodStart: '2026-12-01',
    periodEnd: '2026-12-31',
    timezone: 'Asia/Yekaterinburg',
    generatedAt: DateTime.utc(2027, 1, 1, 5),
    isProvisional: isProvisional,
    canRebuild: true,
    metrics: const EquipmentUsageMetrics(
      totalTypes: 2,
      totalItems: 29,
      totalBookable: 2,
      totalUsageHours: 15,
      averageCondition: 4.8,
      totalBookingCount: 3,
      totalBookingHours: 4.5,
      totalMaintenanceCount: 1,
      totalMaintenanceHours: 2,
    ),
    types: const [
      EquipmentUsageTypeRow(
        typeId: '11111111-1111-1111-1111-111111111111',
        typeName: 'Гантели',
        itemsCount: 28,
        bookableCount: 0,
        usageHours: 0,
        averageCondition: 5,
        bookingCount: 0,
        bookingHours: 0,
        maintenanceCount: 0,
        maintenanceHours: 0,
      ),
      EquipmentUsageTypeRow(
        typeId: '22222222-2222-2222-2222-222222222222',
        typeName: 'Беговая дорожка',
        itemsCount: 1,
        bookableCount: 2,
        usageHours: 15,
        averageCondition: 4,
        bookingCount: 3,
        bookingHours: 4.5,
        maintenanceCount: 1,
        maintenanceHours: 2,
      ),
    ],
  );
}

Future<List<EquipmentUsageQuery>> _pumpScreen(
  WidgetTester tester, {
  EquipmentUsageReport? report,
  DateTime? initialAnchor,
  Size surfaceSize = const Size(1280, 900),
}) async {
  final queries = <EquipmentUsageQuery>[];
  await tester.binding.setSurfaceSize(surfaceSize);
  tester.view.physicalSize = surfaceSize;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() => tester.binding.setSurfaceSize(null));
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        equipmentUsageReportProvider.overrideWith((ref, query) async {
          queries.add(query);
          return report ?? _report();
        }),
      ],
      child: MaterialApp(
        home: EquipmentUsageReportScreen(initialAnchor: initialAnchor),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return queries;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    CenterTime.configure('Asia/Yekaterinburg');
  });

  testWidgets('показывает показатели оборудования и таблицу типов', (
    tester,
  ) async {
    final queries = await _pumpScreen(
      tester,
      initialAnchor: DateTime(2026, 12),
    );

    expect(find.text('Использование оборудования'), findsOneWidget);
    expect(find.text('Декабрь 2026'), findsWidgets);
    expect(find.text('Единиц оборудования'), findsOneWidget);
    expect(find.text('Доступно для брони'), findsOneWidget);
    expect(find.text('Наработка, ч'), findsWidgets);
    expect(find.text('Среднее состояние'), findsOneWidget);
    expect(find.text('Бронирований'), findsOneWidget);
    expect(find.text('Обслуживаний'), findsWidgets);
    expect(find.text('Гантели'), findsOneWidget);
    expect(find.text('Беговая дорожка'), findsOneWidget);
    expect(find.textContaining('Цвет ячейки: насыщеннее'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('equipment-usage-type-filter')),
      findsOneWidget,
    );
    expect(find.textContaining('Снимок построен'), findsOneWidget);
    expect(queries.first.startDate, '2026-12-01');
    expect(queries.first.endDate, '2026-12-31');
  });

  testWidgets('квартал считается с первого месяца квартала', (tester) async {
    final queries = await _pumpScreen(
      tester,
      initialAnchor: DateTime(2026, 12),
    );

    await tester.tap(find.byKey(const ValueKey('equipment-usage-preset')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Квартал').last);
    await tester.pumpAndSettle();

    expect(queries.last.startDate, '2026-10-01');
    expect(queries.last.endDate, '2026-12-31');
  });

  testWidgets('смартфон: KPI одной строкой', (tester) async {
    await _pumpScreen(
      tester,
      initialAnchor: DateTime(2026, 12),
      surfaceSize: const Size(390, 800),
    );

    expect(
      find.textContaining('Единиц: 29 · Для брони: 2 · Наработка: 15,0 ч'),
      findsOneWidget,
    );
    expect(find.text('Единиц оборудования'), findsNothing);
  });

  testWidgets('меню экспорта содержит PDF, XLSX и CSV', (tester) async {
    await _pumpScreen(tester, initialAnchor: DateTime(2026, 12));

    await tester.tap(find.byTooltip('Экспорт'));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('equipment-usage-export-pdf')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('equipment-usage-export-xlsx')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('equipment-usage-export-csv')),
      findsOneWidget,
    );
  });

  testWidgets('кнопка i открывает справку', (tester) async {
    await _pumpScreen(tester, initialAnchor: DateTime(2026, 12));

    await tester.tap(find.byTooltip('О отчёте'));
    await tester.pumpAndSettle();

    expect(
      find.text('О отчёте «Анализ использования оборудования»'),
      findsOneWidget,
    );
    expect(find.textContaining('Если за период нет броней'), findsOneWidget);
    await tester.tap(find.text('Закрыть'));
    await tester.pumpAndSettle();
  });

  group('Экспорт оборудования', () {
    test('CSV содержит сводку и типы', () {
      final bytes = buildEquipmentUsageCsvBytes(_report(), typeName: 'Гантели');
      expect(bytes.take(3), [0xEF, 0xBB, 0xBF]);
      final text = utf8.decode(bytes.sublist(3));
      expect(text, contains('Период;2026-12-01;2026-12-31'));
      expect(text, contains('Фильтр: тип оборудования;Гантели'));
      expect(text, contains('Типов оборудования;2;Единиц оборудования;29'));
      expect(text, contains('Гантели;28;0;0;5,0;0;0,0;0;0,0'));
      expect(text, contains('Беговая дорожка;1;2;15;4,0;3;4,5;1;2,0'));
    });

    test('XLSX открывается и содержит лист «Оборудование»', () {
      final book = Excel.decodeBytes(
        buildEquipmentUsageXlsx(_report(), typeName: 'Гантели'),
      );
      final sheet = book['Оборудование'];
      String textAt(int row, int column) {
        final value = sheet
            .cell(
              CellIndex.indexByColumnRow(columnIndex: column, rowIndex: row),
            )
            .value;
        if (value is TextCellValue) return value.value.text ?? '';
        return value?.toString() ?? '';
      }

      expect(textAt(0, 0), 'Анализ использования оборудования');
      expect(textAt(2, 0), 'Фильтр: тип оборудования — Гантели');
      expect(textAt(4, 0), 'Тип оборудования');
      expect(textAt(5, 0), 'Гантели');
      expect(textAt(7, 0), 'Итого');
      expect(book.sheets.keys, ['Оборудование']);
    });

    test('PDF формируется, имя файла содержит период и время', () async {
      final bytes = await buildEquipmentUsagePdf(_report());
      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
      expect(bytes.length, greaterThan(1000));
      expect(
        equipmentUsageExportFileName(
          ExportFileFormat.pdf,
          DateTime(2026, 12, 29, 10, 30, 0),
        ),
        'Отчет Анализ использования оборудования 2026-12-29 10-30-00.pdf',
      );
    });
  });
}
