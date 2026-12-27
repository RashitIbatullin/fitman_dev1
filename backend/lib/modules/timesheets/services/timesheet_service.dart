import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/timesheets/repositories/timesheet_repository.dart';
import 'package:fitman_backend/security/access_policy.dart';
import 'package:fitman_common/fitman_common.dart';

/// Расчёт табелей по завершённым занятиям тренеров и инструкторов.
class TimesheetService {
  TimesheetService(this._repository);

  final TimesheetRepository _repository;

  static const Map<String, String> _roleTitles = {
    'trainer': 'Тренер',
    'instructor': 'Инструктор',
  };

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

  Future<TimesheetData> getTimesheet({
    required User user,
    required String fromDate,
    required String toDate,
    required String grid,
    required String group,
    required String? employeeId,
    required bool includeArchived,
  }) async {
    final from = _parseDate(fromDate, 'from');
    final to = _parseDate(toDate, 'to');
    if (to.isBefore(from)) {
      throw const ValidationException(
        'Дата окончания не может быть раньше даты начала.',
      );
    }
    if (!const {'day', 'week', 'month'}.contains(grid)) {
      throw const ValidationException('Неизвестный вид сетки табеля.');
    }
    if (!const {'all', 'trainers', 'instructors'}.contains(group)) {
      throw const ValidationException('Неизвестная группа сотрудников.');
    }

    final isAdmin = AccessPolicy.isAdmin(user);
    final canManage = AccessPolicy.isManagerOrAdmin(user);
    final roles = AccessPolicy.rolesOf(user);
    final targetEmployeeId = canManage
        ? _emptyToNull(employeeId)
        : (roles.any((role) => role == 'trainer' || role == 'instructor')
              ? user.id
              : throw const ForbiddenException(
                  'Табель доступен сотрудникам центра.',
                ));
    final withArchived = isAdmin && includeArchived;
    final timezone = await _repository.getCenterTimezone();

    // Администратору нужен полный список для перехода в личный табель
    // даже при выключенном переключателе архивных сотрудников.
    final columns = _buildColumns(from, to, grid);
    final employeesFuture = _repository.getEmployees(
      includeArchived: isAdmin,
    );
    // Участники занятия нужны только для личного табеля с диалогом занятий;
    // в групповом табеле не тратим время на коррелированный подзапрос.
    final factsFuture = _repository.getCompletedLessons(
      fromDate: _formatDate(from),
      toDate: _formatDate(to),
      timezone: timezone,
      includeParticipants: targetEmployeeId != null,
    );
    final allEmployeesRaw = await employeesFuture;
    final allEmployees = allEmployeesRaw
        .map(_employeeFromRow)
        .toList(growable: false);
    final pickerEmployees = withArchived
        ? allEmployees
        : allEmployees.where((employee) => !employee.archived).toList();
    final facts = await factsFuture;

    if (targetEmployeeId == null) {
      return _buildGroup(
        from: from,
        to: to,
        grid: grid,
        group: group,
        timezone: timezone,
        employees: pickerEmployees,
        columns: columns,
        facts: facts,
      );
    }

    final employee = _findEmployee(allEmployees, targetEmployeeId);
    if (employee == null) {
      throw const NotFoundException('Сотрудник не найден.');
    }
    return _buildSingle(
      from: from,
      to: to,
      grid: grid,
      timezone: timezone,
      employee: employee,
      employees: pickerEmployees,
      columns: columns,
      facts: facts,
    );
  }

