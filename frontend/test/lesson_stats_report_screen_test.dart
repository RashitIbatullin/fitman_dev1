import 'dart:convert';

import 'package:excel/excel.dart';
import 'package:fitman_app/modules/reports/lesson_stats_export.dart';
import 'package:fitman_app/modules/reports/providers/report_providers.dart';
import 'package:fitman_app/modules/reports/screens/lesson_stats_report_screen.dart';
import 'package:fitman_app/utils/center_time.dart';
import 'package:fitman_app/utils/export_file_format.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

LessonStatsReport _report({bool isProvisional = false}) {
  final heatmap = <LessonStatsHeatCell>[
    for (var weekday = 1; weekday <= 7; weekday++)
      for (var slot = 0; slot < 4; slot++)
        LessonStatsHeatCell(
          weekday: weekday,
          timeSlot: slot,
          lessons: (weekday == 1 && slot == 0)
              ? 2
              : (weekday == 6 && slot == 1)
              ? 5
              : 0,
        ),
  ];
  return LessonStatsReport(
    periodStart: '2026-12-01',
    periodEnd: '2026-12-31',
    timezone: 'Asia/Yekaterinburg',
    generatedAt: DateTime.utc(2027, 1, 1, 5),
    isProvisional: isProvisional,
    canRebuild: true,
    metrics: const LessonStatsMetrics(
      totalLessons: 38,
      canceledLessons: 17,
      rescheduledLessons: 0,
      canceledOrRescheduledLessons: 17,
      canceledOrRescheduledPercent: 44.7368,
      completedGroupLessons: 2,
      groupParticipants: 20,
      averageGroupParticipants: 10,
    ),
    formatDistribution: const [
      LessonStatsBreakdown(
        key: 'format:1',
        label: 'Индивидуальные',
        count: 13,
        sharePercent: 34.2105,
      ),
      LessonStatsBreakdown(
        key: 'format:2',
        label: 'Мини-группы',
        count: 6,
        sharePercent: 15.7895,
      ),
      LessonStatsBreakdown(
        key: 'format:3',
        label: 'Групповые',
        count: 19,
        sharePercent: 50,
      ),
    ],
    goalDistribution: const [
      LessonStatsBreakdown(
        key: 'goal:Без цели',
        label: 'Без цели',
        count: 15,
        sharePercent: 39.4737,
      ),
      LessonStatsBreakdown(
        key: 'goal:Снижение веса',
        label: 'Снижение веса и оздоровление',
        count: 6,
        sharePercent: 15.7895,
      ),
    ],
    heatmap: heatmap,
  );
}

