import 'dart:convert';

import 'package:excel/excel.dart';
import 'package:fitman_app/modules/reports/client_progress_export.dart';
import 'package:fitman_app/modules/reports/providers/report_providers.dart';
import 'package:fitman_app/modules/reports/screens/client_progress_report_screen.dart';
import 'package:fitman_app/modules/reports/widgets/client_search_dialog.dart';
import 'package:fitman_app/utils/center_time.dart';
import 'package:fitman_app/utils/export_file_format.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

ClientProgressReport _report({
  bool isProvisional = false,
  bool canRebuild = true,
}) {
  return ClientProgressReport(
    periodStart: '2026-12-01',
    periodEnd: '2026-12-31',
    timezone: 'Asia/Yekaterinburg',
    generatedAt: DateTime.utc(2027, 1, 1, 5),
    isProvisional: isProvisional,
    canRebuild: canRebuild,
    metrics: const ClientProgressMetrics(
      plannedLessons: 12,
      attendedLessons: 9,
      missedLessons: 3,
      attendancePercent: 75,
      activeClients: 2,
      avgLessonsPerWeekPerClient: 0.5,
      clientsWithMeasurements: 1,
      avgWeightChange: -1.5,
      avgWaistChange: -2,
      caloriesConsumed: 3900,
      caloriesBurned: 4300,
      calorieBalance: -400,
    ),
    chartData: const [
      ClientProgressChartPoint(
        month: '2026-11',
        activeClients: 1,
        plannedLessons: 6,
        attendedLessons: 3,
        attendancePercent: 50,
        caloriesConsumed: 2000,
        caloriesBurned: 2200,
        calorieBalance: -200,
      ),
      ClientProgressChartPoint(
        month: '2026-12',
        activeClients: 2,
        plannedLessons: 6,
        attendedLessons: 6,
        attendancePercent: 100,
        caloriesConsumed: 1900,
        caloriesBurned: 2100,
        calorieBalance: -200,
      ),
    ],
    clients: const [
      ClientProgressClient(
        clientId: '11111111-1111-1111-1111-111111111111',
        clientName: 'Иванов Иван',
        plannedLessons: 8,
        attendedLessons: 7,
        missedLessons: 1,
        attendancePercent: 87.5,
        weightStart: 80,
        weightEnd: 78,
        weightChange: -2,
        waistStart: 90,
        waistEnd: 86,
        waistChange: -4,
        chestStart: 100,
        chestEnd: 98,
        chestChange: -2,
        hipsStart: 100,
        hipsEnd: 99,
        hipsChange: -1,
        shouldersStart: 40,
        shouldersEnd: 39,
        shouldersChange: -1,
        caloriesConsumed: 3900,
        caloriesBurned: 4300,
        calorieBalance: -400,
      ),
      ClientProgressClient(
        clientId: '22222222-2222-2222-2222-222222222222',
        clientName: 'Петров Пётр',
        plannedLessons: 4,
        attendedLessons: 2,
        missedLessons: 2,
        attendancePercent: 50,
      ),
    ],
  );
}

