import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/audit/audit_service.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/logging/app_logger.dart';
import 'package:fitman_backend/modules/club_cards/club_card_inputs.dart';
import 'package:fitman_backend/modules/club_cards/club_card_policy.dart';
import 'package:fitman_backend/modules/club_cards/repositories/club_card_repository.dart';
import 'package:fitman_backend/modules/club_cards/services/club_card_access_service.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:postgres/postgres.dart';

/// Выпущенные клубные карты: продажа, активация, заморозка, продление,
/// блокировка, закрытие, архив, оплата, списания и возвраты.
class ClientClubCardService {
  ClientClubCardService(
    this._repository,
    this._accessService,
    this._database, {
    AuditService auditService = const AuditService(),
    DateTime Function()? clock,
  }) : _auditService = auditService,
       _clock = clock ?? DateTime.now;

  final ClubCardRepository _repository;
  final ClubCardAccessService _accessService;
  final Database _database;
  final AuditService _auditService;
  final DateTime Function() _clock;

  Future<List<ClientClubCard>> getAll({
    String? clientId,
    int? status,
    bool archived = false,
    String? search,
  }) {
    return _database.runTx((session) async {
      await _repository.settleDue(session);
      final rows = await _repository.listCardRows(
        clientId: clientId,
        status: status,
        archived: archived,
        search: search,
        session: session,
      );
      final result = <ClientClubCard>[];
      for (final row in rows) {
        final schedules = await _repository.getCardSchedules(
          row.id,
          session: session,
        );
        final access = await _accessService.evaluate(
          row,
          schedules,
          session: session,
        );
        final model = await _repository.cardModelFromRow(
          row,
          withDetails: true,
          session: session,
        );
        if (model != null) {
          result.add(
            model.copyWith(
              accessAllowed: access.allowed,
              accessReason: access.reason,
            ),
          );
        }
      }
      return result;
    });
  }

  Future<ClientClubCard?> getById(String id) {
    return _database.runTx((session) async {
      await _repository.settleDue(session);
      final row = await _repository.getCardRow(id, session: session);
      if (row == null) return null;
      return _modelWithAccess(row, session: session);
    });
  }

