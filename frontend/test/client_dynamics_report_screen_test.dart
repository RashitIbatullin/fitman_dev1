import 'dart:convert';

import 'package:excel/excel.dart';
import 'package:fitman_app/modules/reports/client_dynamics_export.dart';
import 'package:fitman_app/modules/reports/providers/report_providers.dart';
import 'package:fitman_app/modules/reports/screens/client_dynamics_report_screen.dart';
import 'package:fitman_app/utils/center_time.dart';
import 'package:fitman_app/utils/export_file_format.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

String _isoDate(DateTime value) {
  final month = value.month.toString().padLeft(2, '0');
  final day = value.day.toString().padLeft(2, '0');
  return '${value.year}-$month-$day';
}

ClientDynamicsReport _report({
  bool isProvisional = false,
  bool canRebuild = true,
}) {
  return ClientDynamicsReport(
    periodStart: '2026-10-01',
    periodEnd: '2026-12-31',
    timezone: 'Asia/Yekaterinburg',
    churnDays: 30,
    generatedAt: DateTime.utc(2027, 1, 1, 5),
    isProvisional: isProvisional,
    canRebuild: canRebuild,
    metrics: const ClientDynamicsMetrics(
      newClients: 6,
      activeClients: 9,
      churnedClients: 3,
      totalClientsEnd: 102,
    ),
    chartData: const [
      ClientDynamicsMonth(
        month: '2026-10',
        newClients: 2,
        activeClients: 5,
        churnedClients: 1,
        totalClientsEnd: 100,
      ),
      ClientDynamicsMonth(
        month: '2026-11',
        newClients: 3,
        activeClients: 6,
        churnedClients: 2,
        totalClientsEnd: 101,
      ),
      ClientDynamicsMonth(
        month: '2026-12',
        newClients: 1,
        activeClients: 4,
        churnedClients: 3,
        totalClientsEnd: 102,
      ),
    ],
  );
}

