import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/audit/audit_service.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/logging/app_logger.dart';
import 'package:fitman_backend/modules/club_cards/club_card_inputs.dart';
import 'package:fitman_backend/modules/club_cards/club_card_policy.dart';
import 'package:fitman_backend/modules/club_cards/repositories/club_card_repository.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:postgres/postgres.dart';

/// Тарифы (виды) клубных карт.
class ClubCardTariffService {
  ClubCardTariffService(
    this._repository,
    this._database, [
    this._auditService = const AuditService(),
  ]);

  final ClubCardRepository _repository;
  final Database _database;
  final AuditService _auditService;

  Future<List<ClubCardTariff>> getAll({required bool archived}) {
    return _repository.listTariffs(archived: archived);
  }

  Future<ClubCardTariff?> getById(String id) {
    return _repository.getTariff(id);
  }

  Future<ClubCardTariff> create(
    ClubCardTariffInput input, {
    required AuditContext audit,
  }) {
    final normalized = ClubCardPolicy.validateTariff(input);
    return _database.runTx((session) async {
      await _ensureServicesUsable(normalized, session);
      final id = await _repository.insertTariff(
        normalized,
        actorId: audit.actorId ?? '',
        session: session,
      );
      final created = await _repository.getTariff(id, session: session);
      if (created == null) {
        throw const NotFoundException('Тариф не найден после создания');
      }
      await _auditService.record(
        session: session,
        tableName: 'club_card_tariffs',
        rowPk: id,
        action: 'INSERT',
        context: audit,
        newValues: created.toJson(),
      );
      appLog.info(
        'Вид клубной карты создан',
        fields: {
          'entity': 'club_card_tariffs',
          'entity_id': id,
          'actor_id': audit.actorId,
          'request_id': audit.requestId,
        },
      );
      return created;
    });
  }

  Future<ClubCardTariff> update(
    String id,
    ClubCardTariffInput input, {
    required AuditContext audit,
  }) {
    final normalized = ClubCardPolicy.validateTariff(input);
    return _database.runTx((session) async {
      final old = await _repository.getTariff(
        id,
        session: session,
        forUpdate: true,
      );
      if (old == null) {
        throw const NotFoundException('Вид клубной карты не найден');
      }
      if (old.archivedAt != null) {
        throw const ConflictException(
          'Вид карты в архиве — сначала восстановите его',
        );
      }
      await _ensureServicesUsable(normalized, session);
      await _repository.updateTariff(
        id,
        normalized,
        actorId: audit.actorId ?? '',
        session: session,
      );
      final updated = await _repository.getTariff(id, session: session);
      if (updated == null) {
        throw const NotFoundException(
          'Вид клубной карты не найден после изменения',
        );
      }
      await _auditService.record(
        session: session,
        tableName: 'club_card_tariffs',
        rowPk: id,
        action: 'UPDATE',
        context: audit,
        oldValues: old.toJson(),
        newValues: updated.toJson(),
      );
      appLog.info(
        'Вид клубной карты изменён',
        fields: {
          'entity': 'club_card_tariffs',
          'entity_id': id,
          'actor_id': audit.actorId,
          'request_id': audit.requestId,
        },
      );
      return updated;
    });
  }

  Future<ClubCardTariff> archive(
    String id, {
    required String reason,
    required AuditContext audit,
  }) {
    final normalizedReason = ClubCardPolicy.requireReason(
      reason,
      'причину архивации',
    );
    return _database.runTx((session) async {
      final old = await _repository.getTariff(
        id,
        session: session,
        forUpdate: true,
      );
      if (old == null) {
        throw const NotFoundException('Вид клубной карты не найден');
      }
      if (old.archivedAt != null) {
        throw const ConflictException('Вид клубной карты уже в архиве');
      }
      if (old.isActive) {
        throw const ConflictException(
          'Сначала снимите вид карты с продажи, затем архивируйте',
        );
      }
      await _repository.archiveTariff(
        id,
        reason: normalizedReason,
        actorId: audit.actorId ?? '',
        session: session,
      );
      final updated = await _repository.getTariff(id, session: session);
      if (updated == null) {
        throw const NotFoundException(
          'Вид клубной карты не найден после архивации',
        );
      }
      await _auditService.record(
        session: session,
        tableName: 'club_card_tariffs',
        rowPk: id,
        action: 'ARCHIVE',
        context: audit,
        oldValues: old.toJson(),
        newValues: updated.toJson(),
        reason: normalizedReason,
      );
      return updated;
    });
  }

  Future<ClubCardTariff> unarchive(String id, {required AuditContext audit}) {
    return _database.runTx((session) async {
      final old = await _repository.getTariff(
        id,
        session: session,
        forUpdate: true,
      );
      if (old == null) {
        throw const NotFoundException('Вид клубной карты не найден');
      }
      if (old.archivedAt == null) {
        throw const ConflictException(
          'Вид клубной карты не находится в архиве',
        );
      }
      await _repository.unarchiveTariff(
        id,
        actorId: audit.actorId ?? '',
        session: session,
      );
      final updated = await _repository.getTariff(id, session: session);
      if (updated == null) {
        throw const NotFoundException(
          'Вид клубной карты не найден после восстановления',
        );
      }
      await _auditService.record(
        session: session,
        tableName: 'club_card_tariffs',
        rowPk: id,
        action: 'RESTORE',
        context: audit,
        oldValues: old.toJson(),
        newValues: updated.toJson(),
      );
      return updated;
    });
  }

  Future<void> _ensureServicesUsable(
    ClubCardTariffInput input,
    Session session,
  ) async {
    for (final service in input.services) {
      if (!await _repository.isServiceUsable(
        service.serviceId,
        session: session,
      )) {
        throw const ValidationException(
          'Услуга не найдена или снята с продажи',
        );
      }
    }
  }
}