  /// Выпуск карты. По умолчанию карта продана и ждёт активации.
  Future<ClientClubCard> issue(
    ClubCardIssueInput input, {
    required AuditContext audit,
  }) {
    if (!ClubCardPolicy.isUuid(input.clientId)) {
      throw const ValidationException('Укажите корректного клиента');
    }
    if (!ClubCardPolicy.isUuid(input.tariffId)) {
      throw const ValidationException('Укажите корректный вид клубной карты');
    }

    return _database.runTx((session) async {
      final tariff = await _repository.getTariff(
        input.tariffId,
        session: session,
        forUpdate: true,
      );
      if (tariff == null) {
        throw const NotFoundException('Вид клубной карты не найден');
      }
      if (!tariff.isActive || tariff.archivedAt != null) {
        throw const ConflictException(
          'Вид клубной карты снят с продажи или находится в архиве',
        );
      }
      if (!await _repository.isActiveClient(input.clientId, session: session)) {
        throw const NotFoundException(
          'Клиент не найден, находится в архиве или не является клиентом',
        );
      }

      final now = _clock().toUtc();
      var paymentSource = input.paymentSource;
      var paymentStatus = ServicePaymentStatus.notRequired;
      if (tariff.price > 0) {
        if (paymentSource != null) {
          ClubCardPolicy.validatePaymentSource(paymentSource);
          paymentStatus = ServicePaymentStatus.paid;
        } else {
          paymentSource = null;
          paymentStatus = ServicePaymentStatus.debt;
        }
      } else {
        paymentSource = null;
      }

      final activate = input.activate;
      final status = activate ? ClubCardStatus.active : ClubCardStatus.sold;
      final activationDate = activate ? now : null;
      final expiresAt = activate
          ? ClubCardRules.expiresAfterActivation(now, tariff.validityDays)
          : null;

      final cardId = await _repository.insertCard(
        clientId: input.clientId,
        tariffId: input.tariffId,
        tariff: tariff,
        status: status,
        purchaseDate: now,
        activationDate: activationDate,
        expiresAt: expiresAt,
        paymentStatus: paymentStatus,
        paymentSource: paymentSource,
        actorId: audit.actorId ?? '',
        session: session,
      );
      await _repository.addOperation(
        cardId: cardId,
        draft: ClubCardOperationDraft(
          kind: ClubCardOperationKind.sale,
          amount: tariff.price,
          paymentSource: paymentSource,
          reason: 'Продажа клубной карты',
        ),
        actorId: audit.actorId ?? '',
        occurredAt: now,
        session: session,
      );
      if (paymentStatus == ServicePaymentStatus.paid && paymentSource != null) {
        await _repository.addOperation(
          cardId: cardId,
          draft: ClubCardOperationDraft(
            kind: ClubCardOperationKind.payment,
            amount: tariff.price,
            paymentSource: paymentSource,
            reason: input.documentNumber ?? 'Оплата при продаже',
          ),
          actorId: audit.actorId ?? '',
          occurredAt: now,
          session: session,
        );
        await _recordFactPayment(
          session: session,
          clientId: input.clientId,
          amount: tariff.price,
          paymentSource: paymentSource,
          documentNumber: input.documentNumber,
          purpose: 'Оплата клубной карты «${tariff.name}»',
          actorId: audit.actorId,
          occurredAt: now,
        );
      }
      if (activate) {
        await _repository.addOperation(
          cardId: cardId,
          draft: const ClubCardOperationDraft(
            kind: ClubCardOperationKind.activation,
            reason: 'Активация при продаже',
          ),
          actorId: audit.actorId ?? '',
          occurredAt: now,
          session: session,
        );
      }

      final created = await _requireCard(cardId, session: session);
      await _auditService.record(
        session: session,
        tableName: 'client_club_cards',
        rowPk: cardId,
        action: 'INSERT',
        context: audit,
        newValues: _auditValues(created),
      );
      appLog.info(
        'Клубная карта выпущена',
        fields: {
          'entity': 'client_club_cards',
          'entity_id': cardId,
          'client_id': input.clientId,
          'tariff_id': input.tariffId,
          'actor_id': audit.actorId,
          'request_id': audit.requestId,
        },
      );
      return _withAccess(created, session: session);
    });
  }

  Future<ClientClubCard> activate(String id, {required AuditContext audit}) {
    return _database.runTx((session) async {
      await _repository.settleDue(session);
      final row = await _lockCard(id, session);
      final old = await _requireCard(id, session: session);
      _ensureNotArchived(row);
      if (row.status != ClubCardStatus.sold) {
        throw const ConflictException(
          'Активировать можно только проданную карту',
        );
      }
      final now = _clock().toUtc();
      final expiresAt = ClubCardRules.expiresAfterActivation(
        now,
        row.validityDays,
      );
      await _repository.activateCard(
        id: id,
        activationDate: now,
        expiresAt: expiresAt,
        actorId: audit.actorId ?? '',
        session: session,
      );
      await _repository.addOperation(
        cardId: id,
        draft: const ClubCardOperationDraft(
          kind: ClubCardOperationKind.activation,
          reason: 'Активация клубной карты',
        ),
        actorId: audit.actorId ?? '',
        occurredAt: now,
        session: session,
      );
      return _finish(id, old, session: session, audit: audit, action: 'UPDATE');
    });
  }

