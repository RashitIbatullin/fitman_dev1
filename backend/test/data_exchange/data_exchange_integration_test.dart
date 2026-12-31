import 'dart:io';

import 'package:excel/excel.dart';
import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/modules/data_exchange/services/data_exchange_service.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:postgres/postgres.dart';
import 'package:test/test.dart';
import 'package:uuid/uuid.dart';

/// Интеграционные тесты XLSX-обмена с реальной PostgreSQL.
///
/// Запуск:
/// `RUN_DB_TESTS=true dart test test/data_exchange/data_exchange_integration_test.dart`
void main() {
  final enabled = Platform.environment['RUN_DB_TESTS'] == 'true';
  final skipReason = enabled
      ? null
      : 'Нужна тестовая БД: RUN_DB_TESTS=true dart test '
          'test/data_exchange/data_exchange_integration_test.dart';

  late Connection connection;
  late _TestDatabase database;
  late DataExchangeService service;
  late String adminId;
  late String typeId;
  late String roomId;
  late String typeName;
  late String roomName;
  final suffix = DateTime.now().microsecondsSinceEpoch.toString();
  final uuid = const Uuid();
  final createdUserIds = <String>{};
  final createdEquipmentIds = <String>{};
  var phoneCounter = 0;

  String nextPhone() {
    final tail = suffix.substring(suffix.length - 8);
    return '+79$tail${phoneCounter++}';
  }

  AuditContext audit() => AuditContext(
        actorId: adminId,
        actorRole: 'admin',
        requestId: uuid.v4(),
      );

  Future<String> createUser({
    String? phone,
    String? email,
    String? lastName,
    String? firstName,
    required List<String> roles,
  }) async {
    final id = uuid.v4();
    final userPhone = phone ?? nextPhone();
    await connection.execute(
      Sql.named('''
        INSERT INTO users (id, password_hash, phone, email, first_name, last_name)
        VALUES (
          CAST(@id AS uuid), 'xlsx-test-hash', @phone, @email,
          @firstName, @lastName
        )
      '''),
      parameters: {
        'id': id,
        'phone': userPhone,
        'email': email,
        'firstName': firstName ?? 'Тестовый',
        'lastName': lastName ?? 'Пользователь',
      },
    );
    for (final role in roles) {
      await connection.execute(
        Sql.named('''
          INSERT INTO user_roles (user_id, role_id)
          SELECT CAST(@id AS uuid), r.id FROM roles r WHERE r.name = @role
        '''),
        parameters: {'id': id, 'role': role},
      );
    }
    createdUserIds.add(id);
    return id;
  }

  List<int> buildXlsx(
    List<String> headers,
    List<List<String>> rows,
  ) {
    final excel = Excel.createExcel();
    final name = excel.getDefaultSheet() ?? 'Sheet1';
    final sheet = excel[name];
    for (var row = 0; row < rows.length + 1; row++) {
      final values = row == 0 ? headers : rows[row - 1];
      for (var column = 0; column < values.length; column++) {
        sheet
            .cell(CellIndex.indexByColumnRow(
              columnIndex: column,
              rowIndex: row,
            ))
            .value = TextCellValue(values[column]);
      }
    }
    return excel.encode() ?? const [];
  }

  List<List<String>> readSheet(List<int> bytes) {
    final excel = Excel.decodeBytes(bytes);
    return [
      for (final row in excel.tables.values.first.rows)
        [for (final cell in row) cell?.value?.toString() ?? ''],
    ];
  }

  setUpAll(() async {
    if (!enabled) return;
    connection = await Connection.open(
      Endpoint(
        host: Platform.environment['TEST_DB_HOST'] ?? '127.0.0.1',
        port: int.tryParse(Platform.environment['TEST_DB_PORT'] ?? '') ?? 5432,
        database:
            Platform.environment['TEST_DB_NAME'] ?? 'fitman_schedule_test',
        username: Platform.environment['TEST_DB_USER'] ?? 'postgres',
        password: Platform.environment['TEST_DB_PASSWORD'] ??
            Platform.environment['TEST_DB_PASS'] ??
            'postgres',
      ),
      settings: ConnectionSettings(sslMode: SslMode.disable),
    );
    database = _TestDatabase(connection);
    service = DataExchangeService(database);

    final admins = await connection.execute('''
      SELECT u.id FROM users u
        JOIN user_roles ur ON ur.user_id = u.id
        JOIN roles r ON r.id = ur.role_id
       WHERE r.name = 'admin'
       LIMIT 1
    ''');
    if (admins.isNotEmpty) {
      adminId = admins.first[0].toString();
    } else {
      adminId = await createUser(
        roles: const ['admin'],
        firstName: 'Админ',
        lastName: 'XLSX',
      );
    }

    typeId = uuid.v4();
    typeName = 'XLSX тип $suffix';
    await connection.execute(
      Sql.named('''
        INSERT INTO equipment_types (id, name, category)
        VALUES (CAST(@id AS uuid), @name, 1)
      '''),
      parameters: {'id': typeId, 'name': typeName},
    );
    roomId = uuid.v4();
    roomName = 'XLSX помещение $suffix';
    await connection.execute(
      Sql.named('''
        INSERT INTO rooms (id, name, type)
        VALUES (CAST(@id AS uuid), @name, 1)
      '''),
      parameters: {'id': roomId, 'name': roomName},
    );
  });

  tearDownAll(() async {
    if (!enabled) return;
    for (final id in createdEquipmentIds) {
      await connection.execute(
        Sql.named(
          'DELETE FROM equipment_items WHERE id = CAST(@id AS uuid)',
        ),
        parameters: {'id': id},
      );
    }
    for (final id in createdUserIds) {
      await connection.execute(
        Sql.named('DELETE FROM users WHERE id = CAST(@id AS uuid)'),
        parameters: {'id': id},
      );
    }
    await connection.execute(
      Sql.named(
        'DELETE FROM equipment_types WHERE id = CAST(@id AS uuid)',
      ),
      parameters: {'id': typeId},
    );
    await connection.execute(
      Sql.named('DELETE FROM rooms WHERE id = CAST(@id AS uuid)'),
      parameters: {'id': roomId},
    );
    await connection.close();
  });

  group('XLSX-обмен', skip: skipReason, () {
    test('экспорт клиентов содержит заголовки, данные и не содержит паролей',
        () async {
      final phone = nextPhone();
      await createUser(
        phone: phone,
        email: 'xlsx_export_$suffix@example.test',
        roles: const ['client'],
      );
      final bytes = await service.exportXlsx(DataExchangeEntityCode.clients);
      final sheet = readSheet(bytes);
      expect(sheet, isNotEmpty);
      final headers = sheet.first.map((value) => value.toLowerCase()).toList();
      expect(headers, isNot(contains('пароль')));
      expect(headers, isNot(contains('password')));
      expect(headers, isNot(contains('password_hash')));
      expect(
        sheet.skip(1).any((row) => row.contains(phone)),
        isTrue,
      );
    });

    test('импорт клиентов: dry-run не меняет БД, применение создаёт и обновляет',
        () async {
      final existingPhone = nextPhone();
      final existingId = await createUser(
        phone: existingPhone,
        lastName: 'До импорта',
        roles: const ['client'],
      );
      final newPhone = nextPhone();
      final bytes = buildXlsx(
        const [
          'phone',
          'email',
          'last_name',
          'first_name',
          'gender',
          'birth_date',
        ],
        [
          [
            newPhone,
            'xlsx_new_$suffix@example.test',
            'Импортированный',
            'Клиент',
            'мужской',
            '15.05.1990',
          ],
          [existingPhone, '', 'После импорта', 'Тестовый', '', ''],
        ],
      );

      final preview = await service.importXlsx(
        code: DataExchangeEntityCode.clients,
        bytes: bytes,
        dryRun: true,
        audit: audit(),
      );
      expect(preview.errors, isEmpty);
      expect(preview.totalRows, 2);
      expect(preview.created, 1);
      expect(preview.updated, 1);
      expect(preview.importId, isNull);

      var newRows = await connection.execute(
        Sql.named('SELECT id FROM users WHERE phone = @phone'),
        parameters: {'phone': newPhone},
      );
      expect(newRows, isEmpty);
      var existingRows = await connection.execute(
        Sql.named('SELECT last_name FROM users WHERE id = CAST(@id AS uuid)'),
        parameters: {'id': existingId},
      );
      expect(existingRows.first[0], 'До импорта');

      final applied = await service.importXlsx(
        code: DataExchangeEntityCode.clients,
        bytes: bytes,
        dryRun: false,
        audit: audit(),
      );
      expect(applied.errors, isEmpty);
      expect(applied.created, 1);
      expect(applied.updated, 1);
      expect(applied.importId, isNotNull);

      newRows = await connection.execute(
        Sql.named('''
          SELECT u.id, u.email, r.name
            FROM users u
            JOIN user_roles ur ON ur.user_id = u.id
            JOIN roles r ON r.id = ur.role_id
           WHERE u.phone = @phone AND r.name = 'client'
        '''),
        parameters: {'phone': newPhone},
      );
      expect(newRows, hasLength(1));
      createdUserIds.add(newRows.first[0].toString());
      expect(newRows.first[1], 'xlsx_new_$suffix@example.test');

      existingRows = await connection.execute(
        Sql.named('SELECT last_name FROM users WHERE id = CAST(@id AS uuid)'),
        parameters: {'id': existingId},
      );
      expect(existingRows.first[0], 'После импорта');
    });

    test('ошибка любой строки откатывает весь импорт', () async {
      final newPhone = nextPhone();
      final bytes = buildXlsx(
        const ['phone', 'last_name', 'first_name'],
        [
          [newPhone, 'Хорошая', 'Строка'],
          ['123', 'Плохая', 'Строка'],
        ],
      );
      final result = await service.importXlsx(
        code: DataExchangeEntityCode.clients,
        bytes: bytes,
        dryRun: false,
        audit: audit(),
      );
      expect(result.errors, hasLength(1));
      expect(result.errors.first.rowNumber, 3);
      expect(result.errors.first.message, contains('Телефон'));
      expect(result.created, 0);
      expect(result.updated, 0);
      expect(result.importId, isNull);
      final rows = await connection.execute(
        Sql.named('SELECT id FROM users WHERE phone = @phone'),
        parameters: {'phone': newPhone},
      );
      expect(rows, isEmpty);
    });

    test('импорт сотрудников добавляет роли и не удаляет существующие',
        () async {
      final phone = nextPhone();
      final employeeId = await createUser(
        phone: phone,
        roles: const ['client', 'trainer'],
      );
      final newPhone = nextPhone();
      final bytes = buildXlsx(
        const ['phone', 'last_name', 'first_name', 'roles'],
        [
          [phone, 'Сотрудник', 'Обновлённый', 'manager'],
          [newPhone, 'Новый', 'Сотрудник', 'executor'],
        ],
      );
      final result = await service.importXlsx(
        code: DataExchangeEntityCode.employees,
        bytes: bytes,
        dryRun: false,
        audit: audit(),
      );
      expect(result.errors, isEmpty);
      expect(result.updated, 1);
      expect(result.created, 1);

      final roles = await connection.execute(
        Sql.named('''
          SELECT r.name FROM user_roles ur JOIN roles r ON r.id = ur.role_id
           WHERE ur.user_id = CAST(@id AS uuid)
           ORDER BY r.name
        '''),
        parameters: {'id': employeeId},
      );
      expect(
        roles.map((row) => row[0]).toList(),
        ['client', 'manager', 'trainer'],
      );

      final created = await connection.execute(
        Sql.named('''
          SELECT u.id, u.password_hash, r.name
            FROM users u
            JOIN user_roles ur ON ur.user_id = u.id
            JOIN roles r ON r.id = ur.role_id
           WHERE u.phone = @phone
        '''),
        parameters: {'phone': newPhone},
      );
      expect(created, hasLength(1));
      createdUserIds.add(created.first[0].toString());
      expect(created.first[1].toString(), isNot('xlsx-test-hash'));
      expect(created.first[2], 'executor');
    });

    test('импорт и экспорт оборудования разрешают тип и помещение', () async {
      final inventory = 'XLSX-$suffix';
      final bytes = buildXlsx(
        const [
          'inventory_number',
          'type_name',
          'room_name',
          'status',
          'condition_rating',
          'bookable',
          'purchase_price',
          'purchase_date',
        ],
        [
          [
            inventory,
            typeName,
            roomName,
            'На складе',
            '4',
            'Да',
            '125000,50',
            '01.02.2024',
          ],
        ],
      );
      final result = await service.importXlsx(
        code: DataExchangeEntityCode.equipment,
        bytes: bytes,
        dryRun: false,
        audit: audit(),
      );
      expect(result.errors, isEmpty);
      expect(result.created, 1);
      final rows = await connection.execute(
        Sql.named('''
          SELECT id, type_id, room_id, status, condition_rating, bookable,
                 purchase_price
            FROM equipment_items
           WHERE inventory_number = @inventory
        '''),
        parameters: {'inventory': inventory},
      );
      expect(rows, hasLength(1));
      createdEquipmentIds.add(rows.first[0].toString());
      expect(rows.first[1].toString(), typeId);
      expect(rows.first[2].toString(), roomId);
      expect(rows.first[3], 5);
      expect(rows.first[4], 4);
      expect(rows.first[5], true);
      expect(num.parse(rows.first[6].toString()).toDouble(), 125000.5);

      final exported = await service.exportXlsx(
        DataExchangeEntityCode.equipment,
      );
      final sheet = readSheet(exported);
      final row = sheet.skip(1).firstWhere(
            (item) => item.contains(inventory),
          );
      expect(row, contains(typeName));
      expect(row, contains(roomName));
    });
  });
}

class _TestDatabase implements Database {
  _TestDatabase(this._connection);

  final Connection _connection;

  @override
  Future<Connection> get connection async => _connection;

  @override
  Future<T> runTx<T>(Future<T> Function(TxSession session) action) {
    return _connection.runTx(action);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    throw UnimplementedError('Database.${invocation.memberName}');
  }
}
