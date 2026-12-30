import 'dart:convert';

import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/audit/audit_service.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:postgres/postgres.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

/// Компании-партнёры и их связь с клиентами.
class PartnerCompanyController {
  PartnerCompanyController(
    this._db, [
    this._auditService = const AuditService(),
  ]);

  final Database _db;
  final AuditService _auditService;

  Router get router {
    return Router()
      ..get('/', _list)
      ..post('/', _create)
      ..put('/<id>', _update)
      ..delete('/<id>', _archive);
  }

  User _requireUser(Request request) {
    final user = request.context['user'] as User?;
    if (user == null) {
      throw const UnauthorizedException('Требуется авторизация');
    }
    return user;
  }

  Map<String, dynamic> _payload(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } catch (_) {
      // Ниже вернём единое сообщение.
    }
    throw const ValidationException('Некорректные данные компании-партнёра');
  }

  String _name(Map<String, dynamic> payload) {
    final name = (payload['name'] ?? '').toString().trim();
    if (name.isEmpty) {
      throw const ValidationException('Укажите название компании-партнёра');
    }
    if (name.length > 255) {
      throw const ValidationException(
        'Название компании не должно превышать 255 символов',
      );
    }
    return name;
  }

  String? _description(Map<String, dynamic> payload) {
    final text = (payload['description'] ?? '').toString().trim();
    return text.isEmpty ? null : text;
  }

  String? _optionalText(Map<String, dynamic> payload, String key) {
    final text = (payload[key] ?? '').toString().trim();
    return text.isEmpty ? null : text;
  }

  DateTime? _optionalDate(Map<String, dynamic> payload, String key) {
    final raw = payload[key];
    if (raw == null || raw.toString().trim().isEmpty) return null;
    final value = DateTime.tryParse(raw.toString());
    if (value == null) {
      throw const ValidationException('Некорректная дата договора');
    }
    return DateTime(value.year, value.month, value.day);
  }

  void _validateContractDates(DateTime? startsOn, DateTime? endsOn) {
    if (startsOn != null && endsOn != null && endsOn.isBefore(startsOn)) {
      throw const ValidationException(
        'Дата окончания договора не может быть раньше даты начала',
      );
    }
  }

  Set<String> _clientIds(Map<String, dynamic> payload) {
    final raw = payload['client_ids'];
    if (raw == null) return {};
    if (raw is! List) {
      throw const ValidationException('Некорректный список клиентов');
    }
    return {
      for (final item in raw)
        if (item.toString().trim().isNotEmpty) item.toString().trim(),
    };
  }

  Future<void> _ensureClients(Iterable<String> ids) async {
    if (ids.isEmpty) return;
    final conn = await _db.connection;
    for (final id in ids) {
      if (!RegExp(
        r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-'
        r'[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
      ).hasMatch(id)) {
        throw const ValidationException('Некорректный идентификатор клиента');
      }
      final rows = await conn.execute(
        Sql.named('''
          SELECT 1
          FROM users u
          WHERE u.id = CAST(@id AS uuid)
            AND u.archived_at IS NULL
            AND EXISTS (
              SELECT 1
              FROM user_roles ur
              JOIN roles r ON r.id = ur.role_id
              WHERE ur.user_id = u.id AND r.name = 'client'
            )
        '''),
        parameters: {'id': id},
      );
      if (rows.isEmpty) {
        throw const ValidationException(
          'Компании можно назначить только активных клиентов',
        );
      }
    }
  }

  Future<void> _replaceClients(
    Session session,
    String companyId,
    Set<String> clientIds,
  ) async {
    await session.execute(
      Sql.named('''
        DELETE FROM partner_company_clients
        WHERE partner_company_id = CAST(@companyId AS uuid)
      '''),
      parameters: {'companyId': companyId},
    );
    for (final clientId in clientIds) {
      await session.execute(
        Sql.named('''
          INSERT INTO partner_company_clients (
            partner_company_id, client_id
          ) VALUES (
            CAST(@companyId AS uuid), CAST(@clientId AS uuid)
          )
          ON CONFLICT DO NOTHING
        '''),
        parameters: {'companyId': companyId, 'clientId': clientId},
      );
    }
  }

  Future<PartnerCompany> _load(String id) async {
    final conn = await _db.connection;
    final rows = await conn.execute(
      Sql.named('''
        SELECT pc.id, pc.name, pc.description, pc.inn, pc.contact_name,
               pc.contact_phone, pc.contact_email, pc.contract_number,
               pc.contract_starts_on, pc.contract_ends_on, pc.is_active,
               pc.archived_at, pc.created_at, pc.updated_at,
               COALESCE(
                 ARRAY_AGG(pcc.client_id::text)
                   FILTER (WHERE pcc.client_id IS NOT NULL),
                 ARRAY[]::text[]
               ) AS client_ids
        FROM partner_companies pc
        LEFT JOIN partner_company_clients pcc
          ON pcc.partner_company_id = pc.id
        WHERE pc.id = CAST(@id AS uuid)
        GROUP BY pc.id
      '''),
      parameters: {'id': id},
    );
    if (rows.isEmpty) {
      throw const NotFoundException('Компания-партнёр не найдена');
    }
    return _fromRow(rows.first);
  }

  PartnerCompany _fromRow(ResultRow row) {
    final map = row.toColumnMap();
    final ids = (map['client_ids'] as List? ?? const [])
        .map((id) => id.toString())
        .toList();
    return PartnerCompany(
      id: map['id'].toString(),
      name: map['name'].toString(),
      description: map['description']?.toString(),
      inn: map['inn']?.toString(),
      contactName: map['contact_name']?.toString(),
      contactPhone: map['contact_phone']?.toString(),
      contactEmail: map['contact_email']?.toString(),
      contractNumber: map['contract_number']?.toString(),
      contractStartsOn: map['contract_starts_on'] as DateTime?,
      contractEndsOn: map['contract_ends_on'] as DateTime?,
      isActive: map['is_active'] as bool? ?? true,
      clientIds: ids,
      clientCount: ids.length,
      archivedAt: map['archived_at'] as DateTime?,
      createdAt: map['created_at'] as DateTime?,
      updatedAt: map['updated_at'] as DateTime?,
    );
  }

  Future<Response> _list(Request request) async {
    final rawArchived = request.url.queryParameters['isArchived'];
    final where = rawArchived == 'true'
        ? 'WHERE pc.archived_at IS NOT NULL'
        : 'WHERE pc.archived_at IS NULL';
    final conn = await _db.connection;
    final rows = await conn.execute(
      Sql.named('''
        SELECT pc.id, pc.name, pc.description, pc.inn, pc.contact_name,
               pc.contact_phone, pc.contact_email, pc.contract_number,
               pc.contract_starts_on, pc.contract_ends_on, pc.is_active,
               pc.archived_at, pc.created_at, pc.updated_at,
               COALESCE(
                 ARRAY_AGG(pcc.client_id::text)
                   FILTER (WHERE pcc.client_id IS NOT NULL),
                 ARRAY[]::text[]
               ) AS client_ids
        FROM partner_companies pc
        LEFT JOIN partner_company_clients pcc
          ON pcc.partner_company_id = pc.id
        $where
        GROUP BY pc.id
        ORDER BY pc.name
      '''),
    );
    return Response.ok(
      jsonEncode([for (final row in rows) _fromRow(row).toJson()]),
      headers: const {'Content-Type': 'application/json'},
    );
  }

  Future<Response> _create(Request request) async {
    final user = _requireUser(request);
    final payload = _payload(await request.readAsString());
    final name = _name(payload);
    final description = _description(payload);
    final inn = _optionalText(payload, 'inn');
    final contactName = _optionalText(payload, 'contact_name');
    final contactPhone = _optionalText(payload, 'contact_phone');
    final contactEmail = _optionalText(payload, 'contact_email');
    final contractNumber = _optionalText(payload, 'contract_number');
    final contractStartsOn = _optionalDate(payload, 'contract_starts_on');
    final contractEndsOn = _optionalDate(payload, 'contract_ends_on');
    _validateContractDates(contractStartsOn, contractEndsOn);
    final clientIds = _clientIds(payload);
    await _ensureClients(clientIds);
    final context = AuditContext.fromRequest(request, user: user);
    try {
      final created = await _db.runTx<PartnerCompany>((session) async {
        final inserted = await session.execute(
          Sql.named('''
            INSERT INTO partner_companies (
              name, description, inn, contact_name, contact_phone,
              contact_email, contract_number, contract_starts_on,
              contract_ends_on
            )
            VALUES (
              @name, @description, @inn, @contactName, @contactPhone,
              @contactEmail, @contractNumber, @contractStartsOn,
              @contractEndsOn
            )
            RETURNING id
          '''),
          parameters: {
            'name': name,
            'description': description,
            'inn': inn,
            'contactName': contactName,
            'contactPhone': contactPhone,
            'contactEmail': contactEmail,
            'contractNumber': contractNumber,
            'contractStartsOn': contractStartsOn,
            'contractEndsOn': contractEndsOn,
          },
        );
        final id = inserted.first[0].toString();
        await _replaceClients(session, id, clientIds);
        final company = PartnerCompany(
          id: id,
          name: name,
          description: description,
          inn: inn,
          contactName: contactName,
          contactPhone: contactPhone,
          contactEmail: contactEmail,
          contractNumber: contractNumber,
          contractStartsOn: contractStartsOn,
          contractEndsOn: contractEndsOn,
          clientIds: clientIds.toList(),
          clientCount: clientIds.length,
        );
        await _auditService.record(
          session: session,
          tableName: 'partner_companies',
          rowPk: id,
          action: 'INSERT',
          context: context,
          newValues: company.toJson(),
        );
        return company;
      });
      return Response(
        201,
        headers: const {'Content-Type': 'application/json'},
        body: jsonEncode((await _load(created.id!)).toJson()),
      );
    } on ServerException catch (error) {
      if (error.code == '23505') {
        throw const ValidationException(
          'Компания-партнёр с таким названием уже существует',
        );
      }
      rethrow;
    }
  }

  Future<Response> _update(Request request, String id) async {
    final user = _requireUser(request);
    final payload = _payload(await request.readAsString());
    final name = _name(payload);
    final description = _description(payload);
    final inn = _optionalText(payload, 'inn');
    final contactName = _optionalText(payload, 'contact_name');
    final contactPhone = _optionalText(payload, 'contact_phone');
    final contactEmail = _optionalText(payload, 'contact_email');
    final contractNumber = _optionalText(payload, 'contract_number');
    final contractStartsOn = _optionalDate(payload, 'contract_starts_on');
    final contractEndsOn = _optionalDate(payload, 'contract_ends_on');
    _validateContractDates(contractStartsOn, contractEndsOn);
    final clientIds = _clientIds(payload);
    await _ensureClients(clientIds);
    final context = AuditContext.fromRequest(request, user: user);
    try {
      await _db.runTx<void>((session) async {
        final updated = await session.execute(
          Sql.named('''
            UPDATE partner_companies
            SET name = @name, description = @description,
                inn = @inn, contact_name = @contactName,
                contact_phone = @contactPhone, contact_email = @contactEmail,
                contract_number = @contractNumber,
                contract_starts_on = @contractStartsOn,
                contract_ends_on = @contractEndsOn,
                updated_at = NOW()
            WHERE id = CAST(@id AS uuid)
            RETURNING id
          '''),
          parameters: {
            'id': id,
            'name': name,
            'description': description,
            'inn': inn,
            'contactName': contactName,
            'contactPhone': contactPhone,
            'contactEmail': contactEmail,
            'contractNumber': contractNumber,
            'contractStartsOn': contractStartsOn,
            'contractEndsOn': contractEndsOn,
          },
        );
        if (updated.isEmpty) {
          throw const NotFoundException('Компания-партнёр не найдена');
        }
        await _replaceClients(session, id, clientIds);
        await _auditService.record(
          session: session,
          tableName: 'partner_companies',
          rowPk: id,
          action: 'UPDATE',
          context: context,
          newValues: {
            'name': name,
            'description': description,
            'inn': inn,
            'contact_name': contactName,
            'contact_phone': contactPhone,
            'contact_email': contactEmail,
            'contract_number': contractNumber,
            'contract_starts_on': contractStartsOn?.toIso8601String(),
            'contract_ends_on': contractEndsOn?.toIso8601String(),
            'client_ids': clientIds.toList(),
          },
        );
      });
      return Response.ok(
        jsonEncode((await _load(id)).toJson()),
        headers: const {'Content-Type': 'application/json'},
      );
    } on ServerException catch (error) {
      if (error.code == '23505') {
        throw const ValidationException(
          'Компания-партнёр с таким названием уже существует',
        );
      }
      rethrow;
    }
  }

  Future<Response> _archive(Request request, String id) async {
    final user = _requireUser(request);
    final context = AuditContext.fromRequest(request, user: user);
    await _db.runTx<void>((session) async {
      final updated = await session.execute(
        Sql.named('''
          UPDATE partner_companies
          SET archived_at = COALESCE(archived_at, NOW()),
              updated_at = NOW()
          WHERE id = CAST(@id AS uuid)
          RETURNING id
        '''),
        parameters: {'id': id},
      );
      if (updated.isEmpty) {
        throw const NotFoundException('Компания-партнёр не найдена');
      }
      await _auditService.record(
        session: session,
        tableName: 'partner_companies',
        rowPk: id,
        action: 'UPDATE',
        context: context,
        reason: 'Компания-партнёр архивирована',
      );
    });
    return Response(204);
  }
}
