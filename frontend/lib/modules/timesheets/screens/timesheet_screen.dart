import 'package:file_picker/file_picker.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../utils/center_time.dart';
import '../../../utils/export_actions.dart';
import '../../../utils/export_file_format.dart';
import '../../../widgets/export_menu_button.dart';
import '../../users/access_policy.dart';
import '../../users/providers/auth_provider.dart';
import '../timesheet_export.dart';
import '../providers/timesheet_providers.dart';

/// Дашборд «Табели»: сводный табель сотрудников или личный табель.
class TimesheetScreen extends ConsumerStatefulWidget {
  /// Личный табель тренера/инструктора: выбор сотрудника скрыт.
  final bool personal;

  /// Сотрудник для личного табеля или начального одиночного режима.
  final String? employeeId;

  const TimesheetScreen({super.key, this.personal = false, this.employeeId});

  @override
  ConsumerState<TimesheetScreen> createState() => _TimesheetScreenState();
}

class _TimesheetScreenState extends ConsumerState<TimesheetScreen> {
  static const List<String> _monthShort = [
    'янв',
    'фев',
    'мар',
    'апр',
    'май',
    'июн',
    'июл',
    'авг',
    'сен',
    'окт',
    'ноя',
    'дек',
  ];

  late DateTime _from;
  late DateTime _to;
  String _grid = 'day';
  String _group = 'all';
  String _preset = 'week';
  String? _selectedEmployeeId;
  bool _includeArchived = false;
  bool _exporting = false;
  bool _compact = false;
  List<TimesheetEmployee> _employees = const [];
  TimesheetEmployee? _currentEmployee;
  final ScrollController _tableHorizontalController = ScrollController();

  @override
  void initState() {
    super.initState();
    final now = CenterTime.now();
    final today = DateTime(now.year, now.month, now.day);
    _from = today.subtract(Duration(days: today.weekday - 1));
    _to = _from.add(const Duration(days: 6));
    _selectedEmployeeId = widget.employeeId;
  }

  @override
  void dispose() {
    _tableHorizontalController.dispose();
    super.dispose();
  }

