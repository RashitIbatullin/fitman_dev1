import 'package:fitman_app/modules/schedule/widgets/auto_schedule_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('диалог авторасписания показывает период и параметры', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () async {
                  await showAutoScheduleDialog(context);
                },
                child: const Text('Открыть'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Открыть'));
    await tester.pumpAndSettle();

    expect(find.text('Автоматическое расписание'), findsOneWidget);
    expect(find.text('Только клиенты без занятий в периоде'), findsOneWidget);
    expect(find.text('Опубликовать созданные слоты'), findsOneWidget);
    expect(
      find.textContaining('Клиенты обрабатываются по дате регистрации'),
      findsOneWidget,
    );
    expect(find.text('Составить'), findsOneWidget);
  });
}
