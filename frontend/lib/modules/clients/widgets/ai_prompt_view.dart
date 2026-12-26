import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Легковесный рендер Markdown для рекомендаций и промптов: заголовки,
/// маркированные списки, жирный текст, код и горизонтальные разделители.
class MarkdownText extends StatelessWidget {
  const MarkdownText({
    super.key,
    required this.text,
    this.selectable = true,
  });

  final String text;
  final bool selectable;

  @override
  Widget build(BuildContext context) {
    final base = DefaultTextStyle.of(context).style;
    final span = TextSpan(
      style: base,
      children: _buildMarkdownSpans(context, text, base),
    );
    return selectable ? SelectableText.rich(span) : Text.rich(span);
  }
}

List<InlineSpan> _buildMarkdownSpans(
  BuildContext context,
  String source,
  TextStyle base,
) {
  final spans = <InlineSpan>[];
  final lines = source.replaceAll('\r\n', '\n').split('\n');
  final headingPattern = RegExp(r'^(#{1,6})\s+(.*)$');
  final bulletPattern = RegExp(r'^\s*[-*]\s+(.*)$');
  final dividerPattern = RegExp(r'^\s*([-*_])\1{2,}\s*$');
  for (final rawLine in lines) {
    final trimmed = rawLine.trim();
    if (dividerPattern.hasMatch(trimmed)) {
      spans.add(
        TextSpan(
          text: '────────────────────\n',
          style: base.copyWith(color: Theme.of(context).dividerColor),
        ),
      );
      continue;
    }
    final heading = headingPattern.firstMatch(trimmed);
    if (heading != null) {
      final level = heading.group(1)!.length;
      final factor = level == 1 ? 1.25 : (level == 2 ? 1.12 : 1.05);
      final style = base.copyWith(
        fontSize: (base.fontSize ?? 14) * factor,
        fontWeight: FontWeight.bold,
      );
      spans.addAll(_inlineMarkdownSpans(heading.group(2)!.trim(), style));
      spans.add(const TextSpan(text: '\n'));
      continue;
    }
    final bullet = bulletPattern.firstMatch(rawLine);
    if (bullet != null) {
      spans.add(TextSpan(text: '• ', style: base));
      spans.addAll(_inlineMarkdownSpans(bullet.group(1)!.trim(), base));
      spans.add(const TextSpan(text: '\n'));
      continue;
    }
    spans.addAll(_inlineMarkdownSpans(rawLine, base));
    spans.add(const TextSpan(text: '\n'));
  }
  return spans;
}

List<InlineSpan> _inlineMarkdownSpans(String source, TextStyle base) {
  final spans = <InlineSpan>[];
  final pattern = RegExp(r'\*\*(.+?)\*\*|`(.+?)`');
  var cursor = 0;
  for (final match in pattern.allMatches(source)) {
    if (match.start > cursor) {
      spans.add(TextSpan(text: source.substring(cursor, match.start), style: base));
    }
    if (match.group(1) != null) {
      spans.add(
        TextSpan(
          text: match.group(1),
          style: base.copyWith(fontWeight: FontWeight.bold),
        ),
      );
    } else {
      spans.add(
        TextSpan(
          text: match.group(2),
          style: base.copyWith(fontFamily: 'monospace'),
        ),
      );
    }
    cursor = match.end;
  }
  if (cursor < source.length) {
    spans.add(TextSpan(text: source.substring(cursor), style: base));
  }
  return spans;
}

class AiPromptView extends StatelessWidget {
  final String simplePrompt;
  final String professionalPrompt;
  final bool isStaff;

  const AiPromptView({
    super.key,
    required this.simplePrompt,
    required this.professionalPrompt,
    required this.isStaff,
  });

  @override
  Widget build(BuildContext context) {
    if (isStaff) {
      // Staff view with tabs
      return DefaultTabController(
        length: 2,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 24),
            Text(
              'Промпт для ИИ',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            const TabBar(
              tabs: [
                Tab(text: 'Для клиента'),
                Tab(text: 'Для сотрудника'),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 350,
              child: TabBarView(
                children: [
                  _PromptTab(prompt: simplePrompt),
                  _PromptTab(prompt: professionalPrompt),
                ],
              ),
            ),
          ],
        ),
      );
    } else {
      // Client view without tabs
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 24),
          Text(
            'Промпт для ИИ',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 350,
            child: _PromptTab(prompt: simplePrompt),
          ),
        ],
      );
    }
  }
}

class _PromptTab extends StatelessWidget {
  final String prompt;

  const _PromptTab({required this.prompt});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0).copyWith(right: 48),
            child: SingleChildScrollView(
              child: MarkdownText(text: prompt),
            ),
          ),
          Positioned(
            top: 8,
            right: 8,
            child: IconButton(
              icon: const Icon(Icons.copy),
              onPressed: () {
                Clipboard.setData(ClipboardData(text: prompt));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Промпт скопирован в буфер обмена.'),
                    duration: Duration(seconds: 2),
                  ),
                );
              },
              tooltip: 'Копировать промпт',
            ),
          ),
        ],
      ),
    );
  }
}
