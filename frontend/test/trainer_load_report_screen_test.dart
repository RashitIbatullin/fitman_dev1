import 'dart:convert';

import 'package:excel/excel.dart';
import 'package:fitman_app/modules/reports/providers/report_providers.dart';
import 'package:fitman_app/modules/reports/reports_csv.dart';
import 'package:fitman_app/modules/reports/reports_export.dart';
import 'package:fitman_app/modules/reports/screens/trainer_load_report_screen.dart';
import 'package:fitman_app/utils/center_time.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _trainerOneId = '11111111-1111-1111-1111-111111111111';
const _trainerTwoId = '22222222-2222-2222-2222-222222222222';

TrainerLoadReport _report({
  bool isProvisional = false,
  bool canRebuild = true,
}) {
  return TrainerLoadReport(
    month: '2026-11',
    periodStart: '2026-11-01',
    periodEnd: '2026-11-30',
    timezone: 'Asia/Yekaterinburg',
    generatedAt: DateTime.utc(2026, 12, 1, 3, 30),
    isProvisional: isProvisional,
    canRebuild: canRebuild,
    rows: const [
      TrainerLoadRow(
        trainerId: _trainerOneId,
        trainerName: 'Иванова Анна',
        completedLessons: 2,
        completedMinutes: 120,
        plannedLessons: 4,
        cancelledLessons: 1,
        individualLessons: 1,
        groupLessons: 1,
        clientsStart: 2,
        clientsEnd: 3,
        activeClients: 4,
        serviceRevenue: 1000,
        clubCardRevenue: 500,
        totalRevenue: 1500,
        avgRevenuePerClient: 500,
      ),
      TrainerLoadRow(
        trainerId: _trainerTwoId,
        trainerName: 'Петров Пётр',
        completedLessons: 5,
        completedMinutes: 300,
        plannedLessons: 5,
        individualLessons: 2,
        groupLessons: 3,
        clientsEnd: 1,
        activeClients: 5,
        serviceRevenue: 2000,
        totalRevenue: 2000,
        avgRevenuePerClient: 2000,
      ),
    ],
    totals: const TrainerLoadTotals(
      trainers: 2,
      completedLessons: 7,
      completedMinutes: 420,
      plannedLessons: 9,
      cancelledLessons: 1,
      individualLessons: 3,
      groupLessons: 4,
      clientsStart: 2,
      clientsEnd: 4,
      activeClients: 9,
      serviceRevenue: 3000,
      clubCardRevenue: 500,
      totalRevenue: 3500,
      avgRevenuePerClient: 875,
    ),
  );
}

