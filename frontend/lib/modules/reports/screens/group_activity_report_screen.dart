import 'package:file_picker/file_picker.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/api_service.dart';
import '../../../utils/center_time.dart';
import '../../../utils/export_actions.dart';
import '../../../utils/export_file_format.dart';
import '../../../widgets/export_menu_button.dart';
import '../../../widgets/report_info_dialog.dart';
import '../group_activity_export.dart';
import '../group_activity_info.dart';
import '../providers/report_providers.dart';

enum _GroupActivityPreset { month, quarter, year }

/// Отчёт «Группы: состав и посещаемость».
class GroupActivityReportScreen extends ConsumerStatefulWidget {
  final DateTime? initialAnchor;
  const GroupActivityReportScreen({super.key, this.initialAnchor});

  @override
  ConsumerState<GroupActivityReportScreen> createState() =>
      _GroupActivityReportScreenState();
}

class _GroupActivityReportScreenState
    extends ConsumerState<GroupActivityReportScreen> {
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
  _GroupActivityPreset _preset = _GroupActivityPreset.month;
  final ScrollController _tableController = ScrollController();
  bool _busy = false;
  bool _exporting = false;

  @override
  void initState() {
    super.initState();
    final now = CenterTime.now();
    final initial = widget.initialAnchor ?? DateTime(now.year, now.month, 1);
    _anchor = DateTime(initial.year, initial.month, 1);
  }

  @override
  void dispose() {
    _tableController.dispose();
    super.dispose();
  }

  DateTime get _currentMonth {
    final now = CenterTime.now();
    return DateTime(now.year, now.month, 1);
  }

  ({DateTime start, DateTime end}) get _period => _periodFor(_anchor, _preset);

  GroupActivityQuery get _query => GroupActivityQuery(
    startDate: _isoDate(_period.start),
    endDate: _isoDate(_period.end),
  );

  static ({DateTime start, DateTime end}) _periodFor(
    DateTime anchor,
    _GroupActivityPreset preset,
  ) {
    switch (preset) {
      case _GroupActivityPreset.month:
        return (
          start: DateTime(anchor.year, anchor.month, 1),
          end: DateTime(anchor.year, anchor.month + 1, 0),
        );
      case _GroupActivityPreset.quarter:
        final quarterStart = ((anchor.month - 1) ~/ 3) * 3 + 1;
        return (
          start: DateTime(anchor.year, quarterStart, 1),
          end: DateTime(anchor.year, quarterStart + 3, 0),
        );
      case _GroupActivityPreset.year:
        return (
          start: DateTime(anchor.year, 1, 1),
          end: DateTime(anchor.year, 12, 31),
        );
    }
  }

  DateTime _shiftedAnchor(int direction) {
    switch (_preset) {
      case _GroupActivityPreset.month:
        return DateTime(_anchor.year, _anchor.month + direction, 1);
      case _GroupActivityPreset.quarter:
        return DateTime(_anchor.year, _anchor.month + direction * 3, 1);
      case _GroupActivityPreset.year:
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
    final reportAsync = ref.watch(groupActivityReportProvider(query));
    final report = reportAsync.valueOrNull;
    final compact = MediaQuery.sizeOf(context).width < 700;
    final canExport = report != null && !reportAsync.isLoading && !_exporting;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Группы: состав и посещаемость',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
        actions: [
          const ReportInfoButton(
            title: groupActivityInfoTitle,
            sections: groupActivityInfoSections,
          ),
          if (!compact)
            IconButton(
              tooltip: 'Обновить',
              onPressed: reportAsync.isLoading
                  ? null
                  : () => ref.invalidate(groupActivityReportProvider(query)),
              icon: const Icon(Icons.refresh),
            ),
          ExportMenuButton(
            enabled: canExport,
            itemKeyPrefix: 'group-activity',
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
                      ref.invalidate(groupActivityReportProvider(_query)),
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
    GroupActivityReport report, {
    required bool compact,
  }) {
    final theme = Theme.of(context);
    final m = report.metrics;
    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(groupActivityReportProvider(_query));
        await ref.read(groupActivityReportProvider(_query).future);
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
                    title: 'Групп',
                    value: _formatInt(m.totalGroups),
                    icon: Icons.groups_outlined,
                  ),
                  _KpiCard(
                    title: 'Участников',
                    value: _formatInt(m.totalMembers),
                    icon: Icons.people_outline,
                  ),
                  _KpiCard(
                    title: 'Средняя заполненность',
                    value: '${_formatDecimal(m.averageFillPercent)} %',
                    icon: Icons.percent_outlined,
                  ),
                  _KpiCard(
                    title: 'Проведено занятий',
                    value: _formatInt(m.completedLessons),
                    icon: Icons.event_available_outlined,
                  ),
                  _KpiCard(
                    title: 'Посещений',
                    value: _formatInt(m.attendedCount),
                    icon: Icons.fact_check_outlined,
                  ),
                  _KpiCard(
                    title: 'Посещаемость',
                    value: '${_formatDecimal(m.attendancePercent)} %',
                    icon: Icons.insights_outlined,
                  ),
                ],
              ),
            const SizedBox(height: 14),
            _buildTableCard(context, report),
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
                child: DropdownButton<_GroupActivityPreset>(
                  key: const ValueKey('group-activity-preset'),
                  value: _preset,
                  isExpanded: true,
                  items: const [
                    DropdownMenuItem(
                      value: _GroupActivityPreset.month,
                      child: Text('Месяц'),
                    ),
                    DropdownMenuItem(
                      value: _GroupActivityPreset.quarter,
                      child: Text('Квартал'),
                    ),
                    DropdownMenuItem(
                      value: _GroupActivityPreset.year,
                      child: Text('Год'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => _preset = value);
                  },
                ),
              ),
            ),
          ],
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

  Widget _buildCompactSummary(
    BuildContext context,
    GroupActivityReport report,
  ) {
    final m = report.metrics;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      child: Text(
        'Групп: ${m.totalGroups} · Участников: ${m.totalMembers} · '
        'Заполненность: ${_formatDecimal(m.averageFillPercent)} % · '
        'Проведено: ${m.completedLessons} · Посещений: ${m.attendedCount}',
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w700,
          height: 1.35,
        ),
      ),
    );
  }

  Widget _buildTableCard(BuildContext context, GroupActivityReport report) {
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: report.groups.isEmpty
          ? Padding(
              padding: const EdgeInsets.all(20),
              child: Center(child: Text('Нет данных за период.')),
            )
          : ScrollConfiguration(
              behavior: ScrollConfiguration.of(context).copyWith(
                dragDevices: const {
                  PointerDeviceKind.touch,
                  PointerDeviceKind.mouse,
                  PointerDeviceKind.trackpad,
                  PointerDeviceKind.stylus,
                  PointerDeviceKind.invertedStylus,
                },
              ),
              child: Scrollbar(
                controller: _tableController,
                thumbVisibility: true,
                trackVisibility: true,
                interactive: true,
                child: SingleChildScrollView(
                  key: const ValueKey('group-activity-table'),
                  controller: _tableController,
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.only(bottom: 14),
                  child: DataTable(
                    columnSpacing: 18,
                    horizontalMargin: 14,
                    headingRowHeight: 46,
                    dataRowMinHeight: 44,
                    dataRowMaxHeight: 60,
                    columns: const [
                      DataColumn(
                        label: Text('Группа'),
                        columnWidth: FixedColumnWidth(230),
                      ),
                      DataColumn(
                        label: Text('Участники'),
                        numeric: true,
                        columnWidth: FixedColumnWidth(160),
                      ),
                      DataColumn(
                        label: Text('Мест'),
                        numeric: true,
                        columnWidth: FixedColumnWidth(100),
                      ),
                      DataColumn(
                        label: Text('Заполн., %'),
                        numeric: true,
                        columnWidth: FixedColumnWidth(190),
                      ),
                      DataColumn(
                        label: Text('Проведено'),
                        numeric: true,
                        columnWidth: FixedColumnWidth(160),
                      ),
                      DataColumn(
                        label: Text('Посещений'),
                        numeric: true,
                        columnWidth: FixedColumnWidth(160),
                      ),
                      DataColumn(
                        label: Text('Посещаемость'),
                        numeric: true,
                        columnWidth: FixedColumnWidth(220),
                      ),
                    ],
                    rows: [
                      for (final item in report.groups)
                        DataRow(
                          cells: [
                            DataCell(
                              Text(
                                item.groupName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            DataCell(Text(_formatInt(item.membersCount))),
                            DataCell(Text(_formatInt(item.maxParticipants))),
                            DataCell(
                              Text('${_formatDecimal(item.fillPercent)} %'),
                            ),
                            DataCell(Text(_formatInt(item.completedLessons))),
                            DataCell(Text(_formatInt(item.attendedCount))),
                            DataCell(
                              Text(
                                '${_formatDecimal(item.attendancePercent)} %',
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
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
      await ApiService.rebuildGroupActivityReport(
        startDate: _isoDate(period.start),
        endDate: _isoDate(period.end),
      );
      if (!mounted) return;
      ref.invalidate(groupActivityReportProvider(_query));
      await ref.read(groupActivityReportProvider(_query).future);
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
    GroupActivityReport report,
    ExportFileFormat format,
  ) async {
    setState(() => _exporting = true);
    try {
      final exportedAt = CenterTime.now();
      final fileName = groupActivityExportFileName(format, exportedAt);
      final bytes = await buildGroupActivityExport(report, format);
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
    GroupActivityReport report,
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
            'Группы: состав и посещаемость — ${report.periodStart} — ${report.periodEnd}',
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

  String _snapshotCaption(GroupActivityReport report) {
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
      case _GroupActivityPreset.month:
        return '${_monthNames[start.month - 1]} ${start.year}';
      case _GroupActivityPreset.quarter:
        final quarter = ((start.month - 1) ~/ 3) + 1;
        return '$quarter квартал ${start.year}';
      case _GroupActivityPreset.year:
        return '${start.year} год';
    }
  }

  String _formatInt(int value) {
    final sign = value < 0 ? '−' : '';
    final digits = value.abs().toString();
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
