import 'dart:async';

import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/logging/app_logger.dart';
import 'package:fitman_backend/modules/integrations/repositories/integration_1c_repository.dart';
import 'package:fitman_backend/modules/integrations/security/integration_1c_secret_store.dart';
import 'package:fitman_backend/modules/integrations/services/integration_1c_profile_resolver.dart';
import 'package:fitman_backend/modules/integrations/services/integration_1c_support.dart';
import 'package:fitman_backend/modules/integrations/transport/integration_1c_transport.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:postgres/postgres.dart';
import 'package:uuid/uuid.dart';

class _IncomingConflict implements Exception {
  const _IncomingConflict(this.message);
  final String message;
}

class _RunStats {
  int processed = 0;
  int confirmed = 0;
  int failed = 0;
  int skipped = 0;
  bool hadWork = false;
  bool hadErrors = false;
  String? firstError;
  final List<String> errors = [];

  void addError(String message) {
    hadErrors = true;
    firstError ??= message;
    if (errors.length < 20) errors.add(message);
  }
}

/// Фоновый воркер интеграции с 1С.
///
/// Один экземпляр на процесс: таймер раз в 10 секунд забирает задачи
/// батчами с `FOR UPDATE SKIP LOCKED`, отправляет их по HTTP и опрашивает
/// асинхронные операции. Задачи в статусе `processing` защищены lease:
/// после падения процесса захват повторяется по истечении lease.
class Integration1CWorker {
  Integration1CWorker({
    required Integration1CRepository repository,
    required Integration1CTransport transport,
    required Integration1CSecretStore secretStore,
    required Database database,
  })  : _repository = repository,
        _transport = transport,
        _database = database,
        _resolver = Integration1CProfileResolver(
          repository: repository,
          secretStore: secretStore,
        );

  final Integration1CRepository _repository;
  final Integration1CTransport _transport;
  final Database _database;
  final Integration1CProfileResolver _resolver;
  static const Uuid _uuid = Uuid();

  Timer? _timer;
  bool _loopRunning = false;
  bool _stopping = false;
  DateTime? _lastCleanupAt;

  /// Запускает встроенный планировщик. Внешние сервисы не требуются.
  void start({Duration tick = const Duration(seconds: 10)}) {
    _stopping = false;
    _timer?.cancel();
    _timer = Timer.periodic(tick, (_) => unawaited(_tick()));
    unawaited(_tick());
  }