  Future<ClientClubCard> freeze(
    String id, {
    required int days,
    String? reason,
    required AuditContext audit,
  }) {
    return _database.runTx((session) async {
      await _repository.settleDue(session);
      final row = await _lockCard(id, session);
      final old = await _requireCard(id, session: session);
      _ensureNotArchived(row);
      if (row.status != ClubCardStatus.active) {
        throw const ConflictException('Заморозить можно только активную карту');
      }
      ClubCardPolicy.validateFreeze(
        allowed: row.freezeAllowed,
        minDays: row.freezeMinDays,
        maxDays: row.freezeMaxDays,
        days: days,
      );
      if (await _repository.getActiveFreeze(id, session: session) != null) {
        throw const ConflictException('У карты уже есть активная заморозка');
      }
      final now = _clock().toUtc();
      final endsAt = now.add(Duration(days: days));
      final normalizedReason = _optionalReason(reason);
      await _repository.insertFreeze(
        cardId: id,
        startsAt: now,
        endsAt: endsAt,
        days: days,
        reason: normalizedReason,
        actorId: audit.actorId ?? '',
        session: session,
      );
      await _repository.setCardStatus(
        id: id,
        status: ClubCardStatus.frozen,
        actorId: audit.actorId ?? '',
        session: session,
      );
      await _repository.addOperation(
        cardId: id,
        draft: ClubCardOperationDraft(
          kind: ClubCardOperationKind.freeze,
          days: days,
          reason: normalizedReason,
        ),
        actorId: audit.actorId ?? '',
        occurredAt: now,
        session: session,
      );
      return _finish(id, old, session: session, audit: audit, action: 'UPDATE');
    });
  }

  Future<ClientClubCard> unfreeze(
    String id, {
    String? reason,
    required AuditContext audit,
  }) {
    return _database.runTx((session) async {
      await _repository.settleDue(session);
      final row = await _lockCard(id, session);
      final old = await _requireCard(id, session: session);
      _ensureNotArchived(row);
      if (row.status != ClubCardStatus.frozen) {
        throw const ConflictException('Карта не находится в заморозке');
      }
      final freeze = await _repository.getActiveFreeze(id, session: session);
      if (freeze == null) {
        throw const ConflictException('Активная заморозка не найдена');
      }
      final now = _clock().toUtc();
      final actualEnd = now.isBefore(freeze.endsAt) ? now : freeze.endsAt;
      final actualDays = ClubCardRules.actualFreezeDays(
        startsAt: freeze.startsAt,
        endsAt: actualEnd,
      );
      final newExpiry = ClubCardRules.extendExpiry(
        currentExpiry: row.expiresAt,
        now: now,
        days: actualDays,
      );
      final normalizedReason = _optionalReason(reason);
      await _repository.finishFreeze(
        cardId: id,
        actualEndsAt: actualEnd,
        actorId: audit.actorId ?? '',
        session: session,
      );
      await _repository.setExpiresAndStatus(
        id: id,
        expiresAt: newExpiry,
        status: ClubCardStatus.active,
        actorId: audit.actorId ?? '',
        session: session,
      );
      await _repository.addOperation(
        cardId: id,
        draft: ClubCardOperationDraft(
          kind: ClubCardOperationKind.unfreeze,
          days: actualDays > 0 ? actualDays : null,
          reason: normalizedReason,
        ),
        actorId: audit.actorId ?? '',
        occurredAt: now,
        session: session,
      );
      return _finish(id, old, session: session, audit: audit, action: 'UPDATE');
    });
  }

  Future<ClientClubCard> extend(
    String id, {
    required int days,
    String? reason,
    required AuditContext audit,
  }) {
    if (days < 1 || days > ClubCardPolicy.maxValidityDays) {
      throw const ValidationException(
        'Срок продления — от 1 до ${ClubCardPolicy.maxValidityDays} дней',
      );
    }
    return _database.runTx((session) async {
      await _repository.settleDue(session);
      final row = await _lockCard(id, session);
      final old = await _requireCard(id, session: session);
      _ensureNotArchived(row);
      if (!const {
        ClubCardStatus.active,
        ClubCardStatus.frozen,
        ClubCardStatus.expired,
      }.contains(row.status)) {
        throw const ConflictException(
          'Продлить можно активную, замороженную или истёкшую карту',
        );
      }
      final now = _clock().toUtc();
      final newExpiry = ClubCardRules.extendExpiry(
        currentExpiry: row.expiresAt,
        now: now,
        days: days,
      );
      final newStatus = row.status == ClubCardStatus.expired
          ? ClubCardStatus.active
          : row.status;
      await _repository.setExpiresAndStatus(
        id: id,
        expiresAt: newExpiry,
        status: newStatus,
        actorId: audit.actorId ?? '',
        session: session,
      );
      await _repository.addOperation(
        cardId: id,
        draft: ClubCardOperationDraft(
          kind: ClubCardOperationKind.extension,
          days: days,
          reason: _optionalReason(reason),
        ),
        actorId: audit.actorId ?? '',
        occurredAt: now,
        session: session,
      );
      return _finish(id, old, session: session, audit: audit, action: 'UPDATE');
    });
  }

