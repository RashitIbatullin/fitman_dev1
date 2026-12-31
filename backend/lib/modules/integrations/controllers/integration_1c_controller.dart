import 'dart:convert';

import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/integrations/repositories/integration_1c_repository.dart';
import 'package:fitman_backend/modules/integrations/services/integration_1c_service.dart';
import 'package:fitman_backend/modules/integrations/services/integration_1c_support.dart';
import 'package:fitman_backend/security/access_policy.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:shelf/shelf.dart';

/// HTTP-слой интеграции с бухгалтерией / 1С.
///
/// Все административные методы дополнительно проверяют роль: право
/// `integration_1c` есть только у администратора, но проверка роли
/// защищает и от ошибочного назначения права в матрице.
class Integration1CController {
  Integration1CController(this._service);

  final Integration1CService _service;

  Future<Response> listSettings(Request request) async {
    _requireAdmin(request);
    final items = await _service.listSettings();
    final active = items.where((item) => item.isActive).toList();
    return _json({
      'items': items.map((item) => item.toJson()).toList(),
      'activeProfileId': active.isEmpty ? null : active.first.id,
    });
  }

  Future<Response> saveSettings(Request request) async {
    final user = _requireAdmin(request);
    final data = await _body(request);
    final saved = await _service.saveSettings(
      data,
      audit: AuditContext.fromRequest(request, user: user),
    );
    return _json(saved.toJson());
  }

  Future<Response> testConnection(Request request) async {
    final user = _requireAdmin(request);
    final data = await _optionalBody(request);
    final profileId = _string(data, 'profileId', 'profile_id') ??
        request.url.queryParameters['profileId'];
    final result = await _service.testConnection(
      profileId,
      audit: AuditContext.fromRequest(request, user: user),
    );
    return _json(result.toJson());
  }

  Future<Response> sync(Request request) async {
    final user = _requireAdmin(request);
    final data = await _optionalBody(request);
    final rawTypes = data['entityTypes'] ?? data['entity_types'];
    Set<Integration1CEntityType>? types;
    if (rawTypes != null) {
      if (rawTypes is! List) {
        throw const ValidationException(
          'entityTypes должен быть массивом кодов сущностей',
        );
      }
      types = <Integration1CEntityType>{};
      for (final raw in rawTypes) {
        final parsed = _parseEntityType(raw.toString());
        if (parsed == null) {
          throw ValidationException('Неизвестный тип сущности: $raw');
        }
        types.add(parsed);
      }
    }
    final result = await _service.manualSync(
      profileId: _string(data, 'profileId', 'profile_id'),
      entityTypes: types,
      from: _parseDate(data['from']),
      to: _parseDate(data['to']),
      dryRun: _optionalBool(data['dryRun'] ?? data['dry_run']),
      audit: AuditContext.fromRequest(request, user: user),
    );
    return _json(result.toJson());
  }

  Future<Response> status(Request request) async {
    _requireAdmin(request);
    final result = await _service.status(request.url.queryParameters['profileId']);
    return _json(result.toJson());
  }

  Future<Response> queue(Request request) async {
    _requireAdmin(request);
    final query = request.url.queryParameters;
    final filter = Integration1CQueueFilter(
      profileId: query['profileId'],
      status: _parseQueueStatus(query['status']),
      entityType: _parseEntityType(query['entityType']),
      direction: _parseDirection(query['direction']),
      from: _parseDate(query['from']),
      to: _parseDate(query['to']),
      includeArchived: query['includeArchived'] == 'true',
      limit: _limit(query['limit']),
      offset: _offset(query['offset']),
    );
    final page = await _service.listQueue(filter);
    return _json({
      'items': [
        for (final item in page.items)
          item
              .copyWith(
                payload: Integration1CDataMasker.mask(item.payload)
                    as Map<String, dynamic>,
                response: item.response == null
                    ? null
                    : Integration1CDataMasker.mask(item.response)
                        as Map<String, dynamic>,
                lastError: Integration1CDataMasker.maskText(item.lastError),
              )
              .toJson(),
      ],
      'total': page.total,
      'limit': page.limit,
      'offset': page.offset,
    });
  }

  Future<Response> retryQueueItem(Request request, String id) async {
    final user = _requireAdmin(request);
    final item = await _service.retryQueueItem(
      id,
      audit: AuditContext.fromRequest(request, user: user),
    );
    return _json(item.toJson());
  }

