import 'dart:convert';

import 'package:excel/excel.dart';
import 'package:fitman_app/modules/timesheets/providers/timesheet_providers.dart';
import 'package:fitman_app/modules/timesheets/screens/timesheet_screen.dart';
import 'package:fitman_app/modules/timesheets/timesheet_csv.dart';
import 'package:fitman_app/modules/timesheets/timesheet_export.dart';
import 'package:fitman_app/modules/users/providers/auth_provider.dart';
import 'package:fitman_app/utils/export_file_format.dart';
import 'package:fitman_app/utils/center_time.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

class _TestAuthNotifier extends AuthNotifier {
  // ignore: use_super_parameters
  _TestAuthNotifier(Ref ref) : super(ref, loadStoredUser: false);

  void signIn(User user) {
    state = AsyncValue.data(
      AuthState(user: user, selectedRole: user.roles.first),
    );
  }
}

User _admin() {
  final now = DateTime.utc(2026, 12, 27);
  return User(
    id: 'admin-1',
    passwordHash: '',
    firstName: 'Администратор',
    lastName: 'Тестов',
    roles: [Role(id: 'role-admin', name: 'admin', title: 'Администратор')],
    createdAt: now,
    updatedAt: now,
  );
}

TimesheetData _groupData() {
  return const TimesheetData(
    mode: 'group',
    from: '2026-12-01',
    to: '2026-12-27',
    grid: 'day',
    timezone: 'Asia/Yekaterinburg',
    columns: [
      TimesheetColumn(
        key: '2026-12-25',
        label: '25 дек',
        startDate: '2026-12-25',
        endDate: '2026-12-25',
      ),
    ],
    rows: [
      TimesheetRow(
        id: 'trainer-1',
        title: 'Тренеров Тренер',
        subtitle: 'Тренер',
        totalMinutes: 60,
        lessonCount: 1,
        cells: {'2026-12-25': 60},
      ),
    ],
    totalMinutes: 60,
    totalLessons: 1,
    columnTotals: {'2026-12-25': 60},
    employees: [
      TimesheetEmployee(
        id: 'trainer-1',
        title: 'Тренеров Тренер',
        subtitle: 'Тренер',
      ),
    ],
  );
}