  Future<ClientClubCard> block(
    String id, {
    required String reason,
    required AuditContext audit,
  }) {
    final normalizedReason = ClubCardPolicy.requireReason(
      reason,
      'причину блокировки',
    );
    return _database.runTx((session) async {
      await _repository.settleDue(session);
      final row = await _lockCard(id, session);
      final old = await _requireCard(id, session: session);
      _ensureNotArchived(row);
      if (row.status == ClubCardStatus.blocked) {
        throw const ConflictException('Карта уже заблокирована');
      }
      if (row.status == ClubCardStatus.closed) {
        throw const ConflictException('Закрытую карту нельзя заблокировать');
      }
      if (row.status == ClubCardStatus.sold) {
        throw const ConflictException('Сначала активируйте карту');
      }
      await _repository.blockCard(
        id: id,
        previousStatus: row.status,
        reason: normalizedReason,
        actorId: audit.actorId ?? '',
        session: session,
      );
      await _repository.addOperation(
        cardId: id,
        draft: ClubCardOperationDraft(
          kind: ClubCardOperationKind.block,
          reason: normalizedReason,
        ),
        actorId: audit.actorId ?? '',
        occurredAt: _clock().toUtc(),
        session: session,
      );
      return _finish(id, old, session: session, audit: audit, action: 'UPDATE');
    });
  }

  Future<ClientClubCard> unblock(
    String id, {
    String? reason,
    required AuditContext audit,
  }) {
    return _database.runTx((session) async {
      await _repository.settleDue(session);
      final row = await _lockCard(id, session);
      final old = await _requireCard(id, session: session);
      _ensureNotArchived(row);
      if (row.status != ClubCardStatus.blocked) {
        throw const ConflictException('Карта не заблокирована');
      }
      final now = _clock().toUtc();
      var newStatus = row.statusBeforeBlock ?? ClubCardStatus.active;
      var newExpiry = row.expiresAt;
      if (newStatus == ClubCardStatus.frozen) {
        final freeze = await _repository.getActiveFreeze(id, session: session);
        if (freeze == null) {
          newStatus = ClubCardStatus.active;
        } else if (!freeze.endsAt.isAfter(now)) {
          final freezeDays = freeze.days;
          newExpiry = ClubCardRules.extendExpiry(
            currentExpiry: newExpiry,
            now: now,
            days: freezeDays,
          );
          await _repository.finishFreeze(
            cardId: id,
            actualEndsAt: freeze.endsAt,
            actorId: audit.actorId ?? '',
            session: session,
          );
          await _repository.setExpiresAndStatus(
            id: id,
            expiresAt: newExpiry,
            status: ClubCardStatus.active,
            actorId: audit.actorId ?? '',
            session: session,
          );
          newStatus = newExpiry.isBefore(now)
              ? ClubCardStatus.expired
              : ClubCardStatus.active;
        }
      }
      if (newStatus == ClubCardStatus.active &&
          newExpiry != null &&
          newExpiry.isBefore(now)) {
        newStatus = ClubCardStatus.expired;
      }
      await _repository.unblockCard(
        id: id,
        status: newStatus,
        actorId: audit.actorId ?? '',
        session: session,
      );
      await _repository.addOperation(
        cardId: id,
        draft: ClubCardOperationDraft(
          kind: ClubCardOperationKind.unblock,
          reason: _optionalReason(reason),
        ),
        actorId: audit.actorId ?? '',
        occurredAt: now,
        session: session,
      );
      return _finish(id, old, session: session, audit: audit, action: 'UPDATE');
    });
  }