  TimesheetData _buildGroup({
    required DateTime from,
    required DateTime to,
    required String grid,
    required String group,
    required String timezone,
    required List<TimesheetEmployee> employees,
    required List<TimesheetColumn> columns,
    required List<Map<String, dynamic>> facts,
  }) {
    final selected = employees.where((employee) {
      if (group == 'all') return true;
      final subtitle = employee.subtitle ?? '';
      return group == 'trainers'
          ? subtitle.contains('Тренер')
          : subtitle.contains('Инструктор');
    }).toList();

    final cellsByEmployee = <String, Map<String, int>>{
      for (final employee in selected)
        employee.id: {for (final column in columns) column.key: 0},
    };
    final lessonsByEmployee = <String, Set<String>>{
      for (final employee in selected) employee.id: <String>{},
    };
    final columnTotals = {for (final column in columns) column.key: 0};
    final allLessonIds = <String>{};

    for (final fact in facts) {
      final lessonId = fact['id'] as String? ?? '';
      final minutes = (fact['minutes'] as num?)?.toInt() ?? 0;
      final date = DateTime.tryParse(fact['local_date']?.toString() ?? '');
      if (date == null) continue;
      final columnKey = _columnKey(date, grid);
      if (!columnTotals.containsKey(columnKey)) continue;

      final employeeIds = <String>{
        if ((fact['trainer_id'] as String?) case final id?) id,
        if ((fact['instructor_id'] as String?) case final id?) id,
      };
      for (final id in employeeIds) {
        final cells = cellsByEmployee[id];
        if (cells == null) continue;
        cells[columnKey] = cells[columnKey]! + minutes;
        lessonsByEmployee[id]!.add(lessonId);
        columnTotals[columnKey] = columnTotals[columnKey]! + minutes;
        allLessonIds.add(lessonId);
      }
    }

    final rows = selected.map((employee) {
      final cells = cellsByEmployee[employee.id]!;
      return TimesheetRow(
        id: employee.id,
        title: employee.title,
        subtitle: employee.subtitle,
        totalMinutes: cells.values.fold(0, (sum, value) => sum + value),
        lessonCount: lessonsByEmployee[employee.id]!.length,
        cells: cells,
        archived: employee.archived,
      );
    }).toList();

    return TimesheetData(
      mode: 'group',
      from: _formatDate(from),
      to: _formatDate(to),
      grid: grid,
      timezone: timezone,
      columns: columns,
      rows: rows,
      totalMinutes: _sumValues(columnTotals),
      totalLessons: allLessonIds.length,
      columnTotals: columnTotals,
      employees: employees,
    );
  }

  Future<TimesheetData> _buildSingle({
    required DateTime from,
    required DateTime to,
    required String grid,
    required String timezone,
    required TimesheetEmployee employee,
    required List<TimesheetEmployee> employees,
    required List<TimesheetColumn> columns,
    required List<Map<String, dynamic>> facts,
  }) async {
    final columnTotals = {for (final column in columns) column.key: 0};
    final employeeLessonIds = <String>{};
    final clientCells = <String, Map<String, int>>{};
    final clientLessonIds = <String, Set<String>>{};
    final clientLessons = <String, List<TimesheetLesson>>{};

    for (final fact in facts) {
      final isTrainer = fact['trainer_id'] == employee.id;
      final isInstructor = fact['instructor_id'] == employee.id;
      if (!isTrainer && !isInstructor) continue;

      final lessonId = fact['id'] as String? ?? '';
      final minutes = (fact['minutes'] as num?)?.toInt() ?? 0;
      final date = DateTime.tryParse(fact['local_date']?.toString() ?? '');
      if (date == null) continue;
      final columnKey = _columnKey(date, grid);
      if (!columnTotals.containsKey(columnKey)) continue;

      employeeLessonIds.add(lessonId);
      columnTotals[columnKey] = columnTotals[columnKey]! + minutes;

      final lesson = TimesheetLesson(
        id: lessonId,
        title: fact['title']?.toString() ?? 'Занятие',
        startAt: fact['start_at']?.toString() ?? '',
        endAt: fact['end_at']?.toString() ?? '',
        minutes: minutes,
      );

      final clientIds = <String>{
        if ((fact['client_id'] as String?) case final id? when id.isNotEmpty)
          id,
        for (final id in (fact['participant_ids'] as List? ?? const []))
          if (id.toString().isNotEmpty) id.toString(),
      };
      for (final clientId in clientIds) {
        final cells = clientCells.putIfAbsent(
          clientId,
          () => {for (final column in columns) column.key: 0},
        );
        cells[columnKey] = cells[columnKey]! + minutes;
        clientLessonIds.putIfAbsent(clientId, () => <String>{}).add(lessonId);
        clientLessons.putIfAbsent(clientId, () => <TimesheetLesson>[]).add(
          lesson,
        );
      }
    }

    final contacts = await _repository.getUserContacts(
      clientCells.keys.toList(),
    );
    final rows = clientCells.entries.map((entry) {
      final contact = contacts[entry.key];
      final lessons = clientLessons[entry.key] ?? const <TimesheetLesson>[];
      lessons.sort((a, b) => a.startAt.compareTo(b.startAt));
      return TimesheetRow(
        id: entry.key,
        title: contact == null ? 'Клиент' : _fullName(contact),
        subtitle: contact?['phone']?.toString(),
        totalMinutes: _sumValues(entry.value),
        lessonCount: clientLessonIds[entry.key]?.length ?? 0,
        cells: entry.value,
        lessons: lessons,
      );
    }).toList()..sort((a, b) => a.title.compareTo(b.title));

    return TimesheetData(
      mode: 'single',
      from: _formatDate(from),
      to: _formatDate(to),
      grid: grid,
      timezone: timezone,
      columns: columns,
      rows: rows,
      totalMinutes: _sumValues(columnTotals),
      totalLessons: employeeLessonIds.length,
      columnTotals: columnTotals,
      employees: employees,
      employee: employee,
    );
  }

