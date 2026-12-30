import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Раздел справки отчёта: заголовок и список тезисов.
class ReportInfoSectionData {
  const ReportInfoSectionData({required this.title, required this.bullets});

  final String title;
  final List<String> bullets;
}

/// Маленькая синяя круглая кнопка «i».
class ReportInfoIcon extends StatelessWidget {
  const ReportInfoIcon({super.key, this.size = 24});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: Color(0xFF1976D2),
        shape: BoxShape.circle,
      ),
      child: Text(
        'i',
        style: TextStyle(
          color: Colors.white,
          fontSize: size * 0.62,
          fontWeight: FontWeight.w800,
          height: 1,
        ),
      ),
    );
  }
}

/// Готовая кнопка AppBar, открывающая справку отчёта.
class ReportInfoButton extends StatelessWidget {
  const ReportInfoButton({
    super.key,
    required this.title,
    required this.sections,
    this.tooltip = 'О отчёте',
  });

  final String title;
  final List<ReportInfoSectionData> sections;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: () => showDialog<void>(
        context: context,
        builder: (dialogContext) =>
            ReportInfoDialog(title: title, sections: sections),
      ),
      icon: const ReportInfoIcon(),
    );
  }
}

/// Попап с описанием отчёта: текст выделяется, внизу — «Копировать».
class ReportInfoDialog extends StatelessWidget {
  const ReportInfoDialog({
    super.key,
    required this.title,
    required this.sections,
  });

  final String title;
  final List<ReportInfoSectionData> sections;

  String get _plainText {
    final buffer = StringBuffer()
      ..writeln(title)
      ..writeln();
    for (final section in sections) {
      buffer.writeln(section.title);
      for (final bullet in section.bullets) {
        buffer.writeln('• $bullet');
      }
      buffer.writeln();
    }
    return buffer.toString().trimRight();
  }

  Future<void> _copy(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: _plainText));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Описание отчёта скопировано в буфер обмена'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Row(
        children: [
          const ReportInfoIcon(size: 28),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              title,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: SelectionArea(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final section in sections)
                  _ReportInfoSection(value: section),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton.icon(
          key: const ValueKey('report-info-copy'),
          onPressed: () => _copy(context),
          icon: const Icon(Icons.copy_outlined, size: 18),
          label: const Text('Копировать'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Закрыть'),
        ),
      ],
    );
  }
}

class _ReportInfoSection extends StatelessWidget {
  const _ReportInfoSection({required this.value});

  final ReportInfoSectionData value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value.title,
            style: theme.textTheme.titleSmall?.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          for (final bullet in value.bullets)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('•  ', style: theme.textTheme.bodyMedium),
                  Expanded(
                    child: Text(
                      bullet,
                      style: theme.textTheme.bodyMedium?.copyWith(height: 1.35),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
