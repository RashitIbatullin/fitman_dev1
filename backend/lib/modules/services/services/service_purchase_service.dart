import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/audit/audit_service.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/logging/app_logger.dart';
import 'package:fitman_backend/modules/services/repositories/service_purchase_repository.dart';
import 'package:fitman_backend/modules/services/repositories/service_repository.dart';
import 'package:fitman_backend/modules/services/services/quota_period_calculator.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:postgres/postgres.dart';

/// Оформление услуги, остатки и история покупок.
///
/// ФитСинтез не принимает деньги: покупка фиксирует факт оплаты
/// (`payment_source`, `payment_status`), проводок по счёту нет.
class ServicePurchaseService {
  ServicePurchaseService(
    this._purchaseRepository,
    this._serviceRepository,
    this._database,
  );

  final ServicePurchaseRepository _purchaseRepository;
  final ServiceRepository _serviceRepository;
  final Database _database;
  final AuditService _auditService = const AuditService();

  /// Оформляет услугу клиенту: покупка, участник, первый период квоты и аудит
  /// в одной транзакции.
  Future<ServicePurchase> create({
    required String clientId,
    required String serviceId,
    int? paymentSource,
    int? paymentStatus,
    double? discount,
    double? discountPercent,
    required AuditContext audit,
  }) {
    return _database.runTx((session) async {
      final client = await _purchaseRepository.getClientRow(
        clientId,
        session: session,
      );
      if (client == null) {
        throw const NotFoundException('Клиент не найден');
      }
      if (client['archived_at'] != null) {
        throw const ConflictException('Клиент находится в архиве');
      }

      final service = await _serviceRepository.getById(
        serviceId,
        session: session,
      );
      if (service == null) {
        throw const NotFoundException('Услуга не найдена');
      }
      if (!service.isActive || service.archivedAt != null) {
        throw const ConflictException('Услуга снята с продажи');
      }
      if (!service.allowStacking) {
        final exists = await _purchaseRepository.hasActivePurchase(
          clientId: clientId,
          serviceId: serviceId,
          session: session,
        );
        if (exists) {
          throw const ConflictException(
            'У клиента уже есть действующая покупка этой услуги',
          );
        }
      }

      final discountAmount = discount ?? 0;
      final percent = discountPercent ?? 0;
      if (discountAmount < 0) {
        throw const ValidationException('Скидка не может быть отрицательной');
      }
      if (percent < 0 || percent > 100) {
        throw const ValidationException('Скидка в процентах должна быть 0–100');
      }

      final basePrice = service.basePrice;
      final finalPrice = _finalPrice(
        basePrice: basePrice,
        discountAmount: discountAmount,
        discountPercent: percent,
      );

      final now = DateTime.now();
      final immediate = !service.activationRequired;
      final activationDate = immediate ? now : null;
      final expiryDate = immediate && service.durationDays != null
          ? now.add(Duration(days: service.durationDays!))
          : null;

      final totalUses =
          service.usageLimitMode == ServiceUsageLimitMode.unlimited
              ? null
              : service.maxUses;

      final status = paymentStatus ??
          (paymentSource == null
              ? (finalPrice != null && finalPrice > 0
                  ? ServicePaymentStatus.debt
                  : ServicePaymentStatus.notRequired)
              : (paymentSource == ServicePaymentSource.none
                  ? ServicePaymentStatus.notRequired
                  : ServicePaymentStatus.paid));

      final purchaseId = await _purchaseRepository.createPurchase(
        clientId: clientId,
        serviceId: serviceId,
        soldBy: audit.actorId ?? '',
        purchasePrice: basePrice,
        discountPercent: percent,
        discountAmount: discountAmount,
        finalPrice: finalPrice,
        paymentStatus: status,
        paymentSource: paymentSource,
        purchaseDate: now,
        activationDate: activationDate,
        expiryDate: expiryDate,
        actualExpiryDate: expiryDate,
        totalUses: totalUses,
        status: immediate
            ? ServicePurchaseStatus.active
            : ServicePurchaseStatus.draft,
        session: session,
      );

      await _purchaseRepository.addParticipant(
        purchaseId: purchaseId,
        clientId: clientId,
        createdBy: audit.actorId ?? '',
        session: session,
      );

      // Периоды квоты нарезаются сразу на весь срок: закрытие периода —
      // это календарная граница, отдельная задача её не двигает.
      if (immediate &&
          service.usageLimitMode == ServiceUsageLimitMode.quota &&
          service.quotaLimit != null) {
        await _createQuotaPeriods(
          purchaseId: purchaseId,
          activation: now,
          expiry: expiryDate,
          quotaPeriod: service.quotaPeriod,
          quotaLimit: service.quotaLimit!,
          session: session,
        );
      }

      final purchase = await _purchaseRepository.getById(
        purchaseId,
        session: session,
      );
      if (purchase == null) {
        throw const NotFoundException('Покупка не найдена после создания');
      }

      await _auditService.record(
        session: session,
        tableName: 'service_purchases',
        rowPk: purchaseId,
        action: 'INSERT',
        context: audit,
        newValues: purchase.toJson(),
      );

      appLog.info(
        'Услуга оформлена',
        fields: {
          'entity': 'service_purchases',
          'entity_id': purchaseId,
          'client_id': clientId,
          'service_id': serviceId,
          'actor_id': audit.actorId,
          'request_id': audit.requestId,
        },
      );

      return purchase;
    });
  }

