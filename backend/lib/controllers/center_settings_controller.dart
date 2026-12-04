import 'dart:convert';

import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/audit/audit_service.dart';
import 'package:fitman_backend/config/app_config.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:postgres/postgres.dart';
import 'package:shelf/shelf.dart';

/// Настройки центра. Сейчас основная настройка — часовой пояс,
/// в котором отображается расписание.
class CenterSettingsController {
  const CenterSettingsController._();

  static const AuditService _auditService = AuditService();

  /// Публичный конфиг для фронтенда: пояс нужен до входа в приложение.
  static Future<Response> getPublicConfig(Request request) async {
    try {
      final config = await _loadSettings();
      return _json({
        'timezone': config.timezone,
        'server_time_utc': DateTime.now().toUtc().toIso8601String(),
      });
    } catch (_) {
      // Если БД недоступна, отдаём значение из окружения: приложение
      // должно открыться и показать хоть какое-то время.
      return _json({
        'timezone': AppConfig.instance.centerTimezone,
        'server_time_utc': DateTime.now().toUtc().toIso8601String(),
      });
    }
  }

  static Future<Response> getSettings(Request request) async {
    try {
      final config = await _loadSettings();
      return _json({
        'timezone': config.timezone,
        'updated_at': config.updatedAt?.toIso8601String(),
        'server_time_utc': DateTime.now().toUtc().toIso8601String(),
      });
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  static Future<Response> updateSettings(Request request) async {
    try {
      final user = request.context['user'] as User?;
      if (user == null) {
        throw const UnauthorizedException('Требуется авторизация');
      }

      final data =
          jsonDecode(await request.readAsString()) as Map<String, dynamic>;
      final timezone = data['timezone']?.toString().trim() ?? '';
      if (timezone.isEmpty) {
        throw const ValidationException('Укажите часовой пояс');
      }

      final db = Database();
      final connection = await db.connection;
      await _validateTimezone(connection, timezone);

      final audit = AuditContext.fromRequest(request, user: user);
      late _CenterSettings updated;
      await db.runTx((session) async {
        final old = await _loadSettings(session: session);
        final result = await session.execute(
          Sql.named('''
            INSERT INTO center_settings (timezone, updated_by)
            VALUES (@timezone, CAST(@updatedBy AS uuid))
            ON CONFLICT (singleton) DO UPDATE SET
              timezone = EXCLUDED.timezone,
              updated_at = NOW(),
              updated_by = EXCLUDED.updated_by
            RETURNING id, timezone, updated_at
          '''),
          parameters: {'timezone': timezone, 'updatedBy': user.id},
        );
        final row = result.first.toColumnMap();
        updated = _CenterSettings(
          id: row['id'].toString(),
          timezone: row['timezone'] as String,
          updatedAt: row['updated_at'] as DateTime?,
        );

        await _auditService.record(
          session: session,
          tableName: 'center_settings',
          rowPk: updated.id,
          action: 'UPDATE',
          context: audit,
          oldValues: {'timezone': old.timezone},
          newValues: {'timezone': updated.timezone},
        );
      });

      return _json({
        'timezone': updated.timezone,
        'updated_at': updated.updatedAt?.toIso8601String(),
      });
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  static Future<_CenterSettings> _loadSettings({Session? session}) async {
    final conn = session ?? await Database().connection;
    final result = await conn.execute(
      'SELECT id, timezone, updated_at FROM center_settings LIMIT 1',
    );
    if (result.isEmpty) {
      return _CenterSettings(
        id: '00000000-0000-0000-0000-000000000000',
        timezone: AppConfig.instance.centerTimezone,
        updatedAt: null,
      );
    }
    final row = result.first.toColumnMap();
    return _CenterSettings(
      id: row['id'].toString(),
      timezone: row['timezone'] as String,
      updatedAt: row['updated_at'] as DateTime?,
    );
  }

  static Future<void> _validateTimezone(
    Session session,
    String timezone,
  ) async {
    if (timezone.length > 64) {
      throw const ValidationException('Слишком длинное имя часового пояса');
    }
    final result = await session.execute(
      Sql.named('SELECT 1 FROM pg_timezone_names WHERE name = @timezone'),
      parameters: {'timezone': timezone},
    );
    if (result.isEmpty) {
      throw const ValidationException(
        'Неизвестный часовой пояс. Укажите зону IANA, например '
        'Asia/Yekaterinburg',
      );
    }
  }

  static Response _json(Map<String, dynamic> body) {
    return Response.ok(
      jsonEncode(body),
      headers: {'Content-Type': 'application/json'},
    );
  }
}

class _CenterSettings {
  const _CenterSettings({
    required this.id,
    required this.timezone,
    required this.updatedAt,
  });

  final String id;
  final String timezone;
  final DateTime? updatedAt;
}
