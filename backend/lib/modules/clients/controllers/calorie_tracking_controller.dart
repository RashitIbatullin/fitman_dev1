import 'dart:convert';

import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/audit/audit_service.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/logging/app_logger.dart';
import 'package:fitman_backend/security/access_policy.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:postgres/postgres.dart';
import 'package:shelf/shelf.dart';

/// Учёт калорий клиента: список, создание, изменение и удаление записей.
///
/// Сотрудник ведёт записи выбранного клиента по правам сущности
/// `calorie_tracking`; клиент видит и создаёт только свои записи,
/// а изменение и удаление собственных записей доступно ему лишь после
/// персонального разрешения (`edit` / `archive`).
class CalorieTrackingController {
  const CalorieTrackingController._();

  static const String _tableName = 'calorie_tracking_entries';
  static const AuditService _auditService = AuditService();
  static const Map<String, String> _headers = {
    'Content-Type': 'application/json',
  };

  static Future<Response> getCalorieTrackingDataForClient(
    Request request,
  ) async {
    try {
      final user = _requireUser(request);
      final clientId = _targetClientIdForRead(request, user);
      if (clientId != user.id && !AccessPolicy.isStaff(user)) {
        throw const ForbiddenException(
          'Недостаточно прав для просмотра записей другого клиента.',
        );
      }

      final data = await Database().clients.getCalorieTrackingData(clientId);
      return Response.ok(jsonEncode(data), headers: _headers);
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  /// Создаёт запись и пишет аудит в той же транзакции.
  static Future<Response> addCalorieTrackingEntry(Request request) async {
    try {
      final user = _requireUser(request);
      final body = await _readJsonObject(request);
      final clientId = _targetClientIdForCreate(body, user);
      if (clientId != user.id && !AccessPolicy.isStaff(user)) {
        throw const ForbiddenException(
          'Недостаточно прав для изменения записей другого клиента.',
        );
      }

      final database = Database();
      final audit = AuditContext.fromRequest(request, user: user);
      final draft = await _validateEntry(
        user: user,
        clientId: clientId,
        data: body,
      );

      await database.runTx((session) async {
        await _ensureLessonIsNotUsed(
          session: session,
          clientId: clientId,
          lessonId: draft.lessonId,
        );

        final id = await database.clients.addCalorieTrackingEntry(
          clientId: clientId,
          createdBy: user.id,
          date: draft.date,
          training: draft.training,
          consumed: draft.consumed,
          burned: draft.burned,
          lessonId: draft.lessonId,
          session: session,
        );
        final created = await database.clients.getCalorieTrackingEntryById(
          id,
          session: session,
        );
        await _auditService.record(
          session: session,
          tableName: _tableName,
          rowPk: id,
          action: 'INSERT',
          context: audit,
          newValues: _auditSnapshot(created),
        );
        _logChange('Запись учёта калорий создана', id, audit);
      });

      return Response.ok(jsonEncode({'status': 'ok'}), headers: _headers);
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  /// Изменяет запись. Доступно сотрудникам либо клиенту с личным правом
  /// `calorie_tracking.edit` — только для собственных записей.
  static Future<Response> updateCalorieTrackingEntry(
    Request request,
    String id,
  ) async {
    try {
      final user = _requireUser(request);
      final body = await _readJsonObject(request);
      final database = Database();
      final audit = AuditContext.fromRequest(request, user: user);
      final existing = await database.clients.getCalorieTrackingEntryById(id);
      if (existing == null || existing['archived_at'] != null) {
        throw const NotFoundException('Запись учёта калорий не найдена.');
      }
      _ensureCanModifyEntry(existing, user);
      final clientId = existing['user_id'] as String;
      final draft = await _validateEntry(
        user: user,
        clientId: clientId,
        data: body,
      );
      // Клиент с личным правом изменения не вводит «Затрачено» вручную:
      // если у занятия нулевой расчёт, сохраняем значение, уже внесённое
      // сотрудником, а не обнуляем его.
      final effectiveBurned =
          !AccessPolicy.isStaff(user) &&
              existing['lesson_id'] == draft.lessonId &&
              draft.burned == 0
          ? (existing['burned'] as num).toInt()
          : draft.burned;

      await database.runTx((session) async {
        final old = await database.clients.getCalorieTrackingEntryById(
          id,
          session: session,
        );
        if (old == null || old['archived_at'] != null) {
          throw const NotFoundException('Запись учёта калорий не найдена.');
        }
        _ensureCanModifyEntry(old, user);
        await _ensureLessonIsNotUsed(
          session: session,
          clientId: clientId,
          lessonId: draft.lessonId,
          excludeId: id,
        );

        await database.clients.updateCalorieTrackingEntry(
          id: id,
          updatedBy: user.id,
          date: draft.date,
          training: draft.training,
          consumed: draft.consumed,
          burned: effectiveBurned,
          lessonId: draft.lessonId,
          session: session,
        );
        final updated = await database.clients.getCalorieTrackingEntryById(
          id,
          session: session,
        );
        await _auditService.record(
          session: session,
          tableName: _tableName,
          rowPk: id,
          action: 'UPDATE',
          context: audit,
          oldValues: _auditSnapshot(old),
          newValues: _auditSnapshot(updated),
        );
        _logChange('Запись учёта калорий изменена', id, audit);
      });

      return Response.ok(jsonEncode({'status': 'ok'}), headers: _headers);
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  /// Удаляет запись в архив с обязательным примечанием и аудитом.
  ///
  /// Доступно сотрудникам либо клиенту с личным правом
  /// `calorie_tracking.archive` — только для собственных записей.
  static Future<Response> deleteCalorieTrackingEntry(
    Request request,
    String id,
  ) async {
    try {
      final user = _requireUser(request);
      final body = await _readJsonObject(request);
      final reason = (body['reason'] ?? '').toString().trim();
      if (reason.isEmpty) {
        throw const ValidationException('Укажите примечание к удалению.');
      }

      final database = Database();
      final audit = AuditContext.fromRequest(request, user: user);

      await database.runTx((session) async {
        final old = await database.clients.getCalorieTrackingEntryById(
          id,
          session: session,
        );
        if (old == null || old['archived_at'] != null) {
          throw const NotFoundException('Запись учёта калорий не найдена.');
        }
        _ensureCanModifyEntry(old, user);
        await database.clients.archiveCalorieTrackingEntry(
          id: id,
          archivedBy: user.id,
          reason: reason,
          session: session,
        );
        final archived = await database.clients.getCalorieTrackingEntryById(
          id,
          session: session,
        );
        await _auditService.record(
          session: session,
          tableName: _tableName,
          rowPk: id,
          action: 'ARCHIVE',
          context: audit,
          oldValues: _auditSnapshot(old),
          newValues: _auditSnapshot(archived),
          reason: reason,
        );
        _logChange('Запись учёта калорий удалена', id, audit);
      });

      return Response.ok(jsonEncode({'status': 'ok'}), headers: _headers);
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  static User _requireUser(Request request) {
    final user = request.context['user'] as User?;
    if (user == null) {
      throw const UnauthorizedException('Требуется авторизация');
    }
    return user;
  }

  /// Сотрудник может менять любую запись; клиент — только свою.
  static void _ensureCanModifyEntry(Map<String, dynamic> entry, User user) {
    if (AccessPolicy.isStaff(user)) return;
    if (entry['user_id'] != user.id) {
      throw const ForbiddenException(
        'Можно изменять и удалять только свои записи учёта калорий.',
      );
    }
  }

  static String _targetClientIdForRead(Request request, User user) {
    final raw = request.url.queryParameters['clientId']?.trim();
    return raw == null || raw.isEmpty ? user.id : raw;
  }

  static String _targetClientIdForCreate(Map<String, dynamic> data, User user) {
    final raw = (data['clientId'] as String?)?.trim();
    return raw == null || raw.isEmpty ? user.id : raw;
  }

  static Future<Map<String, dynamic>> _readJsonObject(Request request) async {
    final body = await request.readAsString();
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) return decoded;
    } catch (_) {
      // Ниже вернём единый текст ошибки валидации.
    }
    throw const ValidationException('Некорректные данные записи.');
  }

  /// Проверяет поля записи и подставляет расчётные значения занятия.
  static Future<_CalorieEntryDraft> _validateEntry({
    required User user,
    required String clientId,
    required Map<String, dynamic> data,
  }) async {
    final date = DateTime.tryParse(data['date']?.toString() ?? '');
    final training = (data['training'] as String? ?? '').trim();
    final consumed = data['consumed'];
    final burned = data['burned'];
    final rawLessonId = (data['lessonId'] as String?)?.trim();
    final lessonId = rawLessonId == null || rawLessonId.isEmpty
        ? null
        : rawLessonId;
    final isStaff = AccessPolicy.isStaff(user);

    if (date == null) {
      throw const ValidationException('Укажите корректную дату.');
    }
    if (training.isEmpty) {
      throw const ValidationException('Укажите название тренировки.');
    }
    if (consumed is! num ||
        burned is! num ||
        consumed < 0 ||
        burned < 0 ||
        consumed != consumed.roundToDouble() ||
        burned != burned.roundToDouble()) {
      throw const ValidationException(
        'Калории должны быть неотрицательными целыми числами.',
      );
    }

    var effectiveDate = date;
    var effectiveTraining = training;
    var effectiveBurned = burned.toInt();
    if (lessonId != null) {
      final lessons = await Database().schedules.getScheduleForUser(
        clientId,
        onlyPublished: false,
        from: date.subtract(const Duration(days: 1)),
        to: date.add(const Duration(days: 1)),
      );
      Map<String, dynamic>? lesson;
      for (final item in lessons) {
        if (item['id'] == lessonId) {
          lesson = item;
          break;
        }
      }
      if (lesson == null) {
        throw const ValidationException('Занятие не найдено.');
      }
      if (lesson['is_draft'] == true || lesson['status'] != 'completed') {
        throw const ValidationException(
          'Затраченные калории можно внести только за завершённое занятие.',
        );
      }
      final serverBurned = (lesson['calories_out'] as num?)?.toInt() ?? 0;
      final lessonStart = DateTime.tryParse(
        lesson['start_time']?.toString() ?? '',
      );
      if (lessonStart != null) effectiveDate = lessonStart;
      final lessonTitle = lesson['training_plan_name']?.toString().trim();
      if (lessonTitle != null && lessonTitle.isNotEmpty) {
        effectiveTraining = lessonTitle;
      }
      // Клиент не может вводить «Затрачено» вручную: берём расчёт
      // сервера. Сотрудник может уточнить значение, если у занятия
      // нет плана и расчёт равен нулю.
      effectiveBurned = isStaff && serverBurned == 0
          ? burned.toInt()
          : serverBurned;
    } else if (!isStaff) {
      throw const ValidationException(
        'Для записи калорий выберите завершённое занятие.',
      );
    }

    return _CalorieEntryDraft(
      date: effectiveDate,
      training: effectiveTraining,
      consumed: consumed.toInt(),
      burned: effectiveBurned,
      lessonId: lessonId,
    );
  }

  /// Активное занятие можно внести в учёт калорий только один раз.
  static Future<void> _ensureLessonIsNotUsed({
    required Session session,
    required String clientId,
    required String? lessonId,
    String? excludeId,
  }) async {
    if (lessonId == null) return;
    final exists = await Database().clients.hasCalorieTrackingEntryForLesson(
      clientId: clientId,
      lessonId: lessonId,
      excludeId: excludeId,
      session: session,
    );
    if (exists) {
      throw const ConflictException('За это занятие запись уже внесена.');
    }
  }

  static Map<String, Object?> _auditSnapshot(Map<String, dynamic>? row) {
    if (row == null) return const {};
    return Map<String, Object?>.from(row);
  }

  static void _logChange(String message, String id, AuditContext audit) {
    appLog.info(
      message,
      fields: {
        'entity': _tableName,
        'entity_id': id,
        'actor_id': audit.actorId,
        'request_id': audit.requestId,
      },
    );
  }
}

/// Проверенные и нормализованные значения записи учёта калорий.
class _CalorieEntryDraft {
  const _CalorieEntryDraft({
    required this.date,
    required this.training,
    required this.consumed,
    required this.burned,
    required this.lessonId,
  });

  final DateTime date;
  final String training;
  final int consumed;
  final int burned;
  final String? lessonId;
}