  Future<ClientClubCard> close(
    String id, {
    required String reason,
    required AuditContext audit,
  }) {
    final normalizedReason = ClubCardPolicy.requireReason(
      reason,
      'причину закрытия',
    );
    return _database.runTx((session) async {
      await _repository.settleDue(session);
      final row = await _lockCard(id, session);
      final old = await _requireCard(id, session: session);
      _ensureNotArchived(row);
      if (row.status == ClubCardStatus.closed) {
        throw const ConflictException('Карта уже закрыта');
      }
      await _repository.finishFreeze(
        cardId: id,
        actualEndsAt: _clock().toUtc(),
        actorId: audit.actorId ?? '',
        session: session,
      );
      await _repository.closeCard(
        id: id,
        reason: normalizedReason,
        actorId: audit.actorId ?? '',
        session: session,
      );
      await _repository.addOperation(
        cardId: id,
        draft: ClubCardOperationDraft(
          kind: ClubCardOperationKind.close,
          reason: normalizedReason,
        ),
        actorId: audit.actorId ?? '',
        occurredAt: _clock().toUtc(),
        session: session,
      );
      return _finish(id, old, session: session, audit: audit, action: 'UPDATE');
    });
  }

  Future<ClientClubCard> registerPayment(
    String id, {
    required int paymentSource,
    String? documentNumber,
    required AuditContext audit,
  }) {
    ClubCardPolicy.validatePaymentSource(paymentSource);
    return _database.runTx((session) async {
      await _repository.settleDue(session);
      final row = await _lockCard(id, session);
      final old = await _requireCard(id, session: session);
      _ensureNotArchived(row);
      if (row.status == ClubCardStatus.closed) {
        throw const ConflictException('Нельзя оплатить закрытую карту');
      }
      if (row.price <= 0) {
        throw const ValidationException('Оплата не требуется');
      }
      if (row.paymentStatus == ServicePaymentStatus.paid) {
        throw const ConflictException('Карта уже оплачена');
      }
      if (row.paymentStatus != ServicePaymentStatus.debt) {
        throw const ConflictException('По карте не зафиксирован долг');
      }
      final now = _clock().toUtc();
      await _repository.updatePayment(
        id: id,
        paymentStatus: ServicePaymentStatus.paid,
        paymentSource: paymentSource,
        actorId: audit.actorId ?? '',
        session: session,
      );
      await _repository.addOperation(
        cardId: id,
        draft: ClubCardOperationDraft(
          kind: ClubCardOperationKind.payment,
          amount: row.price,
          paymentSource: paymentSource,
          reason: documentNumber?.trim().isNotEmpty == true
              ? documentNumber!.trim()
              : 'Оплата клубной карты',
        ),
        actorId: audit.actorId ?? '',
        occurredAt: now,
        session: session,
      );
      await _recordFactPayment(
        session: session,
        clientId: row.clientId,
        amount: row.price,
        paymentSource: paymentSource,
        documentNumber: documentNumber,
        purpose: 'Оплата клубной карты',
        actorId: audit.actorId,
        occurredAt: now,
      );
      return _finish(id, old, session: session, audit: audit, action: 'UPDATE');
    });
  }

