import 'package:fitman_app/modules/admin_dashboard/providers/admin_dashboard_providers.dart';
import 'package:fitman_app/modules/admin_dashboard/screens/admin_home_screen.dart';
import 'package:fitman_app/modules/users/providers/auth_provider.dart';
import 'package:fitman_app/modules/users/screens/user_list_screen.dart';
import 'package:fitman_app/screens/manager/schedule_view.dart';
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
      statusText: 'Открыт до 22:00',
      loadPercent: 42,
    ),
    clients: const AdminDashboardClients(activeCount: 120, newThisMonth: 8),
    staff: const AdminDashboardStaff(activeCount: 12),
    groups: const AdminDashboardGroups(activeCount: 3),
    slots: const AdminDashboardSlots(activeCount: 6),
    lessons: AdminDashboardLessons(
      todayCount: 9,
      upcoming: [
        PublicScheduleLesson(
          id: 'lesson-1',
          title: 'Утренняя йога',
          groupName: 'Утренняя йога',
          roomName: 'Зал йоги',
          trainerName: 'Иванова Анна',
          startAt: DateTime.utc(2026, 12, 17, 7),
          finishAt: DateTime.utc(2026, 12, 17, 8),
          capacity: 10,
          participants: 6,
        ),
      ],
    ),
    leads: const AdminDashboardLeads(newCount: 3),
    clubCards: const AdminDashboardClubCards(
      activeCount: 45,
      debtCount: 2,
      expiringSoonCount: 4,
    ),
    equipment: const AdminDashboardEquipment(activeCount: 18),
    maintenance: const AdminDashboardMaintenance(openCount: 5),
    closures: AdminDashboardClosures(
      upcomingCount: 1,
      nearest: AdminDashboardClosure(
        title: 'Праздничный выходной',
        startsAt: DateTime.utc(2026, 12, 20, 3),
        endsAt: DateTime.utc(2026, 12, 21, 3),
      ),
    ),
    recentAudit: [
      AdminDashboardAuditItem(
        id: 'audit-1',
        tableName: 'client_club_cards',
        action: 'UPDATE',
        rowLabel: 'CC-000001',
        changedByName: 'Администратор',
        changedAt: DateTime.utc(2026, 12, 17, 9, 30),
      ),
    ],
  );
}

Future<void> _pump(WidgetTester tester) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authProvider.overrideWith(
          (ref) => AuthNotifier(ref, loadStoredUser: false),
        ),
        adminDashboardSummaryProvider.overrideWith((ref) async => _summary()),
      ],
      child: MaterialApp(
        theme: AppTheme.branded,
        home: const Scaffold(body: AdminHomeScreen()),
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

  testWidgets('показывает показатели, задачи и занятия администратора', (
    tester,
  ) async {
    await _pump(tester);

    expect(find.text('Показатели'), findsNothing);
    expect(find.text('Клиенты'), findsOneWidget);
    expect(find.text('Клубные карты'), findsOneWidget);
    expect(find.text('Оборудование'), findsOneWidget);
    expect(find.text('Новые заявки'), findsNothing);
    final clubCardsPosition = tester.getTopLeft(find.text('Клубные карты'));
    final equipmentPosition = tester.getTopLeft(find.text('Оборудование'));
    expect(
      clubCardsPosition.dy < equipmentPosition.dy ||
          (clubCardsPosition.dy == equipmentPosition.dy &&
              clubCardsPosition.dx < equipmentPosition.dx),
      isTrue,
    );
    expect(find.text('Требует внимания'), findsOneWidget);
    expect(find.text('Сегодня в центре'), findsOneWidget);
    expect(find.text('Утренняя йога'), findsOneWidget);
    expect(find.text('Быстрые действия'), findsNothing);
    expect(find.text('Последние действия'), findsOneWidget);
    expect(find.textContaining('CC-000001'), findsOneWidget);
    expect(find.textContaining('Администратор'), findsWidgets);
  });

  testWidgets('главный экран помещается на телефоне', (tester) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pump(tester);

    expect(find.text('Показатели'), findsNothing);
    expect(find.text('Утренняя йога'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('переход к клиентам открывает экран в Scaffold', (tester) async {
    await _pump(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(AdminHomeScreen)),
    );

    await tester.tap(find.text('Клиенты'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(tester.takeException(), isNull);
    expect(find.byType(UserListScreen), findsOneWidget);
    expect(find.text('Клиенты'), findsWidgets);
    expect(container.read(userRoleFilterProvider), 'client');
  });

  testWidgets('переход к сотрудникам открывает экран в Scaffold', (
    tester,
  ) async {
    await _pump(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(AdminHomeScreen)),
    );
    // Имитируем прошлый переход в «Клиенты»: фильтр не должен прилипнуть.
    container.read(userRoleFilterProvider.notifier).state = 'client';

    await tester.tap(find.text('Сотрудники'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(tester.takeException(), isNull);
    expect(find.byType(UserListScreen), findsOneWidget);
    expect(find.text('Сотрудники'), findsWidgets);
    expect(container.read(userRoleFilterProvider), 'staff');
  });

  test('занятия фильтруются по дню в часовом поясе центра', () {
    ScheduleItem item(String id, DateTime start) {
      return ScheduleItem(
        id: id,
        trainingPlanName: 'План',
        startTime: start,
        endTime: start.add(const Duration(hours: 1)),
        status: 'scheduled',
        trainerName: 'Тренер',
      );
    }

    final items = [
      item('today', DateTime.utc(2026, 12, 21, 7)),
      item('tomorrow', DateTime.utc(2026, 12, 22, 7)),
      item('todayLate', DateTime.utc(2026, 12, 20, 20)),
    ];
    final day = DateTime(2026, 12, 21);
    expect(filterScheduleByDay(items, day).map((item) => item.id), [
      'today',
      'todayLate',
    ]);
    expect(filterScheduleByDay(items, null), items);
  });
}
