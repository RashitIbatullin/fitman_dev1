import 'package:flutter/material.dart';

import '../utils/export_file_format.dart';

/// Цветная плашка формата в меню экспорта.
class ExportFormatBadge extends StatelessWidget {
  const ExportFormatBadge({super.key, required this.format});

  final ExportFileFormat format;

  Color get _color => switch (format) {
    ExportFileFormat.pdf => const Color(0xFFD32F2F),
    ExportFileFormat.xlsx => const Color(0xFF1D6F42),
    ExportFileFormat.csv => const Color(0xFF00796B),
  };

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 28,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: _color,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        format.label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 9,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}

/// Кнопка с выпадающим меню экспорта PDF / XLSX / CSV.
class ExportMenuButton extends StatelessWidget {
  const ExportMenuButton({
    super.key,
    required this.onSelected,
    this.enabled = true,
    this.compact = true,
    this.tooltip = 'Экспорт',
    this.label = 'Экспорт',
    this.itemKeyPrefix = 'export',
  });

  final ValueChanged<ExportFileFormat> onSelected;
  final bool enabled;

  /// Компактный вид для AppBar: иконка выгрузки со стрелкой.
  final bool compact;
  final String tooltip;
  final String label;
  final String itemKeyPrefix;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final iconData = IconTheme.of(
      context,
    ).copyWith(color: enabled ? null : theme.disabledColor);

    final Widget child;
    if (compact) {
      child = Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: IconTheme(
          data: iconData,
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.download_outlined),
              Icon(Icons.arrow_drop_down),
            ],
          ),
        ),
      );
    } else {
      child = Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          border: Border.all(
            color: enabled
                ? theme.colorScheme.outline
                : theme.disabledColor.withValues(alpha: 0.5),
          ),
          borderRadius: BorderRadius.circular(8),
        ),
        child: IconTheme(
          data: iconData,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.download_outlined, size: 18),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(color: enabled ? null : theme.disabledColor),
              ),
              const Icon(Icons.arrow_drop_down, size: 20),
            ],
          ),
        ),
      );
    }

    return PopupMenuButton<ExportFileFormat>(
      tooltip: tooltip,
      enabled: enabled,
      onSelected: onSelected,
      itemBuilder: (context) => [
        for (final format in ExportFileFormat.values)
          PopupMenuItem<ExportFileFormat>(
            key: ValueKey('$itemKeyPrefix-export-${format.extension}'),
            value: format,
            child: Row(
              children: [
                ExportFormatBadge(format: format),
                const SizedBox(width: 10),
                Text(format.label),
              ],
            ),
          ),
      ],
      child: child,
    );
  }
}
