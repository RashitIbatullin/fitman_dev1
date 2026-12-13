import 'dart:convert';
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';
import '../../../config/database.dart';
import '../../../audit/audit_context.dart';
import '../../../errors/app_exception.dart';
import '../../../modules/groups/services/group_schedule_rule_service.dart';
import '../../../security/access_policy.dart';
import 'package:fitman_common/modules/groups/group_schedule.model.dart';
import 'package:fitman_common/fitman_common.dart';

class GroupScheduleController {
  final Database _db;
  final GroupScheduleRuleService? _ruleService;

  GroupScheduleController(this._db, {GroupScheduleRuleService? ruleService})
    : _ruleService = ruleService;

  /// Расписание группы для клиента, который в ней состоит.
  Future<Response> getClientSchedule(Request request, String groupId) async {
    try {
      final user = request.context['user'] as User?;
      if (user == null) {
        throw const ForbiddenException('Требуется авторизация');
      }
      final requested = request.requestedUri.queryParameters['clientId']
          ?.trim();
      final clientId = requested == null || requested.isEmpty
          ? user.id
          : requested;
      if (clientId != user.id && !AccessPolicy.isManagerOrAdmin(user)) {
        throw const ForbiddenException('Нет права смотреть расписание клиента');
      }
      if (!await _db.groups.isGroupMember(groupId, clientId)) {
        throw const ForbiddenException('Клиент не состоит в этой группе');
      }
      final result = await _ruleService!.get(groupId);
      return Response.ok(
        jsonEncode(result),
        headers: {'Content-Type': 'application/json'},
      );
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Router get router {
    final router = Router();

    // Для GET/POST id — группа, для PUT/DELETE — слот training_slots.
    router.get('/<groupId>', _getGroupSchedules);
    router.post('/<groupId>', _createGroupSchedule);
    router.put('/<groupId>', _updateGroupSchedule);
    router.delete('/<groupId>', _deleteGroupSchedule);
    router.get('/<groupId>/rule', _getRule);
    router.put('/<groupId>/rule', _saveRule);
    router.post('/<groupId>/generate', _generateLessons);

    return router;
  }

  Future<Response> _getGroupSchedules(Request request) async {
    try {
      final groupId = request.params['groupId']!;
      final slots = await _db.groups.getGroupSchedules(groupId);
      return Response.ok(jsonEncode(slots.map((s) => s.toJson()).toList()));
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> _createGroupSchedule(Request request) async {
    try {
      final groupId = request.params['groupId']!;
      final payload = jsonDecode(await request.readAsString());
      final newSlot = GroupSchedule.fromJson({...payload, 'group_id': groupId});
      final createdSlot = await _db.groups.createGroupSchedule(newSlot);
      return Response(
        201,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(createdSlot.toJson()),
      );
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> _updateGroupSchedule(Request request) async {
    try {
      final id = request.params['groupId']!;
      final payload = jsonDecode(await request.readAsString());
      final updatedSlot = GroupSchedule.fromJson({...payload, 'id': id});
      final resultSlot = await _db.groups.updateGroupSchedule(updatedSlot);
      return Response.ok(jsonEncode(resultSlot.toJson()));
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> _deleteGroupSchedule(Request request) async {
    try {
      final id = request.params['groupId']!;
      await _db.groups.deleteGroupSchedule(id);
      return Response(204);
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> _getRule(Request request) async {
    try {
      final groupId = request.params['groupId']!;
      final result = await _ruleService!.get(groupId);
      return Response.ok(jsonEncode(result));
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> _saveRule(Request request) async {
    try {
      final groupId = request.params['groupId']!;
      final payload = jsonDecode(await request.readAsString());
      final rule = GroupScheduleRule.fromJson({
        ...payload,
        'group_id': groupId,
      });
      final result = await _ruleService!.save(
        groupId,
        rule,
        AuditContext.fromRequest(request, user: _user(request)),
      );
      return Response.ok(jsonEncode(result));
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> _generateLessons(Request request) async {
    try {
      final groupId = request.params['groupId']!;
      final body = await _readJsonOptional(request);
      final from = body['from'] == null
          ? null
          : DateTime.tryParse(body['from'].toString());
      final to = body['to'] == null
          ? null
          : DateTime.tryParse(body['to'].toString());
      final rawDates = body['dates'];
      final dates = rawDates is List
          ? [
              for (final value in rawDates)
                if (DateTime.tryParse(value.toString()) != null)
                  DateTime.parse(value.toString()),
            ]
          : null;
      final rawMoves = body['moves'];
      final moves = <DateTime, DateTime>{};
      if (rawMoves is List) {
        for (final item in rawMoves.whereType<Map>()) {
          final fromMs = item['from_ms'];
          final toMs = item['to_ms'];
          if (fromMs is num && toMs is num) {
            moves[DateTime.fromMillisecondsSinceEpoch(
              toMs.toInt(),
              isUtc: true,
            )] = DateTime.fromMillisecondsSinceEpoch(
              fromMs.toInt(),
              isUtc: true,
            );
            continue;
          }
          final from = DateTime.tryParse(item['from']?.toString() ?? '');
          final to = DateTime.tryParse(item['to']?.toString() ?? '');
          if (from != null && to != null) moves[to] = from;
        }
      }
      final result = await _ruleService!.generate(
        groupId,
        from: from,
        to: to,
        dates: dates,
        moves: moves.isEmpty ? null : moves,
        audit: AuditContext.fromRequest(request, user: _user(request)),
      );
      return Response.ok(
        jsonEncode({
          'lessons': result.lessons,
          'conflicts': result.conflicts,
          'warnings': result.warnings,
        }),
      );
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  static Future<Map<String, dynamic>> _readJsonOptional(Request request) async {
    final text = await request.readAsString();
    if (text.trim().isEmpty) return const {};
    final decoded = jsonDecode(text);
    return decoded is Map<String, dynamic> ? decoded : const {};
  }

  static User _user(Request request) {
    final user = request.context['user'] as User?;
    if (user == null) {
      throw const UnauthorizedException('Требуется авторизация');
    }
    return user;
  }
}