  Future<ClientClubCard> consume(
    String id, {
    required String serviceId,
    required int quantity,
    String? reason,
    required AuditContext audit,
  }) {
    final normalizedQuantity = ClubCardPolicy.validateQuantity(quantity);
    return _database.runTx((session) async {
      await _repository.settleDue(session);
      final row = await _lockCard(id, session);
      final old = await _requireCard(id, session: session);
      _ensureNotArchived(row);
      if (row.status != ClubCardStatus.active) {
        throw const ConflictException(
          'Списание доступно только по активной карте',
        );
      }
      final access = await _accessService.evaluate(
        row,
        old.schedules,
        session: session,
      );
      if (!access.allowed) {
        throw ConflictException('Списание сейчас недоступно: ${access.reason}');
      }
      if (!ClubCardPolicy.isUuid(serviceId)) {
        throw const ValidationException('Укажите корректную услугу');
      }
      final service = _findService(old.services, serviceId);
      if (service == null) {
        throw const ValidationException('Услуга не включена в эту карту');
      }
      final totalUsed = await _repository.getNetConsumed(
        cardId: id,
        session: session,
      );
      if (row.visitLimitMode == ClubCardLimitMode.total) {
        final overallRemaining = (row.visitLimit ?? 0) - totalUsed;
        if (overallRemaining < normalizedQuantity) {
          throw const ConflictException('Недостаточно посещений по карте');
        }
      }
      final serviceRemaining = service.remainingVisits;
      if (serviceRemaining != null && serviceRemaining < normalizedQuantity) {
        throw ValidationException(
          'Недостаточно посещений по услуге «${service.serviceName}»',
        );
      }

      await _repository.addOperation(
        cardId: id,
        draft: ClubCardOperationDraft(
          kind: ClubCardOperationKind.consume,
          serviceId: serviceId,
          quantity: normalizedQuantity,
          reason: _optionalReason(reason),
        ),
        actorId: audit.actorId ?? '',
        occurredAt: _clock().toUtc(),
        session: session,
      );
      final servicesAfter = await _repository.getCardServices(
        id,
        session: session,
      );
      final totalAfter = await _repository.getNetConsumed(
        cardId: id,
        session: session,
      );
      if (!_hasAvailableVisit(
        old.copyWith(services: servicesAfter),
        totalAfter,
      )) {
        await _repository.setCardStatus(
          id: id,
          status: ClubCardStatus.exhausted,
          actorId: audit.actorId ?? '',
          session: session,
        );
      }
      return _finish(id, old, session: session, audit: audit, action: 'UPDATE');
    });
  }

  Future<ClientClubCard> restore(
    String id, {
    required String serviceId,
    required int quantity,
    String? reason,
    required AuditContext audit,
  }) {
    final normalizedQuantity = ClubCardPolicy.validateQuantity(quantity);
    return _database.runTx((session) async {
      await _repository.settleDue(session);
      final row = await _lockCard(id, session);
      final old = await _requireCard(id, session: session);
      _ensureNotArchived(row);
      if (!const {
        ClubCardStatus.active,
        ClubCardStatus.frozen,
        ClubCardStatus.exhausted,
      }.contains(row.status)) {
        throw const ConflictException(
          'Возврат доступен по действующей, замороженной или исчерпанной карте',
        );
      }
      if (!ClubCardPolicy.isUuid(serviceId)) {
        throw const ValidationException('Укажите корректную услугу');
      }
      final service = _findService(old.services, serviceId);
      if (service == null) {
        throw const ValidationException('Услуга не включена в эту карту');
      }
      final netUsed = await _repository.getNetConsumed(
        cardId: id,
        serviceId: serviceId,
        session: session,
      );
      if (normalizedQuantity > netUsed) {
        throw const ValidationException(
          'Нельзя вернуть больше посещений, чем списано по услуге',
        );
      }
      await _repository.addOperation(
        cardId: id,
        draft: ClubCardOperationDraft(
          kind: ClubCardOperationKind.restore,
          serviceId: serviceId,
          quantity: normalizedQuantity,
          reason: _optionalReason(reason),
        ),
        actorId: audit.actorId ?? '',
        occurredAt: _clock().toUtc(),
        session: session,
      );
      if (row.status == ClubCardStatus.exhausted) {
        final servicesAfter = await _repository.getCardServices(
          id,
          session: session,
        );
        final totalAfter = await _repository.getNetConsumed(
          cardId: id,
          session: session,
        );
        final hasAvailable = _hasAvailableVisit(
          old.copyWith(services: servicesAfter),
          totalAfter,
        );
        if (hasAvailable) {
          await _repository.setCardStatus(
            id: id,
            status: ClubCardStatus.active,
            actorId: audit.actorId ?? '',
            session: session,
          );
        }
      }
      return _finish(id, old, session: session, audit: audit, action: 'UPDATE');
    });
  }

