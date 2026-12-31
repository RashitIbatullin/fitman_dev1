import 'dart:convert';
import 'dart:typed_data';

import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/data_exchange/data_exchange_entities.dart';
import 'package:fitman_backend/modules/data_exchange/services/data_exchange_service.dart';
import 'package:fitman_backend/security/access_policy.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:shelf/shelf.dart';

/// HTTP-слой файлового импорта/экспорта основных таблиц.
class DataExchangeController {
  DataExchangeController(this._service);

  final DataExchangeService _service;

  /// Максимальный размер XLSX после декодирования base64.
  static const int maxFileBytes = 10 * 1024 * 1024;

  Future<Response> entities(Request request) async {
    _requireAdmin(request);
    final items = _service.describe();
    return _json({
      'items': [for (final item in items) item.toJson()],
    });
  }

  Future<Response> exportXlsx(Request request) async {
    _requireAdmin(request);
    final entity = DataExchangeCatalog.tryParse(
      request.url.queryParameters['entity'],
    );
    if (entity == null) {
      throw const ValidationException('Укажите сущность для экспорта');
    }
    final bytes = await _service.exportXlsx(entity.code);
    final stamp = DateTime.now()
        .toUtc()
        .toIso8601String()
        .substring(0, 10)
        .replaceAll('-', '');
    return Response.ok(
      bytes,
      headers: {
        'Content-Type':
            'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
        'Content-Disposition':
            'attachment; filename="${entity.code.wire}_$stamp.xlsx"',
        'Content-Length': bytes.length.toString(),
      },
    );
  }

  Future<Response> importXlsx(Request request) async {
    final user = _requireAdmin(request);
    final data = await _body(request);
    final entity = DataExchangeCatalog.tryParse(
      (data['entity'] ?? '').toString(),
    );
    if (entity == null) {
      throw const ValidationException('Укажите сущность для импорта');
    }
    final rawBase64 = data['contentBase64'] ?? data['content_base64'];
    if (rawBase64 == null || rawBase64.toString().trim().isEmpty) {
      throw const ValidationException('Файл не передан');
    }
    late final Uint8List bytes;
    try {
      bytes = base64Decode(rawBase64.toString());
    } on FormatException {
      throw const ValidationException('Файл передан в некорректной кодировке');
    }
    if (bytes.length > maxFileBytes) {
      throw ValidationException(
        'Файл больше ${maxFileBytes ~/ (1024 * 1024)} МБ',
      );
    }
    if (bytes.isEmpty) {
      throw const ValidationException('Файл пуст');
    }
    final dryRunRaw = data['dryRun'] ?? data['dry_run'];
    final dryRun = dryRunRaw is bool
        ? dryRunRaw
        : switch (dryRunRaw?.toString().toLowerCase()) {
            null || '' || 'true' || '1' => true,
            'false' || '0' => false,
            _ => throw const ValidationException(
                'Параметр dryRun должен быть логическим значением',
              ),
          };
    final fileName = (data['fileName'] ?? data['file_name'])?.toString();
    final result = await _service.importXlsx(
      code: entity.code,
      bytes: bytes,
      dryRun: dryRun,
      audit: AuditContext.fromRequest(request, user: user),
      fileName: fileName,
    );
    return _json(result.toJson());
  }

  User _requireAdmin(Request request) {
    final user = request.context['user'] as User?;
    if (user == null) throw const UnauthorizedException('Требуется авторизация');
    if (!AccessPolicy.isAdmin(user)) {
      throw const ForbiddenException(
        'Импорт и экспорт данных доступны только администратору',
      );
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

  Response _json(Object? value, {int statusCode = 200}) {
    return Response(
      statusCode,
      body: value == null ? null : jsonEncode(value),
      headers: const {'Content-Type': 'application/json; charset=utf-8'},
    );
  }
}
