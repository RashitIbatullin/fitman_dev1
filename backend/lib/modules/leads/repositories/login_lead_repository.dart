import 'package:fitman_backend/config/database.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:fitman_backend/modules/notifications/repositories/notification_repository.dart';
import 'package:postgres/postgres.dart';

abstract class LoginLeadRepository {
  Future<LoginLead> create(LoginLead lead);

  Future<List<LoginLead>> getAll();

  Future<LoginLead?> setProcessed(
    String id, {
    required bool processed,
    required String actorId,
  });
}

class LoginLeadRepositoryImpl implements LoginLeadRepository {
  LoginLeadRepositoryImpl(this._db);

  final Database _db;

  static const _select = '''
    SELECT id, name, phone, direction, comment, consent, status,
           created_at, processed_at
      FROM login_leads
  ''';

  @override
  Future<LoginLead> create(LoginLead lead) async {
    return _db.runTx((session) async {
      final result = await session.execute(
        Sql.named('''
          INSERT INTO login_leads
            (name, phone, direction, comment, consent)
          VALUES (@name, @phone, @direction, @comment, @consent)
          RETURNING id, name, phone, direction, comment, consent, status,
                    created_at, processed_at
        '''),
        parameters: {
          'name': lead.name,
          'phone': lead.phone,
          'direction': lead.direction,
          'comment': lead.comment,
          'consent': lead.consent,
        },
      );
      final created = _fromRow(result.first.toColumnMap());

      final recipients = await session.execute('''
        SELECT DISTINCT ur.user_id
          FROM user_roles ur
          JOIN roles r ON r.id = ur.role_id
         WHERE r.name IN ('admin', 'manager')
           AND ur.archived_at IS NULL
      ''');
      if (recipients.isNotEmpty) {
        final direction = created.direction.isEmpty
            ? ''
            : ' · ${created.direction}';
        await NotificationRepositoryImpl(_db).insertMany(
          session,
          userIds: [for (final row in recipients) row[0].toString()],
          type: NotificationType.loginLead.code,
          title: 'Новая заявка на пробное занятие',
          body: '${created.name}, ${created.phone}$direction',
        );
      }
      return created;
    });
  }

  @override
  Future<List<LoginLead>> getAll() async {
    final conn = await _db.connection;
    final result = await conn.execute('''
      $_select
      ORDER BY status, created_at DESC
    ''');
    return [for (final row in result) _fromRow(row.toColumnMap())];
  }

  @override
  Future<LoginLead?> setProcessed(
    String id, {
    required bool processed,
    required String actorId,
  }) async {
    final conn = await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        UPDATE login_leads
           SET status = CAST(@status AS smallint),
               processed_at = CASE
                 WHEN CAST(@status AS smallint) = 1 THEN NOW()
                 ELSE NULL
               END,
               processed_by = CASE
                 WHEN CAST(@status AS smallint) = 1 THEN CAST(@actorId AS uuid)
                 ELSE NULL
               END
         WHERE id = CAST(@id AS uuid)
        RETURNING id, name, phone, direction, comment, consent, status,
                  created_at, processed_at
      '''),
      parameters: {'id': id, 'status': processed ? 1 : 0, 'actorId': actorId},
    );
    if (result.isEmpty) return null;
    return _fromRow(result.first.toColumnMap());
  }

  LoginLead _fromRow(Map<String, dynamic> row) {
    return LoginLead(
      id: row['id'].toString(),
      name: row['name'] as String? ?? '',
      phone: row['phone'] as String? ?? '',
      direction: row['direction'] as String? ?? '',
      comment: row['comment'] as String? ?? '',
      consent: row['consent'] as bool? ?? false,
      status: (row['status'] as num?)?.toInt() ?? 0,
      createdAt: row['created_at'] as DateTime?,
      processedAt: row['processed_at'] as DateTime?,
    );
  }
}