Future<List<LessonStatsQuery>> _pumpScreen(
  WidgetTester tester, {
  LessonStatsReport? report,
  DateTime? initialAnchor,
  Size surfaceSize = const Size(1280, 900),
}) async {
  final queries = <LessonStatsQuery>[];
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
        lessonStatsReportProvider.overrideWith((ref, query) async {
          queries.add(query);
          return report ?? _report();
        }),
      ],
      child: MaterialApp(
        home: LessonStatsReportScreen(initialAnchor: initialAnchor),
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

  testWidgets('показывает KPI, распределения и тепловую карту', (tester) async {
    final queries = await _pumpScreen(
      tester,
      initialAnchor: DateTime(2026, 12),
    );

    expect(find.text('Статистика занятий'), findsOneWidget);
    expect(find.text('Декабрь 2026'), findsWidgets);
    expect(find.text('Занятий за период'), findsOneWidget);
    expect(find.text('Отмены и переносы'), findsOneWidget);
    expect(find.text('Среднее участников'), findsOneWidget);
    expect(find.text('По типам занятий'), findsOneWidget);
    expect(find.text('Индивидуальные'), findsWidgets);
    expect(find.text('Мини-группы'), findsWidgets);
    expect(find.text('Групповые'), findsWidgets);
    expect(find.text('По направлениям'), findsOneWidget);
    expect(find.text('Без цели'), findsOneWidget);
    expect(find.text('Снижение веса и оздоровление'), findsOneWidget);
    expect(find.text('Загрузка по дням и времени'), findsOneWidget);
    expect(find.text('Понедельник'), findsOneWidget);
    expect(find.text('Суббота'), findsOneWidget);
    expect(find.text('Воскресенье'), findsOneWidget);
    expect(find.textContaining('Снимок построен'), findsOneWidget);
    expect(find.textContaining('Asia/Yekaterinburg'), findsNothing);
    expect(queries.first.startDate, '2026-12-01');
    expect(queries.first.endDate, '2026-12-31');
    expect(queries.first.format, isNull);
    expect(queries.first.roomId, isNull);
  });

  testWidgets('фильтр типа занятия меняет запрос', (tester) async {
    final queries = await _pumpScreen(
      tester,
      initialAnchor: DateTime(2026, 12),
    );

    await tester.tap(find.byKey(const ValueKey('lesson-stats-format-filter')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Групповые').last);
    await tester.pumpAndSettle();

    expect(queries.last.format, 3);
    expect(queries.last.startDate, '2026-12-01');
  });

  testWidgets('квартал считается с первого месяца квартала', (tester) async {
    final queries = await _pumpScreen(
      tester,
      initialAnchor: DateTime(2026, 12),
    );

    await tester.tap(find.byKey(const ValueKey('lesson-stats-preset')));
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
      find.textContaining('Занятий: 38 · Отмены/переносы: 44,7 %'),
      findsOneWidget,
    );
    expect(find.text('Занятий за период'), findsNothing);
    expect(find.byTooltip('О отчёте'), findsOneWidget);
    expect(find.byTooltip('Экспорт'), findsOneWidget);
  });

  testWidgets('меню экспорта содержит PDF, XLSX и CSV', (tester) async {
    await _pumpScreen(tester, initialAnchor: DateTime(2026, 12));

    await tester.tap(find.byTooltip('Экспорт'));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('lesson-stats-export-pdf')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('lesson-stats-export-xlsx')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('lesson-stats-export-csv')),
      findsOneWidget,
    );
  });

  testWidgets('кнопка i открывает справку с формулами', (tester) async {
    await _pumpScreen(tester, initialAnchor: DateTime(2026, 12));

    await tester.tap(find.byTooltip('О отчёте'));
    await tester.pumpAndSettle();

    expect(find.text('О отчёте «Статистика занятий»'), findsOneWidget);
    expect(
      find.textContaining('Восстановленное занятие отменённым не считается'),
      findsOneWidget,
    );
    expect(find.text('Копировать'), findsOneWidget);
    await tester.tap(find.text('Закрыть'));
    await tester.pumpAndSettle();
  });

  group('Экспорт статистики занятий', () {
    test('CSV содержит сводку, типы, направления и тепловую карту', () {
      final bytes = buildLessonStatsCsvBytes(_report());
      expect(bytes.take(3), [0xEF, 0xBB, 0xBF]);
      final text = utf8.decode(bytes.sublist(3));
      expect(text, contains('Период;2026-12-01;2026-12-31'));
      expect(text, contains('Всего занятий;38;Отменено;17'));
      expect(text, contains('Тип занятия;Количество;Доля, %'));
      expect(text, contains('Индивидуальные;13;34,2'));
      expect(text, contains('Направление;Количество;Доля, %'));
      expect(text, contains('День недели;Утро 06–12;День 12–17'));
      expect(text, contains('Понедельник;2;0;0;0'));
      expect(text, contains('Суббота;0;5;0;0'));
    });

    test('XLSX открывается, фильтры в шапке, тепловая карта внизу', () {
      final book = Excel.decodeBytes(
        buildLessonStatsXlsx(
          _report(),
          formatLabel: 'Групповые',
          roomName: 'Силовой зал',
        ),
      );
      final sheet = book['Занятия'];
      String textAt(int row, int column) {
        final value = sheet
            .cell(
              CellIndex.indexByColumnRow(columnIndex: column, rowIndex: row),
            )
            .value;
        if (value is TextCellValue) return value.value.text ?? '';
        return value?.toString() ?? '';
      }

      expect(textAt(0, 0), 'Статистика занятий');
      expect(textAt(2, 0), 'Фильтры: тип — Групповые; зал — Силовой зал');
      int findRow(String text) {
        for (var row = 0; row < 80; row++) {
          if (textAt(row, 0) == text) return row;
        }
        return -1;
      }

      expect(findRow('По направлениям'), greaterThan(0));
      final heatRow = findRow('Загрузка по дням недели и времени суток');
      expect(heatRow, greaterThan(findRow('По направлениям')));
      expect(textAt(heatRow + 1, 1), 'Утро 06–12');
    });

    test('PDF формируется, имя файла содержит период и время', () async {
      final bytes = await buildLessonStatsPdf(
        _report(),
        formatLabel: 'Индивидуальные',
        roomName: 'Кардио-зал',
      );
      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
      expect(bytes.length, greaterThan(1000));
      expect(
        lessonStatsExportFileName(
          ExportFileFormat.pdf,
          DateTime(2026, 12, 28, 10, 30, 0),
        ),
        'Отчет Статистика занятий 2026-12-28 10-30-00.pdf',
      );
    });
  });

  test('в фильтре зала только активные помещения с учётом загрузки', () {
    final rooms = [
      const Room(
        id: 'room-1',
        name: 'Кардио-зал',
        type: RoomType.cardioZone,
        buildingId: 'building-1',
      ),
      const Room(
        id: 'room-2',
        name: 'Ресепшен',
        type: RoomType.reception,
        buildingId: 'building-1',
        isLoadTracked: false,
      ),
      const Room(
        id: 'room-3',
        name: 'Архивный зал',
        type: RoomType.groupHall,
        buildingId: 'building-1',
        isActive: false,
      ),
    ];

    expect(roomsForLessonStatsFilter(rooms).map((room) => room.id).toList(), [
      'room-1',
    ]);
  });
}
