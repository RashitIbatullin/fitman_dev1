import 'dart:math';
import 'dart:typed_data';

import 'package:bcrypt/bcrypt.dart';
import 'package:excel/excel.dart';
import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/audit/audit_service.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/logging/app_logger.dart';
import 'package:fitman_backend/modules/data_exchange/data_exchange_entities.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:postgres/postgres.dart';
import 'package:uuid/uuid.dart';

/// Импорт и экспорт основных таблиц через XLSX.
///
/// Импорт атомарный: сначала проверяются и применяются все строки, и при
/// любой ошибке транзакция целиком откатывается. В dry-run изменения также
/// откатываются, но администратор получает количество и список ошибок.
class DataExchangeService {
  DataExchangeService(
    this._db, {
    AuditService auditService = const AuditService(),
  }) : _auditService = auditService;

  final Database _db;
  final AuditService _auditService;
  final Uuid _uuid = const Uuid();

  static const Set<String> _staffRoleNames = {
    'admin',
    'manager',
    'trainer',
    'instructor',
    'executor',
  };

  List<DataExchangeEntityInfo> describe() {
    return [for (final entity in DataExchangeCatalog.all) entity.toInfo()];
  }

  // -------------------------------------------------------------------------
  // Экспорт
  // -------------------------------------------------------------------------

  Future<Uint8List> exportXlsx(DataExchangeEntityCode code) async {
    final definition = DataExchangeCatalog.byCode(code);
    final rows = switch (code) {
      DataExchangeEntityCode.clients => await _exportUsers(onlyClients: true),
      DataExchangeEntityCode.employees => await _exportUsers(onlyClients: false),
      DataExchangeEntityCode.equipment => await _exportEquipment(),
    };

    final excel = Excel.createExcel();
    final defaultSheet = excel.getDefaultSheet() ?? 'Sheet1';
    if (defaultSheet != definition.sheetName) {
      excel.rename(defaultSheet, definition.sheetName);
    }
    final sheet = excel[definition.sheetName];

    final headerStyle = CellStyle(
      bold: true,
      fontColorHex: ExcelColor.white,
      backgroundColorHex: ExcelColor.fromHexString('FF1976D2'),
      horizontalAlign: HorizontalAlign.Center,
      verticalAlign: VerticalAlign.Center,
      textWrapping: TextWrapping.WrapText,
    );

    for (var columnIndex = 0; columnIndex < definition.columns.length; columnIndex++) {
      final column = definition.columns[columnIndex];
      final cell = sheet.cell(
        CellIndex.indexByColumnRow(
          columnIndex: columnIndex,
          rowIndex: 0,
        ),
      );
      cell.value = TextCellValue(column.label);
      cell.cellStyle = headerStyle;
      sheet.setColumnWidth(
        columnIndex,
        _columnWidth(column.key),
      );
    }

    for (var rowIndex = 0; rowIndex < rows.length; rowIndex++) {
      final row = rows[rowIndex];
      for (var columnIndex = 0;
          columnIndex < definition.columns.length;
          columnIndex++) {
        final key = definition.columns[columnIndex].key;
        final value = row[key];
        if (value == null || value.isEmpty) continue;
        final cell = sheet.cell(
          CellIndex.indexByColumnRow(
            columnIndex: columnIndex,
            rowIndex: rowIndex + 1,
          ),
        );
        cell.value = TextCellValue(value);
      }
    }

    final instruction = excel['Инструкция'];
    final lines = <String>[
      'ФитСинтез — импорт и экспорт: ${definition.title}',
      '',
      definition.description,
      '',
      'Правила заполнения:',
      '• Не переименовывайте лист и не удаляйте строку заголовков.',
      '• Обязательные колонки отмечены в описании на экране импорта.',
      '• Пустая ячейка при обновлении означает «не изменять».',
      '• Даты: ДД.ММ.ГГГГ; логические значения: Да/Нет.',
      '• Импорт выполняется целиком: при ошибке любой строки данные не меняются.',
      '',
      'Колонки:',
      for (final column in definition.columns)
        '• ${column.label} (${column.key})'
            '${column.required ? ' — обязательна для новой записи' : ''}'
            '${column.note == null ? '' : ': ${column.note}'}',
    ];
    for (var index = 0; index < lines.length; index++) {
      final cell = instruction.cell(
        CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: index),
      );
      cell.value = TextCellValue(lines[index]);
      if (index == 0) {
        cell.cellStyle = CellStyle(bold: true, fontSize: 14);
      }
    }
    instruction.setColumnWidth(0, 110);

