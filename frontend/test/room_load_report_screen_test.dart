import 'dart:convert';

import 'package:excel/excel.dart';
import 'package:fitman_app/modules/reports/providers/report_providers.dart';
import 'package:fitman_app/modules/reports/room_load_export.dart';
import 'package:fitman_app/modules/reports/screens/room_load_report_screen.dart';
import 'package:fitman_app/modules/reports/widgets/room_load_pie_chart.dart';
import 'package:fitman_app/utils/center_time.dart';
import 'package:fitman_app/utils/export_file_format.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

RoomLoadReport _report({bool isProvisional = false}) {
  return RoomLoadReport(
    periodStart: '2026-12-01',
    periodEnd: '2026-12-31',
    timezone: 'Asia/Yekaterinburg',
    generatedAt: DateTime.utc(2027, 1, 1, 5),
    isProvisional: isProvisional,
    canRebuild: true,
    metrics: const RoomLoadMetrics(
      totalLessons: 21,
      totalMinutes: 1350,
      totalParticipants: 176,
      averageOccupancyPercent: 25.5072,
      roomsUsed: 4,
      roomsTotal: 5,
    ),
    rooms: const [
      RoomLoadRoom(
        roomId: '11111111-1111-1111-1111-111111111111',
        roomName: 'Зал групповых программ',
        capacity: 40,
        lessonCount: 10,
        lessonMinutes: 600,
        participants: 101,
        occupancyPercent: 25.25,
        sharePercent: 44.4444,
      ),
      RoomLoadRoom(
        roomId: '22222222-2222-2222-2222-222222222222',
        roomName: 'Силовой зал',
        capacity: 30,
        lessonCount: 7,
        lessonMinutes: 510,
        participants: 49,
        occupancyPercent: 23.3333,
        sharePercent: 37.7778,
      ),
      RoomLoadRoom(
        roomId: '33333333-3333-3333-3333-333333333333',
        roomName: 'Студия йоги',
        capacity: 15,
        lessonCount: 2,
        lessonMinutes: 120,
        participants: 24,
        occupancyPercent: 80,
        sharePercent: 8.8889,
      ),
      RoomLoadRoom(
        roomId: '44444444-4444-4444-4444-444444444444',
        roomName: 'Бассейн 25м',
        capacity: 20,
        lessonCount: 0,
        lessonMinutes: 0,
        participants: 0,
        occupancyPercent: 0,
        sharePercent: 0,
      ),
    ],
  );
}