  Future<ClientClubCard> archive(
    String id, {
    required String reason,
    required AuditContext audit,
  }) {
    final normalizedReason = ClubCardPolicy.requireReason(
      reason,
      'причину архивации',
    );
    return _database.runTx((session) async {
      await _repository.settleDue(session);
      final row = await _lockCard(id, session);
      final old = await _requireCard(id, session: session);
      if (row.archivedAt != null) {
        throw const ConflictException('Карта уже в архиве');
      }
      if (const {
        ClubCardStatus.sold,
        ClubCardStatus.active,
        ClubCardStatus.frozen,
        ClubCardStatus.blocked,
      }.contains(row.status)) {
        throw const ConflictException(
          'Архивировать можно только завершённые карты: истёкшие, '
          'исчерпанные или закрытые',
        );
      }
      await _repository.archiveCard(
        id: id,
        reason: normalizedReason,
        actorId: audit.actorId ?? '',
        session: session,
      );
      await _repository.addOperation(
        cardId: id,
        draft: ClubCardOperationDraft(
          kind: ClubCardOperationKind.archive,
          reason: normalizedReason,
        ),
        actorId: audit.actorId ?? '',
        occurredAt: _clock().toUtc(),
        session: session,
      );
      return _finish(
        id,
        old,
        session: session,
        audit: audit,
        action: 'ARCHIVE',
        reason: normalizedReason,
      );
    });
  }

  Future<ClientClubCard> unarchive(String id, {required AuditContext audit}) {
    return _database.runTx((session) async {
      await _repository.settleDue(session);
      final row = await _lockCard(id, session);
      final old = await _requireCard(id, session: session);
      if (row.archivedAt == null) {
        throw const ConflictException('Карта не находится в архиве');
      }
      await _repository.unarchiveCard(
        id: id,
        actorId: audit.actorId ?? '',
        session: session,
      );
      await _repository.addOperation(
        cardId: id,
        draft: const ClubCardOperationDraft(
          kind: ClubCardOperationKind.unarchive,
          reason: 'Восстановление из архива',
        ),
        actorId: audit.actorId ?? '',
        occurredAt: _clock().toUtc(),
        session: session,
      );
      return _finish(
        id,
        old,
        session: session,
        audit: audit,
        action: 'RESTORE',
      );
    });
  }

  Future<ClubCardRow> _lockCard(String id, Session session) async {
    if (!ClubCardPolicy.isUuid(id)) {
      throw const NotFoundException('Клубная карта не найдена');
    }
    final row = await _repository.getCardRow(
      id,
      session: session,
      forUpdate: true,
    );
    if (row == null) {
      throw const NotFoundException('Клубная карта не найдена');
    }
    return row;
  }

  /// Фиксирует факт оплаты клубной карты в общем журнале `payments`.
  ///
  /// Раньше продажа карты писала только операцию карты, поэтому платёж
  /// не попадал в интеграцию с 1С. Для источника `external1c` и `account`
  /// запись не создаётся: деньги приняты вне кассы ФитСинтез, повторная
  /// проводка в 1С не нужна.
  Future<void> _recordFactPayment({
    required Session session,
    required String clientId,
    required double amount,
    required int paymentSource,
    String? documentNumber,
    required String purpose,
    required String? actorId,
    required DateTime occurredAt,
  }) async {
    if (amount <= 0) return;
    final (method, sourceSystem) = switch (paymentSource) {
      ServicePaymentSource.cash => (1, 1),
      ServicePaymentSource.terminal => (2, 2),
      ServicePaymentSource.sbp => (3, 3),
      ServicePaymentSource.transfer => (4, 5),
      _ => (0, 0),
    };
    if (method == 0) return;
    final trimmedDocument = documentNumber?.trim();
    await session.execute(
      Sql.named('''
        INSERT INTO payments (
          client_id, amount, currency, method, source_system, document_number,
          status, purpose, registered_by, created_by, created_at
        ) VALUES (
          CAST(@clientId AS uuid), @amount, 'RUB', @method, @sourceSystem,
          @documentNumber, 1, @purpose, CAST(@actorId AS uuid),
          CAST(@actorId AS uuid), @occurredAt
        )
      '''),
      parameters: {
        'clientId': clientId,
        'amount': amount,
        'method': method,
        'sourceSystem': sourceSystem,
        'documentNumber': trimmedDocument == null || trimmedDocument.isEmpty
            ? null
            : trimmedDocument,
        'purpose': purpose,
        'actorId': actorId,
        'occurredAt': occurredAt,
      },
    );
  }

