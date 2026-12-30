import 'dart:math' as math;

import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';

/// Линейный график динамики клиентской базы по месяцам.
class ClientDynamicsChart extends StatelessWidget {
  const ClientDynamicsChart({super.key, required this.data});

  final List<ClientDynamicsMonth> data;

  static const _series = <_ChartSeries>[
    _ChartSeries('Новые', 'new', Color(0xFF1976D2)),
    _ChartSeries('Активные', 'active', Color(0xFF2E7D32)),
    _ChartSeries('Ушедшие', 'churned', Color(0xFFC62828)),
    _ChartSeries('На конец', 'total', Color(0xFF6A1B9A)),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (data.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Text(
          'Нет данных для графика.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 14,
          runSpacing: 6,
          children: [
            for (final series in _series)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: series.color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Text(series.title, style: theme.textTheme.bodySmall),
                ],
              ),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 220,
          child: CustomPaint(
            painter: _ClientDynamicsPainter(
              data: data,
              series: _series,
              gridColor: theme.colorScheme.outlineVariant,
              labelColor: theme.colorScheme.onSurfaceVariant,
              textStyle:
                  theme.textTheme.bodySmall ?? const TextStyle(fontSize: 11),
            ),
            child: const SizedBox.expand(),
          ),
        ),
      ],
    );
  }
}

class _ChartSeries {
  const _ChartSeries(this.title, this.key, this.color);

  final String title;
  final String key;
  final Color color;

  int valueOf(ClientDynamicsMonth month) => switch (key) {
    'new' => month.newClients,
    'active' => month.activeClients,
    'churned' => month.churnedClients,
    _ => month.totalClientsEnd,
  };
}

class _ClientDynamicsPainter extends CustomPainter {
  const _ClientDynamicsPainter({
    required this.data,
    required this.series,
    required this.gridColor,
    required this.labelColor,
    required this.textStyle,
  });

  final List<ClientDynamicsMonth> data;
  final List<_ChartSeries> series;
  final Color gridColor;
  final Color labelColor;
  final TextStyle textStyle;

  @override
  void paint(Canvas canvas, Size size) {
    const left = 34.0;
    const right = 8.0;
    const top = 8.0;
    const bottom = 24.0;
    final width = math.max(size.width - left - right, 1.0);
    final height = math.max(size.height - top - bottom, 1.0);

    var maxValue = 0;
    for (final month in data) {
      for (final item in series) {
        maxValue = math.max(maxValue, item.valueOf(month));
      }
    }
    if (maxValue <= 0) maxValue = 1;
    // Округление вверх до «красивого» шага, чтобы подписи были целыми.
    final step = _niceStep(maxValue);
    final upper = math.max(step, ((maxValue + step - 1) ~/ step) * step);

    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    for (var i = 0; i <= 2; i++) {
      final value = upper * i / 2;
      final y = top + height - height * i / 2;
      canvas.drawLine(Offset(left, y), Offset(left + width, y), gridPaint);
      _drawText(
        canvas,
        _formatInt(value.round()),
        Offset(0, y - 7),
        left - 5,
        alignRight: true,
      );
    }

    double xFor(int index) => data.length == 1
        ? left + width / 2
        : left + width * index / (data.length - 1);
    double yFor(int value) => top + height - height * value / upper;

    for (final item in series) {
      final path = Path();
      final points = <Offset>[];
      for (var i = 0; i < data.length; i++) {
        final point = Offset(xFor(i), yFor(item.valueOf(data[i])));
        points.add(point);
        if (i == 0) {
          path.moveTo(point.dx, point.dy);
        } else {
          path.lineTo(point.dx, point.dy);
        }
      }
      final paint = Paint()
        ..color = item.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      canvas.drawPath(path, paint);
      final dotPaint = Paint()..color = item.color;
      for (final point in points) {
        canvas.drawCircle(point, 3, dotPaint);
      }
    }

    final labelEvery = math.max(1, (data.length / 6).ceil());
    for (var i = 0; i < data.length; i++) {
      if (i % labelEvery != 0 && i != data.length - 1) continue;
      final label = _monthLabel(data[i].month);
      final x = xFor(i);
      _drawText(
        canvas,
        label,
        Offset(x - 24, top + height + 7),
        48,
        center: true,
      );
    }
  }

  String _monthLabel(String month) {
    if (month.length < 7) return month;
    final year = month.substring(2, 4);
    final monthNumber = int.tryParse(month.substring(5, 7)) ?? 0;
    const names = [
      'янв',
      'фев',
      'мар',
      'апр',
      'май',
      'июн',
      'июл',
      'авг',
      'сен',
      'окт',
      'ноя',
      'дек',
    ];
    final name = monthNumber >= 1 && monthNumber <= 12
        ? names[monthNumber - 1]
        : month;
    return '$name $year';
  }

  String _formatInt(int value) {
    final text = value.toString();
    if (text.length <= 3) return text;
    final buffer = StringBuffer();
    for (var i = 0; i < text.length; i++) {
      if (i > 0 && (text.length - i) % 3 == 0) buffer.write(' ');
      buffer.write(text[i]);
    }
    return buffer.toString();
  }

  int _niceStep(int maxValue) {
    if (maxValue <= 5) return 1;
    if (maxValue <= 10) return 2;
    if (maxValue <= 20) return 5;
    if (maxValue <= 50) return 10;
    if (maxValue <= 100) return 20;
    if (maxValue <= 500) return 100;
    return 500;
  }

  void _drawText(
    Canvas canvas,
    String text,
    Offset offset,
    double maxWidth, {
    bool alignRight = false,
    bool center = false,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: textStyle.copyWith(color: labelColor),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: maxWidth);
    var dx = offset.dx;
    if (alignRight) dx = offset.dx + maxWidth - painter.width;
    if (center) dx = offset.dx + (maxWidth - painter.width) / 2;
    painter.paint(canvas, Offset(dx, offset.dy));
  }

  @override
  bool shouldRepaint(covariant _ClientDynamicsPainter oldDelegate) {
    return oldDelegate.data != data || oldDelegate.labelColor != labelColor;
  }
}
