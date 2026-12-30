import 'dart:convert';

import 'package:excel/excel.dart';
import 'package:fitman_app/modules/reports/club_card_sales_export.dart';
import 'package:fitman_app/modules/reports/providers/report_providers.dart';
import 'package:fitman_app/modules/reports/screens/club_card_sales_report_screen.dart';
import 'package:fitman_app/utils/center_time.dart';
import 'package:fitman_app/utils/export_file_format.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

ClubCardSalesReport _report() {
  return ClubCardSalesReport(
    periodStart: '2026-12-01',
    periodEnd: '2026-12-31',
    timezone: 'Asia/Yekaterinburg',
    generatedAt: DateTime.utc(2027, 1, 1, 5),
    canRebuild: true,
    metrics: const ClubCardSalesMetrics(
      totalSold: 3,
      totalPaid: 2,
      totalRevenue: 22000,
      averagePrice: 11000,
    ),
    tariffs: const [
      ClubCardSalesTariffRow(
        tariffId: '11111111-1111-1111-1111-111111111111',
        tariffName: 'Дневной формат',
        soldCount: 1,
        paidCount: 1,
        revenue: 18000,
        sharePercent: 81.8182,
      ),
      ClubCardSalesTariffRow(
        tariffId: '22222222-2222-2222-2222-222222222222',
        tariffName: 'Старт',
        soldCount: 1,
        paidCount: 1,
        revenue: 4000,
        sharePercent: 18.1818,
      ),
      ClubCardSalesTariffRow(
        tariffId: '33333333-3333-3333-3333-333333333333',
        tariffName: 'Полный доступ',
        soldCount: 1,
        paidCount: 0,
        revenue: 0,
        sharePercent: 0,
      ),
    ],
    monthly: const [
      ClubCardSalesMonthPoint(
        month: '2026-12',
        soldCount: 3,
        paidCount: 2,
        revenue: 22000,
      ),
    ],
  );
}

Future<List<ClubCardSalesQuery>> _pumpScreen(
  WidgetTester tester, {
  ClubCardSalesReport? report,
  DateTime? initialAnchor,
  Size surfaceSize = const Size(1280, 900),
}) async {
  final queries = <ClubCardSalesQuery>[];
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
        clubCardSalesReportProvider.overrideWith((ref, query) async {
          queries.add(query);
          return report ?? _report();
        }),
      ],
      child: MaterialApp(
        home: ClubCardSalesReportScreen(initialAnchor: initialAnchor),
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

  testWidgets('показывает продажи карт, тарифы и месяцы', (tester) async {
    final queries = await _pumpScreen(
      tester,
      initialAnchor: DateTime(2026, 12),
    );

    expect(find.text('Продажи клубных карт'), findsOneWidget);
    expect(find.text('Декабрь 2026'), findsWidgets);
    expect(find.text('Продано карт'), findsOneWidget);
    expect(find.text('Оплачено'), findsWidgets);
    expect(find.text('Выручка'), findsWidgets);
    expect(find.text('Средний чек'), findsOneWidget);
    expect(find.text('По тарифам'), findsOneWidget);
    expect(find.text('Дневной формат'), findsOneWidget);
    expect(find.text('Старт'), findsOneWidget);
    expect(find.text('Полный доступ'), findsOneWidget);
    expect(find.text('По месяцам'), findsOneWidget);
    expect(find.textContaining('Снимок построен'), findsOneWidget);
    expect(queries.first.startDate, '2026-12-01');
    expect(queries.first.endDate, '2026-12-31');
  });

  testWidgets('квартал считается с первого месяца квартала', (tester) async {
    final queries = await _pumpScreen(
      tester,
      initialAnchor: DateTime(2026, 12),
    );
    await tester.tap(find.byKey(const ValueKey('club-card-sales-preset')));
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
      find.textContaining('Продано: 3 · Оплачено: 2 · Выручка: 22 000 ₽'),
      findsOneWidget,
    );
    expect(find.text('Продано карт'), findsNothing);
  });

  testWidgets('меню экспорта содержит PDF, XLSX и CSV', (tester) async {
    await _pumpScreen(tester, initialAnchor: DateTime(2026, 12));
    await tester.tap(find.byTooltip('Экспорт'));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('club-card-sales-export-pdf')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('club-card-sales-export-xlsx')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('club-card-sales-export-csv')),
      findsOneWidget,
    );
  });

  testWidgets('кнопка i открывает справку', (tester) async {
    await _pumpScreen(tester, initialAnchor: DateTime(2026, 12));
    await tester.tap(find.byTooltip('О отчёте'));
    await tester.pumpAndSettle();

    expect(find.text('О отчёте «Продажи клубных карт»'), findsOneWidget);
    expect(find.textContaining('payment_status = 1'), findsOneWidget);
    await tester.tap(find.text('Закрыть'));
    await tester.pumpAndSettle();
  });

  group('Экспорт продаж клубных карт', () {
    test('CSV содержит сводку, тарифы и месяцы', () {
      final bytes = buildClubCardSalesCsvBytes(_report());
      expect(bytes.take(3), [0xEF, 0xBB, 0xBF]);
      final text = utf8.decode(bytes.sublist(3));
      expect(text, contains('Период;2026-12-01;2026-12-31'));
      expect(text, contains('Продано карт;3;Оплачено;2;Выручка;22000,0'));
      expect(text, contains('Дневной формат;1;1;18000,0;81,8'));
      expect(text, contains('Месяц;Продано;Оплачено;Выручка'));
      expect(text, contains('2026-12;3;2;22000,0'));
    });

    test('XLSX открывается и содержит лист «Клубные карты»', () {
      final book = Excel.decodeBytes(buildClubCardSalesXlsx(_report()));
      final sheet = book['Клубные карты'];
      String textAt(int row, int column) {
        final value = sheet
            .cell(
              CellIndex.indexByColumnRow(columnIndex: column, rowIndex: row),
            )
            .value;
        if (value is TextCellValue) return value.value.text ?? '';
        return value?.toString() ?? '';
      }

      expect(textAt(0, 0), 'Продажи клубных карт');
      expect(textAt(4, 0), 'По тарифам');
      expect(textAt(6, 0), 'Дневной формат');
      expect(book.sheets.keys, ['Клубные карты']);
    });

    test('PDF формируется, имя файла содержит период и время', () async {
      final bytes = await buildClubCardSalesPdf(_report());
      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
      expect(bytes.length, greaterThan(1000));
      expect(
        clubCardSalesExportFileName(
          ExportFileFormat.pdf,
          DateTime(2026, 12, 29, 10, 30, 0),
        ),
        'Отчет Продажи клубных карт 2026-12-29 10-30-00.pdf',
      );
    });
  });
}