  Future<Response> cancelQueueItem(Request request, String id) async {
    final user = _requireAdmin(request);
    final item = await _service.cancelQueueItem(
      id,
      audit: AuditContext.fromRequest(request, user: user),
    );
    return _json(item.toJson());
  }

  Future<Response> logs(Request request) async {
    _requireAdmin(request);
    final filter = _logFilter(request, limit: _limit(request.url.queryParameters['limit']));
    final page = await _service.listLogs(filter);
    return _json({
      'items': page.items.map((item) => item.toJson()).toList(),
      'total': page.total,
      'limit': page.limit,
      'offset': page.offset,
    });
  }

  Future<Response> exportLogs(Request request) async {
    _requireAdmin(request);
    final filter = _logFilter(request, limit: 5000);
    final csv = await _service.exportLogsCsv(filter);
    return Response.ok(
      csv,
      headers: {
        'Content-Type': 'text/csv; charset=utf-8',
        'Content-Disposition':
            'attachment; filename="integration_1c_logs.csv"',
      },
    );
  }

  Future<Response> listMappings(Request request) async {
    _requireAdmin(request);
    final query = request.url.queryParameters;
    Integration1CMappingEntityType? type;
    final rawType = query['entityType'];
    if (rawType != null && rawType.isNotEmpty) {
      type = _parseMappingType(rawType);
      if (type == null) {
        throw const ValidationException('Неизвестный тип сопоставления');
      }
    }
    final items = await _service.listMappings(
      profileId: query['profileId'],
      entityType: type,
    );
    return _json({
      'items': items.map((item) => item.toJson()).toList(),
    });
  }

  Future<Response> upsertMappings(Request request) async {
    final user = _requireAdmin(request);
    final data = await _body(request);
    final audit = AuditContext.fromRequest(request, user: user);
    final rawItems = data['items'];
    if (rawItems is List) {
      final saved = <Integration1CMapping>[];
      for (final raw in rawItems) {
        if (raw is! Map) {
          throw const ValidationException('Элемент сопоставления должен быть объектом');
        }
        saved.add(
          await _service.upsertMapping(
            raw.map((key, value) => MapEntry(key.toString(), value)),
            audit: audit,
          ),
        );
      }
      return _json({'items': saved.map((item) => item.toJson()).toList()});
    }
    final saved = await _service.upsertMapping(data, audit: audit);
    return _json(saved.toJson());
  }

  /// Входящий endpoint 1С. Аутентификация не пользовательская, а по
  /// API-ключу/Basic профиля; поэтому обработчик не обёрнут в requireAuth.
  Future<Response> inbound(Request request) async {
    final query = request.url.queryParameters;
    final profileId = request.headers['x-fitman-profile-id'] ??
        query['profileId'] ??
        '';
    if (profileId.isEmpty) {
      throw const UnauthorizedException(
        'Не указан профиль интеграции (X-Fitman-Profile-Id)',
      );
    }
    String? apiKey = request.headers['x-api-key'];
    String? basicLogin;
    String? basicPassword;
    final authorization = request.headers['authorization'];
    if (authorization != null && authorization.startsWith('Basic ')) {
      try {
        final decoded = utf8.decode(
          base64Decode(authorization.substring(6).trim()),
        );
        final separator = decoded.indexOf(':');
        if (separator >= 0) {
          basicLogin = decoded.substring(0, separator);
          basicPassword = decoded.substring(separator + 1);
        }
      } catch (_) {
        throw const UnauthorizedException('Некорректный заголовок Basic');
      }
    } else if (apiKey == null &&
        authorization != null &&
        authorization.startsWith('Bearer ')) {
      apiKey = authorization.substring(7).trim();
    }
    await _service.authenticateInbound(
      profileId: profileId,
      apiKey: apiKey,
      basicLogin: basicLogin,
      basicPassword: basicPassword,
    );
    final data = await _body(request);
    final rawEvents = data['events'];
    if (rawEvents is! List || rawEvents.isEmpty) {
      throw const ValidationException('Передайте непустой массив events');
    }
    final events = <Map<String, dynamic>>[];
    for (final raw in rawEvents) {
      if (raw is! Map) {
        throw const ValidationException('Каждое событие должно быть объектом');
      }
      events.add(raw.map((key, value) => MapEntry(key.toString(), value)));
    }
    final result = await _service.receiveInbound(
      profileId: profileId,
      events: events,
    );
    return _json(
      {
        'accepted': result.length,
        'results': result.map((item) => item.toJson()).toList(),
      },
      statusCode: 202,
    );
  }

