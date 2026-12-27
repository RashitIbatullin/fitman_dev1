import 'package:fitman_app/modules/login_page/providers/login_page_providers.dart';
import 'package:fitman_app/modules/public_info/providers/public_info_providers.dart';
import 'package:fitman_app/modules/users/providers/auth_provider.dart';
import 'package:fitman_app/screens/login_screen.dart';
import 'package:fitman_app/utils/center_time.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

PublicScheduleLesson _lesson() {
  final start = DateTime.now().toUtc().add(const Duration(hours: 1));
  return PublicScheduleLesson(
    id: 'lesson-1',
    title: 'Утренняя йога',
    groupName: 'Утренняя йога',
    roomName: 'Зал йоги',
    startAt: start,
    finishAt: start.add(const Duration(hours: 1)),
    capacity: 10,
    participants: 2,
  );
}

Future<void> _pumpLogin(
  WidgetTester tester, {
  required List<PublicScheduleLesson> upcoming,
  void Function(_TestAuthNotifier notifier)? onNotifier,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authProvider.overrideWith(
          (ref) {
            final notifier = _TestAuthNotifier(ref);
            onNotifier?.call(notifier);
            return notifier;
          },
        ),
        publicLoginPageProvider.overrideWith(
          (ref) async =>
              const PublicLoginPageData(settings: LoginPageSettings()),
        ),
        publicCenterLoadProvider.overrideWith(
          (ref) async => CenterLoad(
            percent: 42,
            asOf: DateTime.utc(2026, 12, 17, 10),
            isOpen: true,
            statusText: 'Открыт до 21:00',
          ),
        ),
        publicUpcomingLessonsProvider.overrideWith((ref) async => upcoming),
        publicDirectionsProvider.overrideWith(
          (ref) async => const <PublicDirection>[],
        ),
      ],
      child: const MaterialApp(home: LoginScreen()),
    ),
  );
  await tester.pumpAndSettle();
}

class _TestAuthNotifier extends AuthNotifier {
  // ignore: use_super_parameters
  _TestAuthNotifier(Ref ref) : super(ref, loadStoredUser: false);

  void signIn(User user) {
    state = AsyncValue.data(
      AuthState(user: user, selectedRole: user.roles.first),
    );
  }
}

User _testUser() {
  final now = DateTime.utc(2026, 12, 27);
  return User(
    id: 'user-1',
    passwordHash: '',
    firstName: 'Тестовый',
    lastName: 'Пользователь',
    roles: [Role(id: 'role-admin', name: 'admin', title: 'Администратор')],
    createdAt: now,
    updatedAt: now,
  );
}

void main() {
  setUpAll(() async {
    CenterTime.configure('Asia/Yekaterinburg');
    await initializeDateFormatting('ru');
  });

  testWidgets('без ближайших занятий плашка загрузки скрыта', (tester) async {
    await _pumpLogin(tester, upcoming: const <PublicScheduleLesson>[]);

    expect(find.text('Центр'), findsNothing);
    expect(find.text('Открыт до 21:00'), findsNothing);
    expect(find.text('Ближайшие занятия'), findsNothing);
    expect(find.text('Фитнес менеджер'), findsWidgets);
  });

  testWidgets('при наличии занятий плашка загрузки показывается', (
    tester,
  ) async {
    await _pumpLogin(tester, upcoming: [_lesson()]);

    expect(find.text('Центр'), findsOneWidget);
    expect(find.text('Открыт до 21:00'), findsOneWidget);
    expect(find.text('42%'), findsOneWidget);
    expect(find.text('Ближайшие занятия'), findsOneWidget);
  });

  testWidgets('после успешного входа подсказка о выходе не показывается', (
    tester,
  ) async {
    _TestAuthNotifier? auth;
    await _pumpLogin(
      tester,
      upcoming: const <PublicScheduleLesson>[],
      onNotifier: (notifier) => auth = notifier,
    );

    auth!.signIn(_testUser());
    await tester.pumpAndSettle();

    expect(
      find.text('Для выхода нажмите кнопку «назад» ещё раз'),
      findsNothing,
    );
  });
}
