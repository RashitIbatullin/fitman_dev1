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
import '../client_dynamics_export.dart';
import '../client_dynamics_info.dart';
import '../providers/report_providers.dart';
import '../widgets/client_dynamics_chart.dart';

enum _ClientDynamicsPreset { month, quarter, year }

/// Отчёт «Динамика клиентской базы»: KPI, график и таблица по месяцам.
class ClientDynamicsReportScreen extends ConsumerStatefulWidget {
  /// Первое число месяца, на котором открыть отчёт. Нужен для тестов.
  final DateTime? initialAnchor;

  const ClientDynamicsReportScreen({super.key, this.initialAnchor});

  @override
  ConsumerState<ClientDynamicsReportScreen> createState() =>
      _ClientDynamicsReportScreenState();
}

class _ClientDynamicsReportScreenState
    extends ConsumerState<ClientDynamicsReportScreen> {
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
  _ClientDynamicsPreset _preset = _ClientDynamicsPreset.month;
  final ScrollController _tableHorizontalController = ScrollController();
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
    _tableHorizontalController.dispose();
    super.dispose();
  }

  DateTime get _currentMonth {
    final now = CenterTime.now();
    return DateTime(now.year, now.month, 1);
  }

  ({DateTime start, DateTime end}) get _period => _periodFor(_anchor, _preset);

  ClientDynamicsQuery get _query => ClientDynamicsQuery(
    startDate: _isoDate(_period.start),
    endDate: _isoDate(_period.end),
  );

  static ({DateTime start, DateTime end}) _periodFor(
    DateTime anchor,
    _ClientDynamicsPreset preset,
  ) {
    switch (preset) {
      case _ClientDynamicsPreset.month:
        return (
          start: DateTime(anchor.year, anchor.month, 1),
          end: DateTime(anchor.year, anchor.month + 1, 0),
        );
      case _ClientDynamicsPreset.quarter:
        final quarterStart = ((anchor.month - 1) ~/ 3) * 3 + 1;
        return (
          start: DateTime(anchor.year, quarterStart, 1),
          end: DateTime(anchor.year, quarterStart + 3, 0),
        );
      case _ClientDynamicsPreset.year:
        return (
          start: DateTime(anchor.year, 1, 1),
          end: DateTime(anchor.year, 12, 31),
        );
    }
  }

  DateTime _shiftedAnchor(int direction) {
    switch (_preset) {
      case _ClientDynamicsPreset.month:
        return DateTime(_anchor.year, _anchor.month + direction, 1);
      case _ClientDynamicsPreset.quarter:
        return DateTime(_anchor.year, _anchor.month + direction * 3, 1);
      case _ClientDynamicsPreset.year:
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
    final reportAsync = ref.watch(clientDynamicsReportProvider(query));
    final report = reportAsync.valueOrNull;
    final compact = MediaQuery.sizeOf(context).width < 700;
    final canExport = report != null && !reportAsync.isLoading && !_exporting;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Динамика клиентов',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
        actions: [
          const ReportInfoButton(
            title: clientDynamicsInfoTitle,
            sections: clientDynamicsInfoSections,
          ),
          if (!compact)
            IconButton(
              tooltip: 'Обновить',
              onPressed: reportAsync.isLoading
                  ? null
                  : () => ref.invalidate(clientDynamicsReportProvider(query)),
              icon: const Icon(Icons.refresh),
            ),
          ExportMenuButton(
            enabled: canExport,
            itemKeyPrefix: 'client-dynamics',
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
                      ref.invalidate(clientDynamicsReportProvider(_query)),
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
    ClientDynamicsReport report, {
    required bool compact,
  }) {
    final theme = Theme.of(context);
    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(clientDynamicsReportProvider(_query));
        await ref.read(clientDynamicsReportProvider(_query).future);
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildPeriodCard(context, report),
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
                    title: 'Новые клиенты',
                    value: _formatInt(report.metrics.newClients),
                    icon: Icons.person_add_alt_1_outlined,
                  ),
                  _KpiCard(
                    title: 'Активные клиенты',
                    value: _formatInt(report.metrics.activeClients),
                    icon: Icons.groups_outlined,
                  ),
                  _KpiCard(
                    title: 'Ушедшие (${report.churnDays} дн.)',
                    value: _formatInt(report.metrics.churnedClients),
                    icon: Icons.event_busy_outlined,
                  ),
                  _KpiCard(
                    title: 'Клиентов на конец',
                    value: _formatInt(report.metrics.totalClientsEnd),
                    icon: Icons.people_outline,
                  ),
                ],
              ),
            const SizedBox(height: 14),
            _buildChartCard(context, report),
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

  Widget _buildPeriodCard(BuildContext context, ClientDynamicsReport report) {
    final theme = Theme.of(context);
    final period = _period;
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
                    _periodLabel(period.start, period.end),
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
                child: DropdownButton<_ClientDynamicsPreset>(
                  key: const ValueKey('client-dynamics-preset'),
                  value: _preset,
                  isExpanded: true,
                  items: const [
                    DropdownMenuItem(
                      value: _ClientDynamicsPreset.month,
                      child: Text('Месяц'),
                    ),
                    DropdownMenuItem(
                      value: _ClientDynamicsPreset.quarter,
                      child: Text('Квартал'),
                    ),
                    DropdownMenuItem(
                      value: _ClientDynamicsPreset.year,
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
    ClientDynamicsReport report,
  ) {
    final theme = Theme.of(context);
    final metrics = report.metrics;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      child: Text(
        'Новые: ${_formatInt(metrics.newClients)} · '
        'Активные: ${_formatInt(metrics.activeClients)} · '
        'Ушедшие: ${_formatInt(metrics.churnedClients)} · '
        'На конец: ${_formatInt(metrics.totalClientsEnd)}',
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w700,
          height: 1.35,
        ),
      ),
    );
  }

  Widget _buildChartCard(BuildContext context, ClientDynamicsReport report) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Динамика по месяцам',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Новые, активные, ушедшие и клиенты на конец месяца',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 10),
            ClientDynamicsChart(data: report.chartData),
          ],
        ),
      ),
    );
  }

  Widget _buildTableCard(BuildContext context, ClientDynamicsReport report) {
    final theme = Theme.of(context);
    final metrics = report.metrics;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: ScrollConfiguration(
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
          controller: _tableHorizontalController,
          thumbVisibility: true,
          trackVisibility: true,
          interactive: true,
          scrollbarOrientation: ScrollbarOrientation.bottom,
          child: SingleChildScrollView(
            key: const ValueKey('client-dynamics-table-scroll'),
            controller: _tableHorizontalController,
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.only(bottom: 14),
            child: DataTable(
              columnSpacing: 18,
              horizontalMargin: 14,
              headingRowHeight: 46,
              dataRowMinHeight: 44,
              dataRowMaxHeight: 56,
              columns: const [
                DataColumn(label: Text('Месяц')),
                DataColumn(label: Text('Новые'), numeric: true),
                DataColumn(label: Text('Активные'), numeric: true),
                DataColumn(label: Text('Ушедшие'), numeric: true),
                DataColumn(label: Text('На конец'), numeric: true),
              ],
              rows: [
                for (final month in report.chartData)
                  DataRow(
                    cells: [
                      DataCell(
                        InkWell(
                          onTap: () => _showMonthDetails(context, month),
                          child: Text(
                            _monthLabel(month.month),
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                      DataCell(Text(_formatInt(month.newClients))),
                      DataCell(Text(_formatInt(month.activeClients))),
                      DataCell(Text(_formatInt(month.churnedClients))),
                      DataCell(Text(_formatInt(month.totalClientsEnd))),
                    ],
                  ),
                if (report.chartData.isNotEmpty)
                  DataRow(
                    color: WidgetStatePropertyAll(
                      theme.colorScheme.surfaceContainerHighest.withValues(
                        alpha: 0.5,
                      ),
                    ),
                    cells: [
                      const DataCell(
                        Text(
                          'За период',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      DataCell(_bold(_formatInt(metrics.newClients))),
                      DataCell(_bold(_formatInt(metrics.activeClients))),
                      DataCell(_bold(_formatInt(metrics.churnedClients))),
                      DataCell(_bold(_formatInt(metrics.totalClientsEnd))),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _bold(String text) =>
      Text(text, style: const TextStyle(fontWeight: FontWeight.w700));

  void _showMonthDetails(BuildContext context, ClientDynamicsMonth month) {
    final theme = Theme.of(context);
    final items = <(String, String)>[
      ('Новые клиенты', _formatInt(month.newClients)),
      ('Активные клиенты', _formatInt(month.activeClients)),
      ('Ушедшие клиенты', _formatInt(month.churnedClients)),
      ('Клиентов на конец', _formatInt(month.totalClientsEnd)),
    ];
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(_monthLabel(month.month)),
        content: SizedBox(
          width: 320,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final item in items)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.$1,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      Text(
                        item.$2,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Закрыть'),
          ),
        ],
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
      await ApiService.rebuildClientDynamicsReport(
        startDate: _isoDate(period.start),
        endDate: _isoDate(period.end),
      );
      if (!mounted) return;
      ref.invalidate(clientDynamicsReportProvider(_query));
      await ref.read(clientDynamicsReportProvider(_query).future);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Снимок за ${_periodLabel(period.start, period.end)} пересчитан',
          ),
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
    ClientDynamicsReport report,
    ExportFileFormat format,
  ) async {
    setState(() => _exporting = true);
    try {
      final exportedAt = CenterTime.now();
      final fileName = clientDynamicsExportFileName(format, exportedAt);
      final bytes = await buildClientDynamicsExport(report, format);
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
    ClientDynamicsReport report,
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
            'Динамика клиентской базы — ${report.periodStart} — ${report.periodEnd}',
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

  String _snapshotCaption(ClientDynamicsReport report) {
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

  String _monthLabel(String month) {
    if (month.length < 7) return month;
    final year = month.substring(0, 4);
    final monthNumber = int.tryParse(month.substring(5, 7)) ?? 0;
    if (monthNumber < 1 || monthNumber > 12) return month;
    return '${_monthNames[monthNumber - 1]} $year';
  }

  String _periodLabel(DateTime start, DateTime end) {
    switch (_preset) {
      case _ClientDynamicsPreset.month:
        return '${_monthNames[start.month - 1]} ${start.year}';
      case _ClientDynamicsPreset.quarter:
        final quarter = ((start.month - 1) ~/ 3) + 1;
        return '$quarter квартал ${start.year}';
      case _ClientDynamicsPreset.year:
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