Future<List<ClientDynamicsQuery>> _pumpScreen(
  WidgetTester tester, {
  required ClientDynamicsReport report,
  DateTime? initialAnchor,
  Size surfaceSize = const Size(1280, 900),
}) async {
  final queries = <ClientDynamicsQuery>[];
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
        clientDynamicsReportProvider.overrideWith((ref, query) async {
          queries.add(query);
          return report;
        }),
      ],
      child: MaterialApp(
        home: ClientDynamicsReportScreen(initialAnchor: initialAnchor),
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

  testWidgets('показывает KPI, график, таблицу и подпись периода', (
    tester,
  ) async {
    final queries = await _pumpScreen(
      tester,
      report: _report(),
      initialAnchor: DateTime(2026, 12),
    );

    expect(find.text('Динамика клиентов'), findsOneWidget);
    expect(find.text('Декабрь 2026'), findsWidgets);
    expect(find.text('Новые клиенты'), findsOneWidget);
    expect(find.text('Активные клиенты'), findsOneWidget);
    expect(find.text('Ушедшие (30 дн.)'), findsOneWidget);
    expect(find.text('Клиентов на конец'), findsOneWidget);
    expect(find.text('Динамика по месяцам'), findsOneWidget);
    expect(find.text('Новые'), findsWidgets);
    expect(find.text('Активные'), findsWidgets);
    expect(find.text('Ушедшие'), findsWidgets);
    expect(find.text('На конец'), findsWidgets);
    expect(find.text('Октябрь 2026'), findsWidgets);
    expect(find.text('Декабрь 2026'), findsWidgets);
    expect(find.text('За период'), findsOneWidget);
    expect(find.textContaining('Снимок построен'), findsOneWidget);
    expect(find.textContaining('Asia/Yekaterinburg'), findsNothing);
    expect(find.byTooltip('О отчёте'), findsOneWidget);
    expect(find.byTooltip('Экспорт'), findsOneWidget);
    expect(find.byTooltip('Пересчитать снимок'), findsOneWidget);
    expect(queries.first.startDate, '2026-12-01');
    expect(queries.first.endDate, '2026-12-31');
  });

  testWidgets('квартал считается с первого месяца квартала', (tester) async {
    final queries = await _pumpScreen(
      tester,
      report: _report(),
      initialAnchor: DateTime(2026, 12),
    );

    await tester.tap(find.byKey(const ValueKey('client-dynamics-preset')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Квартал').last);
    await tester.pumpAndSettle();

    expect(queries.last.startDate, '2026-10-01');
    expect(queries.last.endDate, '2026-12-31');
    expect(find.text('4 квартал 2026'), findsOneWidget);
  });

  testWidgets('стрелки листают период и не пускают в будущее', (tester) async {
    // Якорь привязан к текущему месяцу: тест не зависит от даты запуска.
    final now = CenterTime.now();
    final anchor = DateTime(now.year, now.month);
    final queries = await _pumpScreen(
      tester,
      report: _report(),
      initialAnchor: anchor,
    );

    final next = tester.widget<IconButton>(
      find.widgetWithIcon(IconButton, Icons.chevron_right),
    );
    expect(next.onPressed, isNull);

    await tester.tap(find.byTooltip('Предыдущий период'));
    await tester.pumpAndSettle();
    final previousStart = DateTime(anchor.year, anchor.month - 1, 1);
    final previousEnd = DateTime(anchor.year, anchor.month, 0);
    expect(queries.last.startDate, _isoDate(previousStart));
    expect(queries.last.endDate, _isoDate(previousEnd));

    await tester.tap(find.byTooltip('Следующий период'));
    await tester.pumpAndSettle();
    expect(queries.last.startDate, _isoDate(anchor));
  });

  testWidgets('смартфон: KPI одной строкой, без кнопки Обновить', (
    tester,
  ) async {
    await _pumpScreen(
      tester,
      report: _report(),
      initialAnchor: DateTime(2026, 12),
      surfaceSize: const Size(390, 800),
    );

    expect(
      find.textContaining(
        'Новые: 6 · Активные: 9 · Ушедшие: 3 · На конец: 102',
      ),
      findsOneWidget,
    );
    expect(find.text('Новые клиенты'), findsNothing);
    expect(find.byTooltip('Обновить'), findsNothing);
    expect(find.byTooltip('О отчёте'), findsOneWidget);
    expect(find.byTooltip('Экспорт'), findsOneWidget);
  });

  testWidgets('меню экспорта содержит PDF, XLSX и CSV', (tester) async {
    await _pumpScreen(
      tester,
      report: _report(),
      initialAnchor: DateTime(2026, 12),
    );

    await tester.tap(find.byTooltip('Экспорт'));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('client-dynamics-export-pdf')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('client-dynamics-export-xlsx')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('client-dynamics-export-csv')),
      findsOneWidget,
    );
    expect(find.text('PDF'), findsWidgets);
    expect(find.text('XLSX'), findsWidgets);
    expect(find.text('CSV'), findsWidgets);
  });

  testWidgets('кнопка i открывает справку с выделяемым текстом', (
    tester,
  ) async {
    await _pumpScreen(
      tester,
      report: _report(),
      initialAnchor: DateTime(2026, 12),
    );

    await tester.tap(find.byTooltip('О отчёте'));
    await tester.pumpAndSettle();

    expect(find.text('О отчёте «Динамика клиентской базы»'), findsOneWidget);
    expect(
      find.textContaining('последняя посещаемость была раньше'),
      findsOneWidget,
    );
    expect(find.textContaining('одновременно учитывается'), findsOneWidget);
    expect(find.text('Копировать'), findsOneWidget);
    expect(find.text('Закрыть'), findsOneWidget);

    await tester.tap(find.text('Закрыть'));
    await tester.pumpAndSettle();
    expect(find.text('О отчёте «Динамика клиентской базы»'), findsNothing);
  });

  group('Экспорт динамики клиентов', () {
    test('CSV содержит месяцы, итоги и BOM', () {
      final bytes = buildClientDynamicsCsvBytes(_report());
      expect(bytes.take(3), [0xEF, 0xBB, 0xBF]);
      final csv = utf8.decode(bytes.sublist(3));
      final lines = csv.split('\r\n');

      expect(lines.first, 'Период;2026-10-01;2026-12-31');
      expect(
        lines[1],
        'Месяц;Новые клиенты;Активные клиенты;Ушедшие клиенты;'
        'Клиентов на конец',
      );
      expect(lines[2], '2026-10;2;5;1;100');
      expect(lines.last, 'За период;6;9;3;102');
    });

    test('XLSX открывается и содержит только лист «Динамика»', () {
      final book = Excel.decodeBytes(buildClientDynamicsXlsx(_report()));
      final sheet = book['Динамика'];

      final title =
          sheet
                  .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 0))
                  .value
              as TextCellValue;
      expect(title.value.text, 'Динамика клиентской базы');
      final header =
          sheet
                  .cell(CellIndex.indexByColumnRow(columnIndex: 3, rowIndex: 3))
                  .value
              as TextCellValue;
      expect(header.value.text, 'Ушедшие клиенты');
      final active =
          sheet
                  .cell(CellIndex.indexByColumnRow(columnIndex: 2, rowIndex: 4))
                  .value
              as IntCellValue;
      expect(active.value, 5);
      expect(book.sheets.keys, ['Динамика']);
    });

    test('PDF формируется, имя файла содержит период и время', () async {
      final bytes = await buildClientDynamicsPdf(_report());
      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
      expect(bytes.length, greaterThan(1000));
      expect(
        clientDynamicsExportFileName(
          ExportFileFormat.pdf,
          DateTime(2026, 12, 28, 10, 30, 0),
        ),
        'Отчет Динамика клиентской базы 2026-12-28 10-30-00.pdf',
      );
    });
  });
}
