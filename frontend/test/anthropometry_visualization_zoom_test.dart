import 'package:fitman_app/modules/clients/screens/anthropometry_visualization_screen.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('экран визуализации замеров масштабируется двумя пальцами', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(400, 800));
    final data = [
      VisualizationDataPoint(
        dateTime: DateTime(2026, 12, 1),
        weight: 70,
        shouldersCirc: 110,
        breastCirc: 95,
        waistCirc: 80,
        hipsCirc: 100,
      ),
      VisualizationDataPoint(
        dateTime: DateTime(2026, 12, 20),
        weight: 68,
        shouldersCirc: 112,
        breastCirc: 96,
        waistCirc: 78,
        hipsCirc: 99,
      ),
    ];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          visualizationDataProvider.overrideWith(
            (ref, ids) async => data,
          ),
        ],
        child: const MaterialApp(
          home: AnthropometryVisualizationScreen(measurementIds: ['a']),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final viewerFinder = find.byType(InteractiveViewer).first;
    final viewer = tester.widget<InteractiveViewer>(viewerFinder);
    final controller = viewer.transformationController!;
    expect(controller.value.getMaxScaleOnAxis(), 1.0);
    final center = tester.getCenter(viewerFinder);
    final p1 = await tester.createGesture(pointer: 1);
    final p2 = await tester.createGesture(pointer: 2);
    await p1.down(center - const Offset(20, 0));
    await tester.pump(const Duration(milliseconds: 50));
    await p1.moveTo(center - const Offset(25, 0));
    await tester.pump(const Duration(milliseconds: 20));
    await p2.down(center + const Offset(20, 0));
    await tester.pump(const Duration(milliseconds: 50));
    await p1.moveTo(center - const Offset(80, 0));
    await p2.moveTo(center + const Offset(80, 0));
    await tester.pump(const Duration(milliseconds: 50));
    await p1.up();
    await p2.up();
    await tester.pumpAndSettle();
    expect(controller.value.getMaxScaleOnAxis(), greaterThan(1.0));
  });
}