Future<List<TrainerLoadQuery>> _pumpScreen(
  WidgetTester tester, {
  required TrainerLoadReport report,
  DateTime? initialMonth,
  Size surfaceSize = const Size(1280, 900),
}) async {
  final queries = <TrainerLoadQuery>[];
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
        trainerLoadReportProvider.overrideWith((ref, query) async {
          queries.add(query);
          return report;
        }),
      ],
      child: MaterialApp(
        home: TrainerLoadReportScreen(initialMonth: initialMonth),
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

  testWidgets('показывает месяц, KPI, сравнение, таблицу и действия', (
    tester,
  ) async {
    final queries = await _pumpScreen(
      tester,
      report: _report(),
      initialMonth: DateTime(2026, 11),
    );

    expect(find.text('Загрузка тренеров'), findsOneWidget);
    expect(find.text('Ноябрь 2026'), findsOneWidget);
    expect(find.text('Иванова Анна'), findsWidgets);
    expect(find.text('Петров Пётр'), findsWidgets);
    expect(find.text('Сравнение загрузки'), findsOneWidget);
    expect(find.text('Проведено занятий'), findsOneWidget);
    expect(find.text('Часов по табелю'), findsOneWidget);
    expect(find.text('Выручка от продаж'), findsNWidgets(2));
    expect(find.text('Средний доход с клиента'), findsOneWidget);
    expect(find.text('Итого'), findsOneWidget);
    expect(find.byTooltip('Обновить'), findsOneWidget);
    expect(find.byTooltip('О отчёте'), findsOneWidget);
    expect(find.byTooltip('Экспорт'), findsOneWidget);
    expect(find.text('i'), findsOneWidget);
    expect(find.byTooltip('Пересчитать снимок'), findsOneWidget);
    expect(find.text('Текущий месяц ещё не закрыт'), findsNothing);
    expect(find.textContaining('Администраторов Админ'), findsNothing);
    expect(find.textContaining('системный расчёт'), findsNothing);
    expect(find.textContaining('Asia/Yekaterinburg'), findsNothing);
    expect(queries.last.month, '2026-11');
    expect(queries.last.trainerId, isNull);
  });

  testWidgets('по умолчанию открывает текущий месяц', (tester) async {
    final queries = await _pumpScreen(tester, report: _report());
    final now = CenterTime.now();
    final expectedMonth =
        '${now.year.toString().padLeft(4, '0')}-'
        '${now.month.toString().padLeft(2, '0')}';

    expect(queries.first.month, expectedMonth);
  });

  testWidgets('смартфон: показатели идут компактной строкой, как в табелях', (
    tester,
  ) async {
    await _pumpScreen(
      tester,
      report: _report(),
      initialMonth: DateTime(2026, 11),
      surfaceSize: const Size(390, 800),
    );

    expect(
      find.textContaining('Тренеров: 2 · Занятий: 7 · Часов: 7 ч'),
      findsOneWidget,
    );
    expect(
      find.textContaining('Выручка от продаж: 3 500,00 ₽'),
      findsOneWidget,
    );
    expect(find.text('Тренеров'), findsNothing);
    expect(find.byTooltip('Обновить'), findsNothing);
    expect(find.byTooltip('О отчёте'), findsOneWidget);
    expect(find.byTooltip('Экспорт'), findsOneWidget);
  });

  testWidgets('фильтр по тренеру уходит в запрос API', (tester) async {
    final queries = await _pumpScreen(
      tester,
      report: _report(),
      initialMonth: DateTime(2020, 1),
    );

    await tester.tap(find.byKey(const ValueKey('trainer-load-filter')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Иванова Анна').last);
    await tester.pumpAndSettle();

    expect(queries.last.trainerId, _trainerOneId);
    expect(queries.last.month, '2020-01');

    await tester.tap(find.byTooltip('Следующий месяц'));
    await tester.pumpAndSettle();

    expect(queries.last.month, '2020-02');
    expect(queries.last.trainerId, _trainerOneId);
  });

  testWidgets('таблица прокручивается по горизонтали мышью', (tester) async {
    await _pumpScreen(
      tester,
      report: _report(),
      initialMonth: DateTime(2026, 11),
      surfaceSize: const Size(600, 900),
    );

    final tableScroll = find.byKey(const ValueKey('trainer-load-table-scroll'));
    final scrollable = tester.state<ScrollableState>(
      find.descendant(of: tableScroll, matching: find.byType(Scrollable)),
    );
    expect(scrollable.position.maxScrollExtent, greaterThan(0));

    await tester.drag(
      tableScroll,
      const Offset(-300, 0),
      kind: PointerDeviceKind.mouse,
    );
    await tester.pumpAndSettle();

    expect(scrollable.position.pixels, greaterThan(0));
  });

  testWidgets('стрелка следующего месяца меняет запрос', (tester) async {
    final queries = await _pumpScreen(
      tester,
      report: _report(),
      initialMonth: DateTime(2020, 1),
    );

    await tester.tap(find.byTooltip('Следующий месяц'));
    await tester.pumpAndSettle();

    expect(queries.last.month, '2020-02');
  });

  testWidgets('текущий месяц помечен предварительным, без пересчёта', (
    tester,
  ) async {
    await _pumpScreen(
      tester,
      report: _report(isProvisional: true, canRebuild: false),
      initialMonth: DateTime(2026, 11),
    );

    expect(find.text('Текущий месяц ещё не закрыт'), findsOneWidget);
    expect(find.byTooltip('Пересчитать снимок'), findsNothing);
  });

  testWidgets('меню экспорта предлагает PDF, XLSX и CSV', (tester) async {
    await _pumpScreen(
      tester,
      report: _report(),
      initialMonth: DateTime(2026, 11),
    );

    await tester.tap(find.byTooltip('Экспорт'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('report-export-pdf')), findsOneWidget);
    expect(find.byKey(const ValueKey('report-export-xlsx')), findsOneWidget);
    expect(find.byKey(const ValueKey('report-export-csv')), findsOneWidget);
    expect(find.text('PDF'), findsWidgets);
    expect(find.text('XLSX'), findsWidgets);
    expect(find.text('CSV'), findsWidgets);
  });

  testWidgets('кнопка I открывает попап с разъяснениями отчёта', (
    tester,
  ) async {
    await _pumpScreen(
      tester,
      report: _report(),
      initialMonth: DateTime(2026, 11),
    );

    await tester.tap(find.byTooltip('О отчёте'));
    await tester.pumpAndSettle();

    expect(find.text('О отчёте «Загрузка тренеров»'), findsOneWidget);
    expect(find.text('Выручка от продаж'), findsWidgets);
    expect(
      find.textContaining('Пакет тренировок учитывается всей суммой'),
      findsOneWidget,
    );
    expect(
      find.textContaining('Групповое занятие на 10 человек'),
      findsOneWidget,
    );
    expect(find.textContaining('PostgreSQL'), findsNothing);
    expect(find.textContaining('данным из базы данных'), findsOneWidget);
    expect(
      find.textContaining('payment_status = 1 (оплачено)'),
      findsOneWidget,
    );
    expect(find.text('Копировать'), findsOneWidget);
    expect(find.text('Закрыть'), findsOneWidget);

    String? copiedText;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'Clipboard.setData') {
            copiedText = (call.arguments as Map)['text'] as String?;
          }
          return null;
        });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });

    await tester.tap(find.byKey(const ValueKey('report-info-copy')));
    await tester.pumpAndSettle();

    expect(copiedText, isNotNull);
    expect(copiedText, contains('О отчёте «Загрузка тренеров»'));
    expect(copiedText, contains('базы данных'));
    expect(copiedText, contains('payment_status = 1 (оплачено)'));
    expect(copiedText, isNot(contains('PostgreSQL')));
    expect(
      find.text('Описание отчёта скопировано в буфер обмена'),
      findsOneWidget,
    );

    await tester.tap(find.text('Закрыть'));
    await tester.pumpAndSettle();
    expect(find.text('О отчёте «Загрузка тренеров»'), findsNothing);
  });

  test('CSV содержит строки тренеров, деньги и итог', () {
    final csv = buildTrainerLoadCsv(_report());
    final lines = csv.split('\r\n');

    expect(lines.first, 'Месяц;2026-11;закрытый месяц');
    expect(lines[1], startsWith('Тренер;Проведено занятий;Часов;'));
    expect(lines[1], contains('Выручка от продаж'));
    expect(
      lines[2],
      'Иванова Анна;2;2,00;4;1;1;1;2;3;4;1000,00;500,00;1500,00;500,00;50,00',
    );
    expect(
      lines.last,
      'Итого;7;7,00;9;1;3;4;2;4;9;3000,00;500,00;3500,00;875,00;',
    );
  });

  group('Экспорт отчёта', () {
    test('CSV отдаётся байтами с BOM и расширением формата', () {
      final bytes = buildTrainerLoadCsvBytes(_report());

      expect(bytes.take(3), [0xEF, 0xBB, 0xBF]);
      final text = utf8.decode(bytes.sublist(3));
      expect(text, contains('Иванова Анна;2;2,00;4;1;1;1;2;3;4;'));
      expect(
        ExportFileFormat.csv.fileName(DateTime(2026, 12, 28, 9, 38, 32)),
        'Отчет Загрузка тренеров 2026-12-28 09-38-32.csv',
      );
    });

    test('XLSX открывается и содержит только лист показателей', () {
      final bytes = buildTrainerLoadXlsx(_report());
      final book = Excel.decodeBytes(bytes);
      final sheet = book['Тренеры'];

      final title =
          sheet
                  .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 0))
                  .value
              as TextCellValue;
      expect(title.value.text, 'Загрузка тренеров — 2026-11');
      final header =
          sheet
                  .cell(
                    CellIndex.indexByColumnRow(columnIndex: 12, rowIndex: 3),
                  )
                  .value
              as TextCellValue;
      expect(header.value.text, 'Выручка от продаж');
      final subtitle =
          sheet
                  .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 1))
                  .value
              as TextCellValue;
      expect(subtitle.value.text, isNot(contains('Asia/Yekaterinburg')));
      expect(subtitle.value.text, isNot(contains('Часовой пояс')));
      final trainer =
          sheet
                  .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 4))
                  .value
              as TextCellValue;
      expect(trainer.value.text, 'Иванова Анна');
      final lessons =
          sheet
                  .cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: 4))
                  .value
              as IntCellValue;
      expect(lessons.value, 2);
      final revenue = sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 12, rowIndex: 4))
          .value;
      final revenueValue = switch (revenue) {
        DoubleCellValue value => value.value,
        IntCellValue value => value.value.toDouble(),
        _ => throw StateError('Ожидалось число в столбце выручки'),
      };
      expect(revenueValue, 1500);
      expect(book.sheets.keys, ['Тренеры']);
      expect(
        ExportFileFormat.xlsx.fileName(DateTime(2026, 12, 28, 9, 38, 32)),
        'Отчет Загрузка тренеров 2026-12-28 09-38-32.xlsx',
      );
    });

    test('PDF формируется с кириллическим шрифтом', () async {
      final bytes = await buildTrainerLoadPdf(_report());

      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
      expect(bytes.length, greaterThan(1000));
      expect(
        ExportFileFormat.pdf.fileName(DateTime(2026, 12, 28, 9, 38, 32)),
        'Отчет Загрузка тренеров 2026-12-28 09-38-32.pdf',
      );
    });
  });
}