  /// Регистрирует состоявшуюся оплату покупки.
  ///
  /// Способ оплаты выбирается в момент оплаты, а не при оформлении.
  /// Создаётся запись в `payments`, покупка переходит в `paid`.
  Future<ServicePurchase> registerPayment(
    String purchaseId, {
    required int paymentSource,
    String? documentNumber,
    required AuditContext audit,
  }) async {
    if (!const {
      ServicePaymentSource.cash,
      ServicePaymentSource.terminal,
      ServicePaymentSource.sbp,
      ServicePaymentSource.transfer,
    }.contains(paymentSource)) {
      throw const ValidationException(
        'Выберите способ оплаты: наличные, карта, СБП или перевод',
      );
    }

    final purchase = await _purchaseRepository.getById(purchaseId);
    if (purchase == null) {
      throw const NotFoundException('Покупка не найдена');
    }
    if (purchase.paymentStatus == ServicePaymentStatus.paid) {
      throw const ConflictException('Покупка уже оплачена');
    }
    if (purchase.status == ServicePurchaseStatus.cancelled ||
        purchase.status == ServicePurchaseStatus.refunded) {
      throw const ConflictException(
        'Нельзя оплатить отменённую или возвращённую покупку',
      );
    }
    final amount = purchase.finalPrice;
    if (amount == null || amount <= 0) {
      throw const ValidationException(
        'У услуги нет стоимости — оплата не требуется',
      );
    }
    final (method, sourceSystem) = switch (paymentSource) {
      ServicePaymentSource.cash => (1, 1),
      ServicePaymentSource.terminal => (2, 2),
      ServicePaymentSource.sbp => (3, 3),
      ServicePaymentSource.transfer => (4, 5),
      _ => throw const ValidationException('Неизвестный способ оплаты'),
    };

    return _database.runTx((session) async {
      final paymentId = await _purchaseRepository.createPayment(
        purchaseId: purchaseId,
        clientId: purchase.clientId,
        amount: amount,
        method: method,
        sourceSystem: sourceSystem,
        documentNumber: documentNumber,
        purpose: 'Оплата услуги «${purchase.serviceName}»',
        registeredBy: audit.actorId ?? '',
        session: session,
      );

      await _purchaseRepository.updatePayment(
        id: purchaseId,
        paymentStatus: ServicePaymentStatus.paid,
        paymentSource: paymentSource,
        updatedBy: audit.actorId ?? '',
        session: session,
      );

      final updated = await _purchaseRepository.getById(
        purchaseId,
        session: session,
      );
      if (updated == null) {
        throw const NotFoundException('Покупка не найдена после оплаты');
      }

      await _auditService.record(
        session: session,
        tableName: 'payments',
        rowPk: paymentId,
        action: 'INSERT',
        context: audit,
        newValues: {
          'purchase_id': purchaseId,
          'client_id': purchase.clientId,
          'amount': amount,
          'method': method,
          'source_system': sourceSystem,
          'document_number': documentNumber,
          'status': 1,
        },
      );
      await _auditService.record(
        session: session,
        tableName: 'service_purchases',
        rowPk: purchaseId,
        action: 'UPDATE',
        context: audit,
        oldValues: {
          'payment_status': purchase.paymentStatus,
          'payment_source': purchase.paymentSource,
        },
        newValues: {
          'payment_status': updated.paymentStatus,
          'payment_source': updated.paymentSource,
        },
      );

      appLog.info(
        'Оплата услуги зарегистрирована',
        fields: {
          'entity': 'payments',
          'entity_id': paymentId,
          'purchase_id': purchaseId,
          'actor_id': audit.actorId,
          'request_id': audit.requestId,
        },
      );

      return updated;
    });
  }

