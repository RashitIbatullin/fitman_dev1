import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/modules/club_cards/club_card_inputs.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:postgres/postgres.dart';

/// Сырые данные карты для транзакционных проверок.
class ClubCardRow {
  const ClubCardRow({
    required this.id,
    required this.clientId,
    required this.clientName,
    required this.tariffId,
    required this.tariffName,
    required this.cardNumber,
    required this.status,
    this.statusBeforeBlock,
    required this.purchaseDate,
    this.activationDate,
    this.expiresAt,
    required this.price,
    required this.paymentStatus,
    this.paymentSource,
    required this.visitLimitMode,
    this.visitLimit,
    required this.freezeAllowed,
    required this.freezeMinDays,
    required this.freezeMaxDays,
    required this.validityDays,
    required this.qrVersion,
    this.blockedReason,
    this.blockedAt,
    this.closedReason,
    this.closedAt,
    this.archivedAt,
    this.archivedBy,
    this.archivedReason,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String clientId;
  final String clientName;
  final String tariffId;
  final String tariffName;
  final String cardNumber;
  final int status;
  final int? statusBeforeBlock;
  final DateTime purchaseDate;
  final DateTime? activationDate;
  final DateTime? expiresAt;
  final double price;
  final int paymentStatus;
  final int? paymentSource;
  final int visitLimitMode;
  final int? visitLimit;
  final bool freezeAllowed;
  final int freezeMinDays;
  final int freezeMaxDays;
  final int validityDays;
  final int qrVersion;
  final String? blockedReason;
  final DateTime? blockedAt;
  final String? closedReason;
  final DateTime? closedAt;
  final DateTime? archivedAt;
  final String? archivedBy;
  final String? archivedReason;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory ClubCardRow.fromRow(Map<String, dynamic> row) {
    return ClubCardRow(
      id: row['id'].toString(),
      clientId: row['client_id'].toString(),
      clientName: row['client_name'] as String? ?? '',
      tariffId: row['tariff_id'].toString(),
      tariffName: row['tariff_name'] as String? ?? '',
      cardNumber: row['card_number'] as String? ?? '',
      status: _int(row['status']),
      statusBeforeBlock: _nullableInt(row['status_before_block']),
      purchaseDate: row['purchase_date'] as DateTime,
      activationDate: row['activation_date'] as DateTime?,
      expiresAt: row['expires_at'] as DateTime?,
      price: _double(row['price']),
      paymentStatus: _int(row['payment_status']),
      paymentSource: _nullableInt(row['payment_source']),
      visitLimitMode: _int(row['visit_limit_mode']),
      visitLimit: _nullableInt(row['visit_limit']),
      freezeAllowed: row['freeze_allowed'] as bool? ?? false,
      freezeMinDays: _int(row['freeze_min_days']),
      freezeMaxDays: _int(row['freeze_max_days']),
      validityDays: _int(row['validity_days']),
      qrVersion: _int(row['qr_version']),
      blockedReason: row['blocked_reason'] as String?,
      blockedAt: row['blocked_at'] as DateTime?,
      closedReason: row['closed_reason'] as String?,
      closedAt: row['closed_at'] as DateTime?,
      archivedAt: row['archived_at'] as DateTime?,
      archivedBy: row['archived_by']?.toString(),
      archivedReason: row['archived_reason'] as String?,
      createdAt: row['created_at'] as DateTime?,
      updatedAt: row['updated_at'] as DateTime?,
    );
  }

  static int _int(Object? value) => (value as num?)?.toInt() ?? 0;
  static int? _nullableInt(Object? value) => (value as num?)?.toInt();
  static double _double(Object? value) =>
      double.tryParse(value?.toString() ?? '') ?? 0;
}

/// Запись журнала операций для вставки.
class ClubCardOperationDraft {
  const ClubCardOperationDraft({
    required this.kind,
    this.serviceId,
    this.quantity = 0,
    this.days,
    this.amount,
    this.paymentSource,
    this.reason,
  });

  final int kind;
  final String? serviceId;
  final int quantity;
  final int? days;
  final double? amount;
  final int? paymentSource;
  final String? reason;
}

/// SQL-доступ к тарифам, картам, заморозкам и журналу операций.
abstract class ClubCardRepository {
  Future<List<ClubCardTariff>> listTariffs({
    required bool archived,
    Session? session,
  });

  Future<ClubCardTariff?> getTariff(
    String id, {
    Session? session,
    bool forUpdate = false,
  });

  Future<String> insertTariff(
    ClubCardTariffInput input, {
    required String actorId,
    Session? session,
  });

  Future<void> updateTariff(
    String id,
    ClubCardTariffInput input, {
    required String actorId,
    Session? session,
  });

  Future<void> archiveTariff(
    String id, {
    required String reason,
    required String actorId,
    Session? session,
  });

  Future<void> unarchiveTariff(
    String id, {
    required String actorId,
    Session? session,
  });

  Future<bool> isServiceUsable(String serviceId, {Session? session});

  Future<bool> isActiveClient(String clientId, {Session? session});

  /// Завершает плановые заморозки и истекающие карты.
  Future<void> settleDue(Session session);

  Future<ClubCardRow?> getCardRow(
    String id, {
    Session? session,
    bool forUpdate = false,
  });

  Future<ClientClubCard?> getCardById(String id, {Session? session});

  Future<List<ClubCardRow>> listCardRows({
    String? clientId,
    int? status,
    required bool archived,
    String? search,
    Session? session,
  });

  Future<ClientClubCard?> cardModelFromRow(
    ClubCardRow row, {
    required bool withDetails,
    Session? session,
  });

  Future<String> insertCard({
    required String clientId,
    required String tariffId,
    required ClubCardTariff tariff,
    required int status,
    required DateTime purchaseDate,
    required DateTime? activationDate,
    required DateTime? expiresAt,
    required int paymentStatus,
    required int? paymentSource,
    required String actorId,
    Session? session,
  });

  Future<List<ClientClubCardServiceBalance>> getCardServices(
    String cardId, {
    Session? session,
  });

  Future<List<ClubCardAccessWindow>> getCardSchedules(
    String cardId, {
    Session? session,
  });

  Future<int> getNetConsumed({
    required String cardId,
    String? serviceId,
    Session? session,
  });

  Future<ClientClubCardFreeze?> getActiveFreeze(
    String cardId, {
    Session? session,
  });

  Future<void> addOperation({
    required String cardId,
    required ClubCardOperationDraft draft,
    required String actorId,
    DateTime? occurredAt,
    Session? session,
  });

  Future<void> activateCard({
    required String id,
    required DateTime activationDate,
    required DateTime expiresAt,
    required String actorId,
    Session? session,
  });

  Future<void> insertFreeze({
    required String cardId,
    required DateTime startsAt,
    required DateTime endsAt,
    required int days,
    required String? reason,
    required String actorId,
    Session? session,
  });

  Future<void> finishFreeze({
    required String cardId,
    required DateTime actualEndsAt,
    required String actorId,
    Session? session,
  });

  Future<void> setExpiresAndStatus({
    required String id,
    required DateTime expiresAt,
    required int status,
    required String actorId,
    Session? session,
  });

  Future<void> setCardStatus({
    required String id,
    required int status,
    required String actorId,
    int? statusBeforeBlock,
    Session? session,
  });

  Future<void> blockCard({
    required String id,
    required int previousStatus,
    required String reason,
    required String actorId,
    Session? session,
  });

  Future<void> unblockCard({
    required String id,
    required int status,
    required String actorId,
    Session? session,
  });

  Future<void> closeCard({
    required String id,
    required String reason,
    required String actorId,
    Session? session,
  });

  Future<void> updatePayment({
    required String id,
    required int paymentStatus,
    required int? paymentSource,
    required String actorId,
    Session? session,
  });

  Future<void> archiveCard({
    required String id,
    required String reason,
    required String actorId,
    Session? session,
  });

  Future<void> unarchiveCard({
    required String id,
    required String actorId,
    Session? session,
  });
}

class ClubCardRepositoryImpl implements ClubCardRepository {
  ClubCardRepositoryImpl(this._db);

  final Database _db;

  static const String _tariffSelect = '''
    SELECT id, name, description, price::float8 AS price, validity_days,
           visit_limit_mode, visit_limit, freeze_allowed, freeze_min_days,
           freeze_max_days, is_active, archived_at, archived_by,
           archived_reason, created_at, updated_at
      FROM club_card_tariffs
  ''';

  static const String _cardSelect = '''
    SELECT c.id, c.client_id,
           trim(concat_ws(' ', u.last_name, u.first_name, u.middle_name)) AS client_name,
           c.tariff_id, c.tariff_name, c.card_number, c.status,
           c.status_before_block, c.purchase_date, c.activation_date,
           c.expires_at, c.price::float8 AS price, c.payment_status,
           c.payment_source, c.visit_limit_mode, c.visit_limit,
           c.freeze_allowed, c.freeze_min_days, c.freeze_max_days,
           c.validity_days, c.qr_version, c.blocked_reason, c.blocked_at,
           c.closed_reason, c.closed_at, c.archived_at, c.archived_by,
           c.archived_reason, c.created_at, c.updated_at
      FROM client_club_cards c
      JOIN users u ON u.id = c.client_id
  ''';

  @override
  Future<List<ClubCardTariff>> listTariffs({
    required bool archived,
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        $_tariffSelect
        WHERE ${archived ? 'archived_at IS NOT NULL' : 'archived_at IS NULL'}
        ORDER BY name, id
      '''),
    );
    final tariffs = <ClubCardTariff>[];
    for (final row in result) {
      tariffs.add(await _tariffFromRow(row.toColumnMap(), session: session));
    }
    return tariffs;
  }

  @override
  Future<ClubCardTariff?> getTariff(
    String id, {
    Session? session,
    bool forUpdate = false,
  }) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        $_tariffSelect
        WHERE id = CAST(@id AS uuid)
        ${forUpdate ? 'FOR UPDATE' : ''}
      '''),
      parameters: {'id': id},
    );
    if (result.isEmpty) return null;
    return _tariffFromRow(result.first.toColumnMap(), session: session);
  }

  Future<ClubCardTariff> _tariffFromRow(
    Map<String, dynamic> row, {
    Session? session,
  }) async {
    final id = row['id'].toString();
    final services = await _loadTariffServices(id, session: session);
    final schedules = await _loadTariffSchedules(id, session: session);
    return ClubCardTariff(
      id: id,
      name: row['name'] as String? ?? '',
      description: row['description'] as String?,
      price: _double(row['price']),
      validityDays: _int(row['validity_days']),
      visitLimitMode: _int(row['visit_limit_mode']),
      visitLimit: _nullableInt(row['visit_limit']),
      freezeAllowed: row['freeze_allowed'] as bool? ?? false,
      freezeMinDays: _int(row['freeze_min_days']),
      freezeMaxDays: _int(row['freeze_max_days']),
      isActive: row['is_active'] as bool? ?? false,
      archivedAt: row['archived_at'] as DateTime?,
      archivedBy: row['archived_by']?.toString(),
      archivedReason: row['archived_reason'] as String?,
      services: services,
      schedules: schedules,
      createdAt: row['created_at'] as DateTime?,
      updatedAt: row['updated_at'] as DateTime?,
    );
  }

  Future<List<ClubCardIncludedService>> _loadTariffServices(
    String tariffId, {
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        SELECT ts.service_id, s.name AS service_name,
               st.code AS service_type_code, st.title AS service_type_title,
               ts.usage_limit_mode, ts.visit_limit
          FROM club_card_tariff_services ts
          JOIN services s ON s.id = ts.service_id
          JOIN service_types st ON st.id = s.service_type_id
         WHERE ts.tariff_id = CAST(@tariffId AS uuid)
         ORDER BY ts.sort_order, s.name
      '''),
      parameters: {'tariffId': tariffId},
    );
    return [
      for (final row in result)
        ClubCardIncludedService(
          serviceId: row[0].toString(),
          serviceName: row[1]?.toString() ?? '',
          serviceTypeCode: row[2]?.toString(),
          serviceTypeTitle: row[3]?.toString(),
          usageLimitMode: _int(row[4]),
          visitLimit: _nullableInt(row[5]),
        ),
    ];
  }

  Future<List<ClubCardAccessWindow>> _loadTariffSchedules(
    String tariffId, {
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        SELECT id, weekday, time_from, time_to, is_active
          FROM club_card_tariff_schedules
         WHERE tariff_id = CAST(@tariffId AS uuid)
         ORDER BY weekday, time_from
      '''),
      parameters: {'tariffId': tariffId},
    );
    return [for (final row in result) _windowFromRow(row.toColumnMap())];
  }

