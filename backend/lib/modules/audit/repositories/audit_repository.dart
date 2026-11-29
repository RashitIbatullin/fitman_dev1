import 'dart:convert';

import 'package:fitman_backend/config/database.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:postgres/postgres.dart';

/// Страница журнала аудита.
class AuditPage {
  const AuditPage({
    required this.items,
    required this.total,
    required this.limit,
    required this.offset,
    this.userLabels = const {},
  });

  final List<AuditRecord> items;
  final int total;
  final int limit;
  final int offset;
  final Map<String, String> userLabels;
}

/// Чтение append-only журнала аудита.
abstract class AuditRepository {
  Future<AuditPage> getPage({
    String? tableName,
    String? action,
    DateTime? from,
    DateTime? to,
    required int limit,
    required int offset,
  });
}

class AuditRepositoryImpl implements AuditRepository {
  AuditRepositoryImpl(this._db);

  final Database _db;

  @override
  Future<AuditPage> getPage({
    String? tableName,
    String? action,
    DateTime? from,
    DateTime? to,
    required int limit,
    required int offset,
  }) async {
    final connection = await _db.connection;
    final where = <String>[];
    final parameters = <String, dynamic>{};

    if (tableName != null && tableName.isNotEmpty) {
      where.add('a.table_name = @tableName');
      parameters['tableName'] = tableName;
    }
    if (action != null && action.isNotEmpty) {
      where.add('a.action = @action');
      parameters['action'] = action;
    }
    if (from != null) {
      where.add('a.changed_at >= @from');
      parameters['from'] = from;
    }
    if (to != null) {
      where.add('a.changed_at < @to');
      parameters['to'] = to;
    }
    final whereClause = where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}';

    final countRows = await connection.execute(
      Sql.named('SELECT COUNT(*) FROM audit_log a $whereClause'),
      parameters: parameters,
    );
    final total = countRows.first[0] as int;

    final rows = await connection.execute(
      Sql.named('''
        SELECT
          a.id,
          a.table_name,
          a.row_pk,
          CASE
            WHEN a.table_name IN (
              'users', 'client_profiles', 'employee_profiles',
              'user_roles', 'user_settings'
            ) THEN NULLIF(concat_ws(' ', tu.last_name, tu.first_name), '')
            WHEN a.table_name = 'services' THEN ts.name
            WHEN a.table_name = 'service_purchases' THEN NULLIF(
              concat_ws(' · ',
                NULLIF(concat_ws(' ', tpu.last_name, tpu.first_name), ''),
                tps.name
              ), ''
            )
            WHEN a.table_name = 'rooms' THEN tr.name
            WHEN a.table_name = 'equipment_items' THEN tei.inventory_number
            ELSE NULL
          END AS row_label,
          a.action,
          a.changed_at,
          a.changed_by,
          concat_ws(' ', u.last_name, u.first_name) AS changed_by_name,
          a.actor_role,
          a.request_id,
          a.source,
          a.reason,
          a.old_values,
          a.new_values
        FROM audit_log a
        LEFT JOIN users u ON u.id = a.changed_by
        LEFT JOIN users tu ON tu.id = a.row_pk
        LEFT JOIN services ts ON ts.id = a.row_pk
        LEFT JOIN service_purchases tp ON tp.id = a.row_pk
        LEFT JOIN users tpu ON tpu.id = tp.client_id
        LEFT JOIN services tps ON tps.id = tp.service_id
        LEFT JOIN rooms tr ON tr.id = a.row_pk
        LEFT JOIN equipment_items tei ON tei.id = a.row_pk
        $whereClause
        ORDER BY a.changed_at DESC, a.id DESC
        LIMIT @limit OFFSET @offset
      '''),
      parameters: {
        ...parameters,
        'limit': limit,
        'offset': offset,
      },
    );

    final items = rows.map(_toRecord).toList();
    final userLabels = await _loadUserLabels(items);

    return AuditPage(
      items: items,
      total: total,
      limit: limit,
      offset: offset,
      userLabels: userLabels,
    );
  }

  /// Поля снимков, значения которых — id пользователя.
  static const Set<String> _userReferenceFields = {
    'user_id',
    'employee_id',
    'client_id',
    'executor_id',
    'trainer_id',
    'instructor_id',
    'manager_id',
    'primary_trainer_id',
    'primary_instructor_id',
    'responsible_manager_id',
    'created_by',
    'updated_by',
    'archived_by',
    'changed_by',
    'sold_by',
    'consumed_by',
    'approved_by',
    'issued_by',
    'revoked_by',
    'registered_by',
  };

  Future<Map<String, String>> _loadUserLabels(List<AuditRecord> items) async {
    final ids = <String>{};
    for (final item in items) {
      _collectUserIds(item.oldValues, ids);
      _collectUserIds(item.newValues, ids);
    }
    if (ids.isEmpty) {
      return const {};
    }

    final connection = await _db.connection;
    final parameters = <String, dynamic>{};
    final placeholders = <String>[];
    var index = 0;
    for (final id in ids) {
      final key = 'id$index';
      placeholders.add('@$key');
      parameters[key] = id;
      index++;
    }

    final rows = await connection.execute(
      Sql.named('''
        SELECT id, concat_ws(' ', last_name, first_name) AS name
          FROM users
         WHERE id IN (${placeholders.join(', ')})
      '''),
      parameters: parameters,
    );

    return {
      for (final row in rows)
        row[0].toString(): (row[1] as String?) ?? '',
    };
  }

  void _collectUserIds(Map<String, dynamic>? values, Set<String> ids) {
    if (values == null) {
      return;
    }
    for (final entry in values.entries) {
      if (!_userReferenceFields.contains(entry.key)) {
        continue;
      }
      final value = entry.value;
      if (value is String && _isUuid(value)) {
        ids.add(value);
      }
    }
  }

  bool _isUuid(String value) {
    return RegExp(
      r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-'
      r'[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
    ).hasMatch(value);
  }

  AuditRecord _toRecord(ResultRow row) {
    final map = row.toColumnMap();
    return AuditRecord(
      id: map['id'].toString(),
      tableName: map['table_name'].toString(),
      rowPk: map['row_pk'].toString(),
      rowLabel: map['row_label'] as String?,
      action: map['action'].toString(),
      changedAt: map['changed_at'] as DateTime,
      changedBy: map['changed_by']?.toString(),
      changedByName: map['changed_by_name'] as String?,
      actorRole: map['actor_role'] as String?,
      requestId: map['request_id']?.toString(),
      source: map['source'].toString(),
      reason: map['reason'] as String?,
      oldValues: _decodeJson(map['old_values']),
      newValues: _decodeJson(map['new_values']),
    );
  }

  Map<String, dynamic>? _decodeJson(Object? value) {
    if (value == null) {
      return null;
    }
    if (value is Map) {
      return Map<String, dynamic>.from(value);
    }
    if (value is String && value.isNotEmpty) {
      final decoded = jsonDecode(value);
      return decoded is Map ? Map<String, dynamic>.from(decoded) : null;
    }
    return null;
  }
}
