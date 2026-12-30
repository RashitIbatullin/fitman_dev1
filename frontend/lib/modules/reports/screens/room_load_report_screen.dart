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
import '../providers/report_providers.dart';
import '../room_load_export.dart';
import '../room_load_info.dart';
import '../widgets/room_load_pie_chart.dart';

enum _RoomLoadPreset { month, quarter, year }

/// Отчёт «Загрузка залов».
class RoomLoadReportScreen extends ConsumerStatefulWidget {
  final DateTime? initialAnchor;

  const RoomLoadReportScreen({super.key, this.initialAnchor});

  @override
  ConsumerState<RoomLoadReportScreen> createState() =>
      _RoomLoadReportScreenState();
}

class _RoomLoadReportScreenState extends ConsumerState<RoomLoadReportScreen> {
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
  _RoomLoadPreset _preset = _RoomLoadPreset.month;
  String? _roomId;
  List<Room> _rooms = const [];
  final ScrollController _tableController = ScrollController();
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

  @override
  void dispose() {
    _tableController.dispose();
    super.dispose();
  }

  Future<void> _loadRooms() async {
    try {
      final rooms = await ApiService.getAllRooms(isArchived: false);
      if (mounted) {
        setState(
          () => _rooms = rooms
              .where((room) => room.isActive && room.isLoadTracked)
              .toList(),
        );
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

  RoomLoadQuery get _query => RoomLoadQuery(
    startDate: _isoDate(_period.start),
    endDate: _isoDate(_period.end),
    roomId: _roomId,
  );

  static ({DateTime start, DateTime end}) _periodFor(
    DateTime anchor,
    _RoomLoadPreset preset,
  ) {
    switch (preset) {
      case _RoomLoadPreset.month:
        return (
          start: DateTime(anchor.year, anchor.month, 1),
          end: DateTime(anchor.year, anchor.month + 1, 0),
        );
      case _RoomLoadPreset.quarter:
        final quarterStart = ((anchor.month - 1) ~/ 3) * 3 + 1;
        return (
          start: DateTime(anchor.year, quarterStart, 1),
          end: DateTime(anchor.year, quarterStart + 3, 0),
        );
      case _RoomLoadPreset.year:
        return (
          start: DateTime(anchor.year, 1, 1),
          end: DateTime(anchor.year, 12, 31),
        );
    }
  }

  DateTime _shiftedAnchor(int direction) {
    switch (_preset) {
      case _RoomLoadPreset.month:
        return DateTime(_anchor.year, _anchor.month + direction, 1);
      case _RoomLoadPreset.quarter:
        return DateTime(_anchor.year, _anchor.month + direction * 3, 1);
      case _RoomLoadPreset.year:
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
    final reportAsync = ref.watch(roomLoadReportProvider(query));
    final report = reportAsync.valueOrNull;
    final compact = MediaQuery.sizeOf(context).width < 700;
    final canExport = report != null && !reportAsync.isLoading && !_exporting;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Загрузка залов',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
        actions: [
          const ReportInfoButton(
            title: roomLoadInfoTitle,
            sections: roomLoadInfoSections,
          ),
          if (!compact)
            IconButton(
              tooltip: 'Обновить',
              onPressed: reportAsync.isLoading
                  ? null
                  : () => ref.invalidate(roomLoadReportProvider(query)),
              icon: const Icon(Icons.refresh),
            ),
          ExportMenuButton(
            enabled: canExport,
            itemKeyPrefix: 'room-load',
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
                      ref.invalidate(roomLoadReportProvider(_query)),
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
    RoomLoadReport report, {
    required bool compact,
  }) {
    final theme = Theme.of(context);
    final metrics = report.metrics;
    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(roomLoadReportProvider(_query));
        await ref.read(roomLoadReportProvider(_query).future);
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
                    title: 'Занято часов',
                    value: _formatDecimal(metrics.totalMinutes / 60),
                    icon: Icons.schedule_outlined,
                  ),
                  _KpiCard(
                    title: 'Занятий',
                    value: _formatInt(metrics.totalLessons),
                    icon: Icons.event_note_outlined,
                  ),
                  _KpiCard(
                    title: 'Средняя заполняемость',
                    value:
                        '${_formatDecimal(metrics.averageOccupancyPercent)} %',
                    icon: Icons.percent_outlined,
                  ),
                  _KpiCard(
                    title: 'Участников',
                    value: _formatInt(metrics.totalParticipants),
                    icon: Icons.groups_outlined,
                  ),
                  _KpiCard(
                    title: 'Залов задействовано',
                    value: '${metrics.roomsUsed} из ${metrics.roomsTotal}',
                    icon: Icons.meeting_room_outlined,
                  ),
                ],
              ),
            const SizedBox(height: 14),
            _buildRoomsTableCard(context, report),
            const SizedBox(height: 14),
            _buildPieCard(
              context,
              title: 'Заполняемость по залам',
              slices: [
                for (final room in report.rooms)
                  if (room.occupancyPercent > 0)
                    RoomLoadPieSlice(
                      label: room.roomName,
                      value: room.occupancyPercent,
                      displayValue:
                          '${_formatDecimal(room.occupancyPercent)} %',
                    ),
              ],
            ),
            const SizedBox(height: 14),
            _buildPieCard(
              context,
              title: 'Доля часов по залам',
              slices: [
                for (final room in report.rooms)
                  if (room.sharePercent > 0)
                    RoomLoadPieSlice(
                      label: room.roomName,
                      value: room.sharePercent,
                      displayValue: '${_formatDecimal(room.sharePercent)} %',
                    ),
              ],
            ),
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
    final hasRoom = _roomId != null && _rooms.any((room) => room.id == _roomId);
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
                child: DropdownButton<_RoomLoadPreset>(
                  key: const ValueKey('room-load-preset'),
                  value: _preset,
                  isExpanded: true,
                  items: const [
                    DropdownMenuItem(
                      value: _RoomLoadPreset.month,
                      child: Text('Месяц'),
                    ),
                    DropdownMenuItem(
                      value: _RoomLoadPreset.quarter,
                      child: Text('Квартал'),
                    ),
                    DropdownMenuItem(
                      value: _RoomLoadPreset.year,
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
              child: SizedBox(
                width: 280,
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Зал',
                    border: OutlineInputBorder(),
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String?>(
                      key: const ValueKey('room-load-room-filter'),
                      value: hasRoom ? _roomId : null,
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
                            child: Text(
                              room.name,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (value) => setState(() => _roomId = value),
                    ),
                  ),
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

  Widget _buildCompactSummary(BuildContext context, RoomLoadReport report) {
    final metrics = report.metrics;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      child: Text(
        'Часов: ${_formatDecimal(metrics.totalMinutes / 60)} · '
        'Занятий: ${_formatInt(metrics.totalLessons)} · '
        'Заполняемость: '
        '${_formatDecimal(metrics.averageOccupancyPercent)} % · '
        'Залов: ${metrics.roomsUsed} из ${metrics.roomsTotal}',
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w700,
          height: 1.35,
        ),
      ),
    );
  }

  Widget _buildRoomsTableCard(BuildContext context, RoomLoadReport report) {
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
          controller: _tableController,
          thumbVisibility: true,
          trackVisibility: true,
          interactive: true,
          child: SingleChildScrollView(
            key: const ValueKey('room-load-table-scroll'),
            controller: _tableController,
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.only(bottom: 14),
            child: DataTable(
              columnSpacing: 18,
              horizontalMargin: 14,
              headingRowHeight: 46,
              dataRowMinHeight: 48,
              dataRowMaxHeight: 64,
              columns: const [
                DataColumn(
                  label: Text('Зал'),
                  columnWidth: FixedColumnWidth(220),
                ),
                DataColumn(
                  label: Text('Вмест.'),
                  numeric: true,
                  columnWidth: FixedColumnWidth(110),
                ),
                DataColumn(
                  label: Text('Занятий'),
                  numeric: true,
                  columnWidth: FixedColumnWidth(130),
                ),
                DataColumn(
                  label: Text('Часов'),
                  numeric: true,
                  columnWidth: FixedColumnWidth(110),
                ),
                DataColumn(
                  label: Text('Участн.'),
                  numeric: true,
                  columnWidth: FixedColumnWidth(140),
                ),
                DataColumn(
                  label: Text('Заполн., %'),
                  numeric: true,
                  columnWidth: FixedColumnWidth(190),
                ),
                DataColumn(
                  label: Text('Доля, %'),
                  numeric: true,
                  columnWidth: FixedColumnWidth(130),
                ),
              ],
              rows: [
                for (final room in report.rooms)
                  DataRow(
                    cells: [
                      DataCell(
                        Text(
                          room.roomName,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      DataCell(Text(_formatInt(room.capacity))),
                      DataCell(Text(_formatInt(room.lessonCount))),
                      DataCell(Text(_formatDecimal(room.lessonMinutes / 60))),
                      DataCell(Text(_formatInt(room.participants))),
                      DataCell(
                        Text('${_formatDecimal(room.occupancyPercent)} %'),
                      ),
                      DataCell(Text('${_formatDecimal(room.sharePercent)} %')),
                    ],
                  ),
                if (report.rooms.isEmpty)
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
        ),
      ),
    );
  }

  Widget _buildPieCard(
    BuildContext context, {
    required String title,
    required List<RoomLoadPieSlice> slices,
  }) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 10),
            RoomLoadPieChart(slices: slices),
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
      await ApiService.rebuildRoomLoadReport(
        startDate: _isoDate(period.start),
        endDate: _isoDate(period.end),
        roomId: _roomId,
      );
      if (!mounted) return;
      ref.invalidate(roomLoadReportProvider(_query));
      await ref.read(roomLoadReportProvider(_query).future);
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
    RoomLoadReport report,
    ExportFileFormat format,
  ) async {
    setState(() => _exporting = true);
    try {
      final exportedAt = CenterTime.now();
      final fileName = roomLoadExportFileName(format, exportedAt);
      final bytes = await buildRoomLoadExport(
        report,
        format,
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
    RoomLoadReport report,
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
        title: 'Загрузка залов — ${report.periodStart} — ${report.periodEnd}',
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

  String? _roomName(String? roomId) {
    if (roomId == null) return null;
    for (final room in _rooms) {
      if (room.id == roomId) return room.name;
    }
    return null;
  }

  String _snapshotCaption(RoomLoadReport report) {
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
      case _RoomLoadPreset.month:
        return '${_monthNames[start.month - 1]} ${start.year}';
      case _RoomLoadPreset.quarter:
        final quarter = ((start.month - 1) ~/ 3) + 1;
        return '$quarter квартал ${start.year}';
      case _RoomLoadPreset.year:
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
