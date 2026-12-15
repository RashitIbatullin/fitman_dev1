import 'package:fitman_app/modules/login_page/providers/login_page_providers.dart';
import 'package:fitman_app/modules/public_info/providers/public_info_providers.dart';
import 'package:fitman_app/modules/users/providers/auth_provider.dart';
import 'package:fitman_app/providers/center_config_provider.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fitman_dev1/main.dart';

void main() {
  testWidgets('приложение запускается и показывает экран входа', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(
            (ref) => AuthNotifier(ref, loadStoredUser: false),
          ),
          centerConfigProvider.overrideWith(
            (ref) async => const CenterConfig(
              timezone: 'Asia/Yekaterinburg',
            ),
          ),
          publicLoginPageProvider.overrideWith(
            (ref) async => const PublicLoginPageData(
              settings: LoginPageSettings(),
            ),
          ),
          publicCenterLoadProvider.overrideWith(
            (ref) async => CenterLoad(
              percent: 0,
              asOf: DateTime.utc(2026, 12, 13),
            ),
          ),
        ],
        child: const MyApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Вход'), findsOneWidget);

    await tester.tap(find.text('Вход'));
    await tester.pumpAndSettle();

    expect(find.text('Вход в систему'), findsOneWidget);
    expect(find.text('Войти'), findsOneWidget);
  });
}
