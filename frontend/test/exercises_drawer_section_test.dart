import 'package:fitman_app/modules/catalogs/widgets/exercises_drawer_section.dart';
import 'package:fitman_app/modules/equipment/providers/equipment/equipment_provider.dart';
import 'package:fitman_app/modules/equipment/providers/repair_time_standard_provider.dart';
import 'package:fitman_app/modules/equipment/screens/dashboard/equipment_dashboard_screen.dart';
import 'package:fitman_app/modules/equipment/screens/maintenance/maintenance_dashboard_screen.dart';
import 'package:fitman_app/modules/equipment/screens/standards/repair_time_standards_screen.dart';
import 'package:fitman_app/modules/equipment/screens/type/equipment_types_list_screen.dart';
import 'package:fitman_app/modules/equipment/widgets/equipment_drawer_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fitman_common/fitman_common.dart';

void main() {
  testWidgets('подменю «Упражнения» показывает все разделы', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: ExercisesDrawerSection())),
    );

    await tester.tap(find.text('Упражнения'));
    await tester.pumpAndSettle();

    expect(find.text('Виды упражнений'), findsOneWidget);
    expect(find.text('Типы упражнений'), findsOneWidget);
    expect(find.text('Упражнения'), findsNWidgets(2));
    expect(find.text('Наборы упражнений'), findsOneWidget);
    expect(find.text('Планы тренировок'), findsOneWidget);
    expect(find.text('Уровни фитнес-подготовки'), findsOneWidget);
  });

  testWidgets('подменю «Оборудование» показывает типы и нормативы времени', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: EquipmentDrawerSection(
            employeeId: 'employee-1',
            employeeName: 'Сотрудник',
          ),
        ),
      ),
    );

    await tester.tap(find.text('Оборудование'));
    await tester.pumpAndSettle();

    expect(find.text('Оборудование'), findsNWidgets(2));
    expect(find.text('Типы оборудования'), findsOneWidget);
    expect(find.text('Нормативы времени ремонта'), findsOneWidget);
    expect(find.text('ТО оборудования'), findsOneWidget);
    expect(find.text('Компетенции'), findsOneWidget);
  });

  testWidgets('смартфон: экран оборудования без переполнения шапки', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          allEquipmentItemsProvider.overrideWith((ref) async => const []),
          allEquipmentTypesProvider.overrideWith((ref) async => const []),
        ],
        child: const MaterialApp(home: EquipmentDashboardScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Оборудование'), findsOneWidget);
    expect(find.text('Типы'), findsNothing);
    expect(find.text('Нормативы'), findsNothing);
    expect(find.text('Архив'), findsOneWidget);
    expect(find.byType(Switch), findsNothing);
    expect(find.text('Поиск: инв. номер или тип'), findsOneWidget);
  });

  testWidgets('смартфон: экраны типов и нормативов не переполняются', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          allEquipmentTypesProvider.overrideWith((ref) async => const []),
          allEquipmentTypesIncludingArchivedProvider.overrideWith(
            (ref) async => const [],
          ),
          allRepairTimeStandardsProvider.overrideWith((ref) async => const []),
        ],
        child: const MaterialApp(home: EquipmentTypesListScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Типы оборудования'), findsOneWidget);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          allEquipmentTypesProvider.overrideWith((ref) async => const []),
          allEquipmentTypesIncludingArchivedProvider.overrideWith(
            (ref) async => const [],
          ),
          allRepairTimeStandardsProvider.overrideWith((ref) async => const []),
        ],
        child: const MaterialApp(home: RepairTimeStandardsScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Нормативы времени ремонта'), findsOneWidget);
  });

  testWidgets('типы оборудования: поиск по названию, описанию и категории', (
    tester,
  ) async {
    final types = [
      EquipmentType(
        id: 'type-1',
        name: 'Беговая дорожка',
        description: 'Кардиотренажёр',
        category: EquipmentCategory.cardio,
      ),
      EquipmentType(
        id: 'type-2',
        name: 'Штанга',
        description: 'Олимпийский гриф',
        category: EquipmentCategory.freeWeights,
      ),
      EquipmentType(
        id: 'type-3',
        name: 'Кроссовер',
        description: 'Силовой тренажёр',
        category: EquipmentCategory.strength,
      ),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          allEquipmentTypesProvider.overrideWith((ref) async => types),
        ],
        child: const MaterialApp(home: EquipmentTypesListScreen()),
      ),
    );
    await tester.pumpAndSettle();

    final search = find.byKey(const ValueKey('equipment-types-search'));
    expect(find.text('Беговая дорожка'), findsOneWidget);
    expect(find.text('Штанга'), findsOneWidget);

    await tester.enterText(search, 'олимп');
    await tester.pump();
    expect(find.text('Штанга'), findsOneWidget);
    expect(find.text('Беговая дорожка'), findsNothing);

    await tester.enterText(search, 'кардио');
    await tester.pump();
    expect(find.text('Беговая дорожка'), findsOneWidget);
    expect(find.text('Штанга'), findsNothing);

    await tester.enterText(search, 'неизвестно');
    await tester.pump();
    expect(find.text('Типы оборудования не найдены'), findsOneWidget);
  });

  testWidgets('смартфон: ТО оборудования — компактная сводка и карточки', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final type = EquipmentType(
      id: 'type-1',
      name: 'Батут',
      category: EquipmentCategory.functional,
    );
    final item = EquipmentItem(
      id: 'item-1',
      typeId: 'type-1',
      inventoryNumber: 'БАТУТ-001',
      typeName: 'Батут',
      roomName: 'Зал групповых программ',
      status: EquipmentStatus.available,
    );
    final secondType = EquipmentType(
      id: 'type-2',
      name: 'Беговая дорожка',
      category: EquipmentCategory.cardio,
    );
    final secondItem = EquipmentItem(
      id: 'item-2',
      typeId: 'type-2',
      inventoryNumber: 'ТРЕД-001',
      typeName: 'Беговая дорожка',
      roomName: 'Кардио-зал',
      status: EquipmentStatus.available,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          allEquipmentItemsProvider.overrideWith(
            (ref) async => [item, secondItem],
          ),
          allEquipmentTypesIncludingArchivedProvider.overrideWith(
            (ref) async => [type, secondType],
          ),
        ],
        child: const MaterialApp(home: MaintenanceDashboardScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('ТО оборудования'), findsOneWidget);
    expect(find.text('Все оборудование'), findsNothing);
    expect(find.text('Всего'), findsOneWidget);
    expect(find.text('БАТУТ-001 (Батут)'), findsOneWidget);
    expect(find.text('Зал групповых программ'), findsOneWidget);
    expect(find.text('ТРЕД-001 (Беговая дорожка)'), findsOneWidget);

    final statsTop = tester.getTopLeft(find.text('Всего')).dy;
    for (final label in ['Доступно', 'В работе', 'На ТО', 'Неисправно']) {
      expect(tester.getTopLeft(find.text(label).first).dy, statsTop);
    }

    await tester.enterText(
      find.byKey(const ValueKey('maintenance-search')),
      'тред',
    );
    await tester.pump();
    expect(find.text('ТРЕД-001 (Беговая дорожка)'), findsOneWidget);
    expect(find.text('БАТУТ-001 (Батут)'), findsNothing);

    await tester.enterText(
      find.byKey(const ValueKey('maintenance-search')),
      '',
    );
    await tester.pump();
    await tester.tap(find.byType(DropdownButtonFormField<String?>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Батут').last);
    await tester.pumpAndSettle();
    expect(find.text('БАТУТ-001 (Батут)'), findsOneWidget);
    expect(find.text('ТРЕД-001 (Беговая дорожка)'), findsNothing);

    expect(find.text('Подать заявку'), findsOneWidget);
    await tester.tap(find.text('Подать заявку'));
    await tester.pumpAndSettle();
    expect(find.text('Подать заявку на ТО'), findsOneWidget);
    expect(find.text('Поиск по номеру, типу или помещению'), findsOneWidget);
  });
}