  /// Активирует отложенную покупку: срок и периоды квоты создаются здесь.
  Future<ServicePurchase> activate(
    String id, {
    required AuditContext audit,
  }) {
    return _database.runTx((session) async {
      final row = await _purchaseRepository.getRowById(id, session: session);
      if (row == null) {
        throw const NotFoundException('Покупка не найдена');
      }

      final status = row['status'] as int;
      if (status != ServicePurchaseStatus.draft) {
        throw const ConflictException('Покупка уже активирована или отменена');
      }

      final now = DateTime.now();
      final durationDays = row['duration_days'] as int?;
      final expiry = durationDays == null
          ? null
          : now.add(Duration(days: durationDays));

      await _purchaseRepository.activate(
        id: id,
        activationDate: now,
        expiryDate: expiry,
        actualExpiryDate: expiry,
        updatedBy: audit.actorId ?? '',
        session: session,
      );

      final quotaLimit = row['quota_limit'] as int?;
      if (row['usage_limit_mode'] == ServiceUsageLimitMode.quota &&
          quotaLimit != null) {
        await _createQuotaPeriods(
          purchaseId: id,
          activation: now,
          expiry: expiry,
          quotaPeriod: row['quota_period'] as int?,
          quotaLimit: quotaLimit,
          session: session,
        );
      }

      final purchase = await _purchaseRepository.getById(id, session: session);
      if (purchase == null) {
        throw const NotFoundException('Покупка не найдена после активации');
      }

      await _auditService.record(
        session: session,
        tableName: 'service_purchases',
        rowPk: id,
        action: 'UPDATE',
        context: audit,
        oldValues: {'status': status},
        newValues: purchase.toJson(),
      );

      appLog.info(
        'Услуга активирована',
        fields: {
          'entity': 'service_purchases',
          'entity_id': id,
          'actor_id': audit.actorId,
          'request_id': audit.requestId,
        },
      );

      return purchase;
    });
  }

  /// Покупка по id — нужна контроллеру для проверки доступа.
  Future<ServicePurchase?> getById(String id) {
    return _purchaseRepository.getById(id);
  }

  /// Исправляет факт оплаты оформления. Цена и срок не меняются.
  Future<ServicePurchase> updatePayment(
    String id, {
    required int paymentStatus,
    required int? paymentSource,
    required AuditContext audit,
  }) {
    if (!const {
      ServicePaymentStatus.notRequired,
      ServicePaymentStatus.paid,
      ServicePaymentStatus.debt,
    }.contains(paymentStatus)) {
      throw const ValidationException('Неизвестный статус оплаты');
    }
    if (paymentSource != null &&
        !const {
          ServicePaymentSource.account,
          ServicePaymentSource.cash,
          ServicePaymentSource.terminal,
          ServicePaymentSource.external1c,
          ServicePaymentSource.none,
          ServicePaymentSource.sbp,
          ServicePaymentSource.transfer,
        }.contains(paymentSource)) {
      throw const ValidationException('Неизвестный источник оплаты');
    }

    return _database.runTx((session) async {
      final old = await _purchaseRepository.getById(id, session: session);
      if (old == null) {
        throw const NotFoundException('Покупка не найдена');
      }

      await _purchaseRepository.updatePayment(
        id: id,
        paymentStatus: paymentStatus,
        paymentSource: paymentSource,
        updatedBy: audit.actorId ?? '',
        session: session,
      );
      final updated = await _purchaseRepository.getById(id, session: session);
      if (updated == null) {
        throw const NotFoundException('Покупка не найдена после изменения');
      }

      await _auditService.record(
        session: session,
        tableName: 'service_purchases',
        rowPk: id,
        action: 'UPDATE',
        context: audit,
        oldValues: {
          'payment_status': old.paymentStatus,
          'payment_source': old.paymentSource,
        },
        newValues: {
          'payment_status': updated.paymentStatus,
          'payment_source': updated.paymentSource,
        },
      );
      return updated;
    });
  }

