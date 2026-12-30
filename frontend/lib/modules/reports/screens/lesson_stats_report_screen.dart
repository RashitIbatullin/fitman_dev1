import 'package:fitman_common/fitman_common.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/api_service.dart';
import '../../../utils/center_time.dart';
import '../../../utils/export_actions.dart';
import '../../../utils/export_file_format.dart';
import '../../../widgets/export_menu_button.dart';
import '../../../widgets/report_info_dialog.dart';
import '../lesson_stats_export.dart';
import '../lesson_stats_info.dart';
import '../providers/report_providers.dart';
import '../widgets/lesson_stats_heatmap.dart';

enum _LessonStatsPreset { month, quarter, year }

/// Помещения, доступные в фильтре зала: активные и с учётом загрузки.
List<Room> roomsForLessonStatsFilter(List<Room> rooms) {
  return rooms.where((room) => room.isActive && room.isLoadTracked).toList();
}

/// Отчёт «Статистика занятий».
class LessonStatsReportScreen extends ConsumerStatefulWidget {
  final DateTime? initialAnchor;

  const LessonStatsReportScreen({super.key, this.initialAnchor});

  @override
  ConsumerState<LessonStatsReportScreen> createState() =>
      _LessonStatsReportScreenState();
}

class _LessonStatsReportScreenState
    extends ConsumerState<LessonStatsReportScreen> {
  static const List<String> _monthNames = [
    'Январь',
    'Февраль',
    'Март',
    'Апрель',
    'Май',
    'Июнь',
    'Июль',
    'Август',
    'Сентябрь',
    'Октябрь',
    'Ноябрь',
    'Декабрь',
  ];

  late DateTime _anchor;
  _LessonStatsPreset _preset = _LessonStatsPreset.month;
  int? _format;
  String? _roomId;
  List<Room> _rooms = const [];
  bool _busy = false;
  bool _exporting = false;

  @override
  void initState() {
    super.initState();
    final now = CenterTime.now();
    final initial = widget.initialAnchor ?? DateTime(now.year, now.month, 1);
    _anchor = DateTime(initial.year, initial.month, 1);
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadRooms());
  }

  Future<void> _loadRooms() async {
    try {
      final rooms = await ApiService.getAllRooms(isArchived: false);
      if (mounted) {
        setState(() => _rooms = roomsForLessonStatsFilter(rooms));
      }
    } catch (_) {
      // Фильтр зала необязателен.
    }
  }

  DateTime get _currentMonth {
    final now = CenterTime.now();
    return DateTime(now.year, now.month, 1);
  }

  ({DateTime start, DateTime end}) get _period => _periodFor(_anchor, _preset);

  LessonStatsQuery get _query => LessonStatsQuery(
    startDate: _isoDate(_period.start),
    endDate: _isoDate(_period.end),
    format: _format,
    roomId: _roomId,
  );

  static ({DateTime start, DateTime end}) _periodFor(
    DateTime anchor,
    _LessonStatsPreset preset,
  ) {
    switch (preset) {
      case _LessonStatsPreset.month:
        return (
          start: DateTime(anchor.year, anchor.month, 1),
          end: DateTime(anchor.year, anchor.month + 1, 0),
        );
      case _LessonStatsPreset.quarter:
        final quarterStart = ((anchor.month - 1) ~/ 3) * 3 + 1;
        return (
          start: DateTime(anchor.year, quarterStart, 1),
          end: DateTime(anchor.year, quarterStart + 3, 0),
        );
      case _LessonStatsPreset.year:
        return (
          start: DateTime(anchor.year, 1, 1),
          end: DateTime(anchor.year, 12, 31),
        );
    }
  }

  DateTime _shiftedAnchor(int direction) {
    switch (_preset) {
      case _LessonStatsPreset.month:
        return DateTime(_anchor.year, _anchor.month + direction, 1);
      case _LessonStatsPreset.quarter:
        return DateTime(_anchor.year, _anchor.month + direction * 3, 1);
      case _LessonStatsPreset.year:
        return DateTime(_anchor.year + direction, _anchor.month, 1);
    }
  }

  bool get _canGoNext {
    final nextStart = _periodFor(_shiftedAnchor(1), _preset).start;
    return !nextStart.isAfter(_currentMonth);
  }

  @override
  Widget build(BuildContext context) {
    final query = _query;
    final reportAsync = ref.watch(lessonStatsReportProvider(query));
    final report = reportAsync.valueOrNull;
    final compact = MediaQuery.sizeOf(context).width < 700;
    final canExport = report != null && !reportAsync.isLoading && !_exporting;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Статистика занятий',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
        actions: [
          const ReportInfoButton(
            title: lessonStatsInfoTitle,
            sections: lessonStatsInfoSections,
          ),
          if (!compact)
            IconButton(
              tooltip: 'Обновить',
              onPressed: reportAsync.isLoading
                  ? null
                  : () => ref.invalidate(lessonStatsReportProvider(query)),
              icon: const Icon(Icons.refresh),
            ),
          ExportMenuButton(
            enabled: canExport,
            itemKeyPrefix: 'lesson-stats',
            onSelected: (format) {
              final current = report;
              if (current != null) _exportReport(current, format);
            },
          ),
          if (report?.canRebuild == true)
            IconButton(
              tooltip: 'Пересчитать снимок',
              onPressed: _busy ? null : _rebuild,
              icon: const Icon(Icons.calculate_outlined),
            ),
        ],
      ),
      body: reportAsync.when(
        data: (report) => _buildContent(context, report, compact: compact),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Не удалось загрузить отчёт: $error',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () =>
                      ref.invalidate(lessonStatsReportProvider(_query)),
                  child: const Text('Повторить'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    LessonStatsReport report, {
    required bool compact,
  }) {
    final theme = Theme.of(context);
    final metrics = report.metrics;
    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(lessonStatsReportProvider(_query));
        await ref.read(lessonStatsReportProvider(_query).future);
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildPeriodCard(context),
            if (report.isProvisional) ...[
              const SizedBox(height: 10),
              _buildProvisionalBanner(context),
            ],
            const SizedBox(height: 12),
            if (compact)
              _buildCompactSummary(context, report)
            else
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _KpiCard(
                    title: 'Занятий за период',
                    value: _formatInt(metrics.totalLessons),
                    icon: Icons.event_note_outlined,
                  ),
                  _KpiCard(
                    title: 'Отмены и переносы',
                    value:
                        '${_formatDecimal(metrics.canceledOrRescheduledPercent)} %',
                    icon: Icons.event_busy_outlined,
                  ),
                  _KpiCard(
                    title: 'Среднее участников',
                    value: _formatDecimal(metrics.averageGroupParticipants),
                    icon: Icons.groups_outlined,
                  ),
                  _KpiCard(
                    title: 'Отменено / перенесено',
                    value: _formatInt(metrics.canceledOrRescheduledLessons),
                    icon: Icons.cancel_schedule_send_outlined,
                  ),
                  _KpiCard(
                    title: 'Групповых проведено',
                    value: _formatInt(metrics.completedGroupLessons),
                    icon: Icons.sports_gymnastics_outlined,
                  ),
                  _KpiCard(
                    title: 'Участников в группах',
                    value: _formatInt(metrics.groupParticipants),
                    icon: Icons.people_outline,
                  ),
                ],
              ),
            const SizedBox(height: 14),
            _buildBreakdownCard(
              context,
              title: 'По типам занятий',
              items: report.formatDistribution,
            ),
            const SizedBox(height: 14),
            _buildBreakdownCard(
              context,
              title: 'По направлениям',
              items: report.goalDistribution,
            ),
            const SizedBox(height: 14),
            _buildHeatmapCard(context, report),
            const SizedBox(height: 12),
            Text(
              _snapshotCaption(report),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPeriodCard(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 6, 4, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: 'Предыдущий период',
                  onPressed: () => _changePeriod(-1),
                  icon: const Icon(Icons.chevron_left),
                ),
                Expanded(
                  child: Text(
                    _periodLabel(_period.start),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Следующий период',
                  onPressed: _canGoNext ? () => _changePeriod(1) : null,
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<_LessonStatsPreset>(
                  key: const ValueKey('lesson-stats-preset'),
                  value: _preset,
                  isExpanded: true,
                  items: const [
                    DropdownMenuItem(
                      value: _LessonStatsPreset.month,
                      child: Text('Месяц'),
                    ),
                    DropdownMenuItem(
                      value: _LessonStatsPreset.quarter,
                      child: Text('Квартал'),
                    ),
                    DropdownMenuItem(
                      value: _LessonStatsPreset.year,
                      child: Text('Год'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => _preset = value);
                  },
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 2, 12, 0),
              child: Wrap(
                spacing: 12,
                runSpacing: 6,
                children: [
                  SizedBox(width: 240, child: _buildFormatFilter()),
                  SizedBox(width: 240, child: _buildRoomFilter()),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFormatFilter() {
    return InputDecorator(
      decoration: const InputDecoration(
        labelText: 'Тип занятия',
        border: OutlineInputBorder(),
        isDense: true,
        contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int?>(
          key: const ValueKey('lesson-stats-format-filter'),
          value: _format,
          isExpanded: true,
          isDense: true,
          items: const [
            DropdownMenuItem<int?>(value: null, child: Text('Все типы')),
            DropdownMenuItem<int?>(value: 1, child: Text('Индивидуальные')),
            DropdownMenuItem<int?>(value: 2, child: Text('Мини-группы')),
            DropdownMenuItem<int?>(value: 3, child: Text('Групповые')),
          ],
          onChanged: (value) => setState(() => _format = value),
        ),
      ),
    );
  }

  Widget _buildRoomFilter() {
    final hasValue =
        _roomId != null && _rooms.any((room) => room.id == _roomId);
    return InputDecorator(
      decoration: const InputDecoration(
        labelText: 'Зал',
        border: OutlineInputBorder(),
        isDense: true,
        contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String?>(
          key: const ValueKey('lesson-stats-room-filter'),
          value: hasValue ? _roomId : null,
          isExpanded: true,
          isDense: true,
          items: [
            const DropdownMenuItem<String?>(
              value: null,
              child: Text('Все залы'),
            ),
            for (final room in _rooms)
              DropdownMenuItem<String?>(
                value: room.id,
                child: Text(room.name, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: (value) => setState(() => _roomId = value),
        ),
      ),
    );
  }

  Widget _buildProvisionalBanner(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      color: scheme.tertiaryContainer,
      child: ListTile(
        leading: Icon(Icons.info_outline, color: scheme.onTertiaryContainer),
        title: Text(
          'Период ещё не закрыт',
          style: TextStyle(
            color: scheme.onTertiaryContainer,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          'Данные предварительные: в периоде есть текущий месяц. '
          'Пересчитайте снимок после изменений.',
          style: TextStyle(color: scheme.onTertiaryContainer),
        ),
      ),
    );
  }

  Widget _buildCompactSummary(BuildContext context, LessonStatsReport report) {
    final metrics = report.metrics;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      child: Text(
        'Занятий: ${_formatInt(metrics.totalLessons)} · '
        'Отмены/переносы: '
        '${_formatDecimal(metrics.canceledOrRescheduledPercent)} % · '
        'Ср. участников: '
        '${_formatDecimal(metrics.averageGroupParticipants)} · '
        'Групповых: ${_formatInt(metrics.completedGroupLessons)}',
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w700,
          height: 1.35,
        ),
      ),
    );
  }

  Widget _buildBreakdownCard(
    BuildContext context, {
    required String title,
    required List<LessonStatsBreakdown> items,
  }) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            if (items.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Text(
                  'Нет данных за период.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              )
            else
              for (final item in items)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.label,
                          style: theme.textTheme.bodyMedium,
                        ),
                      ),
                      SizedBox(
                        width: 48,
                        child: Text(
                          _formatInt(item.count),
                          textAlign: TextAlign.right,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 64,
                        child: Text(
                          '${_formatDecimal(item.sharePercent)} %',
                          textAlign: TextAlign.right,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeatmapCard(BuildContext context, LessonStatsReport report) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Загрузка по дням и времени',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Количество неотменённых занятий по дням недели и времени суток',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 10),
            LessonStatsHeatmap(cells: report.heatmap),
          ],
        ),
      ),
    );
  }

  void _changePeriod(int direction) {
    if (direction > 0 && !_canGoNext) return;
    setState(() => _anchor = _shiftedAnchor(direction));
  }

  Future<void> _rebuild() async {
    setState(() => _busy = true);
    try {
      final period = _period;
      await ApiService.rebuildLessonStatsReport(
        startDate: _isoDate(period.start),
        endDate: _isoDate(period.end),
        format: _format,
        roomId: _roomId,
      );
      if (!mounted) return;
      ref.invalidate(lessonStatsReportProvider(_query));
      await ref.read(lessonStatsReportProvider(_query).future);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Снимок за ${_periodLabel(period.start)} пересчитан'),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось пересчитать снимок: $error')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _exportReport(
    LessonStatsReport report,
    ExportFileFormat format,
  ) async {
    setState(() => _exporting = true);
    try {
      final exportedAt = CenterTime.now();
      final fileName = lessonStatsExportFileName(format, exportedAt);
      final bytes = await buildLessonStatsExport(
        report,
        format,
        formatLabel: _formatLabel(_format),
        roomName: _roomName(_roomId),
      );
      final uri = await FilePicker.saveFile(
        fileName: fileName,
        bytes: bytes,
        mimeType: format.mimeType,
        dialogTitle: 'Экспорт отчёта в ${format.label}',
      );
      if (!mounted) return;
      if (kIsWeb || uri != null) {
        showExportSavedSnackBar(
          context: context,
          formatLabel: format.label,
          onShare: () => _shareReport(report, format, bytes, fileName),
        );
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось экспортировать отчёт: $error')),
      );
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _shareReport(
    LessonStatsReport report,
    ExportFileFormat format,
    Uint8List bytes,
    String fileName,
  ) async {
    try {
      await shareExportedFile(
        context: context,
        bytes: bytes,
        format: format,
        fileName: fileName,
        title:
            'Статистика занятий — ${report.periodStart} — ${report.periodEnd}',
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Не удалось открыть или поделиться файлом: $error'),
        ),
      );
    }
  }

  String _formatLabel(int? format) {
    switch (format) {
      case 1:
        return 'Индивидуальные';
      case 2:
        return 'Мини-группы';
      case 3:
        return 'Групповые';
      default:
        return 'Все типы';
    }
  }

  String? _roomName(String? roomId) {
    if (roomId == null) return null;
    for (final room in _rooms) {
      if (room.id == roomId) return room.name;
    }
    return null;
  }

  String _snapshotCaption(LessonStatsReport report) {
    final generated = CenterTime.from(report.generatedAt);
    final when =
        '${generated.day.toString().padLeft(2, '0')}.'
        '${generated.month.toString().padLeft(2, '0')}.'
        '${generated.year} '
        '${generated.hour.toString().padLeft(2, '0')}:'
        '${generated.minute.toString().padLeft(2, '0')}';
    return 'Снимок построен $when. '
        'Период: ${report.periodStart} — ${report.periodEnd}.';
  }

  String _isoDate(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  String _periodLabel(DateTime start) {
    switch (_preset) {
      case _LessonStatsPreset.month:
        return '${_monthNames[start.month - 1]} ${start.year}';
      case _LessonStatsPreset.quarter:
        final quarter = ((start.month - 1) ~/ 3) + 1;
        return '$quarter квартал ${start.year}';
      case _LessonStatsPreset.year:
        return '${start.year} год';
    }
  }

  String _formatInt(int value) {
    final text = value.toString();
    final sign = value < 0 ? '-' : '';
    final digits = text.startsWith('-') ? text.substring(1) : text;
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(' ');
      buffer.write(digits[i]);
    }
    return '$sign$buffer';
  }

  String _formatDecimal(double value) =>
      value.toStringAsFixed(1).replaceAll('.', ',');
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.title,
    required this.value,
    required this.icon,
  });

  final String title;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: 180,
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, size: 16, color: theme.colorScheme.primary),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