  // -------------------------------------------------------------------------
  // Помощники
  // -------------------------------------------------------------------------

  User _requireAdmin(Request request) {
    final user = request.context['user'] as User?;
    if (user == null) throw const UnauthorizedException('Требуется авторизация');
    if (!AccessPolicy.isAdmin(user)) {
      throw const ForbiddenException('Интеграция с 1С доступна только администратору');
    }
    return user;
  }

  Future<Map<String, dynamic>> _body(Request request) async {
    final raw = await request.readAsString();
    if (raw.trim().isEmpty) {
      throw const ValidationException('Ожидалось JSON-тело запроса');
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) {
        throw const ValidationException('JSON-тело должно быть объектом');
      }
      return decoded.map((key, value) => MapEntry(key.toString(), value));
    } on FormatException {
      throw const ValidationException('Некорректный JSON');
    }
  }

  Future<Map<String, dynamic>> _optionalBody(Request request) async {
    final raw = await request.readAsString();
    if (raw.trim().isEmpty) return const {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) {
        throw const ValidationException('JSON-тело должно быть объектом');
      }
      return decoded.map((key, value) => MapEntry(key.toString(), value));
    } on FormatException {
      throw const ValidationException('Некорректный JSON');
    }
  }

  Integration1CLogFilter _logFilter(Request request, {required int limit}) {
    final query = request.url.queryParameters;
    return Integration1CLogFilter(
      profileId: query['profileId'],
      level: query['level'],
      event: query['event'],
      entityType: query['entityType'],
      from: _parseDate(query['from']),
      to: _parseDate(query['to']),
      limit: limit,
      offset: _offset(query['offset']),
    );
  }

  static String? _string(Map<String, dynamic> data, String key, String alt) {
    final value = data[key] ?? data[alt];
    return value == null ? null : value.toString();
  }

  static bool? _optionalBool(Object? value) {
    if (value == null) return null;
    if (value is bool) return value;
    if (value is num) return value != 0;
    final text = value.toString().toLowerCase();
    if (text == 'true' || text == '1') return true;
    if (text == 'false' || text == '0') return false;
    throw const ValidationException('Ожидалось логическое значение');
  }

  static DateTime? _parseDate(Object? value) {
    if (value == null) return null;
    final text = value.toString().trim();
    if (text.isEmpty) return null;
    final parsed = DateTime.tryParse(text);
    if (parsed == null) {
      throw ValidationException('Некорректная дата: $text');
    }
    return parsed;
  }

  static int _limit(String? value) {
    final parsed = int.tryParse(value ?? '') ?? 50;
    return parsed < 1 ? 1 : (parsed > 200 ? 200 : parsed);
  }

  static int _offset(String? value) {
    final parsed = int.tryParse(value ?? '') ?? 0;
    return parsed < 0 ? 0 : parsed;
  }

  static Integration1CQueueStatus? _parseQueueStatus(String? value) {
    if (value == null || value.isEmpty) return null;
    for (final status in Integration1CQueueStatus.values) {
      if (status.wire == value) return status;
    }
    throw ValidationException('Неизвестный статус очереди: $value');
  }

  static Integration1CDirection? _parseDirection(String? value) {
    if (value == null || value.isEmpty) return null;
    for (final direction in Integration1CDirection.values) {
      if (direction.name == value) return direction;
    }
    throw ValidationException('Неизвестное направление: $value');
  }

  static Integration1CEntityType? _parseEntityType(String? value) {
    if (value == null || value.isEmpty) return null;
    for (final type in Integration1CEntityType.values) {
      if (type.wire == value) return type;
    }
    return null;
  }

  static Integration1CMappingEntityType? _parseMappingType(String value) {
    for (final type in Integration1CMappingEntityType.values) {
      if (type.wire == value) return type;
    }
    return null;
  }

  Response _json(Object? value, {int statusCode = 200}) {
    return Response(
      statusCode,
      body: value == null ? null : jsonEncode(value),
      headers: const {'Content-Type': 'application/json; charset=utf-8'},
    );
  }
}
