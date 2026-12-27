import 'package:fitman_app/modules/admin_dashboard/screens/admin_home_screen.dart';
import 'package:fitman_app/modules/manager_dashboard/providers/manager_dashboard_providers.dart';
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
      loadPercent: 35,
    ),
    clients: const AdminDashboardClients(activeCount: 50, newThisMonth: 4),
    staff: const AdminDashboardStaff(activeCount: 8),
    groups: const AdminDashboardGroups(activeCount: 6),
    slots: const AdminDashboardSlots(activeCount: 5),
    lessons: AdminDashboardLessons(
      todayCount: 4,
      upcoming: [
        PublicScheduleLesson(
          id: 'lesson-1',
          title: 'Утренняя йога',
          groupName: 'Утренняя йога',
          roomName: 'Студия йоги',
          trainerName: 'Иванова Анна',
          startAt: DateTime.utc(2026, 12, 17, 7),
          finishAt: DateTime.utc(2026, 12, 17, 8),
          capacity: 12,
          participants: 8,
        ),
      ],
    ),
    leads: const AdminDashboardLeads(newCount: 2),
    clubCards: const AdminDashboardClubCards(
      activeCount: 20,
      debtCount: 1,
      expiringSoonCount: 2,
    ),
    equipment: const AdminDashboardEquipment(activeCount: 15),
    maintenance: const AdminDashboardMaintenance(openCount: 1),
    closures: const AdminDashboardClosures(upcomingCount: 0),
    recentAudit: const [],
  );
}

Future<void> _pumpManagerHome(WidgetTester tester) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        managerDashboardSummaryProvider.overrideWith(
          (ref, managerId) async => _summary(),
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.branded,
        home: Scaffold(
          body: HomeDashboardScreen(
            summaryProvider: managerDashboardSummaryProvider('manager-1'),
            role: HomeDashboardRole.manager,
            managerId: 'manager-1',
            userName: 'Менеджер',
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

  testWidgets('экран менеджера показывает группы, заявки и оборудование', (
    tester,
  ) async {
    await _pumpManagerHome(tester);

    expect(find.text('Мои клиенты'), findsOneWidget);
    expect(find.text('Мои группы'), findsOneWidget);
    expect(find.text('Мои занятия'), findsOneWidget);
    expect(find.text('Показатели'), findsNothing);
    expect(find.text('Быстрые действия'), findsNothing);
    expect(find.text('Новые заявки'), findsNothing);
    expect(find.text('Клубные карты'), findsOneWidget);
    expect(find.text('Оборудование'), findsOneWidget);
    expect(find.text('Чаты'), findsOneWidget);
    expect(find.text('ТО оборудования'), findsOneWidget);
    expect(find.text('Группы тренинга'), findsOneWidget);
    expect(find.text('Страница входа'), findsNothing);
    expect(find.text('Последние действия'), findsNothing);
    expect(find.textContaining('Менеджер'), findsWidgets);
  });

  testWidgets('Мои клиенты открывают список с фильтром менеджера', (
    tester,
  ) async {
    await _pumpManagerHome(tester);

    await tester.tap(find.text('Мои клиенты'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.byType(UserListScreen), findsOneWidget);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(UserListScreen)),
    );
    expect(container.read(userManagerFilterProvider), 'manager-1');
  });
}
