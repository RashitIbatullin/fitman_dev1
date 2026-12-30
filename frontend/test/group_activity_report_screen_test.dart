import 'dart:convert';

import 'package:excel/excel.dart';
import 'package:fitman_app/modules/reports/group_activity_export.dart';
import 'package:fitman_app/modules/reports/providers/report_providers.dart';
import 'package:fitman_app/modules/reports/screens/group_activity_report_screen.dart';
import 'package:fitman_app/utils/center_time.dart';
import 'package:fitman_app/utils/export_file_format.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

GroupActivityReport _report() {
  return GroupActivityReport(
    periodStart: '2026-12-01',
    periodEnd: '2026-12-31',
    timezone: 'Asia/Yekaterinburg',
    generatedAt: DateTime.utc(2027, 1, 1, 5),
    canRebuild: true,
    metrics: const GroupActivityMetrics(
      totalGroups: 2,
      totalMembers: 25,
      totalSeats: 30,
      averageFillPercent: 83.3333,
      totalLessons: 5,
      completedLessons: 2,
      attendedCount: 20,
      attendancePercent: 33.3333,
    ),
    groups: const [
      GroupActivityRow(
        groupId: '11111111-1111-1111-1111-111111111111',
        groupName: 'K-pop фитнес',
        maxParticipants: 10,
        membersCount: 10,
        joinedCount: 10,
        leftCount: 0,
        lessonCount: 4,
        completedLessons: 2,
        attendedCount: 20,
        fillPercent: 100,
        attendancePercent: 100,
      ),
      GroupActivityRow(
        groupId: '22222222-2222-2222-2222-222222222222',
        groupName: 'Бокс для начинающих',
        maxParticipants: 20,
        membersCount: 15,
        joinedCount: 15,
        leftCount: 0,
        lessonCount: 1,
        completedLessons: 0,
        attendedCount: 0,
        fillPercent: 75,
        attendancePercent: 0,
      ),
    ],
  );
}

Future<List<GroupActivityQuery>> _pumpScreen(
  WidgetTester tester, {
  DateTime? anchor,
  Size size = const Size(1280, 900),
}) async {
  final queries = <GroupActivityQuery>[];
  await tester.binding.setSurfaceSize(size);
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() => tester.binding.setSurfaceSize(null));
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        groupActivityReportProvider.overrideWith((ref, query) async {
          queries.add(query);
          return _report();
        }),
      ],
      child: MaterialApp(
        home: GroupActivityReportScreen(initialAnchor: anchor),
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

  testWidgets('показывает группы, заполненность и посещения', (tester) async {
    final queries = await _pumpScreen(tester, anchor: DateTime(2026, 12));

    expect(find.text('Группы: состав и посещаемость'), findsOneWidget);
    expect(find.text('Декабрь 2026'), findsWidgets);
    expect(find.text('Групп'), findsOneWidget);
    expect(find.text('Участников'), findsOneWidget);
    expect(find.text('Средняя заполненность'), findsOneWidget);
    expect(find.text('Проведено занятий'), findsOneWidget);
    expect(find.text('Посещений'), findsWidgets);
    expect(find.text('K-pop фитнес'), findsOneWidget);
    expect(find.text('Бокс для начинающих'), findsOneWidget);
    expect(find.textContaining('Снимок построен'), findsOneWidget);
    expect(queries.first.startDate, '2026-12-01');
    expect(queries.first.endDate, '2026-12-31');
  });

  testWidgets('квартал считается с первого месяца квартала', (tester) async {
    final queries = await _pumpScreen(tester, anchor: DateTime(2026, 12));
    await tester.tap(find.byKey(const ValueKey('group-activity-preset')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Квартал').last);
    await tester.pumpAndSettle();

    expect(queries.last.startDate, '2026-10-01');
    expect(queries.last.endDate, '2026-12-31');
  });

  testWidgets('смартфон: KPI одной строкой', (tester) async {
    await _pumpScreen(
      tester,
      anchor: DateTime(2026, 12),
      size: const Size(390, 800),
    );

    expect(
      find.textContaining('Групп: 2 · Участников: 25 · Заполненность: 83,3 %'),
      findsOneWidget,
    );
    expect(find.text('Средняя заполненность'), findsNothing);
  });

  testWidgets('кнопка i открывает справку', (tester) async {
    await _pumpScreen(tester, anchor: DateTime(2026, 12));
    await tester.tap(find.byTooltip('О отчёте'));
    await tester.pumpAndSettle();

    expect(
      find.text('О отчёте «Группы: состав и посещаемость»'),
      findsOneWidget,
    );
    expect(
      find.textContaining('Вместимость групп берётся текущая'),
      findsOneWidget,
    );
    await tester.tap(find.text('Закрыть'));
    await tester.pumpAndSettle();
  });

  group('Экспорт групп', () {
    test('CSV содержит группы и показатели', () {
      final bytes = buildGroupActivityCsvBytes(_report());
      expect(bytes.take(3), [0xEF, 0xBB, 0xBF]);
      final text = utf8.decode(bytes.sublist(3));
      expect(text, contains('Период;2026-12-01;2026-12-31'));
      expect(text, contains('Групп;2;Участников;25;Мест;30'));
      expect(text, contains('K-pop фитнес;10;10;100,0;4;2;20;100,0;10;0'));
      expect(text, contains('Бокс для начинающих;15;20;75,0;1;0;0;0,0;15;0'));
    });

    test('XLSX открывается и содержит лист «Группы»', () {
      final book = Excel.decodeBytes(buildGroupActivityXlsx(_report()));
      final sheet = book['Группы'];
      String textAt(int row, int column) {
        final value = sheet
            .cell(
              CellIndex.indexByColumnRow(columnIndex: column, rowIndex: row),
            )
            .value;
        if (value is TextCellValue) return value.value.text ?? '';
        return value?.toString() ?? '';
      }

      expect(textAt(0, 0), 'Группы: состав и посещаемость');
      expect(textAt(4, 0), 'Группа');
      expect(textAt(5, 0), 'K-pop фитнес');
      expect(book.sheets.keys, ['Группы']);
    });

    test('PDF формируется, имя файла содержит период и время', () async {
      final bytes = await buildGroupActivityPdf(_report());
      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
      expect(bytes.length, greaterThan(1000));
      expect(
        groupActivityExportFileName(
          ExportFileFormat.pdf,
          DateTime(2026, 12, 29, 10, 30, 0),
        ),
        'Отчет Группы состав и посещаемость 2026-12-29 10-30-00.pdf',
      );
    });
  });
}
