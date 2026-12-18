import 'package:fitman_app/modules/admin_dashboard/screens/admin_home_screen.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:flutter_test/flutter_test.dart';

User _user({String? middleName}) {
  final now = DateTime.utc(2026, 12, 18);
  return User(
    id: 'user-1',
    passwordHash: '',
    firstName: 'Алексей',
    lastName: 'Смирнов',
    middleName: middleName,
    roles: const [],
    createdAt: now,
    updatedAt: now,
  );
}

void main() {
  test('в приветствии полное имя и инициалы фамилии и отчества', () {
    expect(
      dashboardGreetingName(_user(middleName: 'Петрович')),
      'Алексей С. П.',
    );
  });

  test('без отчества остаётся имя и инициал фамилии', () {
    expect(dashboardGreetingName(_user()), 'Алексей С.');
  });
}
