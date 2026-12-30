import 'dart:convert';

import 'package:excel/excel.dart';
import 'package:fitman_app/modules/reports/payroll_export.dart';
import 'package:fitman_app/modules/reports/providers/report_providers.dart';
import 'package:fitman_app/modules/reports/screens/payroll_report_screen.dart';
import 'package:fitman_app/modules/reports/widgets/hour_share_bar_chart.dart';
import 'package:fitman_app/utils/center_time.dart';
import 'package:fitman_app/utils/export_file_format.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

PayrollReport _report({bool isProvisional = false}) {
  return PayrollReport(
    periodStart: '2026-12-01',
    periodEnd: '2026-12-31',
    timezone: 'Asia/Yekaterinburg',
    generatedAt: DateTime.utc(2027, 1, 1, 5),
    isProvisional: isProvisional,
    canRebuild: true,
    metrics: const PayrollMetrics(
      totalEmployees: 2,
      totalWorkedMinutes: 180,
      totalLessons: 3,
      totalIndividualLessons: 1,
      totalGroupLessons: 2,
    ),
    employees: const [
      PayrollEmployeeRow(
        employeeId: '11111111-1111-1111-1111-111111111111',
        employeeName: 'Иванов Иван',
        workedMinutes: 120,
        lessonCount: 2,
        individualLessons: 1,
        groupLessons: 1,
        sharePercent: 66.6667,
      ),
      PayrollEmployeeRow(
        employeeId: '22222222-2222-2222-2222-222222222222',
        employeeName: 'Петров Пётр',
        workedMinutes: 60,
        lessonCount: 1,
        individualLessons: 0,
        groupLessons: 1,
        sharePercent: 33.3333,
      ),
    ],
  );
}

Future<List<PayrollQuery>> _pumpScreen(
  WidgetTester tester, {
  PayrollReport? report,
  DateTime? initialAnchor,
  Size surfaceSize = const Size(1280, 900),
}) async {
  final queries = <PayrollQuery>[];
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
        payrollReportProvider.overrideWith((ref, query) async {
          queries.add(query);
          return report ?? _report();
        }),
      ],
      child: MaterialApp(
        home: PayrollReportScreen(initialAnchor: initialAnchor),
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

  testWidgets('показывает часы, занятия и сотрудников', (tester) async {
    final queries = await _pumpScreen(
      tester,
      initialAnchor: DateTime(2026, 12),
    );

    expect(find.text('Табель для зарплаты'), findsOneWidget);
    expect(find.text('Декабрь 2026'), findsWidgets);
    expect(find.text('Отработано часов'), findsOneWidget);
    expect(find.text('Занятий'), findsWidgets);
    expect(find.text('Индивидуальных'), findsWidgets);
    expect(find.text('Групповых'), findsWidgets);
    expect(find.text('Сотрудников'), findsOneWidget);
    expect(find.text('Иванов Иван'), findsWidgets);
    expect(find.text('Петров Пётр'), findsWidgets);
    expect(find.text('Минут'), findsOneWidget);
    expect(find.text('Доля, %'), findsWidgets);
    expect(find.text('Доля часов по сотрудникам'), findsOneWidget);
    expect(find.byType(HourShareBarChart), findsOneWidget);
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

    await tester.tap(find.byKey(const ValueKey('payroll-preset')));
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
      find.textContaining('Часов: 3,0 · Занятий: 3 · Инд.: 1 · Груп.: 2'),
      findsOneWidget,
    );
    expect(find.text('Отработано часов'), findsNothing);
    expect(find.byTooltip('О отчёте'), findsOneWidget);
    expect(find.byTooltip('Экспорт'), findsOneWidget);
  });

  testWidgets('меню экспорта содержит PDF, XLSX и CSV', (tester) async {
    await _pumpScreen(tester, initialAnchor: DateTime(2026, 12));

    await tester.tap(find.byTooltip('Экспорт'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('payroll-export-pdf')), findsOneWidget);
    expect(find.byKey(const ValueKey('payroll-export-xlsx')), findsOneWidget);
    expect(find.byKey(const ValueKey('payroll-export-csv')), findsOneWidget);
  });

  testWidgets('кнопка i открывает справку', (tester) async {
    await _pumpScreen(tester, initialAnchor: DateTime(2026, 12));

    await tester.tap(find.byTooltip('О отчёте'));
    await tester.pumpAndSettle();

    expect(find.text('О отчёте «Табель для расчёта зарплаты»'), findsOneWidget);
    expect(
      find.textContaining('XLSX обязателен для бухгалтерии'),
      findsOneWidget,
    );
    await tester.tap(find.text('Закрыть'));
    await tester.pumpAndSettle();
  });

  group('Экспорт расчётного табеля', () {
    test('CSV содержит часы, минуты и виды занятий', () {
      final bytes = buildPayrollCsvBytes(_report());
      expect(bytes.take(3), [0xEF, 0xBB, 0xBF]);
      final text = utf8.decode(bytes.sublist(3));
      expect(text, contains('Период;2026-12-01;2026-12-31'));
      expect(text, contains('Сотрудников;2;Занятий;3;Индивидуальных;1'));
      expect(text, contains('Отработано минут;180;Отработано часов;3,0'));
      expect(
        text,
        contains(
          'Сотрудник;Индивидуальных;Групповых;Всего занятий;Часы;Минуты',
        ),
      );
      expect(text, contains('Иванов Иван;1;1;2;2,0;120;66,7'));
      expect(text, contains('Петров Пётр;0;1;1;1,0;60;33,3'));
    });

    test('XLSX для бухгалтерии содержит лист «Табель» и итог', () {
      final book = Excel.decodeBytes(buildPayrollXlsx(_report()));
      final sheet = book['Табель'];
      String textAt(int row, int column) {
        final value = sheet
            .cell(
              CellIndex.indexByColumnRow(columnIndex: column, rowIndex: row),
            )
            .value;
        if (value is TextCellValue) return value.value.text ?? '';
        return value?.toString() ?? '';
      }

      expect(textAt(0, 0), 'Табель для расчёта зарплаты');
      expect(textAt(1, 0), 'Период: 2026-12-01 — 2026-12-31');
      expect(textAt(4, 0), 'Сотрудник');
      expect(textAt(5, 0), 'Иванов Иван');
      expect(textAt(7, 0), 'Итого');
      expect(textAt(7, 3), '3');
      expect(textAt(7, 5), '180');
      expect(textAt(7, 6), '100');
      expect(book.sheets.keys, ['Табель']);
    });

    test('PDF формируется, имя файла содержит период и время', () async {
      final bytes = await buildPayrollPdf(_report());
      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
      expect(bytes.length, greaterThan(1000));
      expect(
        payrollExportFileName(
          ExportFileFormat.xlsx,
          DateTime(2026, 12, 29, 10, 30, 0),
        ),
        'Отчет Табель для расчета зарплаты 2026-12-29 10-30-00.xlsx',
      );
    });
  });
}
