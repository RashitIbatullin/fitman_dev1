import 'dart:math' as math;

import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';

/// Тепловая карта: дни недели × время суток.
class LessonStatsHeatmap extends StatelessWidget {
  const LessonStatsHeatmap({super.key, required this.cells});

  final List<LessonStatsHeatCell> cells;

  static const _weekdayLabels = [
    'Понедельник',
    'Вторник',
    'Среда',
    'Четверг',
    'Пятница',
    'Суббота',
    'Воскресенье',
  ];

  static const _slotLabels = [
    'Утро\n06–12',
    'День\n12–17',
    'Вечер\n17–22',
    'Ночь\n22–06',
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final map = <String, int>{
      for (final cell in cells)
        '${cell.weekday}:${cell.timeSlot}': cell.lessons,
    };
    var maxLessons = 0;
    for (final value in map.values) {
      maxLessons = math.max(maxLessons, value);
    }
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Table(
        defaultColumnWidth: const FixedColumnWidth(74),
        columnWidths: const {0: FixedColumnWidth(104)},
        defaultVerticalAlignment: TableCellVerticalAlignment.middle,
        border: TableBorder.all(
          color: scheme.outlineVariant.withValues(alpha: 0.7),
          width: 0.5,
        ),
        children: [
          TableRow(
            decoration: BoxDecoration(color: scheme.surfaceContainerHighest),
            children: [
              const SizedBox.shrink(),
              for (final label in _slotLabels)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 8,
                  ),
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          for (var weekday = 1; weekday <= 7; weekday++)
            TableRow(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 8,
                  ),
                  child: Text(
                    _weekdayLabels[weekday - 1],
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                for (var slot = 0; slot < 4; slot++)
                  _HeatCell(value: map['$weekday:$slot'] ?? 0, max: maxLessons),
              ],
            ),
        ],
      ),
    );
  }
}

class _HeatCell extends StatelessWidget {
  const _HeatCell({required this.value, required this.max});

  final int value;
  final int max;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final ratio = max <= 0 ? 0.0 : value / max;
    final background = value == 0
        ? scheme.surface
        : Color.lerp(
            scheme.primaryContainer.withValues(alpha: 0.35),
            scheme.primary,
            0.15 + ratio * 0.55,
          );
    final foreground = value == 0
        ? scheme.onSurfaceVariant
        : (ratio > 0.55 ? scheme.onPrimary : scheme.onPrimaryContainer);
    return Container(
      height: 44,
      color: background,
      alignment: Alignment.center,
      child: Text(
        value == 0 ? '—' : value.toString(),
        style: theme.textTheme.bodyMedium?.copyWith(
          color: foreground,
          fontWeight: value == 0 ? FontWeight.w400 : FontWeight.w600,
        ),
      ),
    );
  }
}
