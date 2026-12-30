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
import '../../users/providers/auth_provider.dart';
import '../client_progress_export.dart';
import '../client_progress_info.dart';
import '../providers/report_providers.dart';
import '../widgets/client_progress_chart.dart';
import '../widgets/client_search_dialog.dart';

enum _ClientProgressPreset { month, quarter, year }

/// Отчёт «Посещаемость и прогресс клиентов».
class ClientProgressReportScreen extends ConsumerStatefulWidget {
  /// Первое число месяца, на котором открыть отчёт.
  final DateTime? initialAnchor;

  const ClientProgressReportScreen({super.key, this.initialAnchor});

  @override
  ConsumerState<ClientProgressReportScreen> createState() =>
      _ClientProgressReportScreenState();
}

class _ClientProgressReportScreenState
    extends ConsumerState<ClientProgressReportScreen> {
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
  _ClientProgressPreset _preset = _ClientProgressPreset.month;
  String? _clientId;
  String? _trainerId;
  List<User> _clients = const [];
  List<User> _trainers = const [];
  final ScrollController _monthTableController = ScrollController();
  final ScrollController _clientTableController = ScrollController();
  bool _busy = false;
  bool _exporting = false;

  @override
  void initState() {
    super.initState();
    final now = CenterTime.now();
    final initial = widget.initialAnchor ?? DateTime(now.year, now.month, 1);
    _anchor = DateTime(initial.year, initial.month, 1);
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadFilters());
  }

  @override
  void dispose() {
    _monthTableController.dispose();
    _clientTableController.dispose();
    super.dispose();
  }

  Future<void> _loadFilters() async {
    final user = ref.read(authProvider).value?.user;
    if (user == null) return;
    try {
      final isAdmin = user.roles.any((role) => role.name == 'admin');
      late List<User> clients;
      late List<User> trainers;
      if (isAdmin) {
        clients = await ApiService.getUsers(role: 'client', limit: 1000);
        trainers = await ApiService.getUsers(role: 'trainer', limit: 1000);
      } else {
        clients = await ApiService.getAssignedClients(user.id);
        trainers = await ApiService.getAssignedTrainers(user.id);
      }
      if (!mounted) return;
      setState(() {
        _clients = clients;
        _trainers = trainers;
      });
    } catch (_) {
      // Фильтры необязательны: без них отчёт продолжает работать.
    }
  }

  DateTime get _currentMonth {
    final now = CenterTime.now();
    return DateTime(now.year, now.month, 1);
  }

  ({DateTime start, DateTime end}) get _period => _periodFor(_anchor, _preset);

  ClientProgressQuery get _query => ClientProgressQuery(
    startDate: _isoDate(_period.start),
    endDate: _isoDate(_period.end),
    clientId: _clientId,
    trainerId: _trainerId,
  );

  static ({DateTime start, DateTime end}) _periodFor(
    DateTime anchor,
    _ClientProgressPreset preset,
  ) {
    switch (preset) {
      case _ClientProgressPreset.month:
        return (
          start: DateTime(anchor.year, anchor.month, 1),
          end: DateTime(anchor.year, anchor.month + 1, 0),
        );
      case _ClientProgressPreset.quarter:
        final quarterStart = ((anchor.month - 1) ~/ 3) * 3 + 1;
        return (
          start: DateTime(anchor.year, quarterStart, 1),
          end: DateTime(anchor.year, quarterStart + 3, 0),
        );
      case _ClientProgressPreset.year:
        return (
          start: DateTime(anchor.year, 1, 1),
          end: DateTime(anchor.year, 12, 31),
        );
    }
  }

  DateTime _shiftedAnchor(int direction) {
    switch (_preset) {
      case _ClientProgressPreset.month:
        return DateTime(_anchor.year, _anchor.month + direction, 1);
      case _ClientProgressPreset.quarter:
        return DateTime(_anchor.year, _anchor.month + direction * 3, 1);
      case _ClientProgressPreset.year:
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
    final reportAsync = ref.watch(clientProgressReportProvider(query));
    final report = reportAsync.valueOrNull;
    final compact = MediaQuery.sizeOf(context).width < 700;
    final canExport = report != null && !reportAsync.isLoading && !_exporting;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Посещаемость и прогресс',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
        actions: [
          const ReportInfoButton(
            title: clientProgressInfoTitle,
            sections: clientProgressInfoSections,
          ),
          if (!compact)
            IconButton(
              tooltip: 'Обновить',
              onPressed: reportAsync.isLoading
                  ? null
                  : () => ref.invalidate(clientProgressReportProvider(query)),
              icon: const Icon(Icons.refresh),
            ),
          ExportMenuButton(
            enabled: canExport,
            itemKeyPrefix: 'client-progress',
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
                      ref.invalidate(clientProgressReportProvider(_query)),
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
    ClientProgressReport report, {
    required bool compact,
  }) {
    final theme = Theme.of(context);
    final metrics = report.metrics;
    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(clientProgressReportProvider(_query));
        await ref.read(clientProgressReportProvider(_query).future);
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
                    title: 'Проведено занятий',
                    value: _formatInt(metrics.attendedLessons),
                    icon: Icons.event_available_outlined,
                  ),
                  _KpiCard(
                    title: 'Посещаемость',
                    value: _formatPercent(metrics.attendancePercent),
                    icon: Icons.fact_check_outlined,
                  ),
                  _KpiCard(
                    title: 'Занятий в неделю',
                    value: _formatDecimal(metrics.avgLessonsPerWeekPerClient),
                    icon: Icons.calendar_view_week_outlined,
                  ),
                  _KpiCard(
                    title: 'Средний Δ веса',
                    value: _formatWeightChange(metrics.avgWeightChange),
                    icon: Icons.monitor_weight_outlined,
                  ),
                  _KpiCard(
                    title: 'Баланс калорий',
                    value: _formatSignedInt(metrics.calorieBalance),
                    icon: Icons.local_fire_department_outlined,
                  ),
                  _KpiCard(
                    title: 'Активных клиентов',
                    value: _formatInt(metrics.activeClients),
                    icon: Icons.groups_outlined,
                  ),
                ],
              ),
            const SizedBox(height: 14),
            _buildChartCard(context, report),
            const SizedBox(height: 14),
            _buildMonthTableCard(context, report),
            const SizedBox(height: 14),
            _buildClientTableCard(context, report),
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

  Widget _buildPeriodCard(BuildContext context, ClientProgressReport report) {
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
                    _periodLabel(period.start),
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
                child: DropdownButton<_ClientProgressPreset>(
                  key: const ValueKey('client-progress-preset'),
                  value: _preset,
                  isExpanded: true,
                  items: const [
                    DropdownMenuItem(
                      value: _ClientProgressPreset.month,
                      child: Text('Месяц'),
                    ),
                    DropdownMenuItem(
                      value: _ClientProgressPreset.quarter,
                      child: Text('Квартал'),
                    ),
                    DropdownMenuItem(
                      value: _ClientProgressPreset.year,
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
                runSpacing: 4,
                children: [
                  SizedBox(width: 260, child: _buildClientFilterField()),
                  SizedBox(
                    width: 260,
                    child: _filterDropdown(
                      key: const ValueKey('client-progress-trainer-filter'),
                      label: 'Тренер',
                      value: _trainerId,
                      allLabel: 'Все тренеры',
                      options: _trainers,
                      onChanged: (value) => setState(() => _trainerId = value),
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

  Widget _buildClientFilterField() {
    String? selectedName;
    if (_clientId != null) {
      for (final client in _clients) {
        if (client.id == _clientId) {
          selectedName = client.fullName;
          break;
        }
      }
    }
    return InkWell(
      key: const ValueKey('client-progress-client-filter'),
      onTap: _pickClient,
      borderRadius: BorderRadius.circular(4),
      child: InputDecorator(
        decoration: const InputDecoration(
          labelText: 'Клиент',
          border: OutlineInputBorder(),
          isDense: true,
          contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                selectedName ?? 'Все клиенты',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const Icon(Icons.arrow_drop_down),
          ],
        ),
      ),
    );
  }

  Future<void> _pickClient() async {
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) =>
          ClientSearchDialog(clients: _clients, selectedClientId: _clientId),
    );
    if (!mounted || result == null) return;
    setState(() {
      _clientId = result.isEmpty ? null : result;
    });
  }

  Widget _filterDropdown({
    required Key key,
    required String label,
    required String? value,
    required String allLabel,
    required List<User> options,
    required ValueChanged<String?> onChanged,
  }) {
    final hasValue = value != null && options.any((user) => user.id == value);
    return InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String?>(
          key: key,
          value: hasValue ? value : null,
          isExpanded: true,
          isDense: true,
          items: [
            DropdownMenuItem<String?>(
              value: null,
              child: Text(allLabel, overflow: TextOverflow.ellipsis),
            ),
            for (final user in options)
              DropdownMenuItem<String?>(
                value: user.id,
                child: Text(
                  user.fullName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: onChanged,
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
    ClientProgressReport report,
  ) {
    final theme = Theme.of(context);
    final metrics = report.metrics;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      child: Text(
        'Проведено: ${_formatInt(metrics.attendedLessons)} · '
        'Посещаемость: ${_formatPercent(metrics.attendancePercent)} · '
        'В неделю: ${_formatDecimal(metrics.avgLessonsPerWeekPerClient)} · '
        'Δ веса: ${_formatWeightChange(metrics.avgWeightChange)} · '
        'Калории: ${_formatSignedInt(metrics.calorieBalance)}',
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w700,
          height: 1.35,
        ),
      ),
    );
  }

  Widget _buildChartCard(BuildContext context, ClientProgressReport report) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Калории по месяцам',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Потреблённые и затраченные калории, ккал',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 10),
            ClientProgressCaloriesChart(data: report.chartData),
          ],
        ),
      ),
    );
  }

  Widget _buildMonthTableCard(
    BuildContext context,
    ClientProgressReport report,
  ) {
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: _buildScrollableTable(
        controller: _monthTableController,
        key: const ValueKey('client-progress-month-table-scroll'),
        child: DataTable(
          columnSpacing: 18,
          horizontalMargin: 14,
          headingRowHeight: 46,
          dataRowMinHeight: 44,
          dataRowMaxHeight: 56,
          columns: const [
            DataColumn(
              label: Text('Месяц'),
              columnWidth: FixedColumnWidth(150),
            ),
            DataColumn(
              label: Text('План'),
              numeric: true,
              columnWidth: FixedColumnWidth(80),
            ),
            DataColumn(
              label: Text('Проведено'),
              numeric: true,
              columnWidth: FixedColumnWidth(160),
            ),
            DataColumn(
              label: Text('Посещаемость'),
              numeric: true,
              columnWidth: FixedColumnWidth(200),
            ),
            DataColumn(
              label: Text('Потреблено'),
              numeric: true,
              columnWidth: FixedColumnWidth(170),
            ),
            DataColumn(
              label: Text('Затрачено'),
              numeric: true,
              columnWidth: FixedColumnWidth(170),
            ),
            DataColumn(
              label: Text('Баланс'),
              numeric: true,
              columnWidth: FixedColumnWidth(110),
            ),
          ],
          rows: [
            for (final month in report.chartData)
              DataRow(
                cells: [
                  DataCell(
                    Text(
                      _monthLabel(month.month),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  DataCell(Text(_formatInt(month.plannedLessons))),
                  DataCell(Text(_formatInt(month.attendedLessons))),
                  DataCell(Text(_formatPercent(month.attendancePercent))),
                  DataCell(Text(_formatInt(month.caloriesConsumed))),
                  DataCell(Text(_formatInt(month.caloriesBurned))),
                  DataCell(Text(_formatSignedInt(month.calorieBalance))),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildClientTableCard(
    BuildContext context,
    ClientProgressReport report,
  ) {
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: _buildScrollableTable(
        controller: _clientTableController,
        key: const ValueKey('client-progress-client-table-scroll'),
        child: DataTable(
          columnSpacing: 18,
          horizontalMargin: 14,
          headingRowHeight: 46,
          dataRowMinHeight: 44,
          dataRowMaxHeight: 64,
          columns: const [
            DataColumn(
              label: Text('Клиент'),
              columnWidth: FixedColumnWidth(190),
            ),
            DataColumn(
              label: Text('Проведено / план'),
              numeric: true,
              columnWidth: FixedColumnWidth(260),
            ),
            DataColumn(
              label: Text('Посещаемость'),
              numeric: true,
              columnWidth: FixedColumnWidth(200),
            ),
            DataColumn(
              label: Text('Вес нач. → кон., кг'),
              columnWidth: FixedColumnWidth(300),
            ),
            DataColumn(
              label: Text('Δ веса'),
              columnWidth: FixedColumnWidth(120),
            ),
            DataColumn(
              label: Text('Δ талии'),
              columnWidth: FixedColumnWidth(120),
            ),
            DataColumn(
              label: Text('Баланс ккал'),
              numeric: true,
              columnWidth: FixedColumnWidth(190),
            ),
          ],
          rows: [
            for (final client in report.clients)
              DataRow(
                cells: [
                  DataCell(
                    InkWell(
                      onTap: () => _showClientDetails(context, client),
                      child: Text(
                        client.clientName,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                  DataCell(
                    Text(
                      '${client.attendedLessons} / ${client.plannedLessons}',
                    ),
                  ),
                  DataCell(Text(_formatPercent(client.attendancePercent))),
                  DataCell(
                    Text(
                      '${_formatWeight(client.weightStart)} → '
                      '${_formatWeight(client.weightEnd)}',
                    ),
                  ),
                  DataCell(Text(_formatWeightChange(client.weightChange))),
                  DataCell(Text(_formatSignedIntOrDash(client.waistChange))),
                  DataCell(Text(_formatSignedInt(client.calorieBalance))),
                ],
              ),
            if (report.clients.isEmpty)
              const DataRow(
                cells: [
                  DataCell(Text('Нет данных за период')),
                  DataCell(Text('')),
                  DataCell(Text('')),
                  DataCell(Text('')),
                  DataCell(Text('')),
                  DataCell(Text('')),
                  DataCell(Text('')),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildScrollableTable({
    required ScrollController controller,
    required Key key,
    required Widget child,
  }) {
    final context = this.context;
    return ScrollConfiguration(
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
        controller: controller,
        thumbVisibility: true,
        trackVisibility: true,
        interactive: true,
        scrollbarOrientation: ScrollbarOrientation.bottom,
        child: SingleChildScrollView(
          key: key,
          controller: controller,
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.only(bottom: 14),
          child: child,
        ),
      ),
    );
  }

  void _showClientDetails(BuildContext context, ClientProgressClient client) {
    final theme = Theme.of(context);
    final items = <(String, String)>[
      ('Запланировано', _formatInt(client.plannedLessons)),
      ('Проведено', _formatInt(client.attendedLessons)),
      ('Пропущено', _formatInt(client.missedLessons)),
      ('Посещаемость', _formatPercent(client.attendancePercent)),
      (
        'Вес: начало → конец',
        '${_formatWeight(client.weightStart)} → ${_formatWeight(client.weightEnd)}',
      ),
      ('Изменение веса', _formatWeightChange(client.weightChange)),
      (
        'Талия: начало → конец',
        '${_formatIntOrDash(client.waistStart)} → '
            '${_formatIntOrDash(client.waistEnd)} (${_formatSignedIntOrDash(client.waistChange)})',
      ),
      (
        'Грудь: начало → конец',
        '${_formatIntOrDash(client.chestStart)} → '
            '${_formatIntOrDash(client.chestEnd)} (${_formatSignedIntOrDash(client.chestChange)})',
      ),
      (
        'Бёдра: начало → конец',
        '${_formatIntOrDash(client.hipsStart)} → '
            '${_formatIntOrDash(client.hipsEnd)} (${_formatSignedIntOrDash(client.hipsChange)})',
      ),
      (
        'Плечи: начало → конец',
        '${_formatIntOrDash(client.shouldersStart)} → '
            '${_formatIntOrDash(client.shouldersEnd)} (${_formatSignedIntOrDash(client.shouldersChange)})',
      ),
      ('Потреблено ккал', _formatInt(client.caloriesConsumed)),
      ('Затрачено ккал', _formatInt(client.caloriesBurned)),
      ('Баланс калорий', _formatSignedInt(client.calorieBalance)),
    ];
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(client.clientName),
        content: SizedBox(
          width: 400,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final item in items)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            item.$1,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Flexible(
                          child: Text(
                            item.$2,
                            textAlign: TextAlign.right,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                if (client.weightStart == null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      'Замеров веса и обхватов за период нет.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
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

  void _changePeriod(int direction) {
    if (direction > 0 && !_canGoNext) return;
    setState(() => _anchor = _shiftedAnchor(direction));
  }

  Future<void> _rebuild() async {
    setState(() => _busy = true);
    try {
      final period = _period;
      await ApiService.rebuildClientProgressReport(
        startDate: _isoDate(period.start),
        endDate: _isoDate(period.end),
        clientId: _clientId,
        trainerId: _trainerId,
      );
      if (!mounted) return;
      ref.invalidate(clientProgressReportProvider(_query));
      await ref.read(clientProgressReportProvider(_query).future);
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
    ClientProgressReport report,
    ExportFileFormat format,
  ) async {
    setState(() => _exporting = true);
    try {
      final exportedAt = CenterTime.now();
      final fileName = clientProgressExportFileName(format, exportedAt);
      final bytes = await buildClientProgressExport(
        report,
        format,
        clientName: _filterUserName(_clients, _clientId),
        trainerName: _filterUserName(_trainers, _trainerId),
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
    ClientProgressReport report,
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
            'Посещаемость и прогресс клиентов — ${report.periodStart} — ${report.periodEnd}',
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

  String _snapshotCaption(ClientProgressReport report) {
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

  String _periodLabel(DateTime start) {
    switch (_preset) {
      case _ClientProgressPreset.month:
        return '${_monthNames[start.month - 1]} ${start.year}';
      case _ClientProgressPreset.quarter:
        final quarter = ((start.month - 1) ~/ 3) + 1;
        return '$quarter квартал ${start.year}';
      case _ClientProgressPreset.year:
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

  String? _filterUserName(List<User> users, String? id) {
    if (id == null) return null;
    for (final user in users) {
      if (user.id == id) return user.fullName;
    }
    return null;
  }

  String _formatPercent(double value) => '${_formatDecimal(value)} %';

  String _formatDecimal(double value) =>
      value.toStringAsFixed(1).replaceAll('.', ',');

  String _formatSignedInt(int value) {
    final text = _formatInt(value.abs());
    if (value > 0) return '+$text';
    if (value < 0) return '−$text';
    return '0';
  }

  String _formatSignedIntOrDash(int? value) =>
      value == null ? '—' : _formatSignedInt(value);

  String _formatIntOrDash(int? value) =>
      value == null ? '—' : _formatInt(value);

  String _formatWeight(double? value) =>
      value == null ? '—' : value.toStringAsFixed(1).replaceAll('.', ',');

  String _formatWeightChange(double? value) {
    if (value == null) return '—';
    final text = value.abs().toStringAsFixed(1).replaceAll('.', ',');
    if (value > 0) return '+$text кг';
    if (value < 0) return '−$text кг';
    return '0,0 кг';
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