  TimesheetQuery get _query => TimesheetQuery(
    from: _isoDate(_from),
    to: _isoDate(_to),
    grid: _grid,
    group: _group,
    employeeId: _selectedEmployeeId,
    includeArchived: _includeArchived && !_compact,
  );

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).value?.user;
    final isAdmin = AppAccess.isAdmin(user);
    final canManage = !widget.personal && AppAccess.isManagerOrAdmin(user);
    final compact = MediaQuery.sizeOf(context).width < 700;
    _compact = compact;
    final query = _query;
    final timesheetAsync = ref.watch(timesheetProvider(query));
    final data = timesheetAsync.valueOrNull;
    if (data != null) {
      _employees = data.employees;
      _currentEmployee = data.employee;
    }

    final employeeTitle = _employeeTitleFor(_selectedEmployeeId);
    final title = widget.personal || _selectedEmployeeId != null
        ? (employeeTitle == null ? 'Табель' : 'Табель: $employeeTitle')
        : 'Табели';
    final backToGroup = canManage && _selectedEmployeeId != null;
    final exportData = timesheetAsync.isLoading ? null : data;
    final activeFilters = _activeFilterCount(canManage);
    return PopScope<Object?>(
      canPop: !backToGroup,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop || !backToGroup) return;
        setState(() => _selectedEmployeeId = null);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          actions: [
            if (compact) ...[
              IconButton(
                tooltip: 'Фильтры',
                onPressed: () => _openFiltersSheet(canManage: canManage),
                icon: Badge.count(
                  count: activeFilters,
                  isLabelVisible: activeFilters > 0,
                  child: const Icon(Icons.tune),
                ),
              ),
              ExportMenuButton(
                key: const ValueKey('timesheet-export-compact'),
                enabled: exportData != null && !_exporting,
                itemKeyPrefix: 'timesheet',
                onSelected: (format) {
                  final current = exportData;
                  if (current != null) _exportTimesheet(current, format);
                },
              ),
            ],
          ],
        ),
        body: Column(
          children: [
            if (compact)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
                child: _buildPeriodCard(context),
              )
            else
              _buildControls(
                context,
                ref,
                canManage: canManage,
                isAdmin: isAdmin,
                exportData: exportData,
              ),
            Expanded(
              child: timesheetAsync.when(
                data: (data) =>
                    _buildData(context, ref, data, compact: compact),
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, stackTrace) => Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Не удалось загрузить табель: $error',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: () =>
                              ref.invalidate(timesheetProvider(query)),
                          child: const Text('Повторить'),
                        ),
                      ],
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

  Widget _buildControls(
    BuildContext context,
    WidgetRef ref, {
    required bool canManage,
    required bool isAdmin,
    required TimesheetData? exportData,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildPeriodCard(context),
          const SizedBox(height: 8),
          _buildFilterControls(
            context,
            ref,
            canManage: canManage,
            isAdmin: isAdmin,
            exportData: exportData,
          ),
        ],
      ),
    );
  }

  Widget _buildPeriodCard(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        child: Row(
          children: [
            IconButton(
              tooltip: 'Предыдущий период',
              onPressed: () => _shiftPeriod(-1),
              icon: const Icon(Icons.chevron_left),
            ),
            Expanded(
              child: TextButton.icon(
                onPressed: _pickRange,
                icon: const Icon(Icons.date_range, size: 18),
                label: Text(
                  _rangeLabel(_from, _to),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Следующий период',
              onPressed: () => _shiftPeriod(1),
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterControls(
    BuildContext context,
    WidgetRef ref, {
    required bool canManage,
    required bool isAdmin,
    required TimesheetData? exportData,
  }) {
    final employeeOptions = _employeeOptions();
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        SizedBox(
          width: 160,
          child: DropdownButtonFormField<String>(
            key: ValueKey('timesheet-preset-$_preset'),
            initialValue: _preset,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Период',
              border: OutlineInputBorder(),
              isDense: true,
              contentPadding: EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 10,
              ),
            ),
            items: const [
              DropdownMenuItem(
                value: 'today',
                child: Text(
                  'Сегодня',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              DropdownMenuItem(
                value: 'week',
                child: Text(
                  'Неделя',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              DropdownMenuItem(
                value: 'month',
                child: Text(
                  'Месяц',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              DropdownMenuItem(
                value: 'prevMonth',
                child: Text(
                  'Прошлый месяц',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              DropdownMenuItem(
                value: 'custom',
                child: Text(
                  'Произвольный',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
            onChanged: (value) async {
              if (value == null) return;
              if (value == 'custom') {
                setState(() => _preset = 'custom');
                await _pickRange();
              } else {
                _applyPreset(value);
              }
            },
          ),
        ),
        SizedBox(
          width: 130,
          child: DropdownButtonFormField<String>(
            key: ValueKey('timesheet-grid-$_grid'),
            initialValue: _grid,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Вид сетки',
              border: OutlineInputBorder(),
              isDense: true,
              contentPadding: EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 10,
              ),
            ),
            items: const [
              DropdownMenuItem(
                value: 'day',
                child: Text(
                  'День',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              DropdownMenuItem(
                value: 'week',
                child: Text(
                  'Неделя',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              DropdownMenuItem(
                value: 'month',
                child: Text(
                  'Месяц',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
            onChanged: (value) {
              if (value != null) setState(() => _grid = value);
            },
          ),
        ),
        if (canManage && _selectedEmployeeId == null)
          SizedBox(
            width: 160,
            child: DropdownButtonFormField<String>(
              key: ValueKey('timesheet-group-$_group'),
              initialValue: _group,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Сотрудники',
                border: OutlineInputBorder(),
                isDense: true,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 10,
                ),
              ),
              items: const [
                DropdownMenuItem(
                  value: 'all',
                  child: Text(
                    'Все',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                DropdownMenuItem(
                  value: 'trainers',
                  child: Text(
                    'Тренеры',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                DropdownMenuItem(
                  value: 'instructors',
                  child: Text(
                    'Инструкторы',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _group = value);
              },
            ),
          ),
        if (canManage)
          SizedBox(
            width: 190,
            child: DropdownButtonFormField<String>(
              key: ValueKey(
                'timesheet-employee-${_selectedEmployeeId ?? ''}-'
                '${employeeOptions.length}',
              ),
              initialValue: _selectedEmployeeId ?? '',
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Сотрудник',
                border: OutlineInputBorder(),
                isDense: true,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 10,
                ),
              ),
              items: [
                const DropdownMenuItem(
                  value: '',
                  child: Text(
                    'Все сотрудники',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                for (final employee in employeeOptions)
                  DropdownMenuItem(
                    value: employee.id,
                    child: Text(
                      employee.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (value) {
                setState(() {
                  _selectedEmployeeId = value == null || value.isEmpty
                      ? null
                      : value;
                });
              },
            ),
          ),
        if (isAdmin && canManage && _selectedEmployeeId == null)
          FilterChip(
            label: const Text('Архивные'),
            selected: _includeArchived,
            visualDensity: VisualDensity.compact,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            avatar: const Icon(Icons.archive_outlined, size: 16),
            onSelected: (value) => setState(() => _includeArchived = value),
          ),
        ExportMenuButton(
          key: const ValueKey('timesheet-export-wide'),
          enabled: !_exporting && exportData != null,
          compact: false,
          itemKeyPrefix: 'timesheet',
          onSelected: (format) {
            final current = exportData;
            if (current != null) _exportTimesheet(current, format);
          },
        ),
        IconButton(
          tooltip: 'Обновить',
          onPressed: () => ref.invalidate(timesheetProvider(_query)),
          icon: const Icon(Icons.refresh),
        ),
      ],
    );
  }

  int _activeFilterCount(bool canManage) {
    var count = 0;
    if (_grid != 'day') count++;
    if (canManage && _selectedEmployeeId == null && _group != 'all') count++;
    if (canManage && _selectedEmployeeId != null) count++;
    return count;
  }

  Future<void> _openFiltersSheet({required bool canManage}) async {
    final employeeOptions = _employeeOptions();
    var preset = _preset;
    var grid = _grid;
    var group = _group;
    var employeeId = _selectedEmployeeId;
    final result = await showModalBottomSheet<_TimesheetFiltersSelection>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return SafeArea(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  16,
                  0,
                  16,
                  16 + MediaQuery.viewInsetsOf(context).bottom,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Фильтры табеля',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 16),
                    _buildSheetDropdown<String>(
                      label: 'Период',
                      value: preset,
                      items: [
                        if (preset == 'custom')
                          const DropdownMenuItem(
                            value: 'custom',
                            child: Text('Произвольный'),
                          ),
                        const DropdownMenuItem(
                          value: 'today',
                          child: Text('Сегодня'),
                        ),
                        const DropdownMenuItem(
                          value: 'week',
                          child: Text('Неделя'),
                        ),
                        const DropdownMenuItem(
                          value: 'month',
                          child: Text('Месяц'),
                        ),
                        const DropdownMenuItem(
                          value: 'prevMonth',
                          child: Text('Прошлый месяц'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setSheetState(() => preset = value);
                        }
                      },
                    ),
                    _buildSheetDropdown<String>(
                      label: 'Вид сетки',
                      value: grid,
                      items: const [
                        DropdownMenuItem(value: 'day', child: Text('День')),
                        DropdownMenuItem(value: 'week', child: Text('Неделя')),
                        DropdownMenuItem(value: 'month', child: Text('Месяц')),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setSheetState(() => grid = value);
                        }
                      },
                    ),
                    if (canManage && employeeId == null)
                      _buildSheetDropdown<String>(
                        label: 'Сотрудники',
                        value: group,
                        items: const [
                          DropdownMenuItem(value: 'all', child: Text('Все')),
                          DropdownMenuItem(
                            value: 'trainers',
                            child: Text('Тренеры'),
                          ),
                          DropdownMenuItem(
                            value: 'instructors',
                            child: Text('Инструкторы'),
                          ),
                        ],
                        onChanged: (value) {
                          if (value != null) {
                            setSheetState(() => group = value);
                          }
                        },
                      ),
                    if (canManage)
                      _buildSheetDropdown<String>(
                        label: 'Сотрудник',
                        value: employeeId ?? '',
                        items: [
                          const DropdownMenuItem(
                            value: '',
                            child: Text('Все сотрудники'),
                          ),
                          for (final employee in employeeOptions)
                            DropdownMenuItem(
                              value: employee.id,
                              child: Text(
                                employee.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: (value) {
                          if (value == null) return;
                          setSheetState(() {
                            employeeId = value.isEmpty ? null : value;
                          });
                        },
                      ),
                    const SizedBox(height: 4),
                    FilledButton(
                      onPressed: () => Navigator.of(sheetContext).pop(
                        _TimesheetFiltersSelection(
                          preset: preset,
                          grid: grid,
                          group: group,
                          employeeId: employeeId,
                        ),
                      ),
                      child: const Text('Применить'),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
    if (!mounted || result == null) return;
    if (result.preset != _preset && result.preset != 'custom') {
      _applyPreset(result.preset);
    }
    setState(() {
      _grid = result.grid;
      _group = result.group;
      _selectedEmployeeId = result.employeeId;
      if (_compact) _includeArchived = false;
    });
  }

  Widget _buildSheetDropdown<T>({
    required String label,
    required T value,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<T>(
        key: ValueKey('sheet-$label-$value'),
        initialValue: value,
        isExpanded: true,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 10,
            vertical: 10,
          ),
        ),
        items: items,
        onChanged: onChanged,
      ),
    );
  }

  List<TimesheetEmployee> _employeeOptions() {
    final result = [..._employees];
    final current = _currentEmployee;
    if (current != null && !result.any((item) => item.id == current.id)) {
      result.add(current);
    }
    return result;
  }

  String? _employeeTitleFor(String? id) {
    if (id == null) return null;
    for (final employee in _employeeOptions()) {
      if (employee.id == id) return employee.title;
    }
    return null;
  }

  Widget _buildData(
    BuildContext context,
    WidgetRef ref,
    TimesheetData data, {
    required bool compact,
  }) {
    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(timesheetProvider(_query));
        await ref.read(timesheetProvider(_query).future);
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(12, compact ? 4 : 8, 12, 24),
        children: [
          _buildSummary(context, data, compact: compact),
          const SizedBox(height: 8),
          if (data.rows.isEmpty)
            _buildEmptyState(context, data)
          else
            _buildTable(context, data),
          const SizedBox(height: 8),
          Text(
            data.mode == 'group'
                ? 'Нажмите на сотрудника, чтобы открыть его личный табель.'
                : 'Нажмите на клиента, чтобы увидеть его занятия за период.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummary(
    BuildContext context,
    TimesheetData data, {
    required bool compact,
  }) {
    final theme = Theme.of(context);
    if (compact) {
      final rowsLabel = data.mode == 'group' ? 'Сотрудников' : 'Клиентов';
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        child: Text(
          'Часов: ${_formatMinutes(data.totalMinutes)} · '
          'Занятий: ${data.totalLessons} · '
          '$rowsLabel: ${data.rows.length}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
    }
    final divider = Container(
      width: 1,
      height: 32,
      color: theme.colorScheme.outlineVariant,
    );
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: _StatValue(
                title: 'Часов',
                value: _formatMinutes(data.totalMinutes),
              ),
            ),
            divider,
            Expanded(
              child: _StatValue(
                title: 'Занятий',
                value: '${data.totalLessons}',
              ),
            ),
            divider,
            Expanded(
              child: _StatValue(
                title: data.mode == 'group' ? 'Сотрудников' : 'Клиентов',
                value: '${data.rows.length}',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, TimesheetData data) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: Column(
            children: [
              Icon(
                Icons.access_time_filled,
                size: 40,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: 8),
              Text(
                data.mode == 'single'
                    ? 'За выбранный период завершённых занятий нет'
                    : 'Нет сотрудников для отображения',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTable(BuildContext context, TimesheetData data) {
    final theme = Theme.of(context);
    final nameColumnTitle = data.mode == 'single' ? 'Клиент' : 'Сотрудник';
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Scrollbar(
          controller: _tableHorizontalController,
          thumbVisibility: true,
          interactive: true,
          child: SingleChildScrollView(
            controller: _tableHorizontalController,
            scrollDirection: Axis.horizontal,
            child: DataTable(
              showCheckboxColumn: false,
              columnSpacing: 18,
              horizontalMargin: 12,
              headingRowHeight: 44,
              dataRowMinHeight: 46,
              dataRowMaxHeight: 64,
              columns: [
                DataColumn(
                  label: SizedBox(width: 185, child: Text(nameColumnTitle)),
                ),
                for (final column in data.columns)
                  DataColumn(label: Text(column.label), numeric: true),
                const DataColumn(label: Text('Итого'), numeric: true),
              ],
              rows: [
                for (final row in data.rows)
                  DataRow(
                    onSelectChanged: (_) => _onRowTap(context, data, row),
                    cells: [
                      DataCell(
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 185),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                row.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              if (row.subtitle != null &&
                                  row.subtitle!.isNotEmpty)
                                Text(
                                  row.archived
                                      ? '${row.subtitle!} · Архив'
                                      : row.subtitle!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      for (final column in data.columns)
                        DataCell(_cellText(row.cells[column.key] ?? 0)),
                      DataCell(
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              _formatMinutes(row.totalMinutes),
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (row.lessonCount > 0)
                              Text(
                                '${row.lessonCount} зан.',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                DataRow(
                  cells: [
                    const DataCell(
                      Text(
                        'Всего',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    for (final column in data.columns)
                      DataCell(
                        _cellText(
                          data.columnTotals[column.key] ?? 0,
                          bold: true,
                        ),
                      ),
                    DataCell(
                      Text(
                        _formatMinutes(data.totalMinutes),
                        style: const TextStyle(fontWeight: FontWeight.bold),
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

  Widget _cellText(int minutes, {bool bold = false}) {
    final theme = Theme.of(context);
    if (minutes == 0) {
      return Text('—', style: TextStyle(color: theme.colorScheme.outline));
    }
    return Text(
      _formatMinutes(minutes),
      textAlign: TextAlign.right,
      style: bold ? const TextStyle(fontWeight: FontWeight.bold) : null,
    );
  }

  void _onRowTap(BuildContext context, TimesheetData data, TimesheetRow row) {
    if (data.mode == 'group') {
      setState(() => _selectedEmployeeId = row.id);
      return;
    }
    _showClientLessons(context, data, row);
  }

  Future<void> _showClientLessons(
    BuildContext context,
    TimesheetData data,
    TimesheetRow row,
  ) {
    return showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(row.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        content: SizedBox(
          width: 440,
          height: MediaQuery.sizeOf(context).height * 0.5,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Занятия за период ${_rangeLabel(DateTime.parse(data.from), DateTime.parse(data.to))}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              Expanded(
                child: row.lessons.isEmpty
                    ? const Center(child: Text('Занятий нет'))
                    : ListView.separated(
                        itemCount: row.lessons.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final lesson = row.lessons[index];
                          final start = DateTime.tryParse(lesson.startAt);
                          final startLabel = start == null
                              ? lesson.startAt
                              : CenterTime.format(
                                  start,
                                  'd MMM y, HH:mm',
                                  locale: 'ru',
                                );
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.fitness_center),
                            title: Text(
                              lesson.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(startLabel),
                            trailing: Text(_formatMinutes(lesson.minutes)),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Закрыть'),
          ),
        ],
      ),
    );
  }

  Future<void> _pickRange() async {
    final now = CenterTime.now();
    final picked = await showDateRangePicker(
      context: context,
      locale: const Locale('ru'),
      helpText: 'Период табеля',
      cancelText: 'Отмена',
      confirmText: 'Выбрать',
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 2, 12, 31),
      initialDateRange: DateTimeRange(start: _from, end: _to),
    );
    if (picked == null) {
      if (_preset == 'custom') {
        setState(() => _preset = _presetForRange(_from, _to));
      }
      return;
    }
    setState(() {
      _from = _dateOnly(picked.start);
      _to = _dateOnly(picked.end);
      _preset = _presetForRange(_from, _to);
    });
  }

  void _applyPreset(String preset) {
    final now = CenterTime.now();
    final today = DateTime(now.year, now.month, now.day);
    setState(() {
      switch (preset) {
        case 'today':
          _from = today;
          _to = today;
        case 'week':
          _from = today.subtract(Duration(days: today.weekday - 1));
          _to = _from.add(const Duration(days: 6));
        case 'month':
          _from = DateTime(today.year, today.month, 1);
          _to = today;
        case 'prevMonth':
          _from = DateTime(today.year, today.month - 1, 1);
          _to = DateTime(today.year, today.month, 0);
      }
      _preset = preset;
    });
  }

  void _shiftPeriod(int direction) {
    setState(() {
      final monthPeriod =
          _preset == 'month' ||
          _preset == 'prevMonth' ||
          _isMonthPeriodRange(_from, _to);
      if (monthPeriod) {
        // Для месячного периода двигаемся по календарным месяцам:
        // прошедшие и будущие — целиком, текущий — по сегодняшний день.
        final now = CenterTime.now();
        final today = DateTime(now.year, now.month, now.day);
        final target = DateTime(_from.year, _from.month + direction, 1);
        _from = target;
        _to = target.year == today.year && target.month == today.month
            ? today
            : DateTime(target.year, target.month + 1, 0);
      } else {
        final days = _to.difference(_from).inDays + 1;
        _from = _from.add(Duration(days: days * direction));
        _to = _to.add(Duration(days: days * direction));
      }
      _preset = _presetForRange(_from, _to);
    });
  }

  /// Месячный период: полный календарный месяц или текущий месяц по сегодня.
  bool _isMonthPeriodRange(DateTime from, DateTime to) {
    if (from.day != 1 || from.year != to.year || from.month != to.month) {
      return false;
    }
    final lastDay = DateTime(to.year, to.month + 1, 0).day;
    if (to.day == lastDay) return true;
    final now = CenterTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return to == today;
  }

  /// Подбирает подпись периода по выбранному диапазону, чтобы стрелки
  /// не переключали комбобокс на «Произвольный» при обычном листании.
  String _presetForRange(DateTime from, DateTime to) {
    final now = CenterTime.now();
    final today = DateTime(now.year, now.month, now.day);
    if (from == today && to == today) return 'today';
    if (from.weekday == 1 && to.difference(from).inDays == 6) {
      return 'week';
    }
    if (_isMonthPeriodRange(from, to)) {
      if (from.year == today.year && from.month == today.month) {
        return 'month';
      }
      final previousMonth = DateTime(today.year, today.month - 1, 1);
      if (from == previousMonth) return 'prevMonth';
      return 'month';
    }
    return 'custom';
  }

  DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  String _isoDate(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  String _rangeLabel(DateTime from, DateTime to) {
    if (from.year == to.year && from.month == to.month) {
      if (from.day == to.day) {
        return '${from.day} ${_monthShort[from.month - 1]} ${from.year}';
      }
      return '${from.day}–${to.day} ${_monthShort[from.month - 1]} ${from.year}';
    }
    if (from.year == to.year) {
      return '${from.day} ${_monthShort[from.month - 1]} – '
          '${to.day} ${_monthShort[to.month - 1]} ${from.year}';
    }
    return '${from.day} ${_monthShort[from.month - 1]} ${from.year} – '
        '${to.day} ${_monthShort[to.month - 1]} ${to.year}';
  }

  String _formatMinutes(int minutes) {
    if (minutes <= 0) return '0 ч';
    final hours = minutes ~/ 60;
    final rest = minutes % 60;
    if (hours == 0) return '$rest мин';
    if (rest == 0) return '$hours ч';
    return '$hours ч $rest мин';
  }

  Future<void> _exportTimesheet(
    TimesheetData data,
    ExportFileFormat format,
  ) async {
    setState(() => _exporting = true);
    try {
      final exportedAt = CenterTime.now();
      final fileName = timesheetExportFileName(data, format, exportedAt);
      final bytes = await buildTimesheetExport(data, format);
      final uri = await FilePicker.saveFile(
        fileName: fileName,
        bytes: bytes,
        mimeType: format.mimeType,
        dialogTitle: 'Экспорт табеля в ${format.label}',
      );
      if (!mounted) return;
      // На web сохранение идёт через скачивание браузером и возвращает null.
      if (kIsWeb || uri != null) {
        showExportSavedSnackBar(
          context: context,
          formatLabel: format.label,
          onShare: () => _shareTimesheet(data, format, bytes, fileName),
        );
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось экспортировать табель: $error')),
      );
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _shareTimesheet(
    TimesheetData data,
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
        title: 'Табель ${data.from} — ${data.to}',
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Не удалось открыть или поделиться табелем: $error'),
        ),
      );
    }
  }
}

class _StatValue extends StatelessWidget {
  const _StatValue({required this.title, required this.value});

  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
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
    );
  }
}

class _TimesheetFiltersSelection {
  const _TimesheetFiltersSelection({
    required this.preset,
    required this.grid,
    required this.group,
    required this.employeeId,
  });

  final String preset;
  final String grid;
  final String group;
  final String? employeeId;
}
