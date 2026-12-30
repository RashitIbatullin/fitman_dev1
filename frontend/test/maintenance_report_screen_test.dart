import 'dart:convert';

import 'package:excel/excel.dart';
import 'package:fitman_app/modules/reports/maintenance_export.dart';
import 'package:fitman_app/modules/reports/providers/report_providers.dart';
import 'package:fitman_app/modules/reports/screens/maintenance_report_screen.dart';
import 'package:fitman_app/utils/center_time.dart';
import 'package:fitman_app/utils/export_file_format.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

MaintenanceReport _report() {
  return MaintenanceReport(
    periodStart: '2026-12-01',
    periodEnd: '2026-12-31',
    timezone: 'Asia/Yekaterinburg',
    generatedAt: DateTime.utc(2027, 1, 1, 5),
    canRebuild: true,
    metrics: const MaintenanceMetrics(
      totalCount: 4,
      completedCount: 2,
      actualHours: 5,
      standardHours: 4,
      downtimeHours: 7,
    ),
    types: const [
      MaintenanceTypeRow(
        typeId: '11111111-1111-1111-1111-111111111111',
        typeName: 'Беговая дорожка',
        maintenanceCount: 3,
        completedCount: 2,
        actualHours: 4.5,
        standardHours: 3,
        downtimeHours: 7,
      ),
      MaintenanceTypeRow(
        typeId: '22222222-2222-2222-2222-222222222222',
        typeName: 'Велотренажёр',
        maintenanceCount: 1,
        completedCount: 0,
        actualHours: 0.5,
        standardHours: 1,
        downtimeHours: 0,
      ),
    ],
  );
}

Future<List<MaintenanceQuery>> _pumpScreen(
  WidgetTester tester, {
  MaintenanceReport? report,
  DateTime? initialAnchor,
  Size surfaceSize = const Size(1280, 900),
}) async {
  final queries = <MaintenanceQuery>[];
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
        maintenanceReportProvider.overrideWith((ref, query) async {
          queries.add(query);
          return report ?? _report();
        }),
      ],
      child: MaterialApp(
        home: MaintenanceReportScreen(initialAnchor: initialAnchor),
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

  testWidgets('показывает трудозатраты и таблицу обслуживания', (tester) async {
    final queries = await _pumpScreen(
      tester,
      initialAnchor: DateTime(2026, 12),
    );

    expect(find.text('Обслуживание оборудования'), findsOneWidget);
    expect(find.text('Декабрь 2026'), findsWidgets);
    expect(find.text('Обслуживаний'), findsWidgets);
    expect(find.text('Завершено'), findsWidgets);
    expect(find.text('Часы работ'), findsWidgets);
    expect(find.text('Плановые часы'), findsWidgets);
    expect(find.text('Часы простоя'), findsWidgets);
    expect(find.text('Беговая дорожка'), findsOneWidget);
    expect(find.text('Велотренажёр'), findsOneWidget);
    expect(queries.first.startDate, '2026-12-01');
    expect(queries.first.endDate, '2026-12-31');
  });

  testWidgets('пустой период показывает сообщение', (tester) async {
    final empty = MaintenanceReport(
      periodStart: '2026-12-01',
      periodEnd: '2026-12-31',
      timezone: 'Asia/Yekaterinburg',
      generatedAt: DateTime.utc(2027, 1, 1, 5),
      canRebuild: true,
      metrics: const MaintenanceMetrics(),
    );
    await _pumpScreen(tester, report: empty, initialAnchor: DateTime(2026, 12));

    expect(find.text('Нет данных за период.'), findsOneWidget);
  });

  testWidgets('квартал считается с первого месяца квартала', (tester) async {
    final queries = await _pumpScreen(
      tester,
      initialAnchor: DateTime(2026, 12),
    );
    await tester.tap(find.byKey(const ValueKey('maintenance-preset')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Квартал').last);
    await tester.pumpAndSettle();

    expect(queries.last.startDate, '2026-10-01');
    expect(queries.last.endDate, '2026-12-31');
  });

  testWidgets('меню экспорта содержит PDF, XLSX и CSV', (tester) async {
    await _pumpScreen(tester, initialAnchor: DateTime(2026, 12));
    await tester.tap(find.byTooltip('Экспорт'));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('maintenance-export-pdf')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('maintenance-export-xlsx')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('maintenance-export-csv')),
      findsOneWidget,
    );
  });

  testWidgets('кнопка i открывает справку', (tester) async {
    await _pumpScreen(tester, initialAnchor: DateTime(2026, 12));
    await tester.tap(find.byTooltip('О отчёте'));
    await tester.pumpAndSettle();

    expect(find.text('О отчёте «Обслуживание оборудования»'), findsOneWidget);
    expect(
      find.textContaining('Денежные затраты на обслуживание'),
      findsOneWidget,
    );
    await tester.tap(find.text('Закрыть'));
    await tester.pumpAndSettle();
  });

  group('Экспорт обслуживания', () {
    test('CSV содержит сводку и типы', () {
      final bytes = buildMaintenanceCsvBytes(_report());
      expect(bytes.take(3), [0xEF, 0xBB, 0xBF]);
      final text = utf8.decode(bytes.sublist(3));
      expect(text, contains('Период;2026-12-01;2026-12-31'));
      expect(text, contains('Обслуживаний;4;Завершено;2;Часы работ;5,0'));
      expect(text, contains('Беговая дорожка;3;2;4,5;3,0;7,0'));
      expect(text, contains('Велотренажёр;1;0;0,5;1,0;0,0'));
    });

    test('XLSX открывается и содержит лист «Обслуживание»', () {
      final book = Excel.decodeBytes(buildMaintenanceXlsx(_report()));
      final sheet = book['Обслуживание'];
      String textAt(int row, int column) {
        final value = sheet
            .cell(
              CellIndex.indexByColumnRow(columnIndex: column, rowIndex: row),
            )
            .value;
        if (value is TextCellValue) return value.value.text ?? '';
        return value?.toString() ?? '';
      }

      expect(textAt(0, 0), 'Обслуживание оборудования');
      expect(textAt(4, 0), 'Тип оборудования');
      expect(textAt(5, 0), 'Беговая дорожка');
      expect(textAt(7, 0), 'Итого');
      expect(book.sheets.keys, ['Обслуживание']);
    });

    test('PDF формируется, имя файла содержит период и время', () async {
      final bytes = await buildMaintenancePdf(_report());
      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
      expect(bytes.length, greaterThan(1000));
      expect(
        maintenanceExportFileName(
          ExportFileFormat.pdf,
          DateTime(2026, 12, 29, 10, 30, 0),
        ),
        'Отчет Обслуживание оборудования 2026-12-29 10-30-00.pdf',
      );
    });
  });
}
