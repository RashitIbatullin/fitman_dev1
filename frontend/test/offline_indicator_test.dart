import 'package:fitman_app/modules/offline/data/offline_models.dart';
import 'package:fitman_app/modules/offline/providers/offline_sync_provider.dart';
import 'package:fitman_app/modules/offline/widgets/offline_status_strip.dart';
import 'package:fitman_app/modules/users/providers/auth_provider.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeAuth extends AuthNotifier {
  _FakeAuth(super.ref, User user) : super(loadStoredUser: false) {
    state = AsyncValue.data(AuthState(user: user));
  }
}

class _StaticSync extends OfflineSyncNotifier {
  _StaticSync(this.value);

  final OfflineSyncState value;

  @override
  OfflineSyncState build() => value;
}

User _user() {
  final now = DateTime.utc(2026, 12, 31);
  return User(
    id: 'trainer-1',
    passwordHash: '',
    firstName: 'Иван',
    lastName: 'Тренер',
    roles: [Role(id: 'r1', name: 'trainer', title: 'Тренер')],
    createdAt: now,
    updatedAt: now,
  );
}

Widget _app(OfflineSyncState state) {
  return ProviderScope(
    overrides: [
      authProvider.overrideWith((ref) => _FakeAuth(ref, _user())),
      offlineSyncProvider.overrideWith(() => _StaticSync(state)),
    ],
    child: const MaterialApp(home: Scaffold(body: OfflineStatusStrip())),
  );
}

void main() {
  testWidgets('индикатор показывает Online', (tester) async {
    await tester.pumpWidget(
      _app(const OfflineSyncState(status: OfflineNetworkStatus.online)),
    );
    expect(find.text('Online'), findsOneWidget);
    expect(find.text('Очередь: 2'), findsNothing);
  });

  testWidgets('индикатор показывает синхронизацию и счётчик очереди', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const OfflineSyncState(
          status: OfflineNetworkStatus.syncing,
          pendingCount: 2,
          lastSyncedAt: null,
        ),
      ),
    );
    expect(find.text('Синхронизация…'), findsOneWidget);
    expect(find.text('Очередь: 2'), findsOneWidget);
  });

  testWidgets('индикатор показывает офлайн, конфликты и устаревание кэша', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        OfflineSyncState(
          status: OfflineNetworkStatus.offline,
          pendingCount: 1,
          manualCount: 3,
          cacheStale: true,
          lastSyncedAt: DateTime.utc(2026, 12, 30, 10),
        ),
      ),
    );
    expect(find.text('Офлайн'), findsOneWidget);
    expect(find.text('Очередь: 1'), findsOneWidget);
    expect(find.text('Требуют решения: 3'), findsOneWidget);
    expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
  });

  testWidgets('индикатор различает ошибку синхронизации', (tester) async {
    await tester.pumpWidget(
      _app(const OfflineSyncState(status: OfflineNetworkStatus.error)),
    );
    expect(find.text('Ошибка синхронизации'), findsOneWidget);
  });
}
