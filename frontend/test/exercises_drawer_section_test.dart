import 'package:fitman_app/modules/catalogs/widgets/exercises_drawer_section.dart';
import 'package:fitman_app/modules/equipment/providers/equipment/equipment_provider.dart';
import 'package:fitman_app/modules/equipment/providers/repair_time_standard_provider.dart';
import 'package:fitman_app/modules/equipment/screens/dashboard/equipment_dashboard_screen.dart';
import 'package:fitman_app/modules/equipment/screens/standards/repair_time_standards_screen.dart';
import 'package:fitman_app/modules/equipment/screens/type/equipment_types_list_screen.dart';
import 'package:fitman_app/modules/equipment/widgets/equipment_drawer_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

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
    expect(find.text('Заявки ТО'), findsOneWidget);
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
}