  TimesheetEmployee _employeeFromRow(Map<String, dynamic> row) {
    final roles = [
      for (final role in (row['role_names'] as List? ?? const []))
        _roleTitles[role.toString()] ?? role.toString(),
    ];
    return TimesheetEmployee(
      id: row['id'].toString(),
      title: _fullName(row),
      subtitle: roles.isEmpty ? null : roles.join(' · '),
      archived: row['archived_at'] != null,
    );
  }

  TimesheetEmployee? _findEmployee(
    List<TimesheetEmployee> employees,
    String id,
  ) {
    for (final employee in employees) {
      if (employee.id == id) return employee;
    }
    return null;
  }

  String _fullName(Map<String, dynamic> user) {
    return [
      user['last_name'],
      user['first_name'],
      user['middle_name'],
    ].whereType<Object>().map((part) => part.toString().trim()).where(
      (part) => part.isNotEmpty,
    ).join(' ');
  }

  List<TimesheetColumn> _buildColumns(
    DateTime from,
    DateTime to,
    String grid,
  ) {
    final columns = <TimesheetColumn>[];
    switch (grid) {
      case 'week':
        var start = from.subtract(Duration(days: from.weekday - 1));
        while (!start.isAfter(to)) {
          final end = start.add(const Duration(days: 6));
          columns.add(
            TimesheetColumn(
              key: _formatDate(start),
              label: _weekLabel(start, end),
              startDate: _formatDate(start),
              endDate: _formatDate(end),
            ),
          );
          start = start.add(const Duration(days: 7));
        }
      case 'month':
        var cursor = DateTime.utc(from.year, from.month);
        final lastMonth = DateTime.utc(to.year, to.month);
        while (!cursor.isAfter(lastMonth)) {
          final next = DateTime.utc(cursor.year, cursor.month + 1);
          final end = next.subtract(const Duration(days: 1));
          columns.add(
            TimesheetColumn(
              key: _monthKey(cursor),
              label: '${_monthShort[cursor.month - 1]} ${cursor.year}',
              startDate: _formatDate(cursor),
              endDate: _formatDate(end),
            ),
          );
          cursor = next;
        }
      default:
        var current = from;
        while (!current.isAfter(to)) {
          columns.add(
            TimesheetColumn(
              key: _formatDate(current),
              label: '${current.day} ${_monthShort[current.month - 1]}',
              startDate: _formatDate(current),
              endDate: _formatDate(current),
            ),
          );
          current = current.add(const Duration(days: 1));
        }
    }
    return columns;
  }

  String _columnKey(DateTime date, String grid) {
    switch (grid) {
      case 'week':
        final monday = date.subtract(Duration(days: date.weekday - 1));
        return _formatDate(monday);
      case 'month':
        return _monthKey(date);
      default:
        return _formatDate(date);
    }
  }

  String _monthKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}';

  String _weekLabel(DateTime start, DateTime end) {
    if (start.month == end.month) {
      return '${start.day}–${end.day} ${_monthShort[end.month - 1]}';
    }
    if (start.year == end.year) {
      return '${start.day} ${_monthShort[start.month - 1]} – '
          '${end.day} ${_monthShort[end.month - 1]}';
    }
    return '${start.day} ${_monthShort[start.month - 1]} ${start.year} – '
        '${end.day} ${_monthShort[end.month - 1]} ${end.year}';
  }

  DateTime _parseDate(String raw, String field) {
    final value = raw.trim();
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value)) {
      throw ValidationException('Некорректная дата $field.');
    }
    final parsed = DateTime.tryParse('${value}T00:00:00Z');
    if (parsed == null) {
      throw ValidationException('Некорректная дата $field.');
    }
    return parsed;
  }

  String _formatDate(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  String? _emptyToNull(String? value) {
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }

  int _sumValues(Map<String, int> values) =>
      values.values.fold(0, (sum, value) => sum + value);
}
