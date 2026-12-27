import 'package:fitman_app/modules/admin_dashboard/screens/admin_home_screen.dart';
import 'package:fitman_app/modules/trainer_dashboard/providers/trainer_dashboard_providers.dart';
import 'package:fitman_app/modules/users/screens/user_list_screen.dart';
import 'package:fitman_app/theme/app_theme.dart';
import 'package:fitman_app/utils/center_time.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

AdminDashboardSummary _summary() {
  return AdminDashboardSummary(
    generatedAt: DateTime.utc(2026, 12, 17, 9),
    centerTimezone: 'Asia/Yekaterinburg',
    center: const AdminDashboardCenter(
      isOpen: true,
      statusText: 'Открыт до 21:00',
      loadPercent: 30,
    ),
    clients: const AdminDashboardClients(activeCount: 10, newThisMonth: 2),
    staff: const AdminDashboardStaff(activeCount: 8),
    groups: const AdminDashboardGroups(activeCount: 2),
    slots: const AdminDashboardSlots(activeCount: 4),
    lessons: AdminDashboardLessons(
      todayCount: 3,
      upcoming: [
        PublicScheduleLesson(
          id: 'lesson-1',
          title: 'Утренняя йога',
          groupName: 'Утренняя йога',
          roomName: 'Студия йоги',
          trainerName: 'Тренер',
          startAt: DateTime.utc(2026, 12, 17, 7),
          finishAt: DateTime.utc(2026, 12, 17, 8),
          capacity: 12,
          participants: 8,
        ),
      ],
    ),
    leads: const AdminDashboardLeads(newCount: 0),
    clubCards: const AdminDashboardClubCards(
      activeCount: 0,
      debtCount: 0,
      expiringSoonCount: 0,
    ),
    equipment: const AdminDashboardEquipment(activeCount: 15),
    maintenance: const AdminDashboardMaintenance(openCount: 2),
    closures: const AdminDashboardClosures(upcomingCount: 0),
    recentAudit: const [],
  );
}

Future<void> _pumpTrainerHome(WidgetTester tester, {ThemeData? theme}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        trainerDashboardSummaryProvider.overrideWith(
          (ref, trainerId) async => _summary(),
        ),
      ],
      child: MaterialApp(
        theme: theme ?? AppTheme.branded,
        home: Scaffold(
          body: HomeDashboardScreen(
            summaryProvider: trainerDashboardSummaryProvider('trainer-1'),
            role: HomeDashboardRole.trainer,
            trainerId: 'trainer-1',
            userName: 'Тренер',
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    CenterTime.configure('Asia/Yekaterinburg');
    await initializeDateFormatting('ru');
  });

  testWidgets('экран тренера показывает «Мои» показатели и слоты', (
    tester,
  ) async {
    await _pumpTrainerHome(tester);

    expect(find.text('Мои клиенты'), findsOneWidget);
    expect(find.text('Мои группы'), findsOneWidget);
    expect(find.text('Мои занятия'), findsOneWidget);
    expect(find.text('Мои слоты'), findsOneWidget);
    expect(find.text('Создать'), findsOneWidget);
    expect(find.text('Слот'), findsOneWidget);
    expect(find.text('Занятие'), findsOneWidget);
    expect(find.text('Упражнение'), findsOneWidget);
    expect(find.text('Набор упражнений'), findsOneWidget);
    expect(find.text('План тренировок'), findsOneWidget);
    expect(find.text('Показатели'), findsNothing);
    expect(find.text('Быстрые действия'), findsNothing);
    expect(find.text('Оборудование'), findsOneWidget);
    expect(find.text('Чаты'), findsOneWidget);
    expect(find.text('ТО оборудования'), findsNothing);
    expect(find.text('Новые заявки'), findsNothing);
    expect(find.text('Требует внимания'), findsNothing);
    expect(find.text('Последние действия'), findsNothing);
    expect(find.text('Мои занятия сегодня'), findsOneWidget);
    expect(find.text('Компетенции'), findsNothing);
    expect(find.textContaining('Тренер'), findsWidgets);
  });

  testWidgets('Мои клиенты открывают список с фильтром тренера', (
    tester,
  ) async {
    await _pumpTrainerHome(tester);

    await tester.tap(find.text('Мои клиенты').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.byType(UserListScreen), findsOneWidget);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(UserListScreen)),
    );
    expect(container.read(userTrainerFilterProvider), 'trainer-1');
  });

  testWidgets('приветствие и быстрые действия читаемы в обеих темах', (
    tester,
  ) async {
    Text greetingText() {
      return tester.widget<Text>(
        find.byWidgetPredicate(
          (widget) =>
              widget is Text &&
              widget.data != null &&
              RegExp(r'^Добр').hasMatch(widget.data!),
        ),
      );
    }

    await _pumpTrainerHome(tester, theme: AppTheme.dark);
    expect(greetingText().style?.fontSize, 12);
    expect(
      tester.widget<Text>(find.text('Слот')).style?.color,
      AppTheme.dark.colorScheme.onSurface,
    );

    await _pumpTrainerHome(tester, theme: AppTheme.light);
    expect(greetingText().style?.fontSize, 12);
    expect(
      tester.widget<Text>(find.text('Слот')).style?.color,
      AppTheme.light.colorScheme.onSurface,
    );
  });
}