TimesheetData _singleData() {
  return const TimesheetData(
    mode: 'single',
    from: '2026-12-01',
    to: '2026-12-27',
    grid: 'day',
    timezone: 'Asia/Yekaterinburg',
    columns: [
      TimesheetColumn(
        key: '2026-12-25',
        label: '25 дек',
        startDate: '2026-12-25',
        endDate: '2026-12-25',
      ),
    ],
    rows: [
      TimesheetRow(
        id: 'client-1',
        title: 'Алексеева Элина',
        subtitle: '+79000000098',
        totalMinutes: 60,
        lessonCount: 1,
        cells: {'2026-12-25': 60},
        lessons: [
          TimesheetLesson(
            id: 'lesson-1',
            title: 'K-pop фитнес',
            startAt: '2026-12-25T13:00:00Z',
            endAt: '2026-12-25T14:00:00Z',
            minutes: 60,
          ),
        ],
      ),
    ],
    totalMinutes: 60,
    totalLessons: 1,
    columnTotals: {'2026-12-25': 60},
    employees: [
      TimesheetEmployee(
        id: 'trainer-1',
        title: 'Тренеров Тренер',
        subtitle: 'Тренер',
      ),
    ],
    employee: TimesheetEmployee(
      id: 'trainer-1',
      title: 'Тренеров Тренер',
      subtitle: 'Тренер',
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    CenterTime.configure('Asia/Yekaterinburg');
    await initializeDateFormatting('ru');
  });

  testWidgets('табель: группа, переход к сотруднику и занятия клиента', (
    tester,
  ) async {
    final queries = <TimesheetQuery>[];
    await tester.binding.setSurfaceSize(const Size(900, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith((ref) {
            final notifier = _TestAuthNotifier(ref);
            notifier.signIn(_admin());
            return notifier;
          }),
          timesheetProvider.overrideWith((ref, query) async {
            queries.add(query);
            return query.employeeId == null ? _groupData() : _singleData();
          }),
        ],
        child: const MaterialApp(home: TimesheetScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Табели'), findsOneWidget);
    expect(find.text('Тренеров Тренер'), findsOneWidget);
    expect(find.text('Всего'), findsOneWidget);
    expect(find.text('Архивные'), findsOneWidget);
    expect(find.byTooltip('Обновить'), findsOneWidget);
    expect(find.text('Часов'), findsOneWidget);
    expect(find.text('Занятий'), findsOneWidget);
    expect(find.text('Сотрудников'), findsOneWidget);
    expect(find.text('Среднее занятие'), findsNothing);
    expect(
      tester.getTopLeft(find.text('Часов')).dy,
      tester.getTopLeft(find.text('Занятий')).dy,
    );
    expect(
      tester.getTopLeft(find.text('Часов')).dy,
      tester.getTopLeft(find.text('Сотрудников')).dy,
    );
    expect(find.byType(Scrollbar), findsAtLeastNWidgets(1));

    await tester.tap(find.text('Тренеров Тренер'));
    await tester.pumpAndSettle();

    expect(find.text('Табель: Тренеров Тренер'), findsOneWidget);
    expect(find.text('Алексеева Элина'), findsOneWidget);
    expect(find.text('Клиентов'), findsOneWidget);
    expect(queries.last.employeeId, 'trainer-1');

    await tester.tap(find.text('Алексеева Элина'));
    await tester.pumpAndSettle();

    expect(find.text('K-pop фитнес'), findsOneWidget);
    expect(find.text('Закрыть'), findsOneWidget);
  });

  testWidgets('следующий месяц показывает полный календарный месяц', (
    tester,
  ) async {
    final queries = <TimesheetQuery>[];
    await tester.binding.setSurfaceSize(const Size(900, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith((ref) {
            final notifier = _TestAuthNotifier(ref);
            notifier.signIn(_admin());
            return notifier;
          }),
          timesheetProvider.overrideWith((ref, query) async {
            queries.add(query);
            return _groupData();
          }),
        ],
        child: const MaterialApp(home: TimesheetScreen()),
      ),
    );
    await tester.pumpAndSettle();

    final now = CenterTime.now();
    final today = DateTime(now.year, now.month, now.day);
    String iso(DateTime date) =>
        '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
    final monday = today.subtract(Duration(days: today.weekday - 1));
    expect(queries.last.from, iso(monday));
    expect(queries.last.to, iso(monday.add(const Duration(days: 6))));

    await tester.tap(find.byTooltip('Следующий период'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('timesheet-preset-week')), findsOneWidget);
    expect(queries.last.from, iso(monday.add(const Duration(days: 7))));
    expect(queries.last.to, iso(monday.add(const Duration(days: 13))));

    await tester.tap(find.byKey(const ValueKey('timesheet-preset-week')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Месяц').last);
    await tester.pumpAndSettle();
    expect(queries.last.grid, 'day');

    await tester.tap(find.byTooltip('Следующий период'));
    await tester.pumpAndSettle();

    final targetMonth = DateTime(now.year, now.month + 1, 1);
    final lastDay = DateTime(targetMonth.year, targetMonth.month + 1, 0);
    expect(queries.last.from, iso(targetMonth));
    expect(queries.last.to, iso(lastDay));

    await tester.tap(find.byTooltip('Предыдущий период'));
    await tester.pumpAndSettle();

    final currentMonth = DateTime(now.year, now.month, 1);
    expect(queries.last.from, iso(currentMonth));
    expect(queries.last.to, iso(today));

    await tester.tap(find.byTooltip('Предыдущий период'));
    await tester.pumpAndSettle();

    final previousMonth = DateTime(now.year, now.month - 1, 1);
    final previousLastDay = DateTime(now.year, now.month, 0);
    expect(queries.last.from, iso(previousMonth));
    expect(queries.last.to, iso(previousLastDay));
  });

  testWidgets('назад из личного табеля возвращает к общему списку', (
    tester,
  ) async {
    final queries = <TimesheetQuery>[];
    await tester.binding.setSurfaceSize(const Size(900, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith((ref) {
            final notifier = _TestAuthNotifier(ref);
            notifier.signIn(_admin());
            return notifier;
          }),
          timesheetProvider.overrideWith((ref, query) async {
            queries.add(query);
            return query.employeeId == null ? _groupData() : _singleData();
          }),
        ],
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const TimesheetScreen(),
                    ),
                  ),
                  child: const Text('Открыть табель'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Открыть табель'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Тренеров Тренер'));
    await tester.pumpAndSettle();
    expect(find.text('Табель: Тренеров Тренер'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Табели'), findsOneWidget);
    expect(queries.last.employeeId, isNull);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Открыть табель'), findsOneWidget);
  });

  testWidgets('смартфон: компактная шапка без Архивных и Обновить', (
    tester,
  ) async {
    final queries = <TimesheetQuery>[];
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith((ref) {
            final notifier = _TestAuthNotifier(ref);
            notifier.signIn(_admin());
            return notifier;
          }),
          timesheetProvider.overrideWith((ref, query) async {
            queries.add(query);
            return _groupData();
          }),
        ],
        child: const MaterialApp(home: TimesheetScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byTooltip('Фильтры'), findsOneWidget);
    expect(find.byTooltip('Экспорт'), findsOneWidget);
    expect(find.byTooltip('Обновить'), findsNothing);
    expect(find.text('Архивные'), findsNothing);
    expect(find.textContaining('Часов:'), findsOneWidget);
    expect(
      tester.widget<Text>(find.textContaining('Часов:')).style?.fontWeight,
      FontWeight.w700,
    );
    expect(find.byKey(const ValueKey('timesheet-grid-day')), findsNothing);

    await tester.tap(find.byTooltip('Экспорт'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('timesheet-export-pdf')), findsOneWidget);
    expect(find.byKey(const ValueKey('timesheet-export-xlsx')), findsOneWidget);
    expect(find.byKey(const ValueKey('timesheet-export-csv')), findsOneWidget);
    expect(find.text('PDF'), findsWidgets);
    expect(find.text('XLSX'), findsWidgets);
    expect(find.text('CSV'), findsWidgets);
    await tester.tapAt(const Offset(5, 790));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Фильтры'));
    await tester.pumpAndSettle();
    expect(find.text('Фильтры табеля'), findsOneWidget);
    expect(find.text('Архивные'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('sheet-Вид сетки-day')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Месяц').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Применить'));
    await tester.pumpAndSettle();
    expect(queries.last.grid, 'month');
  });

  group('CSV табеля', () {
    test('содержит колонки, строки сотрудников и итог', () {
      final csv = buildTimesheetCsv(_groupData());
      final lines = csv.split('\r\n');

      expect(lines.first, 'Сотрудник;Роль;25 дек;Итого, мин;Занятий');
      expect(lines[1], 'Тренеров Тренер;Тренер;60;60;1');
      expect(lines.last, 'Всего;;60;60;1');
    });

    test('экранирует точку с запятой и кавычки в названии', () {
      final data = _singleData();
      final changed = data.copyWith(
        rows: [data.rows.first.copyWith(title: 'Клиент "А"; Б')],
      );

      expect(buildTimesheetCsv(changed), contains('"Клиент ""А""; Б"'));
    });
  });

  group('Экспорт табеля', () {
    test('CSV отдаётся байтами с BOM', () {
      final bytes = buildTimesheetCsvBytes(_groupData());

      expect(bytes.take(3), [0xEF, 0xBB, 0xBF]);
      expect(
        utf8.decode(bytes.sublist(3)),
        contains('Тренеров Тренер;Тренер;60;60;1'),
      );
    });

    test('XLSX содержит лист «Табель», данные и итог', () {
      final book = Excel.decodeBytes(buildTimesheetXlsx(_groupData()));
      final sheet = book['Табель'];

      final title =
          sheet
                  .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 0))
                  .value
              as TextCellValue;
      expect(title.value.text, 'Табели сотрудников');
      final header =
          sheet
                  .cell(CellIndex.indexByColumnRow(columnIndex: 2, rowIndex: 3))
                  .value
              as TextCellValue;
      expect(header.value.text, '25 дек');
      final trainer =
          sheet
                  .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 4))
                  .value
              as TextCellValue;
      expect(trainer.value.text, 'Тренеров Тренер');
      final minutes =
          sheet
                  .cell(CellIndex.indexByColumnRow(columnIndex: 3, rowIndex: 4))
                  .value
              as IntCellValue;
      expect(minutes.value, 60);
      expect(book.sheets.keys, ['Табель']);
    });

    test('PDF формируется для группового и одиночного табеля', () async {
      final groupPdf = await buildTimesheetPdf(_groupData());
      final singlePdf = await buildTimesheetPdf(_singleData());

      expect(String.fromCharCodes(groupPdf.take(5)), '%PDF-');
      expect(String.fromCharCodes(singlePdf.take(5)), '%PDF-');
      expect(groupPdf.length, greaterThan(1000));
      expect(singlePdf.length, greaterThan(1000));
    });

    test('имя файла содержит период и отметку времени', () {
      expect(
        timesheetExportFileName(
          _groupData(),
          ExportFileFormat.xlsx,
          DateTime(2026, 12, 28, 10, 30, 0),
        ),
        'Табель 2026-12-01_2026-12-27 2026-12-28 10-30-00.xlsx',
      );
    });
  });
}