    final bytes = excel.encode();
    if (bytes == null) {
      throw StateError('Не удалось сформировать XLSX');
    }
    appLog.info(
      'Экспорт XLSX выполнен',
      fields: {
        'entity': code.wire,
        'rows': rows.length,
        'bytes': bytes.length,
      },
    );
    return Uint8List.fromList(bytes);
  }

  Future<List<Map<String, String?>>> _exportUsers({
    required bool onlyClients,
  }) async {
    final conn = await _db.connection;
    final staff = _staffRoleNames.toList();
    final result = await conn.execute(
      Sql.named('''
        SELECT
          u.id, u.phone, u.email, u.last_name, u.first_name, u.middle_name,
          u.gender, u.date_of_birth, u.created_at, u.archived_at,
          u.archived_reason,
          COALESCE(
            string_agg(DISTINCT r.name, ',' ORDER BY r.name)
              FILTER (WHERE r.name = ANY(@staff)),
            ''
          ) AS staff_roles
        FROM users u
        JOIN user_roles ur ON ur.user_id = u.id
        JOIN roles r ON r.id = ur.role_id
        WHERE @onlyClients = false OR r.name = 'client'
        GROUP BY u.id
        HAVING @onlyClients = false OR bool_or(r.name = 'client')
        ORDER BY u.last_name, u.first_name, u.created_at
        LIMIT 100000
      '''),
      parameters: {
        'onlyClients': onlyClients,
        'staff': staff,
      },
    );
    return [
      for (final row in result)
        () {
          final map = row.toColumnMap();
          return <String, String?>{
            'id': map['id'].toString(),
            'phone': _stringValue(map['phone']),
            'email': _stringValue(map['email']),
            'last_name': _stringValue(map['last_name']),
            'first_name': _stringValue(map['first_name']),
            'middle_name': _stringValue(map['middle_name']),
            'gender': switch (map['gender']) {
              1 => 'мужской',
              2 => 'женский',
              _ => '',
            },
            'birth_date': _dateText(map['date_of_birth']),
            'created_at': _dateTimeText(map['created_at']),
            'archived': map['archived_at'] == null ? 'Нет' : 'Да',
            'archived_reason': _stringValue(map['archived_reason']),
            if (!onlyClients) 'roles': _stringValue(map['staff_roles']),
          };
        }(),
    ];
  }

  Future<List<Map<String, String?>>> _exportEquipment() async {
    final conn = await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        SELECT
          ei.*, et.name AS type_name, rm.name AS room_name
        FROM equipment_items ei
        JOIN equipment_types et ON et.id = ei.type_id
        LEFT JOIN rooms rm ON rm.id = ei.room_id
        ORDER BY ei.inventory_number
        LIMIT 100000
      '''),
    );
    return [
      for (final row in result)
        () {
          final map = row.toColumnMap();
          final statusIndex = (map['status'] as num?)?.toInt() ?? 0;
          return <String, String?>{
            'id': map['id'].toString(),
            'inventory_number': _stringValue(map['inventory_number']),
            'type_name': _stringValue(map['type_name']),
            'type_id': map['type_id'].toString(),
            'serial_number': _stringValue(map['serial_number']),
            'model': _stringValue(map['model']),
            'manufacturer': _stringValue(map['manufacturer']),
            'room_name': _stringValue(map['room_name']),
            'room_id': _stringValue(map['room_id']),
            'placement_note': _stringValue(map['placement_note']),
            'status': EquipmentStatus.values[statusIndex].displayName,
            'condition_rating': _stringValue(map['condition_rating']),
            'condition_notes': _stringValue(map['condition_notes']),
            'bookable': map['bookable'] == true ? 'Да' : 'Нет',
            'last_maintenance_date':
                _dateText(map['last_maintenance_date']),
            'next_maintenance_date':
                _dateText(map['next_maintenance_date']),
            'maintenance_notes': _stringValue(map['maintenance_notes']),
            'purchase_date': _dateText(map['purchase_date']),
            'purchase_price': _stringValue(map['purchase_price']),
            'supplier': _stringValue(map['supplier']),
            'warranty_months': _stringValue(map['warranty_months']),
            'usage_hours': _stringValue(map['usage_hours']),
            'last_used_date': _dateText(map['last_used_date']),
            'archived': map['archived_at'] == null ? 'Нет' : 'Да',
            'archived_reason': _stringValue(map['archived_reason']),
            'note': _stringValue(map['note']),
          };
        }(),
    ];
  }

  // -------------------------------------------------------------------------
  // Импорт
  // -------------------------------------------------------------------------

  Future<DataExchangeImportResult> importXlsx({
    required DataExchangeEntityCode code,
    required List<int> bytes,
    required bool dryRun,
    required AuditContext audit,
    String? fileName,
  }) async {
    final definition = DataExchangeCatalog.byCode(code);
    final parsed = _parseWorkbook(definition, bytes);
    final errors = <DataExchangeRowError>[];
    var totalRows = 0;
    var created = 0;
    var updated = 0;
    final importId = dryRun ? null : _uuid.v4();
    // Один случайный пароль на весь импорт. Он не сохраняется и не
    // возвращается: администратор задаёт пароль штатным способом.
    final passwordHash = code == DataExchangeEntityCode.equipment
        ? null
        : BCrypt.hashpw(
            _randomPassword(),
            BCrypt.gensalt(logRounds: 12),
          );

    try {
      await _db.runTx((session) async {
        for (var index = 0; index < parsed.rows.length; index++) {
          final values = parsed.rows[index];
          if (values.values.every((value) => value.trim().isEmpty)) continue;
          totalRows++;
          final rowNumber = parsed.rowNumbers[index];
          await session.execute('SAVEPOINT data_exchange_row');
          try {
            final wasCreated = switch (code) {
              DataExchangeEntityCode.clients => await _importUser(
                  session,
                  values,
                  employee: false,
                  passwordHash: passwordHash!,
                  audit: audit,
                ),
              DataExchangeEntityCode.employees => await _importUser(
                  session,
                  values,
                  employee: true,
                  passwordHash: passwordHash!,
                  audit: audit,
                ),
              DataExchangeEntityCode.equipment => await _importEquipment(
                  session,
                  values,
                  audit: audit,
                ),
            };
            await session.execute('RELEASE SAVEPOINT data_exchange_row');
            if (wasCreated) {
              created++;
            } else {
              updated++;
            }
          } on AppException catch (error) {
            await session.execute(
              'ROLLBACK TO SAVEPOINT data_exchange_row',
            );
            await session.execute('RELEASE SAVEPOINT data_exchange_row');
            errors.add(
              DataExchangeRowError(
                rowNumber: rowNumber,
                message: error.message,
              ),
            );
          } catch (error) {
            await session.execute(
              'ROLLBACK TO SAVEPOINT data_exchange_row',
            );
            await session.execute('RELEASE SAVEPOINT data_exchange_row');
            errors.add(
              DataExchangeRowError(
                rowNumber: rowNumber,
                message: _rowFailureMessage(error),
              ),
            );
          }
        }

        if (errors.isEmpty && !dryRun) {
          await _auditService.record(
            session: session,
            tableName: 'data_exchange',
            rowPk: importId!,
            action: 'IMPORT',
            context: audit,
            newValues: {
              'entity': code.wire,
              'file_name': fileName,
              'total_rows': totalRows,
              'created': created,
              'updated': updated,
            },
          );
        }

        if (errors.isNotEmpty || dryRun) {
          throw const _RollbackImport();
        }
      });
    } on _RollbackImport {
      // Ожидаемый откат dry-run или импорта с ошибками.
    }

    if (errors.isEmpty && !dryRun) {
      appLog.info(
        'Импорт XLSX применён',
        fields: {
          'entity': code.wire,
          'import_id': importId,
          'created': created,
          'updated': updated,
        },
      );
    }

    return DataExchangeImportResult(
      entity: code,
      dryRun: dryRun,
      totalRows: totalRows,
      // При ошибке транзакция откатывается целиком, поэтому сообщать
      // количество якобы созданных строк нельзя.
      created: errors.isEmpty ? created : 0,
      updated: errors.isEmpty ? updated : 0,
      errors: errors,
      importId: errors.isEmpty && !dryRun ? importId : null,
    );
  }

  _ParsedWorkbook _parseWorkbook(
    DataExchangeEntityDefinition definition,
    List<int> bytes,
  ) {
    if (bytes.isEmpty) {
      throw const ValidationException('Файл пуст');
    }
    late final Excel excel;
    try {
      excel = Excel.decodeBytes(bytes);
    } catch (_) {
      throw const ValidationException(
        'Не удалось открыть XLSX. Проверьте формат файла',
      );
    }
    if (excel.tables.isEmpty) {
      throw const ValidationException('В книге нет листов');
    }
    final sheet = excel.tables.values.first;
    final sheetRows = sheet.rows;
    if (sheetRows.isEmpty) {
      throw const ValidationException('Лист книги пуст');
    }

    var headerRowIndex = -1;
    var bestMatches = 0;
    var bestColumns = <int, DataExchangeColumnDefinition>{};
    final scanRows = min(20, sheetRows.length);
    for (var rowIndex = 0; rowIndex < scanRows; rowIndex++) {
      final mapping = <int, DataExchangeColumnDefinition>{};
      final row = sheetRows[rowIndex];
      for (var columnIndex = 0; columnIndex < row.length; columnIndex++) {
        final header = row[columnIndex]?.value?.toString() ?? '';
        final column = definition.columnForHeader(header);
        if (column != null) {
          mapping[columnIndex] = column;
        }
      }
      if (mapping.length > bestMatches) {
        bestMatches = mapping.length;
        headerRowIndex = rowIndex;
        bestColumns = mapping;
      }
    }
    if (headerRowIndex < 0 || bestMatches == 0) {
      throw const ValidationException(
        'Не найдена строка заголовков. Используйте шаблон экспорта',
      );
    }

    final keys = <String>{};
    for (final column in bestColumns.values) {
      if (!keys.add(column.key)) {
        throw ValidationException(
          'Колонка «${column.label}» указана в заголовке дважды',
        );
      }
    }

    final rows = <Map<String, String>>[];
    final rowNumbers = <int>[];
    for (var rowIndex = headerRowIndex + 1;
        rowIndex < sheetRows.length;
        rowIndex++) {
      final sheetRow = sheetRows[rowIndex];
      final values = <String, String>{};
      for (final entry in bestColumns.entries) {
        final cell = entry.key < sheetRow.length
            ? sheetRow[entry.key]?.value
            : null;
        values[entry.value.key] = (cell?.toString() ?? '').trim();
      }
      rows.add(values);
      rowNumbers.add(rowIndex + 1);
    }
    return _ParsedWorkbook(rows: rows, rowNumbers: rowNumbers);
  }

  Future<bool> _importUser(
    Session session,
    Map<String, String> values, {
    required bool employee,
    required String passwordHash,
    required AuditContext audit,
  }) async {
    final rawId = _text(values, 'id');
    final id = rawId == null ? null : _requireUuid(rawId, 'ID');
    final phone = _text(values, 'phone');
    final email = _text(values, 'email')?.toLowerCase();
    if (phone != null && !RegExp(r'^\+?[0-9\s-]{7,15}$').hasMatch(phone)) {
      throw const ValidationException(
        'Телефон должен содержать 7–15 цифр, допустимы +, пробелы и дефисы',
      );
    }
    if (email != null &&
        !RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$')
            .hasMatch(email)) {
      throw const ValidationException('Некорректный email');
    }

    final byId = id == null
        ? null
        : await _findUser(session, 'u.id = CAST(@value AS uuid)', id);
    final byPhone = phone == null
        ? null
        : await _findUser(session, 'u.phone = @value', phone);
    final byEmail = email == null
        ? null
        : await _findUser(
            session,
            'lower(u.email) = lower(@value)',
            email,
          );

    _ensureSameUser(byId, byPhone, 'Телефон уже принадлежит другому пользователю');
    _ensureSameUser(byId, byEmail, 'Email уже принадлежит другому пользователю');
    _ensureSameUser(byPhone, byEmail, 'Телефон и email принадлежат разным пользователям');

    Map<String, Object?>? current = byId ?? byPhone ?? byEmail;
    var existingId = id != null && byId != null
        ? id
        : current?['id']?.toString();
    final isCreate = current == null;

    if (rawId != null && byId == null) {
      if (current != null) {
        throw const ValidationException(
          'Пользователь с указанным ID не найден, но телефон или email уже '
          'принадлежат другой записи. Проверьте ID или очистите его',
        );
      }
      existingId = id;
    }

    if (isCreate) {
      if (phone == null) {
        throw const ValidationException('Укажите телефон для новой записи');
      }
      if (_text(values, 'last_name') == null ||
          _text(values, 'first_name') == null) {
        throw const ValidationException(
          'Для новой записи обязательны фамилия и имя',
        );
      }
    }

    final requestedRoles = employee
        ? _parseStaffRoles(_text(values, 'roles'))
        : const <String>[];
    if (isCreate && employee && requestedRoles.isEmpty) {
      throw const ValidationException(
        'Для нового сотрудника укажите хотя бы одну рабочую роль',
      );
    }

    final now = DateTime.now().toUtc();
    final archived = _parseBool(values['archived'], 'Архив');
    final gender = _parseGender(_text(values, 'gender'));
    final birthDate = _parseDate(_text(values, 'birth_date'), 'Дата рождения');
    final userId = existingId ?? _uuid.v4();
    await _ensureRolesExist(session, requestedRoles);

    if (isCreate) {
      await session.execute(
        Sql.named('''
          INSERT INTO users (
            id, password_hash, phone, email, last_name, first_name,
            middle_name, gender, date_of_birth, created_at, updated_at,
            created_by, updated_by, archived_at, archived_by,
            archived_reason
          ) VALUES (
            CAST(@id AS uuid), @passwordHash, @phone, @email, @lastName,
            @firstName, @middleName, @gender, @birthDate,
            CAST(@now AS timestamptz), CAST(@now AS timestamptz),
            CAST(@actorId AS uuid), CAST(@actorId AS uuid),
            CASE WHEN CAST(@archived AS boolean) = true
              THEN CAST(@now AS timestamptz) ELSE NULL END,
            CASE WHEN CAST(@archived AS boolean) = true
              THEN CAST(@actorId AS uuid) ELSE NULL END,
            @archivedReason
          )
        '''),
        parameters: {
          'id': userId,
          'passwordHash': passwordHash,
          'phone': phone,
          'email': email,
          'lastName': _text(values, 'last_name'),
          'firstName': _text(values, 'first_name'),
          'middleName': _text(values, 'middle_name'),
          'gender': gender,
          'birthDate': birthDate,
          'now': now,
          'actorId': audit.actorId,
          'archived': archived ?? false,
          'archivedReason': _text(values, 'archived_reason'),
        },
      );
      await session.execute(
        Sql.named('''
          INSERT INTO user_settings (
            user_id, send_notifications, hour_notification,
            created_by, updated_by
          ) VALUES (
            CAST(@userId AS uuid), true, 1,
            CAST(@actorId AS uuid), CAST(@actorId AS uuid)
          )
          ON CONFLICT (user_id) DO NOTHING
        '''),
        parameters: {'userId': userId, 'actorId': audit.actorId},
      );
    } else {
      final assignments = <String>[];
      final parameters = <String, Object?>{
        'id': userId,
        'actorId': audit.actorId,
        'now': now,
      };
      void add(String expression, String parameter, Object? value) {
        assignments.add('$expression = $parameter');
        parameters[parameter.substring(1)] = value;
      }

      if (phone != null) add('phone', '@phone', phone);
      if (email != null) add('email', '@email', email);
      final lastName = _text(values, 'last_name');
      if (lastName != null) add('last_name', '@lastName', lastName);
      final firstName = _text(values, 'first_name');
      if (firstName != null) add('first_name', '@firstName', firstName);
      final middleName = _text(values, 'middle_name');
      if (middleName != null) add('middle_name', '@middleName', middleName);
      if (gender != null) add('gender', '@gender', gender);
      if (birthDate != null) add('date_of_birth', '@birthDate', birthDate);
      if (archived != null) {
        assignments.add(
          'archived_at = CASE WHEN CAST(@archived AS boolean) = true '
          'THEN COALESCE(archived_at, CAST(@now AS timestamptz)) ELSE NULL END',
        );
        assignments.add(
          'archived_by = CASE WHEN CAST(@archived AS boolean) = true '
          'THEN CAST(@actorId AS uuid) ELSE NULL END',
        );
        assignments.add(
          'archived_reason = CASE WHEN CAST(@archived AS boolean) = true '
          'THEN COALESCE(@archivedReason, archived_reason) ELSE NULL END',
        );
        parameters['archived'] = archived;
        parameters['archivedReason'] = _text(values, 'archived_reason');
      }
      if (assignments.isNotEmpty) {
        await session.execute(
          Sql.named('''
            UPDATE users
               SET ${assignments.join(', ')},
                   updated_at = CAST(@now AS timestamptz),
                   updated_by = CAST(@actorId AS uuid)
             WHERE id = CAST(@id AS uuid)
          '''),
          parameters: parameters,
        );
      }
    }

    final rolesToAdd = <String>{
      if (!employee) 'client',
      ...requestedRoles,
    };
    final addedRoles = <String>[];
    for (final roleName in rolesToAdd) {
      final roleRows = await session.execute(
        Sql.named('SELECT id FROM roles WHERE name = @name'),
        parameters: {'name': roleName},
      );
      if (roleRows.isEmpty) {
        throw ValidationException('Роль «$roleName» не найдена в справочнике');
      }
      final result = await session.execute(
        Sql.named('''
          INSERT INTO user_roles (user_id, role_id, created_by, updated_by)
          VALUES (
            CAST(@userId AS uuid), CAST(@roleId AS uuid),
            CAST(@actorId AS uuid), CAST(@actorId AS uuid)
          )
          ON CONFLICT (user_id, role_id) DO NOTHING
          RETURNING role_id
        '''),
        parameters: {
          'userId': userId,
          'roleId': roleRows.first[0].toString(),
          'actorId': audit.actorId,
        },
      );
      if (result.isNotEmpty) addedRoles.add(roleName);
    }

    await _auditService.record(
      session: session,
      tableName: 'users',
      rowPk: userId,
      action: isCreate ? 'INSERT' : 'UPDATE',
      context: audit,
      newValues: {
        'phone': phone,
        'email': email,
        'last_name': _text(values, 'last_name'),
        'first_name': _text(values, 'first_name'),
        'middle_name': _text(values, 'middle_name'),
        'gender': gender,
        'date_of_birth': birthDate?.toIso8601String(),
        'archived_at': archived == true ? now.toIso8601String() : null,
        'source': 'xlsx',
      },
    );
    if (addedRoles.isNotEmpty) {
      await _auditService.record(
        session: session,
        tableName: 'user_roles',
        rowPk: userId,
        action: 'UPDATE',
        context: audit,
        newValues: {
          'added_roles': addedRoles,
          'source': 'xlsx',
        },
      );
    }
    return isCreate;
  }

  Future<bool> _importEquipment(
    Session session,
    Map<String, String> values,
    {
    required AuditContext audit,
  }) async {
    final rawId = _text(values, 'id');
    final id = rawId == null ? null : _requireUuid(rawId, 'ID');
    final inventory = _text(values, 'inventory_number');

    final byId = id == null
        ? null
        : await _findEquipment(session, 'ei.id = CAST(@value AS uuid)', id);
    final byInventory = inventory == null
        ? null
        : await _findEquipment(
            session,
            'ei.inventory_number = @value',
            inventory,
          );
    _ensureSameEquipment(
      byId,
      byInventory,
      'Инвентарный номер уже принадлежит другому оборудованию',
    );

    final current = byId ?? byInventory;
    final isCreate = current == null;
    var equipmentId = current?['id']?.toString();
    if (rawId != null && byId == null) {
      if (byInventory != null) {
        throw const ValidationException(
          'Оборудование с указанным ID не найдено, но инвентарный номер уже '
          'занят. Проверьте ID или очистите его',
        );
      }
      equipmentId = id;
    }

    final typeIdText = _text(values, 'type_id');
    final typeName = _text(values, 'type_name');
    String? typeId;
    if (typeIdText != null) {
      typeId = _requireUuid(typeIdText, 'ID типа');
      final typeRows = await session.execute(
        Sql.named(
          'SELECT id FROM equipment_types WHERE id = CAST(@id AS uuid)',
        ),
        parameters: {'id': typeId},
      );
      if (typeRows.isEmpty) {
        throw const ValidationException('Тип оборудования с указанным ID не найден');
      }
    } else if (typeName != null) {
      final typeRows = await session.execute(
        Sql.named(
          'SELECT id FROM equipment_types WHERE lower(name) = lower(@name) LIMIT 2',
        ),
        parameters: {'name': typeName},
      );
      if (typeRows.isEmpty) {
        throw ValidationException(
          'Тип оборудования «$typeName» не найден в справочнике',
        );
      }
      if (typeRows.length > 1) {
        throw ValidationException(
          'Название типа «$typeName» неоднозначно — укажите type_id',
        );
      }
      typeId = typeRows.first[0].toString();
    }

    final roomIdText = _text(values, 'room_id');
    final roomName = _text(values, 'room_name');
    String? roomId;
    if (roomIdText != null) {
      roomId = _requireUuid(roomIdText, 'ID помещения');
      final roomRows = await session.execute(
        Sql.named('SELECT id FROM rooms WHERE id = CAST(@id AS uuid)'),
        parameters: {'id': roomId},
      );
      if (roomRows.isEmpty) {
        throw const ValidationException('Помещение с указанным ID не найдено');
      }
    } else if (roomName != null) {
      final roomRows = await session.execute(
        Sql.named('''
          SELECT id FROM rooms
           WHERE lower(name) = lower(@name) AND archived_at IS NULL
           LIMIT 2
        '''),
        parameters: {'name': roomName},
      );
      if (roomRows.isEmpty) {
        throw ValidationException('Помещение «$roomName» не найдено');
      }
      if (roomRows.length > 1) {
        throw ValidationException(
          'Название помещения «$roomName» неоднозначно — укажите room_id',
        );
      }
      roomId = roomRows.first[0].toString();
    }

    if (isCreate) {
      if (inventory == null) {
        throw const ValidationException(
          'Укажите инвентарный номер для нового оборудования',
        );
      }
      if (typeId == null) {
        throw const ValidationException(
          'Для нового оборудования укажите тип (type_name или type_id)',
        );
      }
    }

    final status = _parseEquipmentStatus(_text(values, 'status'));
    final conditionRating = _parseInt(
      values['condition_rating'],
      'Оценка состояния',
    );
    if (conditionRating != null &&
        (conditionRating < 1 || conditionRating > 5)) {
      throw const ValidationException('Оценка состояния должна быть от 1 до 5');
    }
    final bookable = _parseBool(
      values['bookable'],
      'Доступно для бронирования',
    );
    final archived = _parseBool(values['archived'], 'Архив');
    final purchasePrice = _parseDecimal(
      _text(values, 'purchase_price'),
      'Цена покупки',
    );
    final warrantyMonths = _parseInt(
      values['warranty_months'],
      'Гарантия',
    );
    final usageHours = _parseInt(values['usage_hours'], 'Нагрузка');
    if ((warrantyMonths ?? 0) < 0 || (usageHours ?? 0) < 0) {
      throw const ValidationException(
        'Гарантия и нагрузка не могут быть отрицательными',
      );
    }

    final now = DateTime.now().toUtc();
    final equipmentIdFinal = equipmentId ?? _uuid.v4();
    if (isCreate) {
      await session.execute(
        Sql.named('''
          INSERT INTO equipment_items (
            id, type_id, inventory_number, serial_number, model, manufacturer,
            room_id, placement_note, status, condition_rating, condition_notes,
            last_maintenance_date, next_maintenance_date, maintenance_notes,
            purchase_date, purchase_price, supplier, warranty_months,
            usage_hours, last_used_date, bookable, note,
            created_at, updated_at, created_by, updated_by,
            archived_at, archived_by, archived_reason
          ) VALUES (
            CAST(@id AS uuid), CAST(@typeId AS uuid), @inventory,
            @serialNumber, @model, @manufacturer, CAST(@roomId AS uuid),
            @placementNote, @status, @conditionRating, @conditionNotes,
            @lastMaintenanceDate, @nextMaintenanceDate, @maintenanceNotes,
            @purchaseDate, @purchasePrice, @supplier, @warrantyMonths,
            @usageHours, @lastUsedDate, @bookable, @note,
            CAST(@now AS timestamptz), CAST(@now AS timestamptz),
            CAST(@actorId AS uuid), CAST(@actorId AS uuid),
            CASE WHEN CAST(@archived AS boolean) = true
              THEN CAST(@now AS timestamptz) ELSE NULL END,
            CASE WHEN CAST(@archived AS boolean) = true
              THEN CAST(@actorId AS uuid) ELSE NULL END,
            @archivedReason
          )
        '''),
        parameters: {
          'id': equipmentIdFinal,
          'typeId': typeId,
          'inventory': inventory,
          'serialNumber': _text(values, 'serial_number'),
          'model': _text(values, 'model'),
          'manufacturer': _text(values, 'manufacturer'),
          'roomId': roomId,
          'placementNote': _text(values, 'placement_note'),
          'status': status ?? 0,
          'conditionRating': conditionRating,
          'conditionNotes': _text(values, 'condition_notes'),
          'lastMaintenanceDate':
              _parseDate(_text(values, 'last_maintenance_date'), 'Дата последнего ТО'),
          'nextMaintenanceDate':
              _parseDate(_text(values, 'next_maintenance_date'), 'Дата следующего ТО'),
          'maintenanceNotes': _text(values, 'maintenance_notes'),
          'purchaseDate':
              _parseDate(_text(values, 'purchase_date'), 'Дата покупки'),
          'purchasePrice': purchasePrice,
          'supplier': _text(values, 'supplier'),
          'warrantyMonths': warrantyMonths,
          'usageHours': usageHours ?? 0,
          'lastUsedDate':
              _parseDate(_text(values, 'last_used_date'), 'Дата последнего использования'),
          'bookable': bookable ?? false,
          'note': _text(values, 'note'),
          'now': now,
          'actorId': audit.actorId,
          'archived': archived ?? false,
          'archivedReason': _text(values, 'archived_reason'),
        },
      );
    } else {
      final assignments = <String>[];
      final parameters = <String, Object?>{
        'id': equipmentIdFinal,
        'actorId': audit.actorId,
        'now': now,
      };
      void addText(String column, String key) {
        final value = _text(values, key);
        if (value == null) return;
        assignments.add('$column = @$key');
        parameters[key] = value;
      }

      void addDate(String column, String key, String label) {
        final value = _parseDate(_text(values, key), label);
        if (value == null) return;
        assignments.add('$column = @$key');
        parameters[key] = value;
      }

      if (inventory != null) {
        assignments.add('inventory_number = @inventory');
        parameters['inventory'] = inventory;
      }
      if (typeId != null) {
        assignments.add('type_id = CAST(@typeId AS uuid)');
        parameters['typeId'] = typeId;
      }
      if (roomId != null) {
        assignments.add('room_id = CAST(@roomId AS uuid)');
        parameters['roomId'] = roomId;
      }
      addText('serial_number', 'serial_number');
      addText('model', 'model');
      addText('manufacturer', 'manufacturer');
      addText('placement_note', 'placement_note');
      addText('condition_notes', 'condition_notes');
      addText('maintenance_notes', 'maintenance_notes');
      addText('supplier', 'supplier');
      addText('note', 'note');
      addDate('last_maintenance_date', 'last_maintenance_date', 'Дата последнего ТО');
      addDate('next_maintenance_date', 'next_maintenance_date', 'Дата следующего ТО');
      addDate('purchase_date', 'purchase_date', 'Дата покупки');
      addDate('last_used_date', 'last_used_date', 'Дата последнего использования');
      if (status != null) {
        assignments.add('status = @status');
        parameters['status'] = status;
      }
      if (conditionRating != null) {
        assignments.add('condition_rating = @conditionRating');
        parameters['conditionRating'] = conditionRating;
      }
      if (purchasePrice != null) {
        assignments.add('purchase_price = @purchasePrice');
        parameters['purchasePrice'] = purchasePrice;
      }
      if (warrantyMonths != null) {
        assignments.add('warranty_months = @warrantyMonths');
        parameters['warrantyMonths'] = warrantyMonths;
      }
      if (usageHours != null) {
        assignments.add('usage_hours = @usageHours');
        parameters['usageHours'] = usageHours;
      }
      if (bookable != null) {
        assignments.add('bookable = @bookable');
        parameters['bookable'] = bookable;
      }
      if (archived != null) {
        assignments.add(
          'archived_at = CASE WHEN CAST(@archived AS boolean) = true '
          'THEN COALESCE(archived_at, CAST(@now AS timestamptz)) ELSE NULL END',
        );
        assignments.add(
          'archived_by = CASE WHEN CAST(@archived AS boolean) = true '
          'THEN CAST(@actorId AS uuid) ELSE NULL END',
        );
        assignments.add(
          'archived_reason = CASE WHEN CAST(@archived AS boolean) = true '
          'THEN COALESCE(@archivedReason, archived_reason) ELSE NULL END',
        );
        parameters['archived'] = archived;
        parameters['archivedReason'] = _text(values, 'archived_reason');
      }
      if (assignments.isNotEmpty) {
        await session.execute(
          Sql.named('''
            UPDATE equipment_items
               SET ${assignments.join(', ')},
                   updated_at = CAST(@now AS timestamptz),
                   updated_by = CAST(@actorId AS uuid)
             WHERE id = CAST(@id AS uuid)
          '''),
          parameters: parameters,
        );
      }
    }

    await _auditService.record(
      session: session,
      tableName: 'equipment_items',
      rowPk: equipmentIdFinal,
      action: isCreate ? 'INSERT' : 'UPDATE',
      context: audit,
      newValues: {
        'inventory_number': inventory,
        'type_id': typeId,
        'room_id': roomId,
        'status': status,
        'condition_rating': conditionRating,
        'bookable': bookable,
        'archived_at': archived == true ? now.toIso8601String() : null,
        'source': 'xlsx',
      },
    );
    return isCreate;
  }

  Future<Map<String, Object?>?> _findUser(
    Session session,
    String where,
    String value,
  ) async {
    final result = await session.execute(
      Sql.named('''
        SELECT u.id, u.phone, u.email
          FROM users u
         WHERE $where
         LIMIT 1
      '''),
      parameters: {'value': value},
    );
    return result.isEmpty ? null : result.first.toColumnMap();
  }

  Future<Map<String, Object?>?> _findEquipment(
    Session session,
    String where,
    String value,
  ) async {
    final result = await session.execute(
      Sql.named('''
        SELECT ei.id, ei.inventory_number
          FROM equipment_items ei
         WHERE $where
         LIMIT 1
      '''),
      parameters: {'value': value},
    );
    return result.isEmpty ? null : result.first.toColumnMap();
  }

  void _ensureSameUser(
    Map<String, Object?>? first,
    Map<String, Object?>? second,
    String message,
  ) {
    if (first == null || second == null) return;
    if (first['id'].toString() != second['id'].toString()) {
      throw ValidationException(message);
    }
  }

  void _ensureSameEquipment(
    Map<String, Object?>? first,
    Map<String, Object?>? second,
    String message,
  ) {
    if (first == null || second == null) return;
    if (first['id'].toString() != second['id'].toString()) {
      throw ValidationException(message);
    }
  }

  Future<void> _ensureRolesExist(
    Session session,
    List<String> roleNames,
  ) async {
    for (final roleName in roleNames) {
      final result = await session.execute(
        Sql.named('SELECT id FROM roles WHERE name = @name'),
        parameters: {'name': roleName},
      );
      if (result.isEmpty) {
        throw ValidationException('Роль «$roleName» не найдена в справочнике');
      }
    }
  }

  List<String> _parseStaffRoles(String? raw) {
    if (raw == null || raw.trim().isEmpty) return const [];
    final result = <String>[];
    final aliases = <String, String>{
      'администратор': 'admin',
      'менеджер': 'manager',
      'тренер': 'trainer',
      'инструктор': 'instructor',
      'исполнитель': 'executor',
      'исполнитель услуг': 'executor',
    };
    for (final part in raw.split(RegExp(r'[,;]'))) {
      final value = part.trim();
      if (value.isEmpty) continue;
      final normalized = value.toLowerCase();
      final role = aliases[normalized] ?? normalized;
      if (!_staffRoleNames.contains(role)) {
        throw ValidationException(
          'Роль «$value» не относится к сотрудникам. '
          'Допустимы: admin, manager, trainer, instructor, executor',
        );
      }
      if (!result.contains(role)) result.add(role);
    }
    return result;
  }

  static String? _text(Map<String, String> values, String key) {
    final value = values[key]?.trim();
    return value == null || value.isEmpty ? null : value;
  }

  static String? _stringValue(Object? value) {
    if (value == null) return null;
    if (value is DateTime) return _dateTimeText(value);
    return value.toString();
  }

  static int? _parseInt(String? raw, String label) {
    if (raw == null || raw.isEmpty) return null;
    final value = int.tryParse(raw);
    if (value == null) {
      throw ValidationException('$label: ожидалось целое число, получено «$raw»');
    }
    return value;
  }

  static double? _parseDecimal(String? raw, String label) {
    if (raw == null || raw.isEmpty) return null;
    final normalized = raw.replaceAll(' ', '').replaceAll(',', '.');
    final value = double.tryParse(normalized);
    if (value == null) {
      throw ValidationException('$label: ожидалось число, получено «$raw»');
    }
    return value;
  }

  static bool? _parseBool(String? raw, String label) {
    if (raw == null || raw.trim().isEmpty) return null;
    final value = raw.trim().toLowerCase();
    if (['да', 'true', '1', 'yes', 'y', 'д'].contains(value)) return true;
    if (['нет', 'false', '0', 'no', 'n', 'н'].contains(value)) return false;
    throw ValidationException('$label: укажите «Да» или «Нет»');
  }

  static int? _parseGender(String? raw) {
    if (raw == null) return null;
    final value = raw.trim().toLowerCase();
    if (['мужской', 'муж', 'м', 'male', 'm', '1'].contains(value)) return 1;
    if (['женский', 'жен', 'ж', 'female', 'f', '2'].contains(value)) return 2;
    throw ValidationException('Пол: укажите «мужской» или «женский»');
  }

  static int? _parseEquipmentStatus(String? raw) {
    if (raw == null) return null;
    final value = raw.trim().toLowerCase().replaceAll('ё', 'е');
    const aliases = <String, int>{
      '0': 0,
      'available': 0,
      'доступно': 0,
      '1': 1,
      'inuse': 1,
      'in_use': 1,
      'используется': 1,
      'в использовании': 1,
      '2': 2,
      'reserved': 2,
      'забронировано': 2,
      '3': 3,
      'maintenance': 3,
      'на то': 3,
      'обслуживание': 3,
      '4': 4,
      'outoforder': 4,
      'out_of_order': 4,
      'неисправно': 4,
      '5': 5,
      'storage': 5,
      'на складе': 5,
    };
    final status = aliases[value];
    if (status == null) {
      throw ValidationException('Неизвестный статус оборудования: «$raw»');
    }
    return status;
  }

  static DateTime? _parseDate(String? raw, String label) {
    if (raw == null || raw.isEmpty) return null;
    final text = raw.trim();
    DateTime? parsed = DateTime.tryParse(text);
    if (parsed == null) {
      final match = RegExp(r'^(\d{1,2})[.\/](\d{1,2})[.\/](\d{4})$')
          .firstMatch(text);
      if (match != null) {
        final day = int.parse(match.group(1)!);
        final month = int.parse(match.group(2)!);
        final year = int.parse(match.group(3)!);
        parsed = DateTime(year, month, day);
        if (parsed.day != day ||
            parsed.month != month ||
            parsed.year != year) {
          parsed = null;
        }
      }
    }
    if (parsed == null) {
      throw ValidationException('$label: некорректная дата «$raw»');
    }
    return DateTime.utc(parsed.year, parsed.month, parsed.day);
  }

  static String _requireUuid(String raw, String label) {
    final value = raw.trim();
    if (!RegExp(
      r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
    ).hasMatch(value)) {
      throw ValidationException('$label: некорректный UUID «$raw»');
    }
    return value;
  }

  static String _randomPassword() {
    final random = Random.secure();
    const alphabet =
        'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789!@#%';
    return List.generate(
      40,
      (_) => alphabet[random.nextInt(alphabet.length)],
    ).join();
  }

  static String _dateText(Object? value) {
    if (value == null) return '';
    if (value is DateTime) {
      return '${value.day.toString().padLeft(2, '0')}.'
          '${value.month.toString().padLeft(2, '0')}.${value.year}';
    }
    return value.toString();
  }

  static String _dateTimeText(Object? value) {
    if (value == null) return '';
    if (value is DateTime) {
      final local = value.toLocal();
      return '${local.day.toString().padLeft(2, '0')}.'
          '${local.month.toString().padLeft(2, '0')}.${local.year} '
          '${local.hour.toString().padLeft(2, '0')}:'
          '${local.minute.toString().padLeft(2, '0')}';
    }
    return value.toString();
  }

  static double _columnWidth(String key) {
    switch (key) {
      case 'id':
      case 'type_id':
      case 'room_id':
        return 39;
      case 'email':
      case 'phone':
      case 'description':
      case 'placement_note':
      case 'note':
        return 24;
      case 'inventory_number':
      case 'serial_number':
        return 22;
      default:
        return 20;
    }
  }

  static String _rowFailureMessage(Object error) {
    final text = error.toString();
    if (text.contains('23505')) {
      return 'Нарушена уникальность: телефон, email, инвентарный номер или ID '
          'уже используется';
    }
    if (error is ServerException) {
      final code = error.code;
      if (code == '23503') {
        return 'Нарушена ссылочная целостность: связанная запись не найдена';
      }
      if (code == '23502') {
        return 'Не заполнено обязательное поле';
      }
    }
    return 'Не удалось сохранить строку. Проверьте корректность и уникальность '
        'данных';
  }
}

class _ParsedWorkbook {
  const _ParsedWorkbook({
    required this.rows,
    required this.rowNumbers,
  });

  final List<Map<String, String>> rows;
  final List<int> rowNumbers;
}

/// Служебное исключение для отката транзакции без ошибки для клиента.
class _RollbackImport implements Exception {
  const _RollbackImport();
}
