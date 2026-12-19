import 'package:fitman_app/modules/catalogs/widgets/exercises_drawer_section.dart';
import 'package:flutter/material.dart';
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
}
