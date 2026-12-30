import 'dart:convert';

import 'package:excel/excel.dart';
import 'package:fitman_app/modules/reports/providers/report_providers.dart';
import 'package:fitman_app/modules/reports/revenue_export.dart';
import 'package:fitman_app/modules/reports/screens/revenue_report_screen.dart';
import 'package:fitman_app/modules/reports/widgets/revenue_pie_chart.dart';
import 'package:fitman_app/utils/center_time.dart';
import 'package:fitman_app/utils/export_file_format.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

RevenueReport _report({bool isProvisional = false}) {
  return RevenueReport(
    periodStart: '2026-12-01',
    periodEnd: '2026-12-31',
    timezone: 'Asia/Yekaterinburg',
    generatedAt: DateTime.utc(2027, 1, 1, 5),
    isProvisional: isProvisional,
    canRebuild: true,
    metrics: const RevenueMetrics(
      totalRevenue: 54000,
      serviceRevenue: 32000,
      clubCardRevenue: 22000,
      paidSalesCount: 19,
      serviceSalesCount: 17,
      clubCardSalesCount: 2,
      averageCheck: 2842.105,
      previousPeriodRevenue: 54000,
      revenueGrowthPercent: 0,
    ),
    breakdown: const [
      RevenueBreakdown(
        key: 'title:Клубные карты',
        label: 'Клубные карты',
        amount: 22000,
        count: 2,
        sharePercent: 40.7407,
      ),
      RevenueBreakdown(
        key: 'title:Пакет персональных тренировок',
        label: 'Пакет персональных тренировок',
        amount: 20000,
        count: 5,
        sharePercent: 37.0370,
      ),
      RevenueBreakdown(
        key: 'title:Абонемент на групповые занятия',
        label: 'Абонемент на групповые занятия',
        amount: 6000,
        count: 10,
        sharePercent: 11.1111,
      ),
      RevenueBreakdown(
        key: 'title:Студийная услуга с исполнителем',
        label: 'Студийная услуга с исполнителем',
        amount: 6000,
        count: 2,
        sharePercent: 11.1111,
      ),
    ],
    monthly: const [
      RevenueMonthPoint(
        month: '2026-12',
        serviceRevenue: 32000,
        clubCardRevenue: 22000,
        totalRevenue: 54000,
        paidSalesCount: 19,
      ),
    ],
  );
}

