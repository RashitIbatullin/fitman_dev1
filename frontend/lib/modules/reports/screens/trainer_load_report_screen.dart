import 'package:file_picker/file_picker.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';

import '../../../services/api_service.dart';
import '../../../utils/center_time.dart';
import '../../../utils/export_actions.dart';
import '../../../widgets/export_menu_button.dart';
import '../providers/report_providers.dart';
import '../reports_export.dart';

/// Отчёт «Загрузка тренеров по месяцам»: KPI, сравнение и таблица.
class TrainerLoadReportScreen extends ConsumerStatefulWidget {
  /// Начальный месяц (первое число). Нужен для тестов и перехода из ссылки.
  final DateTime? initialMonth;

  const TrainerLoadReportScreen({super.key, this.initialMonth});

  @override
  ConsumerState<TrainerLoadReportScreen> createState() =>
      _TrainerLoadReportScreenState();
}

class _TrainerLoadReportScreenState
    extends ConsumerState<TrainerLoadReportScreen> {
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

  late DateTime _month;
  String? _trainerId;
  String? _optionsMonth;
  List<TrainerLoadRow> _trainerOptions = const [];
  bool _busy = false;
  bool _exporting = false;
  final ScrollController _tableHorizontalController = ScrollController();

  @override
  void initState() {
    super.initState();
    final now = CenterTime.now();
    final initial = widget.initialMonth ?? DateTime(now.year, now.month, 1);
    _month = DateTime(initial.year, initial.month, 1);
  }

  @override
  void dispose() {
    _tableHorizontalController.dispose();
    super.dispose();
  }

  TrainerLoadQuery get _query =>
      TrainerLoadQuery(month: _isoMonth(_month), trainerId: _trainerId);

  DateTime get _currentMonth {
    final now = CenterTime.now();
    return DateTime(now.year, now.month, 1);
  }

  bool get _canGoNext => _month.isBefore(_currentMonth);

  @override
  Widget build(BuildContext context) {
    final query = _query;
    final reportAsync = ref.watch(trainerLoadReportProvider(query));
    final report = reportAsync.valueOrNull;
    if (report != null && _trainerId == null && _optionsMonth != report.month) {
      _trainerOptions = report.rows;
      _optionsMonth = report.month;
    }
    final canExport = report != null && !reportAsync.isLoading && !_exporting;
    final compact = MediaQuery.sizeOf(context).width < 700;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Загрузка тренеров',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
        actions: [
          IconButton(
            tooltip: 'О отчёте',
            onPressed: () => _showInfo(context),
            icon: const _ReportInfoIcon(),
          ),
          if (!compact)
            IconButton(
              tooltip: 'Обновить',
              onPressed: reportAsync.isLoading
                  ? null
                  : () => ref.invalidate(trainerLoadReportProvider(query)),
              icon: const Icon(Icons.refresh),
            ),
          ExportMenuButton(
            enabled: canExport,
            itemKeyPrefix: 'report',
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
        data: (report) => _buildContent(context, report),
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
                      ref.invalidate(trainerLoadReportProvider(_query)),
                  child: const Text('Повторить'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context, TrainerLoadReport report) {
    final theme = Theme.of(context);
    final totals = report.totals;
    final compact = MediaQuery.sizeOf(context).width < 700;
    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(trainerLoadReportProvider(_query));
        await ref.read(trainerLoadReportProvider(_query).future);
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
              _buildCompactSummary(context, totals)
            else
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _KpiCard(
                    title: 'Тренеров',
                    value: _formatInt(totals.trainers),
                    icon: Icons.groups_outlined,
                  ),
                  _KpiCard(
                    title: 'Проведено занятий',
                    value: _formatInt(totals.completedLessons),
                    icon: Icons.event_available_outlined,
                  ),
                  _KpiCard(
                    title: 'Часов по табелю',
                    value: _formatHours(totals.completedMinutes),
                    icon: Icons.schedule_outlined,
                  ),
                  _KpiCard(
                    title: 'Выручка от продаж',
                    value: _formatMoney(totals.totalRevenue),
                    icon: Icons.payments_outlined,
                  ),
                  _KpiCard(
                    title: 'Средний доход с клиента',
                    value: _formatMoney(totals.avgRevenuePerClient),
                    icon: Icons.person_search_outlined,
                  ),
                  _KpiCard(
                    title: 'Клиентов на конец',
                    value: _formatInt(totals.clientsEnd),
                    icon: Icons.people_outline,
                  ),
                ],
              ),
            const SizedBox(height: 14),
            _buildComparisonCard(context, report),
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

  /// На смартфоне, как в табелях, показатели идут компактной строкой,
  /// а не отдельными карточками во всю ширину.
  Widget _buildCompactSummary(BuildContext context, TrainerLoadTotals totals) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      child: Text(
        'Тренеров: ${_formatInt(totals.trainers)} · '
        'Занятий: ${_formatInt(totals.completedLessons)} · '
        'Часов: ${_formatHours(totals.completedMinutes)} · '
        'Выручка от продаж: ${_formatMoney(totals.totalRevenue)} · '
        'Средний доход: ${_formatMoney(totals.avgRevenuePerClient)} · '
        'Клиентов: ${_formatInt(totals.clientsEnd)}',
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w700,
          height: 1.35,
        ),
      ),
    );
  }

  Widget _buildPeriodCard(BuildContext context, TrainerLoadReport report) {
    final theme = Theme.of(context);
    final trainerOptions = _trainerOptions.isNotEmpty
        ? _trainerOptions
        : report.rows;
    final hasSelected = trainerOptions.any(
      (row) => row.trainerId == _trainerId,
    );
    final selectedValue = hasSelected ? _trainerId : null;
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
                  tooltip: 'Предыдущий месяц',
                  onPressed: () => _changeMonth(-1),
                  icon: const Icon(Icons.chevron_left),
                ),
                Expanded(
                  child: Text(
                    _monthLabel(_month),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Следующий месяц',
                  onPressed: _canGoNext ? () => _changeMonth(1) : null,
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
            if (trainerOptions.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String?>(
                    key: const ValueKey('trainer-load-filter'),
                    value: selectedValue,
                    isExpanded: true,
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('Все тренеры'),
                      ),
                      for (final row in trainerOptions)
                        DropdownMenuItem<String?>(
                          key: ValueKey('trainer-load-option-${row.trainerId}'),
                          value: row.trainerId,
                          child: Text(
                            row.archived
                                ? '${row.trainerName} (архив)'
                                : row.trainerName,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (value) {
                      setState(() => _trainerId = value);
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
          'Текущий месяц ещё не закрыт',
          style: TextStyle(
            color: scheme.onTertiaryContainer,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          'Данные предварительные: прикреплённые клиенты показаны на момент '
          'расчёта. Пересчитайте снимок после изменений.',
          style: TextStyle(color: scheme.onTertiaryContainer),
        ),
      ),
    );
  }

  Widget _buildComparisonCard(BuildContext context, TrainerLoadReport report) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Сравнение загрузки',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Проведённые занятия от неотменённых плановых за месяц',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 10),
            if (report.rows.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text('За выбранный месяц данных нет.'),
              )
            else
              for (final row in report.rows)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 170,
                        child: Text(
                          row.trainerName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: (row.loadPercent / 100).clamp(0, 1),
                            minHeight: 12,
                            backgroundColor:
                                theme.colorScheme.surfaceContainerHighest,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        width: 108,
                        child: Text(
                          '${row.completedLessons} / ${row.plannedLessons}',
                          textAlign: TextAlign.right,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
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

  Widget _buildTableCard(BuildContext context, TrainerLoadReport report) {
    final theme = Theme.of(context);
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
            key: const ValueKey('trainer-load-table-scroll'),
            controller: _tableHorizontalController,
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.only(bottom: 14),
            child: DataTable(
              columnSpacing: 18,
              horizontalMargin: 14,
              headingRowHeight: 46,
              dataRowMinHeight: 44,
              dataRowMaxHeight: 64,
              columns: const [
                DataColumn(label: Text('Тренер')),
                DataColumn(label: Text('Занятий'), numeric: true),
                DataColumn(label: Text('Часов'), numeric: true),
                DataColumn(label: Text('План'), numeric: true),
                DataColumn(label: Text('Отмен'), numeric: true),
                DataColumn(label: Text('Инд./групп.'), numeric: true),
                DataColumn(label: Text('Клиенты нач./кон.'), numeric: true),
                DataColumn(label: Text('Активных'), numeric: true),
                DataColumn(label: Text('Выручка от продаж'), numeric: true),
                DataColumn(label: Text('Средний доход'), numeric: true),
                DataColumn(label: Text('Загрузка')),
              ],
              rows: [
                for (final row in report.rows)
                  DataRow(
                    cells: [
                      DataCell(
                        InkWell(
                          onTap: () => _showDetails(context, row),
                          child: Text(
                            row.archived
                                ? '${row.trainerName} (архив)'
                                : row.trainerName,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                      DataCell(Text(_formatInt(row.completedLessons))),
                      DataCell(Text(_formatHours(row.completedMinutes))),
                      DataCell(Text(_formatInt(row.plannedLessons))),
                      DataCell(Text(_formatInt(row.cancelledLessons))),
                      DataCell(
                        Text('${row.individualLessons} / ${row.groupLessons}'),
                      ),
                      DataCell(Text('${row.clientsStart} / ${row.clientsEnd}')),
                      DataCell(Text(_formatInt(row.activeClients))),
                      DataCell(Text(_formatMoney(row.totalRevenue))),
                      DataCell(Text(_formatMoney(row.avgRevenuePerClient))),
                      DataCell(
                        SizedBox(
                          width: 120,
                          child: Row(
                            children: [
                              Expanded(
                                child: LinearProgressIndicator(
                                  value: (row.loadPercent / 100).clamp(0, 1),
                                  minHeight: 6,
                                ),
                              ),
                              const SizedBox(width: 6),
                              SizedBox(
                                width: 42,
                                child: Text(
                                  '${row.loadPercent.round()}%',
                                  textAlign: TextAlign.right,
                                  style: theme.textTheme.bodySmall,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                if (report.rows.isNotEmpty)
                  DataRow(
                    color: WidgetStatePropertyAll(
                      theme.colorScheme.surfaceContainerHighest.withValues(
                        alpha: 0.5,
                      ),
                    ),
                    cells: [
                      const DataCell(
                        Text(
                          'Итого',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      DataCell(
                        _bold(_formatInt(report.totals.completedLessons)),
                      ),
                      DataCell(
                        _bold(_formatHours(report.totals.completedMinutes)),
                      ),
                      DataCell(_bold(_formatInt(report.totals.plannedLessons))),
                      DataCell(
                        _bold(_formatInt(report.totals.cancelledLessons)),
                      ),
                      DataCell(
                        _bold(
                          '${report.totals.individualLessons} / '
                          '${report.totals.groupLessons}',
                        ),
                      ),
                      DataCell(
                        _bold(
                          '${report.totals.clientsStart} / '
                          '${report.totals.clientsEnd}',
                        ),
                      ),
                      DataCell(_bold(_formatInt(report.totals.activeClients))),
                      DataCell(_bold(_formatMoney(report.totals.totalRevenue))),
                      DataCell(
                        _bold(_formatMoney(report.totals.avgRevenuePerClient)),
                      ),
                      DataCell(_bold('')),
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

  void _showInfo(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => const _ReportInfoDialog(),
    );
  }

  void _showDetails(BuildContext context, TrainerLoadRow row) {
    final theme = Theme.of(context);
    final items = <(String, String)>[
      ('Проведено занятий', _formatInt(row.completedLessons)),
      ('Часов по табелю', _formatHours(row.completedMinutes)),
      ('План занятий', _formatInt(row.plannedLessons)),
      ('Отменено', _formatInt(row.cancelledLessons)),
      ('Индивидуальных', _formatInt(row.individualLessons)),
      ('Групповых', _formatInt(row.groupLessons)),
      ('Клиентов на начало', _formatInt(row.clientsStart)),
      ('Клиентов на конец', _formatInt(row.clientsEnd)),
      ('Активных клиентов', _formatInt(row.activeClients)),
      ('Выручка услуг', _formatMoney(row.serviceRevenue)),
      ('Выручка клубных карт', _formatMoney(row.clubCardRevenue)),
      ('Выручка от продаж', _formatMoney(row.totalRevenue)),
      ('Средний доход с клиента', _formatMoney(row.avgRevenuePerClient)),
      ('Загрузка', '${row.loadPercent.round()}%'),
    ];
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(row.trainerName),
        content: SizedBox(
          width: 360,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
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

  void _changeMonth(int direction) {
    final next = DateTime(_month.year, _month.month + direction, 1);
    if (direction > 0 && next.isAfter(_currentMonth)) return;
    // Выбранный тренер сохраняется при листании месяцев; список опций
    // обновляется, когда пользователь возвращается к «Все тренеры».
    setState(() => _month = next);
  }

  Future<void> _rebuild() async {
    setState(() => _busy = true);
    try {
      await ApiService.rebuildTrainerLoadReport(month: _isoMonth(_month));
      if (!mounted) return;
      ref.invalidate(trainerLoadReportProvider(_query));
      await ref.read(trainerLoadReportProvider(_query).future);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Снимок за ${_monthLabel(_month)} пересчитан')),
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
    TrainerLoadReport report,
    ExportFileFormat format,
  ) async {
    setState(() => _exporting = true);
    try {
      final exportedAt = CenterTime.now();
      final fileName = format.fileName(exportedAt);
      final bytes = await buildTrainerLoadExport(report, format);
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
    TrainerLoadReport report,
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
        title: 'Загрузка тренеров — ${report.month}',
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

  String _snapshotCaption(TrainerLoadReport report) {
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

  String _isoMonth(DateTime month) =>
      '${month.year.toString().padLeft(4, '0')}-'
      '${month.month.toString().padLeft(2, '0')}';

  String _monthLabel(DateTime month) =>
      '${_monthNames[month.month - 1]} ${month.year}';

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

  String _formatHours(int minutes) {
    if (minutes <= 0) return '0 ч';
    final hours = minutes / 60;
    final text = hours == hours.roundToDouble()
        ? hours.round().toString()
        : hours.toStringAsFixed(1).replaceAll('.', ',');
    return '$text ч';
  }

  String _formatMoney(double value) {
    final fixed = value.toStringAsFixed(2);
    final parts = fixed.split('.');
    final integer = _formatInt(int.parse(parts[0]));
    return '$integer,${parts[1]} ₽';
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

/// Синяя круглая кнопка «I» — справка по отчёту.
class _ReportInfoIcon extends StatelessWidget {
  const _ReportInfoIcon({this.size = 24});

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

/// Попап с описанием и разъяснениями отчёта «Загрузка тренеров».
class _ReportInfoDialog extends StatelessWidget {
  const _ReportInfoDialog();

  Future<void> _copy(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: _ReportInfoContent.plainText));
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
          const _ReportInfoIcon(size: 28),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _ReportInfoContent.title,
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
                for (final section in _ReportInfoContent.sections)
                  _ReportInfoSection(
                    title: section.title,
                    bullets: section.bullets,
                  ),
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

class _ReportInfoSectionData {
  const _ReportInfoSectionData({required this.title, required this.bullets});

  final String title;
  final List<String> bullets;
}

/// Единый текст справки: из него строится и попап, и буфер обмена.
abstract final class _ReportInfoContent {
  static const String title = 'О отчёте «Загрузка тренеров»';

  static const List<_ReportInfoSectionData> sections = [
    _ReportInfoSectionData(
      title: 'Как устроен отчёт',
      bullets: [
        'Снимок строится по данным из базы данных на момент, указанный внизу '
            'экрана. Закрытый месяц фиксируется, текущий месяц показывается '
            'предварительно и обновляется кнопкой «Пересчитать снимок».',
        'Администратор видит всех тренеров, менеджер — только закреплённых '
            'за ним.',
      ],
    ),
    _ReportInfoSectionData(
      title: 'Занятия и часы',
      bullets: [
        'Проведено занятий — занятия со статусом «выполнено» (complete = 1), '
            'не в архиве, начавшиеся в выбранном месяце по часовому поясу '
            'центра.',
        'Часов по табелю — сумма плановой длительности проведённых занятий. '
            'Если время окончания не заполнено, занятие считается часовым.',
        'План — неотменённые занятия месяца; отмены — занятия со статусом '
            '«отменено» или заполненной датой отмены.',
        'Инд./групп. — проведённые занятия без группы и в составе группы.',
      ],
    ),
    _ReportInfoSectionData(
      title: 'Клиенты',
      bullets: [
        'Клиенты нач./кон. — клиенты, явно прикреплённые к тренеру в профиле '
            'клиента, на начало и конец месяца. Это не все, кто был на '
            'занятии.',
        'Активных — уникальные клиенты проведённых занятий, включая '
            'участников групповых занятий. Групповое занятие на 10 человек '
            'даёт 10 активных клиентов.',
      ],
    ),
    _ReportInfoSectionData(
      title: 'Выручка от продаж',
      bullets: [
        'Это оплаченные продажи месяца по дате продажи: оформленные услуги '
            '(service_purchases) и клубные карты (client_club_cards), '
            'payment_status = 1 (оплачено), без архива. У услуг не входят '
            'статусы 0 (черновик), 5 (отменена) и 6 (возвращена).',
        'Услуга относится к тренеру по явному trainer_id, а если он не '
            'заполнен — по прикреплению клиента к тренеру на дату продажи. '
            'Клубная карта — так же по прикреплению на дату продажи.',
        'Пакет тренировок учитывается всей суммой в месяц продажи. Отмена '
            'отдельного занятия не уменьшает выручку от продаж: для этого '
            'нужна отмена или возврат самой продажи. Это выручка от продаж, '
            'а не заработанный доход за фактически проведённые занятия.',
        'Выручка услуг и выручка клубных карт — слагаемые; «Выручка от '
            'продаж» — их сумма.',
        'Средний доход с клиента — выручка от продаж, делённая на число '
            'прикреплённых клиентов на конец месяца.',
      ],
    ),
    _ReportInfoSectionData(
      title: 'Загрузка',
      bullets: [
        'Загрузка — доля проведённых занятий от неотменённых плановых: '
            'проведено / план × 100%.',
      ],
    ),
  ];

  /// Полный текст справки для буфера обмена.
  static String get plainText {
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
}

class _ReportInfoSection extends StatelessWidget {
  const _ReportInfoSection({required this.title, required this.bullets});

  final String title;
  final List<String> bullets;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: theme.textTheme.titleSmall?.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          for (final bullet in bullets)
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
