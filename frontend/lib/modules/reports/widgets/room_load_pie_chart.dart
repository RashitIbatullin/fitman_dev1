import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Сектор круговой диаграммы загрузки зала.
class RoomLoadPieSlice {
  const RoomLoadPieSlice({
    required this.label,
    required this.value,
    required this.displayValue,
  });

  final String label;
  final double value;
  final String displayValue;
}

/// Круговая диаграмма с легендой для отчёта «Загрузка залов».
class RoomLoadPieChart extends StatelessWidget {
  const RoomLoadPieChart({super.key, required this.slices});

  final List<RoomLoadPieSlice> slices;

  static const List<Color> colors = [
    Color(0xFF1976D2),
    Color(0xFFEF6C00),
    Color(0xFF2E7D32),
    Color(0xFF6A1B9A),
    Color(0xFF00838F),
    Color(0xFFC62828),
    Color(0xFF5D4037),
    Color(0xFF455A64),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final total = slices.fold<double>(0, (sum, slice) => sum + slice.value);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (slices.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Text(
              'Нет данных для диаграммы.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          )
        else ...[
          Center(
            child: SizedBox(
              width: 160,
              height: 160,
              child: CustomPaint(
                painter: _RoomLoadPiePainter(slices: slices, total: total),
              ),
            ),
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < slices.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 11,
                    height: 11,
                    margin: const EdgeInsets.only(top: 3),
                    decoration: BoxDecoration(
                      color: colors[i % colors.length],
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      slices[i].label,
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    slices[i].displayValue,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ],
    );
  }
}

class _RoomLoadPiePainter extends CustomPainter {
  const _RoomLoadPiePainter({required this.slices, required this.total});

  final List<RoomLoadPieSlice> slices;
  final double total;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);
    if (slices.isEmpty || total <= 0) {
      canvas.drawCircle(
        center,
        radius,
        Paint()..color = const Color(0xFFE0E0E0),
      );
      return;
    }
    var start = -math.pi / 2;
    for (var i = 0; i < slices.length; i++) {
      final sweep = slices[i].value / total * math.pi * 2;
      canvas.drawArc(
        rect,
        start,
        sweep,
        true,
        Paint()
          ..color = RoomLoadPieChart.colors[i % RoomLoadPieChart.colors.length]
          ..style = PaintingStyle.fill,
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _RoomLoadPiePainter oldDelegate) {
    return oldDelegate.slices != slices || oldDelegate.total != total;
  }
}
