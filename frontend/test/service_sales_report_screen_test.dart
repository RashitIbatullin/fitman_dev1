import 'dart:convert';

import 'package:excel/excel.dart';
import 'package:fitman_app/modules/reports/providers/report_providers.dart';
import 'package:fitman_app/modules/reports/screens/service_sales_report_screen.dart';
import 'package:fitman_app/modules/reports/service_sales_export.dart';
import 'package:fitman_app/utils/center_time.dart';
import 'package:fitman_app/utils/export_file_format.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

ServiceSalesReport _report() {
  return ServiceSalesReport(
    periodStart: '2026-12-01',
    periodEnd: '2026-12-31',
    timezone: 'Asia/Yekaterinburg',
    generatedAt: DateTime.utc(2027, 1, 1, 5),
    canRebuild: true,
    metrics: const ServiceSalesMetrics(
      totalSold: 3,
      totalPaid: 2,
      totalRevenue: 22500,
      averagePrice: 11250,
      totalUses: 21,
      usedUses: 6,
      remainingUses: 15,
      utilizationPercent: 28.5714,
    ),
    services: const [
      ServiceSalesRow(
        serviceId: '11111111-1111-1111-1111-111111111111',
        serviceName: 'Пакет тренировок 10',
        serviceType: 'Пакет персональных тренировок',
        soldCount: 2,
        paidCount: 1,
        revenue: 20000,
        totalUses: 20,
        usedUses: 5,
        remainingUses: 15,
        utilizationPercent: 25,
        sharePercent: 88.8889,
      ),
      ServiceSalesRow(
        serviceId: '22222222-2222-2222-2222-222222222222',
        serviceName: 'Массаж 60 минут',
        serviceType: 'Студийная услуга с исполнителем',
        soldCount: 1,
        paidCount: 1,
        revenue: 2500,
        totalUses: 1,
        usedUses: 1,
        remainingUses: 0,
        utilizationPercent: 100,
        sharePercent: 11.1111,
      ),
    ],
  );
}

Future<List<ServiceSalesQuery>> _pumpScreen(
  WidgetTester tester, {
  ServiceSalesReport? report,
  DateTime? initialAnchor,
  Size surfaceSize = const Size(1280, 900),
}) async {
  final queries = <ServiceSalesQuery>[];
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
        serviceSalesReportProvider.overrideWith((ref, query) async {
          queries.add(query);
          return report ?? _report();
        }),
      ],
      child: MaterialApp(
        home: ServiceSalesReportScreen(initialAnchor: initialAnchor),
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

  testWidgets('показывает продажи услуг, остаток и использование', (
    tester,
  ) async {
    final queries = await _pumpScreen(
      tester,
      initialAnchor: DateTime(2026, 12),
    );

    expect(find.text('Услуги и пакеты'), findsOneWidget);
    expect(find.text('Декабрь 2026'), findsWidgets);
    expect(find.text('Продано'), findsWidgets);
    expect(find.text('Оплачено'), findsWidgets);
    expect(find.text('Осталось посещений'), findsOneWidget);
    expect(find.text('Использовано'), findsOneWidget);
    expect(find.text('Пакет тренировок 10'), findsOneWidget);
    expect(find.text('Массаж 60 минут'), findsOneWidget);
    expect(find.textContaining('Снимок построен'), findsOneWidget);
    expect(queries.first.startDate, '2026-12-01');
    expect(queries.first.endDate, '2026-12-31');
  });

  testWidgets('квартал считается с первого месяца квартала', (tester) async {
    final queries = await _pumpScreen(
      tester,
      initialAnchor: DateTime(2026, 12),
    );
    await tester.tap(find.byKey(const ValueKey('service-sales-preset')));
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
      find.textContaining('Продано: 3 · Оплачено: 2 · Выручка: 22 500 ₽'),
      findsOneWidget,
    );
    expect(find.text('Продано'), findsWidgets);
  });

  testWidgets('меню экспорта содержит PDF, XLSX и CSV', (tester) async {
    await _pumpScreen(tester, initialAnchor: DateTime(2026, 12));
    await tester.tap(find.byTooltip('Экспорт'));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('service-sales-export-pdf')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('service-sales-export-xlsx')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('service-sales-export-csv')),
      findsOneWidget,
    );
  });

  testWidgets('кнопка i открывает справку', (tester) async {
    await _pumpScreen(tester, initialAnchor: DateTime(2026, 12));
    await tester.tap(find.byTooltip('О отчёте'));
    await tester.pumpAndSettle();

    expect(find.text('О отчёте «Услуги и пакеты»'), findsOneWidget);
    expect(find.textContaining('payment_status = 1'), findsOneWidget);
    await tester.tap(find.text('Закрыть'));
    await tester.pumpAndSettle();
  });

  group('Экспорт услуг и пакетов', () {
    test('CSV содержит сводку и услуги', () {
      final bytes = buildServiceSalesCsvBytes(_report());
      expect(bytes.take(3), [0xEF, 0xBB, 0xBF]);
      final text = utf8.decode(bytes.sublist(3));
      expect(text, contains('Период;2026-12-01;2026-12-31'));
      expect(text, contains('Продано;3;Оплачено;2;Выручка;22500,0'));
      expect(text, contains('Осталось;15;Использовано, %;28,6'));
      expect(
        text,
        contains(
          'Пакет тренировок 10;Пакет персональных тренировок;2;1;20000,0;20;5;15;25,0;88,9',
        ),
      );
      expect(
        text,
        contains(
          'Массаж 60 минут;Студийная услуга с исполнителем;1;1;2500,0;1;1;0;100,0;11,1',
        ),
      );
    });

    test('XLSX открывается и содержит лист «Услуги»', () {
      final book = Excel.decodeBytes(buildServiceSalesXlsx(_report()));
      final sheet = book['Услуги'];
      String textAt(int row, int column) {
        final value = sheet
            .cell(
              CellIndex.indexByColumnRow(columnIndex: column, rowIndex: row),
            )
            .value;
        if (value is TextCellValue) return value.value.text ?? '';
        return value?.toString() ?? '';
      }

      expect(textAt(0, 0), 'Услуги и пакеты');
      expect(textAt(4, 0), 'Услуга');
      expect(textAt(5, 0), 'Пакет тренировок 10');
      expect(book.sheets.keys, ['Услуги']);
    });

    test('PDF формируется, имя файла содержит период и время', () async {
      final bytes = await buildServiceSalesPdf(_report());
      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
      expect(bytes.length, greaterThan(1000));
      expect(
        serviceSalesExportFileName(
          ExportFileFormat.pdf,
          DateTime(2026, 12, 29, 10, 30, 0),
        ),
        'Отчет Услуги и пакеты 2026-12-29 10-30-00.pdf',
      );
    });
  });
}