Future<List<ClientProgressQuery>> _pumpScreen(
  WidgetTester tester, {
  required ClientProgressReport report,
  DateTime? initialAnchor,
  Size surfaceSize = const Size(1280, 900),
}) async {
  final queries = <ClientProgressQuery>[];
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
        clientProgressReportProvider.overrideWith((ref, query) async {
          queries.add(query);
          return report;
        }),
      ],
      child: MaterialApp(
        home: ClientProgressReportScreen(initialAnchor: initialAnchor),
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

  testWidgets('показывает KPI, график, таблицы и подпись', (tester) async {
    final queries = await _pumpScreen(
      tester,
      report: _report(),
      initialAnchor: DateTime(2026, 12),
    );

    expect(find.text('Посещаемость и прогресс'), findsOneWidget);
    expect(find.text('Декабрь 2026'), findsWidgets);
    expect(find.text('Проведено занятий'), findsOneWidget);
    expect(find.text('Посещаемость'), findsWidgets);
    expect(find.text('Занятий в неделю'), findsOneWidget);
    expect(find.text('Средний Δ веса'), findsOneWidget);
    expect(find.text('Баланс калорий'), findsOneWidget);
    expect(find.text('Калории по месяцам'), findsOneWidget);
    expect(find.text('Иванов Иван'), findsOneWidget);
    expect(find.text('Петров Пётр'), findsOneWidget);
    expect(find.text('За период'), findsNothing);
    expect(find.textContaining('Снимок построен'), findsOneWidget);
    expect(find.textContaining('Asia/Yekaterinburg'), findsNothing);
    expect(find.byTooltip('О отчёте'), findsOneWidget);
    expect(find.byTooltip('Экспорт'), findsOneWidget);
    expect(find.byTooltip('Пересчитать снимок'), findsOneWidget);
    expect(queries.first.startDate, '2026-12-01');
    expect(queries.first.endDate, '2026-12-31');
    expect(queries.first.clientId, isNull);
    expect(queries.first.trainerId, isNull);

    await tester.tap(
      find.byKey(const ValueKey('client-progress-client-filter')),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('client-search-dialog')), findsOneWidget);
    await tester.tap(find.text('Отмена'));
    await tester.pumpAndSettle();
  });

  testWidgets('квартал считается с первого месяца квартала', (tester) async {
    final queries = await _pumpScreen(
      tester,
      report: _report(),
      initialAnchor: DateTime(2026, 12),
    );

    await tester.tap(find.byKey(const ValueKey('client-progress-preset')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Квартал').last);
    await tester.pumpAndSettle();

    expect(queries.last.startDate, '2026-10-01');
    expect(queries.last.endDate, '2026-12-31');
    expect(find.text('4 квартал 2026'), findsOneWidget);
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
      find.textContaining('Проведено: 9 · Посещаемость: 75,0 %'),
      findsOneWidget,
    );
    expect(find.text('Проведено занятий'), findsNothing);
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
      find.byKey(const ValueKey('client-progress-export-pdf')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('client-progress-export-xlsx')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('client-progress-export-csv')),
      findsOneWidget,
    );
  });

  testWidgets('кнопка i открывает справку с формулами и ограничением цели', (
    tester,
  ) async {
    await _pumpScreen(
      tester,
      report: _report(),
      initialAnchor: DateTime(2026, 12),
    );

    await tester.tap(find.byTooltip('О отчёте'));
    await tester.pumpAndSettle();

    expect(
      find.text('О отчёте «Посещаемость и прогресс клиентов»'),
      findsOneWidget,
    );
    expect(
      find.textContaining('Целевой вес в базе данных не хранится'),
      findsOneWidget,
    );
    expect(find.text('Копировать'), findsOneWidget);
    expect(find.text('Закрыть'), findsOneWidget);

    await tester.tap(find.text('Закрыть'));
    await tester.pumpAndSettle();
  });

  group('Экспорт посещаемости и прогресса', () {
    test('CSV содержит сводку, месяцы, клиентов и BOM', () {
      final bytes = buildClientProgressCsvBytes(_report());
      expect(bytes.take(3), [0xEF, 0xBB, 0xBF]);
      final text = utf8.decode(bytes.sublist(3));
      final lines = text.split('\r\n');

      expect(lines.first, 'Период;2026-12-01;2026-12-31');
      expect(text, contains('Проведено занятий;9;Пропущено занятий;3'));
      expect(text, contains('Месяц;План занятий;Проведено занятий;'));
      expect(text, contains('2026-12;6;6;100,0;1900;2100;-200'));
      expect(
        text,
        contains(
          'Иванов Иван;8;7;1;87,5;80,0;78,0;-2,0;-4;-2;-1;-1;3900;4300;-400',
        ),
      );
    });

    test('XLSX открывается и содержит лист «Прогресс»', () {
      final book = Excel.decodeBytes(
        buildClientProgressXlsx(
          _report(),
          clientName: 'Иванов Иван',
          trainerName: 'Петров Пётр',
        ),
      );
      final sheet = book['Прогресс'];

      final title =
          sheet
                  .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 0))
                  .value
              as TextCellValue;
      expect(title.value.text, 'Посещаемость и прогресс клиентов');
      expect(book.sheets.keys, ['Прогресс']);
      final filters =
          sheet
                  .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 2))
                  .value
              as TextCellValue;
      expect(
        filters.value.text,
        'Фильтры: клиент — Иванов Иван; тренер — Петров Пётр',
      );

      int findSectionRow(String text) {
        for (var row = 0; row < 80; row++) {
          final value = sheet
              .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row))
              .value;
          if (value is TextCellValue && value.value.text == text) return row;
        }
        return -1;
      }

      final clientsRow = findSectionRow('По клиентам');
      final graphRow = findSectionRow('График калорий по месяцам');
      expect(clientsRow, greaterThan(0));
      expect(graphRow, greaterThan(clientsRow));
    });

    test('PDF формируется, имя файла содержит период и время', () async {
      final bytes = await buildClientProgressPdf(
        _report(),
        clientName: 'Иванов Иван',
        trainerName: 'Петров Пётр',
      );
      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
      expect(bytes.length, greaterThan(1000));
      expect(
        clientProgressExportFileName(
          ExportFileFormat.pdf,
          DateTime(2026, 12, 28, 10, 30, 0),
        ),
        'Отчет Посещаемость и прогресс клиентов 2026-12-28 10-30-00.pdf',
      );
    });
  });

  testWidgets('попап клиента ищет по ФИО, телефону и email', (tester) async {
    final clients = [
      User(
        id: '11111111-1111-1111-1111-111111111111',
        passwordHash: '',
        firstName: 'Иван',
        lastName: 'Иванов',
        phone: '+79990001122',
        email: 'ivan@example.com',
        roles: const [],
        createdAt: DateTime.utc(2026),
        updatedAt: DateTime.utc(2026),
      ),
      User(
        id: '22222222-2222-2222-2222-222222222222',
        passwordHash: '',
        firstName: 'Пётр',
        lastName: 'Петров',
        phone: '+79990003344',
        email: 'petr@example.com',
        roles: const [],
        createdAt: DateTime.utc(2026),
        updatedAt: DateTime.utc(2026),
      ),
    ];
    String? picked = 'not-selected';
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () async {
                picked = await showDialog<String>(
                  context: context,
                  builder: (_) => ClientSearchDialog(
                    clients: clients,
                    selectedClientId: null,
                  ),
                );
              },
              child: const Text('Открыть'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Открыть'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('client-search-dialog')), findsOneWidget);
    expect(find.text('Все клиенты'), findsOneWidget);
    expect(find.text('Иванов Иван'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('client-search-field')),
      'петров',
    );
    await tester.pumpAndSettle();
    expect(find.text('Петров Пётр'), findsOneWidget);
    expect(find.text('Иванов Иван'), findsNothing);

    await tester.enterText(
      find.byKey(const ValueKey('client-search-field')),
      '+79990001122',
    );
    await tester.pumpAndSettle();
    expect(find.text('Иванов Иван'), findsOneWidget);
    expect(find.text('Петров Пётр'), findsNothing);

    await tester.enterText(
      find.byKey(const ValueKey('client-search-field')),
      'petr@example.com',
    );
    await tester.pumpAndSettle();
    expect(find.text('Петров Пётр'), findsOneWidget);

    await tester.tap(find.text('Петров Пётр'));
    await tester.pumpAndSettle();
    expect(picked, '22222222-2222-2222-2222-222222222222');
  });

  testWidgets('попап клиента возвращает «Все клиенты» и отмену', (
    tester,
  ) async {
    final clients = [
      User(
        id: '11111111-1111-1111-1111-111111111111',
        passwordHash: '',
        firstName: 'Иван',
        lastName: 'Иванов',
        roles: const [],
        createdAt: DateTime.utc(2026),
        updatedAt: DateTime.utc(2026),
      ),
    ];
    String? picked = 'not-selected';
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () async {
                picked = await showDialog<String>(
                  context: context,
                  builder: (_) => ClientSearchDialog(
                    clients: clients,
                    selectedClientId: '11111111-1111-1111-1111-111111111111',
                  ),
                );
              },
              child: const Text('Открыть'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Открыть'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('client-search-all')));
    await tester.pumpAndSettle();
    expect(picked, '');

    await tester.tap(find.text('Открыть'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Отмена'));
    await tester.pumpAndSettle();
    expect(picked, isNull);
  });
}