  /// Останавливает таймер и дожидается завершения текущего цикла.
  Future<void> stop() async {
    _stopping = true;
    _timer?.cancel();
    _timer = null;
    var waited = 0;
    while (_loopRunning && waited < 30000) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
      waited += 50;
    }
  }

  Future<void> _tick() async {
    if (_loopRunning || _stopping) return;
    _loopRunning = true;
    try {
      final settings = (await _repository.listSettings())
          .where((item) => item.isActive)
          .toList();
      for (final profile in settings) {
        if (_stopping) break;
        try {
          await runOnce(profile.id, auto: true, ignoreSchedule: false);
        } catch (error, stackTrace) {
          appLog.error(
            'Ошибка фоновой синхронизации с 1С',
            fields: {'profile_id': profile.id},
            error: error,
            stackTrace: stackTrace,
          );
        }
      }
      final now = DateTime.now().toUtc();
      if (settings.isNotEmpty &&
          (_lastCleanupAt == null ||
              now.difference(_lastCleanupAt!) >= const Duration(hours: 24))) {
        _lastCleanupAt = now;
        for (final profile in settings) {
          try {
            await _repository.cleanup(settings: profile);
          } catch (error) {
            appLog.warning(
              'Не удалось очистить архив интеграции с 1С',
              fields: {'profile_id': profile.id, 'error': error.toString()},
            );
          }
        }
      }
    } catch (error, stackTrace) {
      appLog.error(
        'Ошибка планировщика интеграции с 1С',
        error: error,
        stackTrace: stackTrace,
      );
    } finally {
      _loopRunning = false;
    }
  }

  /// Один проход синхронизации по профилю.
  ///
  /// Ручной запуск передаёт `ignoreSchedule: true` и `forceSend: true`.
  /// Автоматический проход уважает интервал и `is_active`/`auto_sync_enabled`.
  Future<Integration1CSyncResult> runOnce(
    String profileId, {
    bool forceSend = false,
    bool processIncoming = true,
    bool ignoreSchedule = true,
    bool auto = false,
  }) async {
    final resolved = await _resolver.resolve(profileId);
    final settings = resolved.settings;
    final stats = _RunStats();
    final now = DateTime.now().toUtc();

    var autoDue = false;
    if (auto) {
      autoDue = settings.isActive &&
          settings.autoSyncEnabled &&
          (settings.lastAutoRunAt == null ||
              !now.isBefore(
                settings.lastAutoRunAt!.toUtc().add(
                      Duration(minutes: settings.syncIntervalMinutes),
                    ),
              ));
    }
    final outgoingAllowed = settings.isActive &&
        ((auto && settings.autoSyncEnabled && (ignoreSchedule || autoDue)) ||
            (!auto));

    if (processIncoming) {
      await _processIncoming(resolved, stats);
    }

    if (outgoingAllowed) {
      if (resolved.credentialError != null) {
        stats.hadWork = true;
        stats.addError(resolved.credentialError!);
        await _repository.addLog(
          profileId: settings.id,
          level: 'error',
          event: 'credentials_missing',
          message: resolved.credentialError!,
        );
      } else if (settings.dryRun && !forceSend) {
        // Сухой прогон: задачи остаются в очереди и будут отправлены после
        // выключения режима. Ничего не удаляем и не помечаем отправленным.
      } else {
        for (var i = 0; i < 20; i++) {
          if (_stopping) break;
          final batch = await _repository.claimOutgoing(
            profileId: settings.id,
            limit: settings.batchSize,
            leaseSeconds: settings.timeoutSeconds + 120,
          );
          if (batch.isEmpty) break;
          await _processOutgoingBatch(resolved, batch, stats);
          if (batch.length < settings.batchSize) break;
        }
        if (settings.asyncPollEnabled) {
          await _pollOperations(resolved, stats);
        }
      }
    }

    if (stats.hadWork) {
      await _repository.markRun(
        profileId: settings.id,
        success: !stats.hadErrors,
        error: stats.hadErrors ? stats.firstError : null,
        auto: auto && outgoingAllowed,
      );
    } else if (auto && autoDue) {
      await _repository.touchAutoRun(settings.id);
    }

    return Integration1CSyncResult(
      profileId: settings.id,
      dryRun: settings.dryRun && !forceSend,
      processed: stats.processed,
      confirmed: stats.confirmed,
      failed: stats.failed,
      skipped: stats.skipped,
      errors: stats.errors,
    );
  }

  // -------------------------------------------------------------------------
  // Исходящие пакеты
  // -------------------------------------------------------------------------

  Future<void> _processOutgoingBatch(
    Integration1CResolvedProfile profile,
    List<Integration1CQueueItem> batch,
    _RunStats stats,
  ) async {
    final settings = profile.settings;
    final config = Integration1CServiceTransport.of(profile);
    final batchId = _uuid.v4();
    final ready = <Integration1CQueueItem>[];
    for (final item in batch) {
      stats.processed++;
      stats.hadWork = true;
      if (item.attemptCount > settings.maxAttempts) {
        await _deadLetterItem(
          item,
          'Исчерпано число попыток (${settings.maxAttempts})',
          stats,
        );
      } else {
        ready.add(item);
      }
    }
    if (ready.isEmpty) return;

    await _repository.assignCorrelation(
      ids: ready.map((item) => item.id).toList(),
      correlationId: batchId,
    );
    final body = <String, dynamic>{
      'protocolVersion': '1.0',
      'profileId': settings.id,
      'batchId': batchId,
      'sentAt': DateTime.now().toUtc().toIso8601String(),
      'documentTypes': {
        'payment': settings.paymentDocumentType,
        'paymentIncoming': settings.paymentIncomingDocumentType,
        'subscription': settings.subscriptionDocumentType,
        'serviceRendered': settings.serviceDocumentType,
      },
      'items': [
        for (final item in ready)
          {
            'idempotencyKey': item.idempotencyKey,
            'entityType': item.entityType.wire,
            'operation': item.operation.name,
            'entityId': item.entityId,
            'externalId': item.externalId,
            'version': item.entityVersion,
            'occurredAt': item.createdAt?.toUtc().toIso8601String(),
            'documentType': Integration1CDocumentTypes.resolve(
              settings,
              item.entityType,
              item.payload,
            ),
            'data': item.payload,
          },
      ],
    };

    Integration1CTransportResponse response;
    try {
      response = await _transport.sendBatch(
        config,
        body,
        correlationId: batchId,
      );
    } catch (error) {
      response = Integration1CTransportResponse(
        httpStatus: 0,
        rawBody: '',
        error: 'Непредвиденная ошибка транспорта: ${error.runtimeType}',
      );
    }

    if (response.httpStatus == 202) {
      final operationId = response.body?['operationId']?.toString();
      if (operationId == null || operationId.isEmpty) {
        for (final item in ready) {
          await _retryOrDead(
            item,
            stats,
            error: '1С вернула 202 без operationId',
            httpStatus: 202,
            response: response.body,
          );
        }
        return;
      }
      if (!settings.asyncPollEnabled) {
        for (final item in ready) {
          await _deadLetterItem(
            item,
            '1С приняла пакет асинхронно, но опрос операций отключён',
            stats,
            httpStatus: 202,
            response: response.body,
          );
        }
        return;
      }
      await _repository.markSentAsync(
        ids: ready.map((item) => item.id).toList(),
        operationId: operationId,
        httpStatus: 202,
        response: response.body,
        nextPollAt: DateTime.now().toUtc().add(
              Duration(seconds: settings.pollIntervalSeconds),
            ),
      );
      await _repository.addLog(
        profileId: settings.id,
        level: 'info',
        event: 'batch_accepted_async',
        message: '1С приняла пакет в асинхронную обработку',
        details: {'batchId': batchId, 'operationId': operationId},
        correlationId: batchId,
      );
      return;
    }

    if (response.isSuccess) {
      await _applyBatchResults(profile, ready, response, stats, batchId);
      return;
    }

    final errorText = _responseError(response);
    final retryable = response.isNetworkError ||
        Integration1CBackoffPolicy.retryableStatus(response.httpStatus);
    for (final item in ready) {
      if (retryable) {
        await _retryOrDead(
          item,
          stats,
          error: errorText,
          httpStatus: response.httpStatus == 0 ? null : response.httpStatus,
          response: response.body,
        );
      } else {
        await _deadLetterItem(
          item,
          errorText,
          stats,
          httpStatus: response.httpStatus,
          response: response.body,
        );
      }
    }
    await _repository.addLog(
      profileId: settings.id,
      level: 'error',
      event: 'batch_failed',
      message: errorText,
      details: {
        'batchId': batchId,
        'httpStatus': response.httpStatus,
        'items': ready.length,
        'retryable': retryable,
      },
      correlationId: batchId,
    );
  }

  Future<void> _applyBatchResults(
    Integration1CResolvedProfile profile,
    List<Integration1CQueueItem> items,
    Integration1CTransportResponse response,
    _RunStats stats,
    String batchId,
  ) async {
    final settings = profile.settings;
    final results = _resultsByKey(response.body?['results'], items);
    var accepted = 0;
    var rejected = 0;
    var skipped = 0;
    for (final item in items) {
      final result = results[item.idempotencyKey];
      if (result == null) {
        await _retryOrDead(
          item,
          stats,
          error: 'Ответ 1С не содержит результата по элементу',
          httpStatus: response.httpStatus,
          response: response.body,
        );
        rejected++;
        continue;
      }
      final status = result['status']?.toString().toLowerCase();
      final acceptedResult = status == 'accepted' ||
          status == 'confirmed' ||
          status == 'ok' ||
          status == 'success';
      if (acceptedResult) {
        try {
          await _repository.applyConfirmation(
            item: item,
            externalId: _resultString(result, 'externalId', 'external_id'),
            externalCode: _resultString(result, 'externalCode', 'external_code'),
            externalTitle:
                _resultString(result, 'externalTitle', 'external_title'),
            documentNumber:
                _resultString(result, 'documentNumber', 'document_number'),
            documentDate: DateTime.tryParse(
              _resultString(result, 'documentDate', 'document_date') ?? '',
            ),
          );
          await _repository.markTerminal(
            id: item.id,
            status: Integration1CQueueStatus.confirmed,
            httpStatus: response.httpStatus,
            response: result,
            confirmed: true,
          );
          stats.confirmed++;
          accepted++;
          await _repository.addLog(
            profileId: settings.id,
            queueId: item.id,
            level: 'info',
            event: 'confirmed',
            entityType: item.entityType.wire,
            entityId: item.entityId,
            message: 'Операция подтверждена 1С',
            details: {
              'operation': item.operation.name,
              'externalId': _resultString(result, 'externalId', 'external_id'),
            },
            correlationId: batchId,
          );
        } catch (error) {
          await _retryOrDead(
            item,
            stats,
            error: 'Не удалось сохранить подтверждение 1С: ${error.runtimeType}',
            httpStatus: response.httpStatus,
            response: result,
          );
          rejected++;
        }
        continue;
      }
      if (status == 'skipped') {
        await _repository.markTerminal(
          id: item.id,
          status: Integration1CQueueStatus.skipped,
          httpStatus: response.httpStatus,
          response: result,
          skipped: true,
        );
        stats.skipped++;
        skipped++;
        continue;
      }
      if (status == 'conflict') {
        await _deadLetterItem(
          item,
          _resultError(result) ?? '1С сообщила конфликт данных',
          stats,
          httpStatus: response.httpStatus,
          response: result,
          status: Integration1CQueueStatus.conflict,
        );
        rejected++;
        continue;
      }
      final retryable = _resultRetryable(result);
      final errorText = _resultError(result) ?? '1С отклонила элемент пакета';
      if (retryable) {
        await _retryOrDead(
          item,
          stats,
          error: errorText,
          httpStatus: response.httpStatus,
          response: result,
        );
      } else {
        await _deadLetterItem(
          item,
          errorText,
          stats,
          httpStatus: response.httpStatus,
          response: result,
        );
      }
      rejected++;
    }
    await _repository.addLog(
      profileId: settings.id,
      level: rejected == 0 ? 'info' : 'warning',
      event: 'batch_processed',
      message: 'Пакет обработан 1С: принято $accepted, отклонено $rejected, пропущено $skipped',
      details: {
        'batchId': batchId,
        'accepted': accepted,
        'rejected': rejected,
        'skipped': skipped,
      },
      correlationId: batchId,
    );
  }

  // -------------------------------------------------------------------------
  // Асинхронные операции
  // -------------------------------------------------------------------------

  Future<void> _pollOperations(
    Integration1CResolvedProfile profile,
    _RunStats stats,
  ) async {
    final settings = profile.settings;
    final items = await _repository.claimSentForPoll(
      profileId: settings.id,
      limit: settings.batchSize,
      leaseSeconds: settings.timeoutSeconds + 120,
    );
    if (items.isEmpty) return;
    final groups = <String, List<Integration1CQueueItem>>{};
    for (final item in items) {
      final operationId = item.externalOperationId;
      if (operationId == null) continue;
      if (item.pollAttemptCount > settings.maxPollAttempts) {
        stats.processed++;
        stats.hadWork = true;
        await _deadLetterItem(
          item,
          'Исчерпано число опросов асинхронной операции '
          '(${settings.maxPollAttempts})',
          stats,
        );
        continue;
      }
      groups.putIfAbsent(operationId, () => []).add(item);
    }

    final config = Integration1CServiceTransport.of(profile);
    for (final entry in groups.entries) {
      final operationItems = entry.value;
      stats.hadWork = true;
      final response = await _transport.getOperation(config, entry.key);
      if (response.httpStatus == 404) {
        for (final item in operationItems) {
          stats.processed++;
          await _deadLetterItem(
            item,
            'Асинхронная операция ${entry.key} не найдена в 1С',
            stats,
            httpStatus: 404,
            response: response.body,
          );
        }
        continue;
      }
      if (!response.isSuccess) {
        for (final item in operationItems) {
          await _repository.markPollPending(
            id: item.id,
            nextPollAt: DateTime.now().toUtc().add(
                  Duration(seconds: settings.pollIntervalSeconds),
                ),
          );
        }
        await _repository.addLog(
          profileId: settings.id,
          level: 'warning',
          event: 'operation_poll_failed',
          message: _responseError(response),
          details: {
            'operationId': entry.key,
            'httpStatus': response.httpStatus,
          },
        );
        continue;
      }

      final status = response.body?['status']?.toString().toLowerCase();
      if (status == 'processing' ||
          status == 'pending' ||
          status == 'accepted' ||
          status == 'queued') {
        for (final item in operationItems) {
          await _repository.markPollPending(
            id: item.id,
            nextPollAt: DateTime.now().toUtc().add(
                  Duration(seconds: settings.pollIntervalSeconds),
                ),
          );
        }
        continue;
      }

      final results = _resultsByKey(response.body?['results'], operationItems);
      if (status == 'failed' || status == 'error') {
        final errorText = _responseError(response);
        for (final item in operationItems) {
          stats.processed++;
          await _deadLetterItem(
            item,
            errorText,
            stats,
            httpStatus: response.httpStatus,
            response: response.body,
          );
        }
        continue;
      }

      // Операция завершена (completed/done) либо статус не указан.
      for (final item in operationItems) {
        stats.processed++;
        final result = results[item.idempotencyKey];
        if (result == null) {
          // Для одиночной задачи допускаем результат в корне ответа.
          if (operationItems.length == 1 && results.isEmpty) {
            final root = response.body;
            if (root != null &&
                (root['externalId'] != null ||
                    root['documentNumber'] != null ||
                    root['status'] == 'completed')) {
              await _confirmItemFromResult(
                profile,
                item,
                root,
                response.httpStatus,
                stats,
                batchId: item.correlationId ?? item.id,
              );
              continue;
            }
          }
          await _deadLetterItem(
            item,
            '1С завершила операцию, но не вернула результат по элементу',
            stats,
            httpStatus: response.httpStatus,
            response: response.body,
          );
          continue;
        }
        await _applyOperationResult(profile, item, result, response.httpStatus, stats);
      }
    }
  }

  Future<void> _applyOperationResult(
    Integration1CResolvedProfile profile,
    Integration1CQueueItem item,
    Map<String, dynamic> result,
    int httpStatus,
    _RunStats stats,
  ) async {
    final status = result['status']?.toString().toLowerCase();
    if (status == 'accepted' ||
        status == 'confirmed' ||
        status == 'ok' ||
        status == 'success') {
      await _confirmItemFromResult(
        profile,
        item,
        result,
        httpStatus,
        stats,
        batchId: item.correlationId ?? item.id,
      );
    } else if (status == 'skipped') {
      await _repository.markTerminal(
        id: item.id,
        status: Integration1CQueueStatus.skipped,
        httpStatus: httpStatus,
        response: result,
        skipped: true,
      );
      stats.skipped++;
    } else if (status == 'conflict') {
      await _deadLetterItem(
        item,
        _resultError(result) ?? '1С сообщила конфликт данных',
        stats,
        httpStatus: httpStatus,
        response: result,
        status: Integration1CQueueStatus.conflict,
      );
    } else if (_resultRetryable(result)) {
      await _retryOrDead(
        item,
        stats,
        error: _resultError(result) ?? 'Асинхронная операция отклонена',
        httpStatus: httpStatus,
        response: result,
      );
    } else {
      await _deadLetterItem(
        item,
        _resultError(result) ?? 'Асинхронная операция отклонена',
        stats,
        httpStatus: httpStatus,
        response: result,
      );
    }
  }

  Future<void> _confirmItemFromResult(
    Integration1CResolvedProfile profile,
    Integration1CQueueItem item,
    Map<String, dynamic> result,
    int httpStatus,
    _RunStats stats, {
    required String batchId,
  }) async {
    try {
      await _repository.applyConfirmation(
        item: item,
        externalId: _resultString(result, 'externalId', 'external_id'),
        externalCode: _resultString(result, 'externalCode', 'external_code'),
        externalTitle: _resultString(result, 'externalTitle', 'external_title'),
        documentNumber:
            _resultString(result, 'documentNumber', 'document_number'),
        documentDate: DateTime.tryParse(
          _resultString(result, 'documentDate', 'document_date') ?? '',
        ),
      );
      await _repository.markTerminal(
        id: item.id,
        status: Integration1CQueueStatus.confirmed,
        httpStatus: httpStatus,
        response: result,
        confirmed: true,
      );
      stats.confirmed++;
      await _repository.addLog(
        profileId: profile.settings.id,
        queueId: item.id,
        level: 'info',
        event: 'confirmed',
        entityType: item.entityType.wire,
        entityId: item.entityId,
        message: 'Операция подтверждена 1С',
        details: {
          'operation': item.operation.name,
          'externalId': _resultString(result, 'externalId', 'external_id'),
        },
        correlationId: batchId,
      );
    } catch (error) {
      await _retryOrDead(
        item,
        stats,
        error: 'Не удалось сохранить подтверждение 1С: ${error.runtimeType}',
        httpStatus: httpStatus,
        response: result,
      );
    }
  }

  // -------------------------------------------------------------------------
  // Ретраи и dead-letter
  // -------------------------------------------------------------------------

  Future<void> _retryOrDead(
    Integration1CQueueItem item,
    _RunStats stats, {
    required String error,
    int? httpStatus,
    Map<String, dynamic>? response,
  }) async {
    stats.failed++;
    final safeError = Integration1CDataMasker.maskText(error) ?? 'Ошибка обмена';
    stats.addError(safeError);
    final settings = (await _repository.getStoredSettings(item.profileId))?.settings;
    final maxAttempts = settings?.maxAttempts ?? 5;
    if (item.attemptCount >= maxAttempts) {
      await _deadLetterItem(
        item,
        'Исчерпано число попыток ($maxAttempts): $safeError',
        stats,
        alreadyCounted: true,
        httpStatus: httpStatus,
        response: response,
      );
      return;
    }
    final delay = Integration1CBackoffPolicy.delay(
      attempt: item.attemptCount,
      baseSeconds: settings?.retryBaseDelaySeconds ?? 60,
      maxSeconds: settings?.retryMaxDelaySeconds ?? 3600,
    );
    final next = DateTime.now().toUtc().add(delay);
    await _repository.markRetry(
      id: item.id,
      error: '${safeError.substring(0, safeError.length > 1000 ? 1000 : safeError.length)}',
      httpStatus: httpStatus,
      response: response,
      nextRetryAt: next,
    );
    await _repository.addLog(
      profileId: item.profileId,
      queueId: item.id,
      level: 'warning',
      event: 'retry_scheduled',
      entityType: item.entityType.wire,
      entityId: item.entityId,
      message: 'Повторная попытка запланирована через ${delay.inSeconds} с',
      details: {
        'attempt': item.attemptCount,
        'httpStatus': httpStatus,
        'error': safeError,
      },
      correlationId: item.correlationId,
    );
  }

  Future<void> _deadLetterItem(
    Integration1CQueueItem item,
    String error,
    _RunStats stats, {
    bool alreadyCounted = false,
    int? httpStatus,
    Map<String, dynamic>? response,
    Integration1CQueueStatus status = Integration1CQueueStatus.deadLetter,
  }) async {
    if (!alreadyCounted) {
      stats.failed++;
      stats.addError(
        Integration1CDataMasker.maskText(error) ?? 'Ошибка обмена',
      );
    }
    final safeError = Integration1CDataMasker.maskText(error) ?? 'Ошибка обмена';
    await _repository.markTerminal(
      id: item.id,
      status: status,
      error: safeError.substring(0, safeError.length > 2000 ? 2000 : safeError.length),
      httpStatus: httpStatus,
      response: response,
    );
    await _repository.addLog(
      profileId: item.profileId,
      queueId: item.id,
      level: 'error',
      event: 'dead_letter',
      entityType: item.entityType.wire,
      entityId: item.entityId,
      message: safeError,
      details: {
        'operation': item.operation.name,
        'httpStatus': httpStatus,
        'status': status.wire,
      },
      correlationId: item.correlationId,
    );
    await _notifyAdmins(
      title: 'Ошибка интеграции с 1С',
      body: 'Задача ${item.id} (${item.entityType.wire}/${item.operation.name}) '
          'требует вмешательства: ${safeError.length > 300 ? safeError.substring(0, 300) : safeError}',
      dedupeKey: item.id,
    );
  }

  Future<void> _notifyAdmins({
    required String title,
    required String body,
    required String dedupeKey,
  }) async {
    try {
      final conn = await _database.connection;
      await conn.execute(
        Sql.named('''
          INSERT INTO notifications (user_id, type, title, body)
          SELECT ur.user_id, 'integration_1c_error', @title, @body
            FROM user_roles ur
            JOIN roles r ON r.id = ur.role_id
           WHERE r.name = 'admin'
             AND ur.archived_at IS NULL
             AND NOT EXISTS (
               SELECT 1 FROM notifications n
                WHERE n.user_id = ur.user_id
                  AND n.type = 'integration_1c_error'
                  AND n.body = @body
                  AND n.created_at > now() - interval '1 hour'
             )
        '''),
        parameters: {'title': title, 'body': body},
      );
    } catch (error) {
      appLog.warning(
        'Не удалось создать уведомление администратору об ошибке 1С',
        fields: {'queue_id': dedupeKey, 'error': error.toString()},
      );
    }
  }

  // -------------------------------------------------------------------------
  // Входящие события
  // -------------------------------------------------------------------------

  Future<void> _processIncoming(
    Integration1CResolvedProfile profile,
    _RunStats stats,
  ) async {
    final settings = profile.settings;
    final limit = settings.batchSize < 100 ? settings.batchSize : 100;
    for (var i = 0; i < 20; i++) {
      if (_stopping) break;
      final batch = await _repository.claimIncoming(
        profileId: settings.id,
        limit: limit,
        leaseSeconds: settings.timeoutSeconds + 120,
      );
      if (batch.isEmpty) break;
      for (final item in batch) {
        stats.processed++;
        stats.hadWork = true;
        if (item.attemptCount > settings.maxAttempts) {
          await _deadLetterItem(
            item,
            'Исчерпано число попыток обработки входящего события '
            '(${settings.maxAttempts})',
            stats,
          );
          continue;
        }
        try {
          await _applyIncoming(item, settings);
          await _repository.markTerminal(
            id: item.id,
            status: Integration1CQueueStatus.confirmed,
            response: {'processed': true},
            confirmed: true,
          );
          stats.confirmed++;
          await _repository.addLog(
            profileId: settings.id,
            queueId: item.id,
            level: 'info',
            event: 'inbound_processed',
            entityType: item.entityType.wire,
            entityId: item.entityId,
            message: 'Входящее событие 1С обработано',
            details: {
              'operation': item.operation.name,
              'externalId': item.externalId,
            },
            correlationId: item.correlationId,
          );
        } on _IncomingConflict catch (error) {
          await _deadLetterItem(
            item,
            error.message,
            stats,
            status: Integration1CQueueStatus.conflict,
          );
        } on ValidationException catch (error) {
          await _deadLetterItem(
            item,
            error.message,
            stats,
            status: Integration1CQueueStatus.conflict,
          );
        } on ServerException catch (error) {
          if (error.code == '23505' ||
              error.code == '23514' ||
              error.code == '23503' ||
              error.code == '22P02') {
            await _deadLetterItem(
              item,
              'Входящее событие конфликтует с данными ФитСинтез '
              '(код ${error.code})',
              stats,
              status: Integration1CQueueStatus.conflict,
            );
          } else {
            await _retryOrDead(
              item,
              stats,
              error: 'Ошибка БД при обработке входящего события (${error.code})',
            );
          }
        } catch (error, stackTrace) {
          appLog.error(
            'Ошибка обработки входящего события 1С',
            fields: {'queue_id': item.id},
            error: error,
            stackTrace: stackTrace,
          );
          await _retryOrDead(
            item,
            stats,
            error: 'Внутренняя ошибка обработки входящего события',
          );
        }
      }
      if (batch.length < limit) break;
    }
  }

  Future<void> _applyIncoming(
    Integration1CQueueItem item,
    Integration1CSettings settings,
  ) async {
    await _database.runTx((session) async {
      await session.execute(
        "SELECT set_config('fitman.integration_1c_inbound', '1', true)",
      );
      final payload = item.payload;
      final rawData = payload['data'];
      if (rawData is! Map) {
        throw const _IncomingConflict('В событии отсутствует объект data');
      }
      final data = rawData.map(
        (key, value) => MapEntry(key.toString(), value),
      );
      final externalVersion = payload['externalVersion']?.toString();
      switch (item.entityType) {
        case Integration1CEntityType.client:
          await _applyIncomingClient(
            session,
            item,
            settings,
            data,
            externalVersion,
          );
        case Integration1CEntityType.employee:
          await _applyIncomingEmployee(
            session,
            item,
            settings,
            data,
            externalVersion,
          );
        case Integration1CEntityType.equipment:
          await _applyIncomingEquipment(
            session,
            item,
            settings,
            data,
            externalVersion,
          );
        case Integration1CEntityType.payment:
          await _applyIncomingPayment(
            session,
            item,
            settings,
            data,
            externalVersion,
          );
        case Integration1CEntityType.refund:
          await _applyIncomingRefund(
            session,
            item,
            data,
            externalVersion,
          );
        case Integration1CEntityType.subscription:
          await _applyIncomingSubscription(
            session,
            item,
            settings,
            data,
            externalVersion,
          );
        case Integration1CEntityType.corporateClient:
          await _applyIncomingCorporateClient(
            session,
            item,
            data,
            externalVersion,
          );
        case Integration1CEntityType.serviceRendered:
          throw const _IncomingConflict(
            'Оказанные услуги передаются из ФитСинтез в 1С односторонне',
          );
      }
    });
  }

  Future<void> _applyIncomingClient(
    Session session,
    Integration1CQueueItem item,
    Integration1CSettings settings,
    Map<String, dynamic> data,
    String? externalVersion,
  ) async {
    if (item.operation == Integration1COperation.delete ||
        item.operation == Integration1COperation.cancel ||
        item.operation == Integration1COperation.refund) {
      throw const _IncomingConflict(
        'Клиенты принадлежат ФитСинтез: удаление и сторно из 1С не применяются',
      );
    }
    var localId = _directLocalId(data, const ['localId', 'clientId']);
    if (localId == null) {
      localId = await _mappingLocalId(
        session,
        item.profileId,
        'client',
        item.externalId,
      );
    }
    if (localId == null) {
      localId = await _matchClientByContacts(session, data);
    }
    if (localId == null) {
      throw const _IncomingConflict(
        'Клиент не найден. Сопоставьте его вручную или укажите localId/телефон/email',
      );
    }
    final client = await session.execute(
      Sql.named('''
        SELECT u.id, u.phone, u.email
          FROM users u
         WHERE u.id = CAST(@id AS uuid)
           AND EXISTS (
             SELECT 1 FROM user_roles ur JOIN roles r ON r.id = ur.role_id
              WHERE ur.user_id = u.id AND r.name = 'client'
           )
         LIMIT 1
      '''),
      parameters: {'id': localId},
    );
    if (client.isEmpty) {
      throw const _IncomingConflict('Указанный локальный клиент не найден');
    }

    final hasFields = const {
      'lastName',
      'last_name',
      'firstName',
      'first_name',
      'middleName',
      'middle_name',
      'phone',
      'email',
      'birthDate',
      'birth_date',
      'gender',
    }.any(data.containsKey);
    if (hasFields && !settings.allowClientUpdatesFrom1c) {
      throw const _IncomingConflict(
        'Обновление реквизитов клиента из 1С запрещено настройкой профиля',
      );
    }
    if (hasFields) {
      await _updateClientFields(session, localId, data);
    }
    await _saveMapping(
      session,
      profileId: item.profileId,
      entityType: 'client',
      localId: localId,
      externalId: item.externalId,
      externalCode: _text(data, 'externalCode', 'external_code'),
      externalTitle: _text(data, 'externalTitle', 'external_title') ??
          _text(data, 'fullName', 'full_name'),
      externalVersion: externalVersion,
      source: '1c',
    );
  }

  Future<String?> _matchClientByContacts(
    Session session,
    Map<String, dynamic> data,
  ) async {
    final phone = _text(data, 'phone');
    final email = _text(data, 'email');
    if ((phone == null || phone.isEmpty) && (email == null || email.isEmpty)) {
      return null;
    }
    final rows = await session.execute(
      Sql.named('''
        SELECT u.id
          FROM users u
         WHERE EXISTS (
           SELECT 1 FROM user_roles ur JOIN roles r ON r.id = ur.role_id
            WHERE ur.user_id = u.id AND r.name = 'client'
         )
           AND (
             (@phone IS NOT NULL AND @phone <> '' AND u.phone = @phone)
             OR (
               @email IS NOT NULL AND @email <> ''
               AND lower(u.email) = lower(@email)
             )
           )
         LIMIT 2
      '''),
      parameters: {'phone': phone, 'email': email},
    );
    if (rows.length > 1) {
      throw const _IncomingConflict(
        'По телефону/email найдено несколько клиентов — требуется ручное сопоставление',
      );
    }
    return rows.isEmpty ? null : rows.first[0].toString();
  }

  Future<void> _updateClientFields(
    Session session,
    String id,
    Map<String, dynamic> data,
  ) async {
    final assignments = <String>[];
    final params = <String, dynamic>{'id': id};
    void add(String column, String key, Object? value) {
      assignments.add('$column = @$key');
      params[key] = value;
    }

    if (data.containsKey('lastName') || data.containsKey('last_name')) {
      add('last_name', 'lastName', _text(data, 'lastName', 'last_name'));
    }
    if (data.containsKey('firstName') || data.containsKey('first_name')) {
      add('first_name', 'firstName', _text(data, 'firstName', 'first_name'));
    }
    if (data.containsKey('middleName') || data.containsKey('middle_name')) {
      add('middle_name', 'middleName', _text(data, 'middleName', 'middle_name'));
    }
    if (data.containsKey('phone')) {
      add('phone', 'phone', _text(data, 'phone'));
    }
    if (data.containsKey('email')) {
      add('email', 'email', _text(data, 'email'));
    }
    if (data.containsKey('birthDate') || data.containsKey('birth_date')) {
      final raw = data['birthDate'] ?? data['birth_date'];
      if (raw != null && DateTime.tryParse(raw.toString()) == null) {
        throw const _IncomingConflict('Некорректная дата рождения клиента');
      }
      add('date_of_birth', 'birthDate', raw?.toString());
    }
    if (data.containsKey('gender')) {
      final raw = data['gender'];
      int? gender;
      if (raw == null) {
        gender = null;
      } else if (raw is num) {
        if (raw != 1 && raw != 2) {
          throw const _IncomingConflict('Некорректный пол клиента');
        }
        gender = raw.toInt();
      } else {
        switch (raw.toString().toLowerCase()) {
          case 'male':
          case 'м':
          case 'мужской':
            gender = 1;
          case 'female':
          case 'ж':
          case 'женский':
            gender = 2;
          default:
            throw const _IncomingConflict('Некорректный пол клиента');
        }
      }
      add('gender', 'gender', gender);
    }
    if (assignments.isEmpty) return;

    final phone = params['phone'];
    if (phone != null) {
      final duplicate = await session.execute(
        Sql.named('''
          SELECT 1 FROM users
           WHERE phone = @phone AND id <> CAST(@id AS uuid)
           LIMIT 1
        '''),
        parameters: {'phone': phone, 'id': id},
      );
      if (duplicate.isNotEmpty) {
        throw const _IncomingConflict(
          'Телефон уже используется другим пользователем',
        );
      }
    }
    final email = params['email'];
    if (email != null) {
      final duplicate = await session.execute(
        Sql.named('''
          SELECT 1 FROM users
           WHERE lower(email) = lower(@email) AND id <> CAST(@id AS uuid)
           LIMIT 1
        '''),
        parameters: {'email': email, 'id': id},
      );
      if (duplicate.isNotEmpty) {
        throw const _IncomingConflict('Email уже используется другим пользователем');
      }
    }

    await session.execute(
      Sql.named('''
        UPDATE users
           SET ${assignments.join(', ')}, updated_at = now()
         WHERE id = CAST(@id AS uuid)
      '''),
      parameters: params,
    );
  }

  Future<void> _applyIncomingEmployee(
    Session session,
    Integration1CQueueItem item,
    Integration1CSettings settings,
    Map<String, dynamic> data,
    String? externalVersion,
  ) async {
    if (item.operation == Integration1COperation.delete ||
        item.operation == Integration1COperation.cancel ||
        item.operation == Integration1COperation.refund) {
      throw const _IncomingConflict(
        'Сотрудники принадлежат ФитСинтезу: удаление и сторно из 1С не применяются',
      );
    }
    var localId = _directLocalId(data, const ['localId', 'employeeId']);
    if (localId == null) {
      localId = await _mappingLocalId(
        session,
        item.profileId,
        'employee',
        item.externalId,
      );
    }
    if (localId == null) {
      localId = await _matchEmployeeByContacts(session, data);
    }
    if (localId == null) {
      throw const _IncomingConflict(
        'Сотрудник не найден. Сопоставьте его вручную или укажите localId/телефон/email',
      );
    }
    final employee = await session.execute(
      Sql.named('''
        SELECT u.id
          FROM users u
         WHERE u.id = CAST(@id AS uuid)
           AND EXISTS (
             SELECT 1 FROM user_roles ur JOIN roles r ON r.id = ur.role_id
              WHERE ur.user_id = u.id
                AND r.name IN ('admin', 'manager', 'trainer', 'instructor', 'executor')
           )
         LIMIT 1
      '''),
      parameters: {'id': localId},
    );
    if (employee.isEmpty) {
      throw const _IncomingConflict('Указанный локальный сотрудник не найден');
    }

    final hasFields = const {
      'lastName',
      'last_name',
      'firstName',
      'first_name',
      'middleName',
      'middle_name',
      'phone',
      'email',
      'birthDate',
      'birth_date',
      'gender',
    }.any(data.containsKey);
    if (hasFields && !settings.allowEmployeeUpdatesFrom1c) {
      throw const _IncomingConflict(
        'Обновление реквизитов сотрудника из 1С запрещено настройкой профиля',
      );
    }
    if (data.containsKey('archived') || data.containsKey('roles')) {
      throw const _IncomingConflict(
        'Архивация и состав ролей сотрудника из 1С не изменяются',
      );
    }
    if (hasFields) {
      await _updateClientFields(session, localId, data);
    }
    await _saveMapping(
      session,
      profileId: item.profileId,
      entityType: 'employee',
      localId: localId,
      externalId: item.externalId,
      externalCode: _text(data, 'externalCode', 'external_code'),
      externalTitle: _text(data, 'externalTitle', 'external_title') ??
          _text(data, 'fullName', 'full_name'),
      externalVersion: externalVersion,
      source: '1c',
    );
  }

  Future<String?> _matchEmployeeByContacts(
    Session session,
    Map<String, dynamic> data,
  ) async {
    final phone = _text(data, 'phone');
    final email = _text(data, 'email');
    if ((phone == null || phone.isEmpty) && (email == null || email.isEmpty)) {
      return null;
    }
    final rows = await session.execute(
      Sql.named('''
        SELECT u.id
          FROM users u
         WHERE EXISTS (
           SELECT 1 FROM user_roles ur JOIN roles r ON r.id = ur.role_id
            WHERE ur.user_id = u.id
              AND r.name IN ('admin', 'manager', 'trainer', 'instructor', 'executor')
         )
           AND (
             (@phone IS NOT NULL AND @phone <> '' AND u.phone = @phone)
             OR (
               @email IS NOT NULL AND @email <> ''
               AND lower(u.email) = lower(@email)
             )
           )
         LIMIT 2
      '''),
      parameters: {'phone': phone, 'email': email},
    );
    if (rows.length > 1) {
      throw const _IncomingConflict(
        'По телефону/email найдено несколько сотрудников — требуется ручное сопоставление',
      );
    }
    return rows.isEmpty ? null : rows.first[0].toString();
  }

  Future<void> _applyIncomingEquipment(
    Session session,
    Integration1CQueueItem item,
    Integration1CSettings settings,
    Map<String, dynamic> data,
    String? externalVersion,
  ) async {
    if (item.operation == Integration1COperation.delete ||
        item.operation == Integration1COperation.cancel ||
        item.operation == Integration1COperation.refund) {
      throw const _IncomingConflict(
        'Оборудование принадлежит ФитСинтезу: удаление и сторно из 1С не применяются',
      );
    }
    if (data.containsKey('archived') || data.containsKey('archivedAt')) {
      throw const _IncomingConflict(
        'Архивация оборудования из 1С не изменяется',
      );
    }
    var localId = _directLocalId(data, const ['localId', 'equipmentId']);
    if (localId == null) {
      localId = await _mappingLocalId(
        session,
        item.profileId,
        'equipment',
        item.externalId,
      );
    }
    if (localId == null) {
      final inventory = _text(data, 'inventoryNumber', 'inventory_number');
      if (inventory != null && inventory.isNotEmpty) {
        final rows = await session.execute(
          Sql.named('''
            SELECT id FROM equipment_items
             WHERE inventory_number = @inventory
             LIMIT 2
          '''),
          parameters: {'inventory': inventory},
        );
        if (rows.length > 1) {
          throw const _IncomingConflict(
            'Инвентарный номер неоднозначен — требуется ручное сопоставление',
          );
        }
        if (rows.isNotEmpty) localId = rows.first[0].toString();
      }
    }
    if (localId == null) {
      throw const _IncomingConflict(
        'Оборудование не найдено. Сопоставьте его вручную или укажите '
        'localId/инвентарный номер',
      );
    }
    final equipment = await session.execute(
      Sql.named(
        'SELECT id FROM equipment_items WHERE id = CAST(@id AS uuid) LIMIT 1',
      ),
      parameters: {'id': localId},
    );
    if (equipment.isEmpty) {
      throw const _IncomingConflict('Указанное локальное оборудование не найдено');
    }

    final hasFields = const {
      'inventoryNumber',
      'inventory_number',
      'typeId',
      'type_id',
      'typeName',
      'type_name',
      'serialNumber',
      'serial_number',
      'model',
      'manufacturer',
      'roomId',
      'room_id',
      'roomName',
      'room_name',
      'placementNote',
      'placement_note',
      'status',
      'conditionRating',
      'condition_rating',
      'conditionNotes',
      'condition_notes',
      'bookable',
      'nextMaintenanceDate',
      'next_maintenance_date',
      'lastMaintenanceDate',
      'last_maintenance_date',
      'maintenanceNotes',
      'maintenance_notes',
      'purchaseDate',
      'purchase_date',
      'purchasePrice',
      'purchase_price',
      'supplier',
      'warrantyMonths',
      'warranty_months',
      'usageHours',
      'usage_hours',
      'lastUsedDate',
      'last_used_date',
      'note',
    }.any(data.containsKey);
    if (hasFields && !settings.allowEquipmentUpdatesFrom1c) {
      throw const _IncomingConflict(
        'Обновление оборудования из 1С запрещено настройкой профиля',
      );
    }
    if (hasFields) {
      await _updateEquipmentFields(session, localId, data);
    }
    await _saveMapping(
      session,
      profileId: item.profileId,
      entityType: 'equipment',
      localId: localId,
      externalId: item.externalId,
      externalCode: _text(data, 'externalCode', 'external_code'),
      externalTitle: _text(data, 'externalTitle', 'external_title') ??
          _text(data, 'inventoryNumber', 'inventory_number'),
      externalVersion: externalVersion,
      source: '1c',
    );
  }

  Future<void> _updateEquipmentFields(
    Session session,
    String id,
    Map<String, dynamic> data,
  ) async {
    final assignments = <String>[];
    final params = <String, dynamic>{'id': id};
    void add(String column, String key, Object? value) {
      assignments.add('$column = @$key');
      params[key] = value;
    }

    bool has(String camel, [String? snake]) =>
        data.containsKey(camel) ||
        (snake != null && data.containsKey(snake));
    String? text(String camel, [String? snake]) =>
        _text(data, camel, snake);

    if (has('inventoryNumber', 'inventory_number')) {
      final value = text('inventoryNumber', 'inventory_number');
      if (value == null || value.trim().isEmpty) {
        throw const _IncomingConflict('Инвентарный номер не может быть пустым');
      }
      final duplicate = await session.execute(
        Sql.named('''
          SELECT 1 FROM equipment_items
           WHERE inventory_number = @inventory
             AND id <> CAST(@id AS uuid)
           LIMIT 1
        '''),
        parameters: {'inventory': value, 'id': id},
      );
      if (duplicate.isNotEmpty) {
        throw const _IncomingConflict(
          'Инвентарный номер уже используется другим оборудованием',
        );
      }
      add('inventory_number', 'inventoryNumber', value);
    }

    if (has('typeId', 'type_id')) {
      final value = text('typeId', 'type_id');
      if (value == null) {
        throw const _IncomingConflict('ID типа оборудования не может быть пустым');
      }
      final rows = await session.execute(
        Sql.named(
          'SELECT 1 FROM equipment_types WHERE id = CAST(@id AS uuid) LIMIT 1',
        ),
        parameters: {'id': value},
      );
      if (rows.isEmpty) {
        throw const _IncomingConflict('Тип оборудования из 1С не найден');
      }
      add('type_id', 'typeId', value);
    } else if (has('typeName', 'type_name')) {
      final value = text('typeName', 'type_name');
      if (value == null) {
        throw const _IncomingConflict('Название типа оборудования не может быть пустым');
      }
      final rows = await session.execute(
        Sql.named('''
          SELECT id FROM equipment_types
           WHERE lower(name) = lower(@name)
           LIMIT 2
        '''),
        parameters: {'name': value},
      );
      if (rows.isEmpty) {
        throw _IncomingConflict('Тип оборудования «$value» не найден');
      }
      if (rows.length > 1) {
        throw const _IncomingConflict(
          'Название типа оборудования неоднозначно — требуется сопоставление',
        );
      }
      add('type_id', 'typeIdResolved', rows.first[0].toString());
    }

    if (has('roomId', 'room_id')) {
      final value = text('roomId', 'room_id');
      if (value != null) {
        final rows = await session.execute(
          Sql.named('SELECT 1 FROM rooms WHERE id = CAST(@id AS uuid) LIMIT 1'),
          parameters: {'id': value},
        );
        if (rows.isEmpty) {
          throw const _IncomingConflict('Помещение из 1С не найдено');
        }
      }
      add('room_id', 'roomId', value == null ? null : value);
    } else if (has('roomName', 'room_name')) {
      final value = text('roomName', 'room_name');
      if (value == null) {
        add('room_id', 'roomId', null);
      } else {
        final rows = await session.execute(
          Sql.named('''
            SELECT id FROM rooms
             WHERE lower(name) = lower(@name) AND archived_at IS NULL
             LIMIT 2
          '''),
          parameters: {'name': value},
        );
        if (rows.isEmpty) {
          throw _IncomingConflict('Помещение «$value» не найдено');
        }
        if (rows.length > 1) {
          throw const _IncomingConflict(
            'Название помещения неоднозначно — требуется сопоставление',
          );
        }
        add('room_id', 'roomIdResolved', rows.first[0].toString());
      }
    }

    const textFields = <String, (String, String?)>{
      'serialNumber': ('serial_number', 'serial_number'),
      'model': ('model', null),
      'manufacturer': ('manufacturer', null),
      'placementNote': ('placement_note', 'placement_note'),
      'conditionNotes': ('condition_notes', 'condition_notes'),
      'maintenanceNotes': ('maintenance_notes', 'maintenance_notes'),
      'supplier': ('supplier', null),
      'note': ('note', null),
    };
    for (final entry in textFields.entries) {
      final snake = entry.value.$2;
      if (has(entry.key, snake)) {
        add(
          entry.value.$1,
          entry.key,
          text(entry.key, snake),
        );
      }
    }

    if (has('status')) {
      add('status', 'status', _incomingEquipmentStatus(data['status']));
    }
    if (has('conditionRating', 'condition_rating')) {
      final raw = data['conditionRating'] ?? data['condition_rating'];
      final parsed = _asIntOrNull(raw);
      if (parsed == null || parsed < 1 || parsed > 5) {
        throw const _IncomingConflict('Оценка состояния должна быть от 1 до 5');
      }
      add('condition_rating', 'conditionRating', parsed.toInt());
    }
    if (has('bookable')) {
      add('bookable', 'bookable', _incomingBool(data['bookable']));
    }
    const dateFields = <String, (String, String?)>{
      'nextMaintenanceDate': ('next_maintenance_date', 'next_maintenance_date'),
      'lastMaintenanceDate': ('last_maintenance_date', 'last_maintenance_date'),
      'purchaseDate': ('purchase_date', 'purchase_date'),
      'lastUsedDate': ('last_used_date', 'last_used_date'),
    };
    for (final entry in dateFields.entries) {
      final snake = entry.value.$2;
      if (has(entry.key, snake)) {
        final raw = text(entry.key, snake);
        DateTime? parsed;
        if (raw != null && raw.isNotEmpty) {
          parsed = DateTime.tryParse(raw);
          if (parsed == null) {
            throw _IncomingConflict(
              'Некорректная дата оборудования: «$raw»',
            );
          }
        }
        add(entry.value.$1, entry.key, parsed?.toIso8601String());
      }
    }
    if (has('purchasePrice', 'purchase_price')) {
      final value = _amount(data['purchasePrice'] ?? data['purchase_price']);
      add('purchase_price', 'purchasePrice', value);
    }
    if (has('warrantyMonths', 'warranty_months')) {
      final value = _asIntOrNull(
        data['warrantyMonths'] ?? data['warranty_months'],
      );
      if (value == null || value < 0) {
        throw const _IncomingConflict('Некорректный срок гарантии');
      }
      add('warranty_months', 'warrantyMonths', value.toInt());
    }
    if (has('usageHours', 'usage_hours')) {
      final value = _asIntOrNull(data['usageHours'] ?? data['usage_hours']);
      if (value == null || value < 0) {
        throw const _IncomingConflict('Некорректная нагрузка оборудования');
      }
      add('usage_hours', 'usageHours', value.toInt());
    }

    if (assignments.isEmpty) return;
    await session.execute(
      Sql.named('''
        UPDATE equipment_items
           SET ${assignments.join(', ')}, updated_at = now()
         WHERE id = CAST(@id AS uuid)
      '''),
      parameters: params,
    );
  }

  int _incomingEquipmentStatus(Object? raw) {
    if (raw is num) {
      final value = raw.toInt();
      if (value >= 0 && value <= 5) return value;
    }
    final value = raw?.toString().trim().toLowerCase().replaceAll('ё', 'е');
    final result = switch (value) {
      'available' || 'доступно' => 0,
      'inuse' || 'in_use' || 'используется' || 'в использовании' => 1,
      'reserved' || 'забронировано' => 2,
      'maintenance' || 'на то' || 'обслуживание' => 3,
      'outoforder' || 'out_of_order' || 'неисправно' => 4,
      'storage' || 'на складе' => 5,
      _ => null,
    };
    if (result == null) {
      throw const _IncomingConflict('Неизвестный статус оборудования из 1С');
    }
    return result;
  }

  bool _incomingBool(Object? raw) {
    if (raw is bool) return raw;
    if (raw is num) return raw != 0;
    final value = raw?.toString().trim().toLowerCase();
    if (value == 'true' || value == '1' || value == 'да') return true;
    if (value == 'false' || value == '0' || value == 'нет') return false;
    throw const _IncomingConflict('Ожидалось логическое значение');
  }

  Future<void> _applyIncomingPayment(
    Session session,
    Integration1CQueueItem item,
    Integration1CSettings settings,
    Map<String, dynamic> data,
    String? externalVersion,
  ) async {
    final externalId = item.externalId;
    if (externalId == null || externalId.isEmpty) {
      throw const _IncomingConflict('Для платежа обязателен externalId');
    }
    if (item.operation != Integration1COperation.create &&
        item.operation != Integration1COperation.update) {
      throw const _IncomingConflict(
        'Для платежа поддерживаются только create и update (подтверждение)',
      );
    }

    var localPaymentId = await _mappingLocalId(
      session,
      item.profileId,
      'payment',
      externalId,
    );
    localPaymentId ??= _directLocalId(
      data,
      const ['localPaymentId', 'local_payment_id', 'paymentId'],
    );

    if (localPaymentId != null) {
      await _confirmIncomingPayment(
        session,
        item,
        data,
        localPaymentId,
        externalId,
        externalVersion,
      );
      return;
    }
    if (item.operation == Integration1COperation.update) {
      throw const _IncomingConflict(
        'Локальный платёж для подтверждения не найден. Сопоставьте платёж вручную',
      );
    }

    // Создание платежа, принятого в 1С.
    final existingByExternal = await session.execute(
      Sql.named('SELECT id FROM payments WHERE external_id = @externalId LIMIT 1'),
      parameters: {'externalId': externalId},
    );
    if (existingByExternal.isNotEmpty) {
      final existingId = existingByExternal.first[0].toString();
      await _confirmIncomingPayment(
        session,
        item,
        data,
        existingId,
        externalId,
        externalVersion,
      );
      return;
    }

    String? purchaseId = _directLocalId(
      data,
      const ['purchaseId', 'purchase_id', 'subscriptionId'],
    );
    if (purchaseId == null) {
      final purchaseExternal = _text(data, 'purchaseExternalId', 'purchase_external_id');
      if (purchaseExternal != null && purchaseExternal.isNotEmpty) {
        purchaseId = await _mappingLocalId(
          session,
          item.profileId,
          'subscription',
          purchaseExternal,
        );
      }
    }
    Map<String, dynamic>? purchase;
    if (purchaseId != null) {
      final rows = await session.execute(
        Sql.named('''
          SELECT id, client_id, payment_status, status, final_price
            FROM service_purchases
           WHERE id = CAST(@id AS uuid)
           FOR UPDATE
        '''),
        parameters: {'id': purchaseId},
      );
      if (rows.isEmpty) {
        throw const _IncomingConflict('Оформленная услуга для платежа не найдена');
      }
      purchase = rows.first.toColumnMap();
    }

    var clientId = await _resolveIncomingClientId(
      session,
      item.profileId,
      data,
    );
    if (clientId == null && purchase != null) {
      clientId = purchase['client_id'].toString();
    }
    if (clientId == null) {
      throw const _IncomingConflict(
        'Не удалось определить клиента платежа из 1С',
      );
    }
    if (purchase != null && purchase['client_id'].toString() != clientId) {
      throw const _IncomingConflict(
        'Платёж и оформленная услуга относятся к разным клиентам',
      );
    }

    final amount = _amount(data['amount']);
    if (amount == null || amount <= 0) {
      throw const _IncomingConflict('Сумма платежа из 1С должна быть больше нуля');
    }
    if (purchase != null) {
      final purchaseStatus = _asInt(purchase['status']);
      if (purchaseStatus == 5 || purchaseStatus == 6) {
        throw const _IncomingConflict(
          'Нельзя принять оплату по отменённой или возвращённой услуге',
        );
      }
      if (_asInt(purchase['payment_status']) == 1) {
        // Оплата уже зафиксирована. Если это тот же внешний платёж,
        // он найден выше; иначе это двойная проводка.
        throw const _IncomingConflict(
          'Оформленная услуга уже оплачена — платёж из 1С не создаёт вторую проводку',
        );
      }
      final paid = await session.execute(
        Sql.named('''
          SELECT 1 FROM payments
           WHERE purchase_id = CAST(@purchaseId AS uuid)
             AND status IN (1, 3)
           LIMIT 1
        '''),
        parameters: {'purchaseId': purchaseId},
      );
      if (paid.isNotEmpty) {
        throw const _IncomingConflict(
          'По оформленной услуге уже есть платёж — требуется ручная сверка',
        );
      }
      final expected = _amount(purchase['final_price']);
      if (expected != null && (expected - amount).abs() > 0.009) {
        throw _IncomingConflict(
          'Сумма платежа 1С ($amount) не совпадает со стоимостью услуги ($expected)',
        );
      }
    }

    final method = _paymentMethod(data);
    if (method == null) {
      throw const _IncomingConflict(
        'Не удалось определить способ оплаты платежа из 1С',
      );
    }
    final currency = (_text(data, 'currency') ?? 'RUB').toUpperCase();
    if (currency.length != 3) {
      throw const _IncomingConflict('Некорректная валюта платежа');
    }
    final documentNumber = _text(data, 'documentNumber', 'document_number');
    final purpose = _text(data, 'purpose') ?? 'Оплата из 1С';
    final inserted = await session.execute(
      Sql.named('''
        INSERT INTO payments (
          client_id, purchase_id, amount, currency, method, source_system,
          document_number, status, external_id, purpose
        ) VALUES (
          CAST(@clientId AS uuid), CAST(@purchaseId AS uuid), @amount,
          @currency, @method, 4, @documentNumber, 1, @externalId,
          @purpose
        )
        RETURNING id
      '''),
      parameters: {
        'clientId': clientId,
        'purchaseId': purchaseId,
        'amount': amount,
        'currency': currency,
        'method': method,
        'documentNumber': documentNumber,
        'externalId': externalId,
        'purpose': purpose,
      },
    );
    final paymentId = inserted.first[0].toString();
    if (purchaseId != null) {
      await session.execute(
        Sql.named('''
          UPDATE service_purchases
             SET payment_status = 1, payment_source = 4, updated_at = now()
           WHERE id = CAST(@id AS uuid)
        '''),
        parameters: {'id': purchaseId},
      );
    }
    await _saveMapping(
      session,
      profileId: item.profileId,
      entityType: 'payment',
      localId: paymentId,
      externalId: externalId,
      externalCode: documentNumber,
      externalVersion: externalVersion,
      source: '1c',
    );
  }

  Future<void> _confirmIncomingPayment(
    Session session,
    Integration1CQueueItem item,
    Map<String, dynamic> data,
    String localPaymentId,
    String externalId,
    String? externalVersion,
  ) async {
    final paymentRows = await session.execute(
      Sql.named('''
        SELECT id, external_id FROM payments
         WHERE id = CAST(@id AS uuid) LIMIT 1
      '''),
      parameters: {'id': localPaymentId},
    );
    if (paymentRows.isEmpty) {
      throw const _IncomingConflict('Локальный платёж для подтверждения не найден');
    }
    final existingExternal = paymentRows.first[1]?.toString();
    if (existingExternal != null && existingExternal != externalId) {
      throw const _IncomingConflict(
        'Платёж уже связан с другим документом 1С',
      );
    }
    final duplicate = await session.execute(
      Sql.named('''
        SELECT 1 FROM payments
         WHERE external_id = @externalId AND id <> CAST(@id AS uuid)
         LIMIT 1
      '''),
      parameters: {'id': localPaymentId, 'externalId': externalId},
    );
    if (duplicate.isNotEmpty) {
      throw const _IncomingConflict(
        'Документ 1С уже привязан к другому платежу',
      );
    }
    final documentNumber = _text(data, 'documentNumber', 'document_number');
    final documentDate = _parseDate(
      _text(data, 'documentDate', 'document_date'),
    );
    await session.execute(
      Sql.named('''
        UPDATE payments SET
          external_id = COALESCE(external_id, @externalId),
          external_document_number = COALESCE(@documentNumber, external_document_number),
          external_document_date = COALESCE(@documentDate, external_document_date),
          external_posted_at = now(),
          updated_at = now()
        WHERE id = CAST(@id AS uuid)
      '''),
      parameters: {
        'id': localPaymentId,
        'externalId': externalId,
        'documentNumber': documentNumber,
        'documentDate': documentDate,
      },
    );
    await _saveMapping(
      session,
      profileId: item.profileId,
      entityType: 'payment',
      localId: localPaymentId,
      externalId: externalId,
      externalCode: documentNumber,
      externalVersion: externalVersion,
      source: '1c',
    );
  }

  Future<String?> _resolveIncomingClientId(
    Session session,
    String profileId,
    Map<String, dynamic> data,
  ) async {
    final direct = _directLocalId(data, const ['localClientId', 'clientId']);
    if (direct != null) return direct;
    final externalClient = _text(data, 'clientExternalId', 'client_external_id');
    if (externalClient != null && externalClient.isNotEmpty) {
      final mapped = await _mappingLocalId(
        session,
        profileId,
        'client',
        externalClient,
      );
      if (mapped != null) return mapped;
    }
    return _matchClientByContacts(session, data);
  }

  Future<void> _applyIncomingRefund(
    Session session,
    Integration1CQueueItem item,
    Map<String, dynamic> data,
    String? externalVersion,
  ) async {
    if (item.operation != Integration1COperation.update) {
      throw const _IncomingConflict(
        'Возврат создаётся в ФитСинтез; из 1С принимается только подтверждение',
      );
    }
    var localId = await _mappingLocalId(
      session,
      item.profileId,
      'refund',
      item.externalId,
    );
    localId ??= _directLocalId(
      data,
      const ['localRefundId', 'local_refund_id', 'refundId'],
    );
    if (localId == null) {
      throw const _IncomingConflict('Локальный возврат для подтверждения не найден');
    }
    final rows = await session.execute(
      Sql.named('''
        SELECT id, external_id FROM service_refunds
         WHERE id = CAST(@id AS uuid) LIMIT 1
      '''),
      parameters: {'id': localId},
    );
    if (rows.isEmpty) {
      throw const _IncomingConflict('Локальный возврат не найден');
    }
    final documentNumber = _text(data, 'documentNumber', 'document_number');
    final documentDate = _parseDate(_text(data, 'documentDate', 'document_date'));
    await session.execute(
      Sql.named('''
        UPDATE service_refunds SET
          external_id = COALESCE(external_id, @externalId),
          external_document_number = COALESCE(@documentNumber, external_document_number),
          external_document_date = COALESCE(@documentDate, external_document_date),
          external_posted_at = now(),
          updated_at = now()
        WHERE id = CAST(@id AS uuid)
      '''),
      parameters: {
        'id': localId,
        'externalId': item.externalId,
        'documentNumber': documentNumber,
        'documentDate': documentDate,
      },
    );
    await _saveMapping(
      session,
      profileId: item.profileId,
      entityType: 'refund',
      localId: localId,
      externalId: item.externalId,
      externalCode: documentNumber,
      externalVersion: externalVersion,
      source: '1c',
    );
  }

  Future<void> _applyIncomingSubscription(
    Session session,
    Integration1CQueueItem item,
    Integration1CSettings settings,
    Map<String, dynamic> data,
    String? externalVersion,
  ) async {
    if (item.operation == Integration1COperation.delete) {
      throw const _IncomingConflict(
        'Удаление абонемента из 1С не применяется',
      );
    }
    var localId = await _mappingLocalId(
      session,
      item.profileId,
      'subscription',
      item.externalId,
    );
    localId ??= _directLocalId(
      data,
      const ['localId', 'subscriptionId', 'subscription_id', 'purchaseId', 'cardId'],
    );
    if (localId == null) {
      throw const _IncomingConflict(
        'Абонемент/карта не найдены. Сопоставьте запись вручную',
      );
    }
    final purchaseRows = await session.execute(
      Sql.named('''
        SELECT id, status, payment_status FROM service_purchases
         WHERE id = CAST(@id AS uuid) LIMIT 1
      '''),
      parameters: {'id': localId},
    );
    final cardRows = purchaseRows.isEmpty
        ? await session.execute(
            Sql.named('''
              SELECT id, status, payment_status FROM client_club_cards
               WHERE id = CAST(@id AS uuid) LIMIT 1
            '''),
            parameters: {'id': localId},
          )
        : const <ResultRow>[];
    if (purchaseRows.isEmpty && cardRows.isEmpty) {
      throw const _IncomingConflict(
        'Локальный абонемент или клубная карта не найдены',
      );
    }
    final isPurchase = purchaseRows.isNotEmpty;
    final row = (isPurchase ? purchaseRows : cardRows).first.toColumnMap();

    final wantsBusinessChange = const {
      'status',
      'statusCode',
      'status_code',
      'statusName',
      'paymentStatus',
      'payment_status',
      'paymentSource',
      'payment_source',
      'expiryDate',
      'expiry_date',
    }.any(data.containsKey);
    final operationStatus = item.operation == Integration1COperation.cancel
        ? 5
        : item.operation == Integration1COperation.refund
            ? 6
            : null;
    if ((wantsBusinessChange || operationStatus != null) &&
        !settings.allowSubscriptionUpdatesFrom1c) {
      throw const _IncomingConflict(
        'Изменение статуса, срока или оплаты абонемента из 1С запрещено '
        'настройкой профиля',
      );
    }

    final assignments = <String>[];
    final params = <String, dynamic>{'id': localId};
    void add(String column, String key, Object? value) {
      assignments.add('$column = @$key');
      params[key] = value;
    }

    if (data.containsKey('status') ||
        data.containsKey('statusCode') ||
        data.containsKey('status_code')) {
      final rawStatus = data['status'] ?? data['statusCode'] ?? data['status_code'];
      if (rawStatus is String) {
        final parsed = _subscriptionStatusCode(rawStatus);
        if (parsed == null) {
          throw const _IncomingConflict('Неизвестный статус абонемента из 1С');
        }
        add('status', 'status', parsed);
      } else {
        final parsed = _asIntOrNull(rawStatus);
        if (parsed == null || parsed < 0 || parsed > 6) {
          throw const _IncomingConflict('Некорректный статус абонемента из 1С');
        }
        add('status', 'status', parsed);
      }
    } else if (operationStatus != null) {
      add('status', 'status', operationStatus);
    }
    if (data.containsKey('paymentStatus') ||
        data.containsKey('payment_status')) {
      final parsed = _asIntOrNull(
        data['paymentStatus'] ?? data['payment_status'],
      );
      if (parsed == null || parsed < 0 || parsed > 2) {
        throw const _IncomingConflict('Некорректный статус оплаты из 1С');
      }
      add('payment_status', 'paymentStatus', parsed);
    }
    if (data.containsKey('paymentSource') ||
        data.containsKey('payment_source')) {
      final source = _paymentSourceCode(
        data['paymentSource'] ?? data['payment_source'],
      );
      if (source == null) {
        throw const _IncomingConflict('Неизвестный источник оплаты из 1С');
      }
      add('payment_source', 'paymentSource', source);
    }
    if (data.containsKey('expiryDate') || data.containsKey('expiry_date')) {
      final raw = data['expiryDate'] ?? data['expiry_date'];
      final date = raw == null ? null : DateTime.tryParse(raw.toString());
      if (raw != null && date == null) {
        throw const _IncomingConflict('Некорректная дата окончания абонемента');
      }
      if (isPurchase) {
        add('expiry_date', 'expiryDate', date);
        add('actual_expiry_date', 'actualExpiryDate', date);
      } else {
        add('expires_at', 'expiryDate', date);
      }
    }
    final documentNumber = _text(data, 'documentNumber', 'document_number');
    final documentDate = _parseDate(_text(data, 'documentDate', 'document_date'));
    if (documentNumber != null) {
      if (isPurchase) {
        add('external_document_number', 'documentNumber', documentNumber);
        add('invoice_number', 'invoiceNumber', documentNumber);
      } else {
        add('external_document_number', 'documentNumber', documentNumber);
      }
    }
    if (documentDate != null) {
      add('external_document_date', 'documentDate', documentDate);
    }
    if (documentNumber != null || documentDate != null) {
      assignments.add('external_posted_at = now()');
    }
    if (assignments.isNotEmpty) {
      assignments.add('updated_at = now()');
      await session.execute(
        Sql.named('''
          UPDATE ${isPurchase ? 'service_purchases' : 'client_club_cards'}
             SET ${assignments.join(', ')}
           WHERE id = CAST(@id AS uuid)
        '''),
        parameters: params,
      );
    }
    await _saveMapping(
      session,
      profileId: item.profileId,
      entityType: 'subscription',
      localId: localId,
      externalId: item.externalId,
      externalCode: documentNumber,
      externalVersion: externalVersion,
      source: '1c',
    );
    // row читается для проверки существования; статус используется только
    // в запросах выше. Переменная оставлена, чтобы не делать лишний SELECT.
    row['id'];
  }

  Future<void> _applyIncomingCorporateClient(
    Session session,
    Integration1CQueueItem item,
    Map<String, dynamic> data,
    String? externalVersion,
  ) async {
    if (item.operation == Integration1COperation.delete) {
      throw const _IncomingConflict(
        'Архивация корпоративного клиента из 1С не применяется',
      );
    }
    var localId = await _mappingLocalId(
      session,
      item.profileId,
      'corporate_client',
      item.externalId,
    );
    localId ??= _directLocalId(
      data,
      const ['localId', 'partnerCompanyId', 'partner_company_id'],
    );
    if (localId == null) {
      throw const _IncomingConflict(
        'Корпоративный клиент не найден. Сопоставьте организацию вручную',
      );
    }
    final rows = await session.execute(
      Sql.named('''
        SELECT 1 FROM partner_companies
         WHERE id = CAST(@id AS uuid) LIMIT 1
      '''),
      parameters: {'id': localId},
    );
    if (rows.isEmpty) {
      throw const _IncomingConflict('Корпоративный клиент не найден');
    }
    await _saveMapping(
      session,
      profileId: item.profileId,
      entityType: 'corporate_client',
      localId: localId,
      externalId: item.externalId,
      externalCode: _text(data, 'externalCode', 'external_code'),
      externalTitle: _text(data, 'name', 'externalTitle') ??
          _text(data, 'externalTitle', 'external_title'),
      externalVersion: externalVersion,
      source: '1c',
    );
  }

  Future<void> _saveMapping(
    Session session, {
    required String profileId,
    required String entityType,
    required String localId,
    required String? externalId,
    String? externalCode,
    String? externalTitle,
    String? externalVersion,
    required String source,
  }) async {
    if (externalId == null || externalId.isEmpty) return;
    final conflict = await session.execute(
      Sql.named('''
        SELECT local_id FROM integration_1c_mappings
         WHERE profile_id = CAST(@profileId AS uuid)
           AND entity_type = @entityType
           AND external_id = @externalId
           AND local_id <> @localId
         LIMIT 1
      '''),
      parameters: {
        'profileId': profileId,
        'entityType': entityType,
        'externalId': externalId,
        'localId': localId,
      },
    );
    if (conflict.isNotEmpty) {
      throw _IncomingConflict(
        'Внешний идентификатор 1С уже сопоставлен с другой локальной записью',
      );
    }
    await session.execute(
      Sql.named('''
        INSERT INTO integration_1c_mappings (
          profile_id, entity_type, local_id, external_id, external_code,
          external_title, external_version, sync_status, last_source,
          last_synced_at
        ) VALUES (
          CAST(@profileId AS uuid), @entityType, @localId, @externalId,
          @externalCode, @externalTitle, @externalVersion, 'synced',
          @source, now()
        )
        ON CONFLICT (profile_id, entity_type, local_id) DO UPDATE SET
          external_id = EXCLUDED.external_id,
          external_code = COALESCE(EXCLUDED.external_code, integration_1c_mappings.external_code),
          external_title = COALESCE(EXCLUDED.external_title, integration_1c_mappings.external_title),
          external_version = COALESCE(EXCLUDED.external_version, integration_1c_mappings.external_version),
          sync_status = 'synced',
          last_source = EXCLUDED.last_source,
          last_synced_at = now(),
          updated_at = now()
      '''),
      parameters: {
        'profileId': profileId,
        'entityType': entityType,
        'localId': localId,
        'externalId': externalId,
        'externalCode': externalCode,
        'externalTitle': externalTitle,
        'externalVersion': externalVersion,
        'source': source,
      },
    );
  }

  Future<String?> _mappingLocalId(
    Session session,
    String profileId,
    String entityType,
    String? externalId,
  ) async {
    if (externalId == null || externalId.isEmpty) return null;
    final rows = await session.execute(
      Sql.named('''
        SELECT local_id FROM integration_1c_mappings
         WHERE profile_id = CAST(@profileId AS uuid)
           AND entity_type = @entityType
           AND external_id = @externalId
         LIMIT 1
      '''),
      parameters: {
        'profileId': profileId,
        'entityType': entityType,
        'externalId': externalId,
      },
    );
    return rows.isEmpty ? null : rows.first[0].toString();
  }

  // -------------------------------------------------------------------------
  // Разбор ответов и значений
  // -------------------------------------------------------------------------

  Map<String, Map<String, dynamic>> _resultsByKey(
    Object? rawResults,
    List<Integration1CQueueItem> items,
  ) {
    final result = <String, Map<String, dynamic>>{};
    if (rawResults is List) {
      for (final item in rawResults) {
        if (item is Map) {
          final map = item.map(
            (key, value) => MapEntry(key.toString(), value),
          );
          final key = map['idempotencyKey']?.toString() ??
              map['idempotency_key']?.toString();
          if (key != null) result[key] = map;
        }
      }
      return result;
    }
    if (rawResults is Map) {
      for (final entry in rawResults.entries) {
        if (entry.value is Map) {
          result[entry.key.toString()] = (entry.value as Map).map(
            (key, value) => MapEntry(key.toString(), value),
          );
        }
      }
    }
    return result;
  }

  String _responseError(Integration1CTransportResponse response) {
    if (response.error != null && response.error!.isNotEmpty) {
      return Integration1CDataMasker.maskText(response.error!) ?? 'Ошибка запроса';
    }
    final body = response.body;
    if (body != null) {
      final error = body['error'];
      if (error is Map && error['message'] != null) {
        return '${error['message']} (HTTP ${response.httpStatus})';
      }
      if (error is String && error.isNotEmpty) {
        return '$error (HTTP ${response.httpStatus})';
      }
      if (body['message'] != null) {
        return '${body['message']} (HTTP ${response.httpStatus})';
      }
    }
    if (response.httpStatus == 401 || response.httpStatus == 403) {
      return '1С отклонила авторизацию (HTTP ${response.httpStatus})';
    }
    if (response.httpStatus == 429) {
      return '1С ограничила частоту запросов (HTTP 429)';
    }
    if (response.httpStatus >= 500) {
      return 'Ошибка на стороне 1С (HTTP ${response.httpStatus})';
    }
    return 'Запрос к 1С отклонён (HTTP ${response.httpStatus})';
  }

  String? _resultError(Map<String, dynamic> result) {
    final error = result['error'];
    if (error is Map && error['message'] != null) {
      return error['message'].toString();
    }
    if (error is String && error.isNotEmpty) return error;
    if (result['message'] != null) return result['message'].toString();
    return null;
  }

  bool _resultRetryable(Map<String, dynamic> result) {
    if (result['retryable'] == true) return true;
    final error = result['error'];
    return error is Map && error['retryable'] == true;
  }

  String? _resultString(Map<String, dynamic> result, String key, String alt) {
    final value = result[key] ?? result[alt];
    if (value == null) return null;
    final text = value.toString();
    return text.isEmpty ? null : text;
  }

  static String? _text(Map<String, dynamic> data, String key, [String? alt]) {
    final value = data[key] ?? (alt == null ? null : data[alt]);
    if (value == null) return null;
    return value.toString();
  }

  static String? _directLocalId(Map<String, dynamic> data, List<String> keys) {
    for (final key in keys) {
      final value = data[key];
      if (value == null) continue;
      final text = value.toString();
      if (text.isNotEmpty) {
        if (!RegExp(
          r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-'
          r'[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
        ).hasMatch(text)) {
          throw const _IncomingConflict('Некорректный локальный идентификатор');
        }
        return text;
      }
    }
    return null;
  }

  static num? _asIntOrNull(Object? value) {
    if (value is num) return value;
    return num.tryParse(value?.toString() ?? '');
  }

  static int _asInt(Object? value) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static double? _amount(Object? value) {
    if (value is num) return value.toDouble();
    if (value == null) return null;
    return double.tryParse(value.toString().replaceAll(',', '.'));
  }

  static DateTime? _parseDate(String? value) {
    if (value == null || value.isEmpty) return null;
    final parsed = DateTime.tryParse(value);
    if (parsed == null) {
      throw const _IncomingConflict('Некорректная дата документа 1С');
    }
    return parsed;
  }

  static int? _paymentMethod(Map<String, dynamic> data) {
    final rawMethod = data['methodCode'] ?? data['method'];
    if (rawMethod is num) {
      final code = rawMethod.toInt();
      return code >= 1 && code <= 4 ? code : null;
    }
    final methodText = rawMethod?.toString().toLowerCase();
    switch (methodText) {
      case '1':
      case 'cash':
      case 'наличные':
        return 1;
      case '2':
      case 'terminal':
      case 'card':
      case 'карта':
      case 'эквайринг':
        return 2;
      case '3':
      case 'sbp':
      case 'сбп':
        return 3;
      case '4':
      case 'transfer':
      case 'перевод':
        return 4;
    }
    final source = _paymentSourceCode(
      data['paymentSource'] ?? data['payment_source'],
    );
    if (source != null && source >= 1 && source <= 4) return source;
    if (source == 4) return 1;
    return null;
  }

  static int? _paymentSourceCode(Object? value) {
    if (value is num) {
      if (value == 5) return 0; // «не требуется»/внешний без оплаты
      return value.toInt();
    }
    return switch (value?.toString().toLowerCase()) {
      'account' || 'счёт' || 'счет' => 1,
      'cash' || 'наличные' => 2,
      'terminal' || 'card' || 'эквайринг' => 3,
      'external1c' || '1c' || '1с' => 4,
      'none' => 5,
      'sbp' || 'сбп' => 6,
      'transfer' || 'перевод' => 7,
      _ => null,
    };
  }

  static int? _subscriptionStatusCode(String value) {
    return switch (value.toLowerCase()) {
      'draft' => 0,
      'active' => 1,
      'frozen' => 2,
      'exhausted' => 3,
      'expired' => 4,
      'cancelled' || 'canceled' => 5,
      'refunded' => 6,
      'sold' => 0,
      'blocked' => 5,
      'closed' => 6,
      _ => null,
    };
  }
}

/// Небольшой помощник, чтобы воркер не импортировал сервис целиком.
abstract final class Integration1CServiceTransport {
  static Integration1CTransportConfig of(Integration1CResolvedProfile profile) {
    return Integration1CTransportConfig(
      baseUrl: profile.settings.baseUrl,
      authType: profile.settings.authType,
      verifyTls: profile.settings.verifyTls,
      timeoutSeconds: profile.settings.timeoutSeconds,
      config: profile.settings.config,
      apiKey: profile.credentials.apiKey,
      username: profile.credentials.username,
      password: profile.credentials.password,
    );
  }
}