Future<List<RoomLoadQuery>> _pumpScreen(
  WidgetTester tester, {
  RoomLoadReport? report,
  DateTime? initialAnchor,
  Size surfaceSize = const Size(1280, 900),
}) async {
  final queries = <RoomLoadQuery>[];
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
        roomLoadReportProvider.overrideWith((ref, query) async {
          queries.add(query);
          return report ?? _report();
        }),
      ],
      child: MaterialApp(
        home: RoomLoadReportScreen(initialAnchor: initialAnchor),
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

  testWidgets('показывает KPI, таблицу залов и подпись', (tester) async {
    final queries = await _pumpScreen(
      tester,
      initialAnchor: DateTime(2026, 12),
    );

    expect(find.text('Загрузка залов'), findsOneWidget);
    expect(find.text('Декабрь 2026'), findsWidgets);
    expect(find.text('Занято часов'), findsOneWidget);
    expect(find.text('Занятий'), findsWidgets);
    expect(find.text('Средняя заполняемость'), findsOneWidget);
    expect(find.text('Участников'), findsOneWidget);
    expect(find.text('Залов задействовано'), findsOneWidget);
    expect(find.text('Заполняемость по залам'), findsOneWidget);
    expect(find.text('Доля часов по залам'), findsOneWidget);
    expect(find.byType(RoomLoadPieChart), findsNWidgets(2));
    expect(find.text('Зал групповых программ'), findsWidgets);
    expect(find.text('Силовой зал'), findsWidgets);
    expect(find.text('Студия йоги'), findsWidgets);
    expect(find.text('Бассейн 25м'), findsOneWidget);
    expect(find.textContaining('Снимок построен'), findsOneWidget);
    expect(find.textContaining('Asia/Yekaterinburg'), findsNothing);
    expect(queries.first.startDate, '2026-12-01');
    expect(queries.first.endDate, '2026-12-31');
    expect(queries.first.roomId, isNull);
  });

  testWidgets('квартал считается с первого месяца квартала', (tester) async {
    final queries = await _pumpScreen(
      tester,
      initialAnchor: DateTime(2026, 12),
    );

    await tester.tap(find.byKey(const ValueKey('room-load-preset')));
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
      find.textContaining('Часов: 22,5 · Занятий: 21 · Заполняемость: 25,5 %'),
      findsOneWidget,
    );
    expect(find.text('Занято часов'), findsNothing);
    expect(find.byTooltip('О отчёте'), findsOneWidget);
    expect(find.byTooltip('Экспорт'), findsOneWidget);
  });

  testWidgets('меню экспорта содержит PDF, XLSX и CSV', (tester) async {
    await _pumpScreen(tester, initialAnchor: DateTime(2026, 12));

    await tester.tap(find.byTooltip('Экспорт'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('room-load-export-pdf')), findsOneWidget);
    expect(find.byKey(const ValueKey('room-load-export-xlsx')), findsOneWidget);
    expect(find.byKey(const ValueKey('room-load-export-csv')), findsOneWidget);
  });

  testWidgets('кнопка i открывает справку', (tester) async {
    await _pumpScreen(tester, initialAnchor: DateTime(2026, 12));

    await tester.tap(find.byTooltip('О отчёте'));
    await tester.pumpAndSettle();

    expect(find.text('О отчёте «Загрузка залов»'), findsOneWidget);
    expect(find.textContaining('Предназначено для занятий'), findsOneWidget);
    expect(find.text('Копировать'), findsOneWidget);
    await tester.tap(find.text('Закрыть'));
    await tester.pumpAndSettle();
  });

  group('Экспорт загрузки залов', () {
    test('CSV содержит сводку и строки залов', () {
      final bytes = buildRoomLoadCsvBytes(_report());
      expect(bytes.take(3), [0xEF, 0xBB, 0xBF]);
      final text = utf8.decode(bytes.sublist(3));
      expect(text, contains('Период;2026-12-01;2026-12-31'));
      expect(text, contains('Занято часов;22,5;Занятий;21;Участников;176'));
      expect(text, contains('Средняя заполняемость, %;25,5'));
      expect(text, contains('Зал;Вместимость;Занятий;Часов;Участников'));
      expect(text, contains('Зал групповых программ;40;10;10,0;101;25,3;44,4'));
      expect(text, contains('Бассейн 25м;20;0;0,0;0;0,0;0,0'));
    });

    test('XLSX открывается, фильтр в шапке, таблица залов', () {
      final book = Excel.decodeBytes(
        buildRoomLoadXlsx(_report(), roomName: 'Силовой зал'),
      );
      final sheet = book['Загрузка залов'];
      String textAt(int row, int column) {
        final value = sheet
            .cell(
              CellIndex.indexByColumnRow(columnIndex: column, rowIndex: row),
            )
            .value;
        if (value is TextCellValue) return value.value.text ?? '';
        return value?.toString() ?? '';
      }

      expect(textAt(0, 0), 'Загрузка залов');
      expect(textAt(1, 0), 'Период: 2026-12-01 — 2026-12-31');
      expect(textAt(2, 0), 'Фильтр: зал — Силовой зал');
      expect(textAt(5, 0), 'По залам');
      expect(textAt(6, 0), 'Зал');
      expect(textAt(7, 0), 'Зал групповых программ');
      expect(book.sheets.keys, ['Загрузка залов']);
    });

    test('PDF формируется, имя файла содержит период и время', () async {
      final bytes = await buildRoomLoadPdf(_report(), roomName: 'Студия йоги');
      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
      expect(bytes.length, greaterThan(1000));
      expect(
        roomLoadExportFileName(
          ExportFileFormat.pdf,
          DateTime(2026, 12, 29, 10, 30, 0),
        ),
        'Отчет Загрузка залов 2026-12-29 10-30-00.pdf',
      );
    });
  });
}
