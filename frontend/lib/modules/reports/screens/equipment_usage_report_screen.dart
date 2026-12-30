import 'package:file_picker/file_picker.dart';
import 'package:fitman_common/fitman_common.dart';
import 'dart:math' as math;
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
import '../equipment_usage_export.dart';
import '../equipment_usage_info.dart';
import '../providers/report_providers.dart';

enum _EquipmentUsagePreset { month, quarter, year }

/// Отчёт «Анализ использования оборудования».
class EquipmentUsageReportScreen extends ConsumerStatefulWidget {
  final DateTime? initialAnchor;

  const EquipmentUsageReportScreen({super.key, this.initialAnchor});

  @override
  ConsumerState<EquipmentUsageReportScreen> createState() =>
      _EquipmentUsageReportScreenState();
}

class _EquipmentUsageReportScreenState
    extends ConsumerState<EquipmentUsageReportScreen> {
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
  _EquipmentUsagePreset _preset = _EquipmentUsagePreset.month;
  String? _typeId;
  List<EquipmentType> _types = const [];
  final ScrollController _tableController = ScrollController();
  bool _busy = false;
  bool _exporting = false;

  @override
  void initState() {
    super.initState();
    final now = CenterTime.now();
    final initial = widget.initialAnchor ?? DateTime(now.year, now.month, 1);
    _anchor = DateTime(initial.year, initial.month, 1);
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadEquipmentTypes());
  }

  Future<void> _loadEquipmentTypes() async {
    try {
      final types = await ApiService.getAllEquipmentTypes(isArchived: false);
      if (mounted) setState(() => _types = types);
    } catch (_) {
      // Фильтр по типу оборудования необязателен.
    }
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

  EquipmentUsageQuery get _query => EquipmentUsageQuery(
    startDate: _isoDate(_period.start),
    endDate: _isoDate(_period.end),
    typeId: _typeId,
  );

  static ({DateTime start, DateTime end}) _periodFor(
    DateTime anchor,
    _EquipmentUsagePreset preset,
  ) {
    switch (preset) {
      case _EquipmentUsagePreset.month:
        return (
          start: DateTime(anchor.year, anchor.month, 1),
          end: DateTime(anchor.year, anchor.month + 1, 0),
        );
      case _EquipmentUsagePreset.quarter:
        final quarterStart = ((anchor.month - 1) ~/ 3) * 3 + 1;
        return (
          start: DateTime(anchor.year, quarterStart, 1),
          end: DateTime(anchor.year, quarterStart + 3, 0),
        );
      case _EquipmentUsagePreset.year:
        return (
          start: DateTime(anchor.year, 1, 1),
          end: DateTime(anchor.year, 12, 31),
        );
    }
  }

  DateTime _shiftedAnchor(int direction) {
    switch (_preset) {
      case _EquipmentUsagePreset.month:
        return DateTime(_anchor.year, _anchor.month + direction, 1);
      case _EquipmentUsagePreset.quarter:
        return DateTime(_anchor.year, _anchor.month + direction * 3, 1);
      case _EquipmentUsagePreset.year:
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
    final reportAsync = ref.watch(equipmentUsageReportProvider(query));
    final report = reportAsync.valueOrNull;
    final compact = MediaQuery.sizeOf(context).width < 700;
    final canExport = report != null && !reportAsync.isLoading && !_exporting;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Использование оборудования',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
        actions: [
          const ReportInfoButton(
            title: equipmentUsageInfoTitle,
            sections: equipmentUsageInfoSections,
          ),
          if (!compact)
            IconButton(
              tooltip: 'Обновить',
              onPressed: reportAsync.isLoading
                  ? null
                  : () => ref.invalidate(equipmentUsageReportProvider(query)),
              icon: const Icon(Icons.refresh),
            ),
          ExportMenuButton(
            enabled: canExport,
            itemKeyPrefix: 'equipment-usage',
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
                      ref.invalidate(equipmentUsageReportProvider(_query)),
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
    EquipmentUsageReport report, {
    required bool compact,
  }) {
    final theme = Theme.of(context);
    final m = report.metrics;
    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(equipmentUsageReportProvider(_query));
        await ref.read(equipmentUsageReportProvider(_query).future);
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
                    title: 'Единиц оборудования',
                    value: _formatInt(m.totalItems),
                    icon: Icons.fitness_center_outlined,
                  ),
                  _KpiCard(
                    title: 'Доступно для брони',
                    value: _formatInt(m.totalBookable),
                    icon: Icons.event_available_outlined,
                  ),
                  _KpiCard(
                    title: 'Наработка, ч',
                    value: _formatDecimal(m.totalUsageHours.toDouble()),
                    icon: Icons.timer_outlined,
                  ),
                  _KpiCard(
                    title: 'Среднее состояние',
                    value: _formatDecimal(m.averageCondition),
                    icon: Icons.star_border,
                  ),
                  _KpiCard(
                    title: 'Бронирований',
                    value: _formatInt(m.totalBookingCount),
                    icon: Icons.calendar_month_outlined,
                  ),
                  _KpiCard(
                    title: 'Обслуживаний',
                    value: _formatInt(m.totalMaintenanceCount),
                    icon: Icons.build_outlined,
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
                child: DropdownButton<_EquipmentUsagePreset>(
                  key: const ValueKey('equipment-usage-preset'),
                  value: _preset,
                  isExpanded: true,
                  items: const [
                    DropdownMenuItem(
                      value: _EquipmentUsagePreset.month,
                      child: Text('Месяц'),
                    ),
                    DropdownMenuItem(
                      value: _EquipmentUsagePreset.quarter,
                      child: Text('Квартал'),
                    ),
                    DropdownMenuItem(
                      value: _EquipmentUsagePreset.year,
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
              child: SizedBox(width: 280, child: _buildTypeFilter()),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTypeFilter() {
    final hasType = _typeId != null && _types.any((type) => type.id == _typeId);
    return InputDecorator(
      decoration: const InputDecoration(
        labelText: 'Тип оборудования',
        border: OutlineInputBorder(),
        isDense: true,
        contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String?>(
          key: const ValueKey('equipment-usage-type-filter'),
          value: hasType ? _typeId : null,
          isExpanded: true,
          isDense: true,
          items: [
            const DropdownMenuItem<String?>(
              value: null,
              child: Text('Все типы'),
            ),
            for (final type in _types)
              DropdownMenuItem<String?>(
                value: type.id,
                child: Text(type.name, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: (value) => setState(() => _typeId = value),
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
    EquipmentUsageReport report,
  ) {
    final m = report.metrics;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      child: Text(
        'Единиц: ${m.totalItems} · Для брони: ${m.totalBookable} · '
        'Наработка: ${_formatDecimal(m.totalUsageHours.toDouble())} ч · '
        'Брони: ${m.totalBookingCount} · Обслуживаний: ${m.totalMaintenanceCount}',
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w700,
          height: 1.35,
        ),
      ),
    );
  }

  Widget _buildTableCard(BuildContext context, EquipmentUsageReport report) {
    final theme = Theme.of(context);
    final maxItems = report.types.fold<int>(
      0,
      (value, type) => math.max(value, type.itemsCount),
    );
    final maxBookable = report.types.fold<int>(
      0,
      (value, type) => math.max(value, type.bookableCount),
    );
    final maxUsage = report.types.fold<int>(
      0,
      (value, type) => math.max(value, type.usageHours),
    );
    final maxBooking = report.types.fold<int>(
      0,
      (value, type) => math.max(value, type.bookingCount),
    );
    final maxMaintenance = report.types.fold<int>(
      0,
      (value, type) => math.max(value, type.maintenanceCount),
    );
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ScrollConfiguration(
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
                key: const ValueKey('equipment-usage-table-scroll'),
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
                      label: Text('Тип оборудования'),
                      columnWidth: FixedColumnWidth(250),
                    ),
                    DataColumn(
                      label: Text('Ед.'),
                      numeric: true,
                      columnWidth: FixedColumnWidth(100),
                    ),
                    DataColumn(
                      label: Text('Для брони'),
                      numeric: true,
                      columnWidth: FixedColumnWidth(150),
                    ),
                    DataColumn(
                      label: Text('Наработка, ч'),
                      numeric: true,
                      columnWidth: FixedColumnWidth(190),
                    ),
                    DataColumn(
                      label: Text('Состояние'),
                      numeric: true,
                      columnWidth: FixedColumnWidth(150),
                    ),
                    DataColumn(
                      label: Text('Брони'),
                      numeric: true,
                      columnWidth: FixedColumnWidth(100),
                    ),
                    DataColumn(
                      label: Text('Обслуживаний'),
                      numeric: true,
                      columnWidth: FixedColumnWidth(210),
                    ),
                  ],
                  rows: [
                    for (final type in report.types)
                      DataRow(
                        cells: [
                          DataCell(
                            Text(
                              type.typeName,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          _heatCell(
                            _formatInt(type.itemsCount),
                            color: _heatColor(
                              theme.colorScheme.primary,
                              type.itemsCount,
                              maxItems,
                            ),
                          ),
                          _heatCell(
                            _formatInt(type.bookableCount),
                            color: _heatColor(
                              const Color(0xFF00838F),
                              type.bookableCount,
                              maxBookable,
                            ),
                          ),
                          _heatCell(
                            _formatDecimal(type.usageHours.toDouble()),
                            color: _heatColor(
                              const Color(0xFFEF6C00),
                              type.usageHours,
                              maxUsage,
                            ),
                          ),
                          _heatCell(
                            _formatDecimal(type.averageCondition),
                            color: _conditionHeatColor(type.averageCondition),
                          ),
                          _heatCell(
                            _formatInt(type.bookingCount),
                            color: _heatColor(
                              const Color(0xFF6A1B9A),
                              type.bookingCount,
                              maxBooking,
                            ),
                          ),
                          _heatCell(
                            _formatInt(type.maintenanceCount),
                            color: _heatColor(
                              const Color(0xFF2E7D32),
                              type.maintenanceCount,
                              maxMaintenance,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
            child: Text(
              'Цвет ячейки: насыщеннее — больше значение в столбце; '
              'состояние: красный — ниже, зелёный — выше.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }

  DataCell _heatCell(String text, {Color? color}) {
    return DataCell(
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        decoration: color == null
            ? null
            : BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(6),
              ),
        child: Text(text),
      ),
    );
  }

  Color? _heatColor(Color base, num value, num max) {
    if (value <= 0 || max <= 0) return null;
    final ratio = (value / max).clamp(0.0, 1.0);
    return base.withValues(alpha: 0.08 + ratio * 0.32);
  }

  Color? _conditionHeatColor(double value) {
    if (value <= 0) return null;
    final ratio = ((value - 1) / 4).clamp(0.0, 1.0);
    final base = Color.lerp(
      const Color(0xFFC62828),
      const Color(0xFF2E7D32),
      ratio,
    )!;
    return base.withValues(alpha: 0.10 + ratio * 0.10);
  }

  void _changePeriod(int direction) {
    if (direction > 0 && !_canGoNext) return;
    setState(() => _anchor = _shiftedAnchor(direction));
  }

  Future<void> _rebuild() async {
    setState(() => _busy = true);
    try {
      final period = _period;
      await ApiService.rebuildEquipmentUsageReport(
        startDate: _isoDate(period.start),
        endDate: _isoDate(period.end),
        typeId: _typeId,
      );
      if (!mounted) return;
      ref.invalidate(equipmentUsageReportProvider(_query));
      await ref.read(equipmentUsageReportProvider(_query).future);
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
    EquipmentUsageReport report,
    ExportFileFormat format,
  ) async {
    setState(() => _exporting = true);
    try {
      final exportedAt = CenterTime.now();
      final fileName = equipmentUsageExportFileName(format, exportedAt);
      final bytes = await buildEquipmentUsageExport(
        report,
        format,
        typeName: _typeName(_typeId),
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
    EquipmentUsageReport report,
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
            'Анализ использования оборудования — ${report.periodStart} — ${report.periodEnd}',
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

  String? _typeName(String? typeId) {
    if (typeId == null) return null;
    for (final type in _types) {
      if (type.id == typeId) return type.name;
    }
    return null;
  }

  String _snapshotCaption(EquipmentUsageReport report) {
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
      case _EquipmentUsagePreset.month:
        return '${_monthNames[start.month - 1]} ${start.year}';
      case _EquipmentUsagePreset.quarter:
        final quarter = ((start.month - 1) ~/ 3) + 1;
        return '$quarter квартал ${start.year}';
      case _EquipmentUsagePreset.year:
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
