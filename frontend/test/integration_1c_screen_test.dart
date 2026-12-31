import 'package:fitman_app/modules/integrations/screens/integration_1c_screen.dart';
import 'package:fitman_app/services/api/integration_1c_api.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeIntegrationApi extends Integration1CApiService {
  _FakeIntegrationApi({Integration1CSettings? settings})
      : settings = settings ??
            const Integration1CSettings(
              id: 'profile-1',
              name: 'Основная 1С',
              baseUrl: 'https://1c.example.test/ws',
              authType: Integration1CAuthType.apiKey,
              hasCredentials: true,
              isActive: true,
              autoSyncEnabled: true,
            );

  Integration1CSettings settings;
  Map<String, dynamic>? lastSavedBody;
  int saveCalls = 0;
  int queueCalls = 0;
  int logCalls = 0;
  int mappingCalls = 0;

  @override
  Future<Integration1CSettingsPage> getSettings() async {
    return Integration1CSettingsPage(
      items: [settings],
      activeProfileId: settings.isActive ? settings.id : null,
    );
  }

  @override
  Future<Integration1CSettings> saveSettings(
    Map<String, dynamic> body,
  ) async {
    saveCalls++;
    lastSavedBody = body;
    settings = settings.copyWith(
      name: body['name'] as String? ?? settings.name,
      hasCredentials: body['apiKey'] != null ||
          body['password'] != null ||
          settings.hasCredentials,
    );
    return settings;
  }

  @override
  Future<Integration1CStatus> getStatus({String? profileId}) async {
    return Integration1CStatus(
      activeProfileId: settings.id,
      profileName: settings.name,
      isActive: settings.isActive,
      autoSyncEnabled: settings.autoSyncEnabled,
      connectionOk: true,
      lastConnectionTestMessage: 'Соединение установлено',
      lastSuccessfulSyncAt: DateTime.utc(2026, 12, 30, 10, 30),
      pendingCount: 2,
      deadLetterCount: 1,
      confirmedCount: 5,
      totalCount: 8,
    );
  }

  @override
  Future<Integration1CQueuePage> getQueue({
    String? profileId,
    Integration1CQueueStatus? status,
    Integration1CEntityType? entityType,
    Integration1CDirection? direction,
    DateTime? from,
    DateTime? to,
    bool includeArchived = false,
    int limit = 50,
    int offset = 0,
  }) async {
    queueCalls++;
    return const Integration1CQueuePage(
      items: [],
      total: 0,
      limit: 50,
      offset: 0,
    );
  }

  @override
  Future<Integration1CLogPage> getLogs({
    String? profileId,
    String? level,
    String? entityType,
    String? event,
    DateTime? from,
    DateTime? to,
    int limit = 50,
    int offset = 0,
  }) async {
    logCalls++;
    return const Integration1CLogPage(
      items: [],
      total: 0,
      limit: 50,
      offset: 0,
    );
  }

  @override
  Future<List<Integration1CMapping>> getMappings({
    String? profileId,
    Integration1CMappingEntityType? entityType,
  }) async {
    mappingCalls++;
    return const [];
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('экран интеграции показывает настройки и панель состояния',
      (tester) async {
    final api = _FakeIntegrationApi();
    await tester.pumpWidget(
      MaterialApp(home: Integration1CScreen(api: api)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Интеграция с 1С'), findsOneWidget);
    expect(find.text('Подключение'), findsWidgets);
    expect(find.text('Синхронизировать сейчас'), findsOneWidget);
    expect(find.text('Проверить подключение'), findsOneWidget);
    expect(find.text('Соединение установлено'), findsWidgets);
    expect(find.text('Ожидают: 2'), findsOneWidget);
    expect(find.text('Ошибки: 1'), findsOneWidget);
    expect(find.text('Подтверждено: 5'), findsOneWidget);
    expect(find.byKey(const Key('integration_save')), findsOneWidget);
    expect(find.text('API-ключ'), findsWidgets);
  });

  testWidgets('вкладки очереди, журнала и сопоставлений открываются',
      (tester) async {
    final api = _FakeIntegrationApi();
    await tester.pumpWidget(
      MaterialApp(home: Integration1CScreen(api: api)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Очередь'));
    await tester.pumpAndSettle();
    expect(find.text('Найдено: 0'), findsOneWidget);
    expect(
      find.textContaining('Задач нет. Изменения клиентов'),
      findsOneWidget,
    );

    await tester.tap(find.text('Журнал'));
    await tester.pumpAndSettle();
    expect(find.text('Записей: 0'), findsOneWidget);
    expect(find.text('Экспорт CSV'), findsOneWidget);

    await tester.tap(find.text('Сопоставления'));
    await tester.pumpAndSettle();
    expect(find.text('Добавить'), findsOneWidget);
    expect(
      find.textContaining('Сопоставлений пока нет'),
      findsOneWidget,
    );
    expect(api.queueCalls, greaterThan(0));
    expect(api.logCalls, greaterThan(0));
    expect(api.mappingCalls, greaterThan(0));
  });

  testWidgets('сохранение передаёт новый API-ключ и не отправляет старый',
      (tester) async {
    final api = _FakeIntegrationApi();
    await tester.pumpWidget(
      MaterialApp(home: Integration1CScreen(api: api)),
    );
    await tester.pumpAndSettle();

    final keyField = find.widgetWithText(TextField, 'API-ключ');
    expect(keyField, findsOneWidget);
    await tester.ensureVisible(keyField);
    await tester.enterText(keyField, 'new-secret-key');
    await tester.pump();

    await tester.tap(find.byKey(const Key('integration_save')));
    await tester.pumpAndSettle();

    expect(api.saveCalls, 1);
    expect(api.lastSavedBody?['apiKey'], 'new-secret-key');
    expect(api.lastSavedBody?.containsKey('password'), isFalse);
    expect(api.lastSavedBody?['credentialEnvVar'], isNull);
    expect(api.lastSavedBody?['syncEmployees'], isFalse);
    expect(api.lastSavedBody?['syncEquipment'], isFalse);
    expect(api.lastSavedBody?['allowEmployeeUpdatesFrom1c'], isFalse);
    expect(api.lastSavedBody?['allowEquipmentUpdatesFrom1c'], isFalse);
    expect(api.lastSavedBody?['paymentDocumentType'], 'ПоступлениеНаличных');
    expect(
      (api.lastSavedBody?['config'] as Map<String, dynamic>?)?[
          'paymentDocumentTypes'],
      containsPair('cash', 'ПоступлениеНаличных'),
    );
    expect(find.text('Настройки интеграции сохранены'), findsOneWidget);
  });

  testWidgets('ошибка загрузки показывается с кнопкой повтора', (tester) async {
    final api = _FailingIntegrationApi();
    await tester.pumpWidget(
      MaterialApp(home: Integration1CScreen(api: api)),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Нет связи с backend'), findsOneWidget);
    expect(find.text('Повторить'), findsOneWidget);
  });
}

class _FailingIntegrationApi extends Integration1CApiService {
  @override
  Future<Integration1CSettingsPage> getSettings() {
    throw Exception('Нет связи с backend');
  }

  @override
  Future<Integration1CStatus> getStatus({String? profileId}) async {
    return const Integration1CStatus();
  }
}
