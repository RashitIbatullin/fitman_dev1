import 'dart:math' as math;

import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';

/// Столбчатая диаграмма потреблённых и затраченных калорий по месяцам.
class ClientProgressCaloriesChart extends StatelessWidget {
  const ClientProgressCaloriesChart({super.key, required this.data});

  final List<ClientProgressChartPoint> data;

  static const _consumedColor = Color(0xFF1976D2);
  static const _burnedColor = Color(0xFFEF6C00);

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
    var maxValue = 1;
    for (final point in data) {
      maxValue = math.max(maxValue, point.caloriesConsumed);
      maxValue = math.max(maxValue, point.caloriesBurned);
    }
    final barWidth = data.length > 6 ? 5.0 : 9.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 14,
          runSpacing: 6,
          children: [
            _Legend(color: _consumedColor, title: 'Потреблено'),
            _Legend(color: _burnedColor, title: 'Затрачено'),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 170,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final point in data)
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          _Bar(
                            width: barWidth,
                            height: point.caloriesConsumed == 0
                                ? 0
                                : math.max(
                                    2,
                                    110 * point.caloriesConsumed / maxValue,
                                  ),
                            color: _consumedColor,
                          ),
                          const SizedBox(width: 3),
                          _Bar(
                            width: barWidth,
                            height: point.caloriesBurned == 0
                                ? 0
                                : math.max(
                                    2,
                                    110 * point.caloriesBurned / maxValue,
                                  ),
                            color: _burnedColor,
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Text(
                        _monthLabel(point.month),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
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
}

class _Bar extends StatelessWidget {
  const _Bar({required this.width, required this.height, required this.color});

  final double width;
  final double height;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(2)),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.title});

  final Color color;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(title, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}