  /// Ручная архивация покупки сотрудником.
  Future<ServicePurchase> archive(
    String id, {
    required String reason,
    required AuditContext audit,
  }) {
    if (reason.trim().length < 5) {
      throw const ValidationException('Причина архивации — не менее 5 символов');
    }

    return _database.runTx((session) async {
      final old = await _purchaseRepository.getById(id, session: session);
      if (old == null) {
        throw const NotFoundException('Покупка не найдена');
      }
      if (old.archivedAt != null) {
        throw const ConflictException('Покупка уже в архиве');
      }
      if (old.status < ServicePurchaseStatus.exhausted) {
        throw const ConflictException(
          'Активную покупку нельзя архивировать: дождитесь завершения',
        );
      }

      await _purchaseRepository.archive(
        id: id,
        reason: reason.trim(),
        archivedBy: audit.actorId ?? '',
        session: session,
      );
      final updated = await _purchaseRepository.getById(id, session: session);
      if (updated == null) {
        throw const NotFoundException('Покупка не найдена после архивации');
      }

      await _auditService.record(
        session: session,
        tableName: 'service_purchases',
        rowPk: id,
        action: 'ARCHIVE',
        context: audit,
        oldValues: old.toJson(),
        newValues: updated.toJson(),
        reason: reason.trim(),
      );
      return updated;
    });
  }

  /// Возвращает покупку из архива.
  Future<ServicePurchase> unarchive(    String id, {
    required AuditContext audit,
  }) {
    return _database.runTx((session) async {
      final old = await _purchaseRepository.getById(id, session: session);
      if (old == null) {
        throw const NotFoundException('Покупка не найдена');
      }
      if (old.archivedAt == null) {
        throw const ConflictException('Покупка не находится в архиве');
      }

      await _purchaseRepository.unarchive(
        id: id,
        updatedBy: audit.actorId ?? '',
        session: session,
      );
      final updated = await _purchaseRepository.getById(id, session: session);
      if (updated == null) {
        throw const NotFoundException('Покупка не найдена после восстановления');
      }

      await _auditService.record(
        session: session,
        tableName: 'service_purchases',
        rowPk: id,
        action: 'RESTORE',
        context: audit,
        oldValues: old.toJson(),
        newValues: updated.toJson(),
      );
      return updated;
    });
  }

  /// Активные и истёкшие покупки клиента.
  Future<List<ServicePurchase>> getClientServices(String clientId) {
    return _purchaseRepository.getClientServices(clientId);
  }

  /// История покупок с фильтрами.
  Future<List<ServicePurchase>> getHistory({
    String? clientId,
    int? status,
  }) {
    return _purchaseRepository.getHistory(clientId: clientId, status: status);
  }

  /// Цена покупки: базовая цена минус скидка суммой и процентами.
  double? _finalPrice({
    required double? basePrice,
    required double discountAmount,
    required double discountPercent,
  }) {
    if (basePrice == null) {
      return null;
    }
    final percentPart = basePrice * discountPercent / 100;
    final result = basePrice - discountAmount - percentPart;
    return result < 0 ? 0 : result;
  }

  /// Создаёт все календарные периоды квоты на срок услуги.
  Future<void> _createQuotaPeriods({
    required String purchaseId,
    required DateTime activation,
    required DateTime? expiry,
    required int? quotaPeriod,
    required int quotaLimit,
    required Session session,
  }) async {
    final periods = const QuotaPeriodCalculator().build(
      activation: activation,
      expiry: expiry,
      quotaPeriod: quotaPeriod,
      quotaLimit: quotaLimit,
    );
    for (final period in periods) {
      await _purchaseRepository.createQuotaPeriod(
        purchaseId: purchaseId,
        periodStart: period.start,
        periodEnd: period.end,
        quotaLimit: quotaLimit,
        session: session,
      );
    }
  }
}