Future<List<RevenueQuery>> _pumpScreen(
  WidgetTester tester, {
  RevenueReport? report,
  DateTime? initialAnchor,
  Size surfaceSize = const Size(1280, 900),
}) async {
  final queries = <RevenueQuery>[];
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
        revenueReportProvider.overrideWith((ref, query) async {
          queries.add(query);
          return report ?? _report();
        }),
      ],
      child: MaterialApp(
        home: RevenueReportScreen(initialAnchor: initialAnchor),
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

  testWidgets('показывает KPI, структуру, месяцы и круговую диаграмму', (
    tester,
  ) async {
    final queries = await _pumpScreen(
      tester,
      initialAnchor: DateTime(2026, 12),
    );

    expect(find.text('Выручка и платежи'), findsOneWidget);
    expect(find.text('Декабрь 2026'), findsWidgets);
    expect(find.text('Выручка'), findsOneWidget);
    expect(find.text('Динамика'), findsOneWidget);
    expect(find.text('Средний чек'), findsOneWidget);
    expect(find.text('Структура выручки'), findsWidgets);
    expect(find.byType(RevenuePieChart), findsOneWidget);
    expect(find.text('Клубные карты'), findsWidgets);
    expect(find.text('Пакет персональных тренировок'), findsWidgets);
    expect(find.text('Абонемент на групповые занятия'), findsWidgets);
    expect(find.text('Студийная услуга с исполнителем'), findsWidgets);
    expect(find.text('Оплаченных продаж'), findsOneWidget);
    expect(find.text('Выручка услуг'), findsOneWidget);
    expect(find.textContaining('Снимок построен'), findsOneWidget);
    expect(find.textContaining('Asia/Yekaterinburg'), findsNothing);
    expect(queries.first.startDate, '2026-12-01');
    expect(queries.first.endDate, '2026-12-31');
  });

  testWidgets('квартал считается с первого месяца квартала', (tester) async {
    final queries = await _pumpScreen(
      tester,
      initialAnchor: DateTime(2026, 12),
    );

    await tester.tap(find.byKey(const ValueKey('revenue-preset')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Квартал').last);
    await tester.pumpAndSettle();

    expect(queries.last.startDate, '2026-10-01');
    expect(queries.last.endDate, '2026-12-31');
    expect(find.text('4 квартал 2026'), findsOneWidget);
  });

  testWidgets('смартфон: KPI одной строкой', (tester) async {
    await _pumpScreen(
      tester,
      initialAnchor: DateTime(2026, 12),
      surfaceSize: const Size(390, 800),
    );

    expect(
      find.textContaining('Выручка: 54 000 ₽ · Динамика: 0,0 %'),
      findsOneWidget,
    );
    expect(find.text('Средний чек'), findsNothing);
    expect(find.byTooltip('О отчёте'), findsOneWidget);
    expect(find.byTooltip('Экспорт'), findsOneWidget);
  });

  testWidgets('меню экспорта содержит PDF, XLSX и CSV', (tester) async {
    await _pumpScreen(tester, initialAnchor: DateTime(2026, 12));

    await tester.tap(find.byTooltip('Экспорт'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('revenue-export-pdf')), findsOneWidget);
    expect(find.byKey(const ValueKey('revenue-export-xlsx')), findsOneWidget);
    expect(find.byKey(const ValueKey('revenue-export-csv')), findsOneWidget);
  });

  testWidgets('кнопка i открывает справку', (tester) async {
    await _pumpScreen(tester, initialAnchor: DateTime(2026, 12));

    await tester.tap(find.byTooltip('О отчёте'));
    await tester.pumpAndSettle();

    expect(find.text('О отчёте «Выручка и платежи»'), findsOneWidget);
    expect(find.textContaining('Оплаченные услуги:'), findsOneWidget);
    expect(find.text('Копировать'), findsOneWidget);
    await tester.tap(find.text('Закрыть'));
    await tester.pumpAndSettle();
  });

  group('Экспорт выручки и платежей', () {
    test('CSV содержит сводку, месяцы и структуру', () {
      final bytes = buildRevenueCsvBytes(_report());
      expect(bytes.take(3), [0xEF, 0xBB, 0xBF]);
      final text = utf8.decode(bytes.sublist(3));
      expect(text, contains('Период;2026-12-01;2026-12-31'));
      expect(text, contains('Выручка;54 000 ₽;Выручка услуг;32 000 ₽'));
      expect(text, contains('Оплаченных продаж;19;Продаж услуг;17'));
      expect(text, contains('Средний чек;2 842 ₽'));
      expect(
        text,
        contains('Месяц;Выручка услуг;Клубные карты;Итого;Оплаченных продаж'),
      );
      expect(text, contains('2026-12;32 000 ₽;22 000 ₽;54 000 ₽;19'));
      expect(text, contains('Тип услуги;Выручка;Продаж;Доля, %'));
      expect(text, contains('Клубные карты;22 000 ₽;2;40,7'));
    });

    test('XLSX открывается и содержит лист «Выручка»', () {
      final book = Excel.decodeBytes(buildRevenueXlsx(_report()));
      final sheet = book['Выручка'];
      String textAt(int row, int column) {
        final value = sheet
            .cell(
              CellIndex.indexByColumnRow(columnIndex: column, rowIndex: row),
            )
            .value;
        if (value is TextCellValue) return value.value.text ?? '';
        return value?.toString() ?? '';
      }

      expect(textAt(0, 0), 'Выручка и платежи');
      expect(textAt(1, 0), 'Период: 2026-12-01 — 2026-12-31');
      int findRow(String text) {
        for (var row = 0; row < 80; row++) {
          if (textAt(row, 0) == text) return row;
        }
        return -1;
      }

      expect(findRow('По месяцам'), greaterThan(0));
      expect(findRow('Структура выручки'), greaterThan(findRow('По месяцам')));
      expect(book.sheets.keys, ['Выручка']);
    });

    test('PDF формируется, имя файла содержит период и время', () async {
      final bytes = await buildRevenuePdf(_report());
      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
      expect(bytes.length, greaterThan(1000));
      expect(
        revenueExportFileName(
          ExportFileFormat.pdf,
          DateTime(2026, 12, 28, 10, 30, 0),
        ),
        'Отчет Выручка и платежи 2026-12-28 10-30-00.pdf',
      );
    });
  });
}