  @override
  Future<String> insertTariff(
    ClubCardTariffInput input, {
    required String actorId,
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        INSERT INTO club_card_tariffs (
          name, description, price, validity_days, visit_limit_mode,
          visit_limit, freeze_allowed, freeze_min_days, freeze_max_days,
          is_active, created_by, updated_by
        ) VALUES (
          @name, @description, @price, @validityDays, @visitLimitMode,
          @visitLimit, @freezeAllowed, @freezeMinDays, @freezeMaxDays,
          @isActive, CAST(@actorId AS uuid), CAST(@actorId AS uuid)
        )
        RETURNING id
      '''),
      parameters: {..._tariffParameters(input), 'actorId': actorId},
    );
    final id = result.first[0].toString();
    await _replaceTariffChildren(id, input, actorId, session: session);
    return id;
  }

  @override
  Future<void> updateTariff(
    String id,
    ClubCardTariffInput input, {
    required String actorId,
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    await conn.execute(
      Sql.named('''
        UPDATE club_card_tariffs
           SET name = @name,
               description = @description,
               price = @price,
               validity_days = @validityDays,
               visit_limit_mode = @visitLimitMode,
               visit_limit = @visitLimit,
               freeze_allowed = @freezeAllowed,
               freeze_min_days = @freezeMinDays,
               freeze_max_days = @freezeMaxDays,
               is_active = @isActive,
               updated_at = NOW(),
               updated_by = CAST(@actorId AS uuid)
         WHERE id = CAST(@id AS uuid)
      '''),
      parameters: {..._tariffParameters(input), 'id': id, 'actorId': actorId},
    );
    await _replaceTariffChildren(id, input, actorId, session: session);
  }

  Map<String, Object?> _tariffParameters(ClubCardTariffInput input) => {
    'name': input.name,
    'description': input.description,
    'price': input.price,
    'validityDays': input.validityDays,
    'visitLimitMode': input.visitLimitMode,
    'visitLimit': input.visitLimit,
    'freezeAllowed': input.freezeAllowed,
    'freezeMinDays': input.freezeMinDays,
    'freezeMaxDays': input.freezeMaxDays,
    'isActive': input.isActive,
  };

  Future<void> _replaceTariffChildren(
    String tariffId,
    ClubCardTariffInput input,
    String actorId, {
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    await conn.execute(
      Sql.named(
        'DELETE FROM club_card_tariff_services '
        'WHERE tariff_id = CAST(@tariffId AS uuid)',
      ),
      parameters: {'tariffId': tariffId},
    );
    await conn.execute(
      Sql.named(
        'DELETE FROM club_card_tariff_schedules '
        'WHERE tariff_id = CAST(@tariffId AS uuid)',
      ),
      parameters: {'tariffId': tariffId},
    );
    for (var i = 0; i < input.services.length; i++) {
      final service = input.services[i];
      await conn.execute(
        Sql.named('''
          INSERT INTO club_card_tariff_services (
            tariff_id, service_id, usage_limit_mode, visit_limit, sort_order,
            created_by, updated_by
          ) VALUES (
            CAST(@tariffId AS uuid), CAST(@serviceId AS uuid),
            @usageLimitMode, @visitLimit, @sortOrder,
            CAST(@actorId AS uuid), CAST(@actorId AS uuid)
          )
        '''),
        parameters: {
          'tariffId': tariffId,
          'serviceId': service.serviceId,
          'usageLimitMode': service.usageLimitMode,
          'visitLimit': service.visitLimit,
          'sortOrder': i,
          'actorId': actorId,
        },
      );
    }
    for (final window in input.schedules) {
      await conn.execute(
        Sql.named('''
          INSERT INTO club_card_tariff_schedules (
            tariff_id, weekday, time_from, time_to, is_active,
            created_by, updated_by
          ) VALUES (
            CAST(@tariffId AS uuid), @weekday, CAST(@timeFrom AS time),
            CAST(@timeTo AS time), @isActive,
            CAST(@actorId AS uuid), CAST(@actorId AS uuid)
          )
        '''),
        parameters: {
          'tariffId': tariffId,
          'weekday': window.weekday,
          'timeFrom': window.timeFrom,
          'timeTo': window.timeTo,
          'isActive': window.isActive,
          'actorId': actorId,
        },
      );
    }
  }

  @override
  Future<void> archiveTariff(
    String id, {
    required String reason,
    required String actorId,
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    await conn.execute(
      Sql.named('''
        UPDATE club_card_tariffs
           SET is_active = false,
               archived_at = NOW(),
               archived_by = CAST(@actorId AS uuid),
               archived_reason = @reason,
               updated_at = NOW(),
               updated_by = CAST(@actorId AS uuid)
         WHERE id = CAST(@id AS uuid)
      '''),
      parameters: {'id': id, 'reason': reason, 'actorId': actorId},
    );
  }

  @override
  Future<void> unarchiveTariff(
    String id, {
    required String actorId,
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    await conn.execute(
      Sql.named('''
        UPDATE club_card_tariffs
           SET archived_at = NULL,
               archived_by = NULL,
               archived_reason = NULL,
               updated_at = NOW(),
               updated_by = CAST(@actorId AS uuid)
         WHERE id = CAST(@id AS uuid)
      '''),
      parameters: {'id': id, 'actorId': actorId},
    );
  }

  @override
  Future<bool> isServiceUsable(String serviceId, {Session? session}) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        SELECT 1 FROM services
         WHERE id = CAST(@id AS uuid) AND archived_at IS NULL
      '''),
      parameters: {'id': serviceId},
    );
    return result.isNotEmpty;
  }

  @override
  Future<bool> isActiveClient(String clientId, {Session? session}) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        SELECT 1
          FROM users u
          JOIN user_roles ur ON ur.user_id = u.id
          JOIN roles r ON r.id = ur.role_id
         WHERE u.id = CAST(@id AS uuid)
           AND u.archived_at IS NULL
           AND r.name = 'client'
         LIMIT 1
      '''),
      parameters: {'id': clientId},
    );
    return result.isNotEmpty;
  }

  @override
  Future<void> settleDue(Session session) async {
    // Плановая заморозка: срок действия продлевается на весь период.
    final dueFreezes = await session.execute(
      Sql.named('''
        SELECT id, card_id, days
          FROM client_club_card_freezes
         WHERE status = 1 AND ends_at <= NOW()
         FOR UPDATE
      '''),
    );
    for (final row in dueFreezes) {
      final freezeId = row[0].toString();
      final cardId = row[1].toString();
      final days = _int(row[2]);
      final cardResult = await session.execute(
        Sql.named('''
          SELECT status, expires_at
            FROM client_club_cards
           WHERE id = CAST(@id AS uuid)
           FOR UPDATE
        '''),
        parameters: {'id': cardId},
      );
      if (cardResult.isEmpty) continue;
      final card = cardResult.first;
      final status = _int(card[0]);
      if (status != ClubCardStatus.frozen) continue;
      final current = card[1] as DateTime?;
      final newExpiry = ClubCardRules.extendExpiry(
        currentExpiry: current,
        now: DateTime.now().toUtc(),
        days: days,
      );
      await session.execute(
        Sql.named('''
          UPDATE client_club_card_freezes
             SET status = 2, actual_ends_at = ends_at, updated_at = NOW()
           WHERE id = CAST(@id AS uuid)
        '''),
        parameters: {'id': freezeId},
      );
      await session.execute(
        Sql.named('''
          UPDATE client_club_cards
             SET status = 1, expires_at = @expiresAt,
                 qr_version = qr_version + 1, updated_at = NOW()
           WHERE id = CAST(@id AS uuid)
        '''),
        parameters: {'id': cardId, 'expiresAt': newExpiry},
      );
    }

    // Истечение срока у активных карт.
    await session.execute('''
      UPDATE client_club_cards
         SET status = 3, qr_version = qr_version + 1, updated_at = NOW()
       WHERE status IN (1, 4)
         AND expires_at IS NOT NULL
         AND expires_at < NOW()
    ''');
  }

  @override
  Future<ClubCardRow?> getCardRow(
    String id, {
    Session? session,
    bool forUpdate = false,
  }) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        $_cardSelect
        WHERE c.id = CAST(@id AS uuid)
        ${forUpdate ? 'FOR UPDATE OF c' : ''}
      '''),
      parameters: {'id': id},
    );
    if (result.isEmpty) return null;
    return ClubCardRow.fromRow(result.first.toColumnMap());
  }

  @override
  Future<ClientClubCard?> getCardById(String id, {Session? session}) async {
    final row = await getCardRow(id, session: session);
    if (row == null) return null;
    return cardModelFromRow(row, withDetails: true, session: session);
  }

  @override
  Future<List<ClubCardRow>> listCardRows({
    String? clientId,
    int? status,
    required bool archived,
    String? search,
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final where = <String>[
      archived ? 'c.archived_at IS NOT NULL' : 'c.archived_at IS NULL',
    ];
    final parameters = <String, Object?>{};
    if (clientId != null && clientId.isNotEmpty) {
      where.add('c.client_id = CAST(@clientId AS uuid)');
      parameters['clientId'] = clientId;
    }
    if (status != null) {
      where.add('''
        (CASE
          WHEN c.status = 1 AND c.expires_at IS NOT NULL
               AND c.expires_at < NOW() THEN 3
          ELSE c.status
        END) = @status
      ''');
      parameters['status'] = status;
    }
    if (search != null && search.trim().isNotEmpty) {
      final query = search.trim();
      parameters['search'] = '%$query%';
      where.add('''
        (c.card_number ILIKE @search
         OR c.tariff_name ILIKE @search
         OR trim(concat_ws(' ', u.last_name, u.first_name, u.middle_name))
            ILIKE @search)
      ''');
    }
    final result = await conn.execute(
      Sql.named('''
        $_cardSelect
        WHERE ${where.join(' AND ')}
        ORDER BY c.created_at DESC, c.card_number DESC
      '''),
      parameters: parameters,
    );
    return [for (final row in result) ClubCardRow.fromRow(row.toColumnMap())];
  }

  @override
  Future<ClientClubCard?> cardModelFromRow(
    ClubCardRow row, {
    required bool withDetails,
    Session? session,
  }) async {
    final services = withDetails
        ? await getCardServices(row.id, session: session)
        : const <ClientClubCardServiceBalance>[];
    final schedules = withDetails
        ? await getCardSchedules(row.id, session: session)
        : const <ClubCardAccessWindow>[];
    final activeFreeze = withDetails
        ? await getActiveFreeze(row.id, session: session)
        : null;
    final operations = withDetails
        ? await getOperations(row.id, session: session)
        : const <ClientClubCardOperation>[];
    final remaining = await _remainingVisits(row, services, session: session);
    return ClientClubCard(
      id: row.id,
      clientId: row.clientId,
      clientName: row.clientName,
      tariffId: row.tariffId,
      tariffName: row.tariffName,
      cardNumber: row.cardNumber,
      status: row.status,
      purchaseDate: row.purchaseDate,
      activationDate: row.activationDate,
      expiresAt: row.expiresAt,
      price: row.price,
      paymentStatus: row.paymentStatus,
      paymentSource: row.paymentSource,
      visitLimitMode: row.visitLimitMode,
      visitLimit: row.visitLimit,
      remainingVisits: remaining,
      freezeAllowed: row.freezeAllowed,
      freezeMinDays: row.freezeMinDays,
      freezeMaxDays: row.freezeMaxDays,
      validityDays: row.validityDays,
      blockedReason: row.blockedReason,
      blockedAt: row.blockedAt,
      closedReason: row.closedReason,
      closedAt: row.closedAt,
      archivedAt: row.archivedAt,
      archivedBy: row.archivedBy,
      archivedReason: row.archivedReason,
      services: services,
      schedules: schedules,
      activeFreeze: activeFreeze,
      operations: operations,
      accessAllowed: false,
      accessReason: '',
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
    );
  }

  Future<int?> _remainingVisits(
    ClubCardRow row,
    List<ClientClubCardServiceBalance> services, {
    Session? session,
  }) async {
    if (row.visitLimitMode == ClubCardLimitMode.total) {
      final used = await getNetConsumed(cardId: row.id, session: session);
      final limit = row.visitLimit ?? 0;
      return (limit - used) < 0 ? 0 : limit - used;
    }
    if (row.visitLimitMode == ClubCardLimitMode.perService &&
        services.isNotEmpty &&
        services.every((service) => service.visitLimit != null)) {
      var sum = 0;
      for (final service in services) {
        sum += service.remainingVisits ?? 0;
      }
      return sum;
    }
    return null;
  }

  @override
  Future<List<ClientClubCardServiceBalance>> getCardServices(
    String cardId, {
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        SELECT cs.service_id, s.name AS service_name,
               st.code AS service_type_code, st.title AS service_type_title,
               cs.usage_limit_mode, cs.visit_limit,
               COALESCE(o.used, 0)::int AS used_count,
               CASE
                 WHEN cs.visit_limit IS NULL THEN NULL
                 ELSE GREATEST(cs.visit_limit - COALESCE(o.used, 0), 0)
               END AS remaining_visits
          FROM client_club_card_services cs
          JOIN services s ON s.id = cs.service_id
          JOIN service_types st ON st.id = s.service_type_id
          LEFT JOIN LATERAL (
            SELECT SUM(CASE
                         WHEN op.kind = 9 THEN op.quantity
                         WHEN op.kind = 10 THEN -op.quantity
                         ELSE 0
                       END) AS used
              FROM client_club_card_operations op
             WHERE op.card_id = cs.card_id
               AND op.service_id = cs.service_id
          ) o ON true
         WHERE cs.card_id = CAST(@cardId AS uuid)
         ORDER BY cs.sort_order, s.name
      '''),
      parameters: {'cardId': cardId},
    );
    return [
      for (final row in result)
        ClientClubCardServiceBalance(
          serviceId: row[0].toString(),
          serviceName: row[1]?.toString() ?? '',
          serviceTypeCode: row[2]?.toString(),
          serviceTypeTitle: row[3]?.toString(),
          usageLimitMode: _int(row[4]),
          visitLimit: _nullableInt(row[5]),
          usedCount: _int(row[6]),
          remainingVisits: _nullableInt(row[7]),
        ),
    ];
  }

  @override
  Future<List<ClubCardAccessWindow>> getCardSchedules(
    String cardId, {
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        SELECT id, weekday, time_from, time_to, is_active
          FROM client_club_card_schedules
         WHERE card_id = CAST(@cardId AS uuid)
         ORDER BY weekday, time_from
      '''),
      parameters: {'cardId': cardId},
    );
    return [for (final row in result) _windowFromRow(row.toColumnMap())];
  }

  @override
  Future<int> getNetConsumed({
    required String cardId,
    String? serviceId,
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        SELECT COALESCE(SUM(CASE
          WHEN kind = 9 THEN quantity
          WHEN kind = 10 THEN -quantity
          ELSE 0
        END), 0)::int
          FROM client_club_card_operations
         WHERE card_id = CAST(@cardId AS uuid)
           ${serviceId == null ? '' : 'AND service_id = CAST(@serviceId AS uuid)'}
      '''),
      parameters: {
        'cardId': cardId,
        if (serviceId != null) 'serviceId': serviceId,
      },
    );
    return _int(result.first[0]);
  }

  @override
  Future<ClientClubCardFreeze?> getActiveFreeze(
    String cardId, {
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        SELECT id, starts_at, ends_at, actual_ends_at, days, reason, status
          FROM client_club_card_freezes
         WHERE card_id = CAST(@cardId AS uuid) AND status = 1
         LIMIT 1
      '''),
      parameters: {'cardId': cardId},
    );
    if (result.isEmpty) return null;
    final row = result.first;
    return ClientClubCardFreeze(
      id: row[0].toString(),
      startsAt: row[1] as DateTime,
      endsAt: row[2] as DateTime,
      actualEndsAt: row[3] as DateTime?,
      days: _int(row[4]),
      reason: row[5] as String?,
      status: _int(row[6]),
    );
  }

  Future<List<ClientClubCardOperation>> getOperations(
    String cardId, {
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        SELECT o.id, o.kind, o.service_id, s.name AS service_name,
               o.quantity, o.days, o.amount::float8 AS amount,
               o.payment_source, o.reason, o.occurred_at, o.created_by,
               trim(concat_ws(' ', u.last_name, u.first_name, u.middle_name))
                 AS created_by_name
          FROM client_club_card_operations o
          LEFT JOIN services s ON s.id = o.service_id
          LEFT JOIN users u ON u.id = o.created_by
         WHERE o.card_id = CAST(@cardId AS uuid)
         ORDER BY o.occurred_at DESC, o.created_at DESC
         LIMIT 300
      '''),
      parameters: {'cardId': cardId},
    );
    return [
      for (final row in result)
        ClientClubCardOperation(
          id: row[0].toString(),
          kind: _int(row[1]),
          serviceId: row[2]?.toString(),
          serviceName: row[3]?.toString(),
          quantity: _int(row[4]),
          days: _nullableInt(row[5]),
          amount: _double(row[6]),
          paymentSource: _nullableInt(row[7]),
          reason: row[8] as String?,
          occurredAt: row[9] as DateTime,
          createdBy: row[10]?.toString(),
          createdByName: row[11] as String?,
        ),
    ];
  }

  @override
  Future<String> insertCard({
    required String clientId,
    required String tariffId,
    required ClubCardTariff tariff,
    required int status,
    required DateTime purchaseDate,
    required DateTime? activationDate,
    required DateTime? expiresAt,
    required int paymentStatus,
    required int? paymentSource,
    required String actorId,
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        INSERT INTO client_club_cards (
          client_id, tariff_id, tariff_name, status, purchase_date,
          activation_date, expires_at, price, payment_status, payment_source,
          visit_limit_mode, visit_limit, freeze_allowed, freeze_min_days,
          freeze_max_days, validity_days, created_by, updated_by
        ) VALUES (
          CAST(@clientId AS uuid), CAST(@tariffId AS uuid), @tariffName,
          @status, @purchaseDate, @activationDate, @expiresAt, @price,
          @paymentStatus, @paymentSource, @visitLimitMode, @visitLimit,
          @freezeAllowed, @freezeMinDays, @freezeMaxDays, @validityDays,
          CAST(@actorId AS uuid), CAST(@actorId AS uuid)
        )
        RETURNING id
      '''),
      parameters: {
        'clientId': clientId,
        'tariffId': tariffId,
        'tariffName': tariff.name,
        'status': status,
        'purchaseDate': purchaseDate,
        'activationDate': activationDate,
        'expiresAt': expiresAt,
        'price': tariff.price,
        'paymentStatus': paymentStatus,
        'paymentSource': paymentSource,
        'visitLimitMode': tariff.visitLimitMode,
        'visitLimit': tariff.visitLimit,
        'freezeAllowed': tariff.freezeAllowed,
        'freezeMinDays': tariff.freezeMinDays,
        'freezeMaxDays': tariff.freezeMaxDays,
        'validityDays': tariff.validityDays,
        'actorId': actorId,
      },
    );
    final cardId = result.first[0].toString();
    for (var i = 0; i < tariff.services.length; i++) {
      final service = tariff.services[i];
      await conn.execute(
        Sql.named('''
          INSERT INTO client_club_card_services (
            card_id, service_id, usage_limit_mode, visit_limit, sort_order,
            created_by, updated_by
          ) VALUES (
            CAST(@cardId AS uuid), CAST(@serviceId AS uuid),
            @usageLimitMode, @visitLimit, @sortOrder,
            CAST(@actorId AS uuid), CAST(@actorId AS uuid)
          )
        '''),
        parameters: {
          'cardId': cardId,
          'serviceId': service.serviceId,
          'usageLimitMode': service.usageLimitMode,
          'visitLimit': service.visitLimit,
          'sortOrder': i,
          'actorId': actorId,
        },
      );
    }
    for (final window in tariff.schedules) {
      await conn.execute(
        Sql.named('''
          INSERT INTO client_club_card_schedules (
            card_id, weekday, time_from, time_to, is_active,
            created_by, updated_by
          ) VALUES (
            CAST(@cardId AS uuid), @weekday, CAST(@timeFrom AS time),
            CAST(@timeTo AS time), @isActive,
            CAST(@actorId AS uuid), CAST(@actorId AS uuid)
          )
        '''),
        parameters: {
          'cardId': cardId,
          'weekday': window.weekday,
          'timeFrom': window.timeFrom,
          'timeTo': window.timeTo,
          'isActive': window.isActive,
          'actorId': actorId,
        },
      );
    }
    return cardId;
  }

  @override
  Future<void> addOperation({
    required String cardId,
    required ClubCardOperationDraft draft,
    required String actorId,
    DateTime? occurredAt,
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    await conn.execute(
      Sql.named('''
        INSERT INTO client_club_card_operations (
          card_id, kind, service_id, quantity, days, amount, payment_source,
          reason, occurred_at, created_by
        ) VALUES (
          CAST(@cardId AS uuid), @kind, CAST(@serviceId AS uuid),
          @quantity, @days, @amount, @paymentSource, @reason,
          COALESCE(CAST(@occurredAt AS timestamptz), NOW()),
          CAST(@actorId AS uuid)
        )
      '''),
      parameters: {
        'cardId': cardId,
        'kind': draft.kind,
        'serviceId': draft.serviceId,
        'quantity': draft.quantity,
        'days': draft.days,
        'amount': draft.amount,
        'paymentSource': draft.paymentSource,
        'reason': draft.reason,
        'occurredAt': occurredAt,
        'actorId': actorId,
      },
    );
  }

  @override
  Future<void> activateCard({
    required String id,
    required DateTime activationDate,
    required DateTime expiresAt,
    required String actorId,
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    await conn.execute(
      Sql.named('''
        UPDATE client_club_cards
           SET status = 1,
               activation_date = @activationDate,
               expires_at = @expiresAt,
               status_before_block = NULL,
               qr_version = qr_version + 1,
               updated_at = NOW(),
               updated_by = CAST(@actorId AS uuid)
         WHERE id = CAST(@id AS uuid)
      '''),
      parameters: {
        'id': id,
        'activationDate': activationDate,
        'expiresAt': expiresAt,
        'actorId': actorId,
      },
    );
  }

  @override
  Future<void> insertFreeze({
    required String cardId,
    required DateTime startsAt,
    required DateTime endsAt,
    required int days,
    required String? reason,
    required String actorId,
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    await conn.execute(
      Sql.named('''
        INSERT INTO client_club_card_freezes (
          card_id, starts_at, ends_at, days, reason, created_by, updated_by
        ) VALUES (
          CAST(@cardId AS uuid), @startsAt, @endsAt, @days, @reason,
          CAST(@actorId AS uuid), CAST(@actorId AS uuid)
        )
      '''),
      parameters: {
        'cardId': cardId,
        'startsAt': startsAt,
        'endsAt': endsAt,
        'days': days,
        'reason': reason,
        'actorId': actorId,
      },
    );
  }

  @override
  Future<void> finishFreeze({
    required String cardId,
    required DateTime actualEndsAt,
    required String actorId,
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    await conn.execute(
      Sql.named('''
        UPDATE client_club_card_freezes
           SET status = 2, actual_ends_at = @actualEndsAt,
               updated_at = NOW(), updated_by = CAST(@actorId AS uuid)
         WHERE card_id = CAST(@cardId AS uuid) AND status = 1
      '''),
      parameters: {
        'cardId': cardId,
        'actualEndsAt': actualEndsAt,
        'actorId': actorId,
      },
    );
  }

  @override
  Future<void> setExpiresAndStatus({
    required String id,
    required DateTime expiresAt,
    required int status,
    required String actorId,
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    await conn.execute(
      Sql.named('''
        UPDATE client_club_cards
           SET expires_at = @expiresAt,
               status = @status,
               status_before_block = NULL,
               qr_version = qr_version + 1,
               updated_at = NOW(),
               updated_by = CAST(@actorId AS uuid)
         WHERE id = CAST(@id AS uuid)
      '''),
      parameters: {
        'id': id,
        'expiresAt': expiresAt,
        'status': status,
        'actorId': actorId,
      },
    );
  }

  @override
  Future<void> setCardStatus({
    required String id,
    required int status,
    required String actorId,
    int? statusBeforeBlock,
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    await conn.execute(
      Sql.named('''
        UPDATE client_club_cards
           SET status = @status,
               status_before_block = @statusBeforeBlock,
               qr_version = qr_version + 1,
               updated_at = NOW(),
               updated_by = CAST(@actorId AS uuid)
         WHERE id = CAST(@id AS uuid)
      '''),
      parameters: {
        'id': id,
        'status': status,
        'statusBeforeBlock': statusBeforeBlock,
        'actorId': actorId,
      },
    );
  }

  @override
  Future<void> blockCard({
    required String id,
    required int previousStatus,
    required String reason,
    required String actorId,
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    await conn.execute(
      Sql.named('''
        UPDATE client_club_cards
           SET status = 5,
               status_before_block = @previousStatus,
               blocked_reason = @reason,
               blocked_at = NOW(),
               qr_version = qr_version + 1,
               updated_at = NOW(),
               updated_by = CAST(@actorId AS uuid)
         WHERE id = CAST(@id AS uuid)
      '''),
      parameters: {
        'id': id,
        'previousStatus': previousStatus,
        'reason': reason,
        'actorId': actorId,
      },
    );
  }

  @override
  Future<void> unblockCard({
    required String id,
    required int status,
    required String actorId,
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    await conn.execute(
      Sql.named('''
        UPDATE client_club_cards
           SET status = @status,
               status_before_block = NULL,
               blocked_reason = NULL,
               blocked_at = NULL,
               qr_version = qr_version + 1,
               updated_at = NOW(),
               updated_by = CAST(@actorId AS uuid)
         WHERE id = CAST(@id AS uuid)
      '''),
      parameters: {'id': id, 'status': status, 'actorId': actorId},
    );
  }

  @override
  Future<void> closeCard({
    required String id,
    required String reason,
    required String actorId,
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    await conn.execute(
      Sql.named('''
        UPDATE client_club_cards
           SET status = 6,
               status_before_block = NULL,
               closed_reason = @reason,
               closed_at = NOW(),
               qr_version = qr_version + 1,
               updated_at = NOW(),
               updated_by = CAST(@actorId AS uuid)
         WHERE id = CAST(@id AS uuid)
      '''),
      parameters: {'id': id, 'reason': reason, 'actorId': actorId},
    );
  }

  @override
  Future<void> updatePayment({
    required String id,
    required int paymentStatus,
    required int? paymentSource,
    required String actorId,
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    await conn.execute(
      Sql.named('''
        UPDATE client_club_cards
           SET payment_status = @paymentStatus,
               payment_source = @paymentSource,
               qr_version = qr_version + 1,
               updated_at = NOW(),
               updated_by = CAST(@actorId AS uuid)
         WHERE id = CAST(@id AS uuid)
      '''),
      parameters: {
        'id': id,
        'paymentStatus': paymentStatus,
        'paymentSource': paymentSource,
        'actorId': actorId,
      },
    );
  }

  @override
  Future<void> archiveCard({
    required String id,
    required String reason,
    required String actorId,
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    await conn.execute(
      Sql.named('''
        UPDATE client_club_cards
           SET archived_at = NOW(),
               archived_by = CAST(@actorId AS uuid),
               archived_reason = @reason,
               qr_version = qr_version + 1,
               updated_at = NOW(),
               updated_by = CAST(@actorId AS uuid)
         WHERE id = CAST(@id AS uuid)
      '''),
      parameters: {'id': id, 'reason': reason, 'actorId': actorId},
    );
  }

  @override
  Future<void> unarchiveCard({
    required String id,
    required String actorId,
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    await conn.execute(
      Sql.named('''
        UPDATE client_club_cards
           SET archived_at = NULL,
               archived_by = NULL,
               archived_reason = NULL,
               qr_version = qr_version + 1,
               updated_at = NOW(),
               updated_by = CAST(@actorId AS uuid)
         WHERE id = CAST(@id AS uuid)
      '''),
      parameters: {'id': id, 'actorId': actorId},
    );
  }

  static ClubCardAccessWindow _windowFromRow(Map<String, dynamic> row) {
    return ClubCardAccessWindow(
      id: row['id']?.toString(),
      weekday: _int(row['weekday']),
      timeFrom: _timeText(row['time_from']),
      timeTo: _timeText(row['time_to']),
      isActive: row['is_active'] as bool? ?? true,
    );
  }

  static String _timeText(Object? value) {
    if (value is Time) {
      return '${value.hour.toString().padLeft(2, '0')}:'
          '${value.minute.toString().padLeft(2, '0')}';
    }
    final text = value?.toString() ?? '';
    return text.length >= 5 ? text.substring(0, 5) : text;
  }

  static int _int(Object? value) => (value as num?)?.toInt() ?? 0;
  static int? _nullableInt(Object? value) => (value as num?)?.toInt();
  static double _double(Object? value) =>
      double.tryParse(value?.toString() ?? '') ?? 0;
}
