import 'package:fitman_app/modules/data_exchange/screens/data_exchange_screen.dart';
import 'package:fitman_app/services/api/data_exchange_api.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeDataExchangeApi extends DataExchangeApiService {
  @override
  Future<List<DataExchangeEntityInfo>> getEntities() async {
    return const [
      DataExchangeEntityInfo(
        entity: DataExchangeEntityCode.clients,
        title: 'Клиенты',
        description: 'Тестовая таблица клиентов',
        columns: [
          DataExchangeColumnInfo(
            key: 'phone',
            label: 'Телефон',
            required: true,
            note: 'Основной идентификатор',
          ),
        ],
      ),
      DataExchangeEntityInfo(
        entity: DataExchangeEntityCode.equipment,
        title: 'Оборудование',
        description: 'Тестовая таблица оборудования',
        columns: [
          DataExchangeColumnInfo(
            key: 'inventory_number',
            label: 'Инвентарный номер',
            required: true,
          ),
        ],
      ),
    ];
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('экран импорта/экспорта показывает таблицы, колонки и действия',
      (tester) async {
    final api = _FakeDataExchangeApi();
    await tester.pumpWidget(
      MaterialApp(home: DataExchangeScreen(api: api)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Импорт и экспорт данных'), findsOneWidget);
    expect(find.text('Тестовая таблица клиентов'), findsOneWidget);
    expect(find.text('Экспорт XLSX'), findsOneWidget);
    expect(find.text('Импорт XLSX'), findsOneWidget);
    expect(find.text('Колонки шаблона (1)'), findsOneWidget);

    await tester.tap(find.text('Колонки шаблона (1)'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Телефон'), findsOneWidget);
    expect(find.textContaining('phone'), findsOneWidget);
    expect(find.textContaining('Основной идентификатор'), findsOneWidget);
  });

  testWidgets('ошибка загрузки описания показывает повтор', (tester) async {
    final api = _FailingDataExchangeApi();
    await tester.pumpWidget(
      MaterialApp(home: DataExchangeScreen(api: api)),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Нет связи с backend'), findsOneWidget);
    expect(find.text('Повторить'), findsOneWidget);
  });
}

class _FailingDataExchangeApi extends DataExchangeApiService {
  @override
  Future<List<DataExchangeEntityInfo>> getEntities() {
    throw Exception('Нет связи с backend');
  }
}