  Future<ClientClubCard> _requireCard(
    String id, {
    required Session session,
  }) async {
    final card = await _repository.getCardById(id, session: session);
    if (card == null) {
      throw const NotFoundException('Клубная карта не найдена');
    }
    return card;
  }

  Future<ClientClubCard> _finish(
    String id,
    ClientClubCard old, {
    required Session session,
    required AuditContext audit,
    required String action,
    String? reason,
  }) async {
    final updated = await _requireCard(id, session: session);
    await _auditService.record(
      session: session,
      tableName: 'client_club_cards',
      rowPk: id,
      action: action,
      context: audit,
      oldValues: _auditValues(old),
      newValues: _auditValues(updated),
      reason: reason,
    );
    appLog.info(
      'Клубная карта изменена',
      fields: {
        'entity': 'client_club_cards',
        'entity_id': id,
        'action': action,
        'actor_id': audit.actorId,
        'request_id': audit.requestId,
      },
    );
    return _withAccess(updated, session: session);
  }

  Future<ClientClubCard> _withAccess(
    ClientClubCard card, {
    Session? session,
  }) async {
    final row = await _repository.getCardRow(card.id, session: session);
    if (row == null) return card;
    final access = await _accessService.evaluate(
      row,
      card.schedules,
      session: session,
    );
    return card.copyWith(
      accessAllowed: access.allowed,
      accessReason: access.reason,
    );
  }

  Future<ClientClubCard> _modelWithAccess(
    ClubCardRow row, {
    Session? session,
  }) async {
    final schedules = await _repository.getCardSchedules(
      row.id,
      session: session,
    );
    final access = await _accessService.evaluate(
      row,
      schedules,
      session: session,
    );
    final card = await _repository.cardModelFromRow(
      row,
      withDetails: true,
      session: session,
    );
    if (card == null) {
      throw const NotFoundException('Клубная карта не найдена');
    }
    return card.copyWith(
      accessAllowed: access.allowed,
      accessReason: access.reason,
    );
  }

  bool _hasAvailableVisit(ClientClubCard card, int totalConsumed) {
    if (card.visitLimitMode == ClubCardLimitMode.unlimited) return true;
    if (card.visitLimitMode == ClubCardLimitMode.total) {
      final overallRemaining = (card.visitLimit ?? 0) - totalConsumed;
      if (overallRemaining <= 0) return false;
    }
    for (final service in card.services) {
      if (service.visitLimit == null || (service.remainingVisits ?? 0) > 0) {
        return true;
      }
    }
    return false;
  }

  ClientClubCardServiceBalance? _findService(
    List<ClientClubCardServiceBalance> services,
    String serviceId,
  ) {
    for (final service in services) {
      if (service.serviceId == serviceId) return service;
    }
    return null;
  }

  void _ensureNotArchived(ClubCardRow row) {
    if (row.archivedAt != null) {
      throw const ConflictException('Карта находится в архиве');
    }
  }

  String? _optionalReason(String? value) {
    final normalized = value?.trim();
    return normalized == null || normalized.isEmpty ? null : normalized;
  }

  Map<String, Object?> _auditValues(ClientClubCard card) {
    final values = Map<String, Object?>.from(card.toJson());
    values.remove('operations');
    return values;
  }
}
