import 'dart:convert';
import 'package:fitman_backend/security/access_policy.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:shelf/shelf.dart';
import '../../../config/database.dart';
import '../../../errors/app_exception.dart';

class CalorieTrackingController {
  static const _headers = {'Content-Type': 'application/json'};

  static Future<Response> getCalorieTrackingDataForClient(Request request) async {
    try {
      final user = request.context['user'] as User?;
      if (user == null) {
        return Response.unauthorized(jsonEncode({'error': 'Not authenticated'}));
      }

      // Свои записи или записи клиента — администратору и менеджеру.
      final clientId = request.url.queryParameters['clientId'] ?? user.id;
      if (clientId != user.id && !AccessPolicy.isManagerOrAdmin(user)) {
        return Response.forbidden(
          jsonEncode({
            'error': 'You do not have permission to view this client.',
          }),
          headers: _headers,
        );
      }

      final data = await Database().clients.getCalorieTrackingData(clientId);
      return Response.ok(jsonEncode(data), headers: _headers);
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  static Future<Response> addCalorieTrackingEntry(Request request) async {
    try {
      final user = request.context['user'] as User?;
      if (user == null) {
        return Response.unauthorized(jsonEncode({'error': 'Not authenticated'}));
      }

      final body = await request.readAsString();
      Map<String, dynamic> data;
      try {
        data = jsonDecode(body) as Map<String, dynamic>;
      } catch (_) {
        return Response.badRequest(
          body: jsonEncode({'error': 'Некорректные данные записи.'}),
          headers: _headers,
        );
      }

      // Запись для себя или для выбранного клиента (менеджер, администратор).
      final rawClientId = (data['clientId'] as String?)?.trim();
      final clientId = rawClientId == null || rawClientId.isEmpty
          ? user.id
          : rawClientId;
      if (clientId != user.id && !AccessPolicy.isManagerOrAdmin(user)) {
        return Response.forbidden(
          jsonEncode({
            'error': 'You do not have permission to change this client.',
          }),
          headers: _headers,
        );
      }

      final date = DateTime.tryParse(data['date']?.toString() ?? '');
      final training = (data['training'] as String? ?? '').trim();
      final consumed = data['consumed'];
      final burned = data['burned'];

      if (date == null) {
        return Response.badRequest(
          body: jsonEncode({'error': 'Укажите корректную дату.'}),
          headers: _headers,
        );
      }
      if (training.isEmpty) {
        return Response.badRequest(
          body: jsonEncode({'error': 'Укажите название тренировки.'}),
          headers: _headers,
        );
      }
      if (consumed is! num ||
          burned is! num ||
          consumed < 0 ||
          burned < 0 ||
          consumed != consumed.roundToDouble() ||
          burned != burned.roundToDouble()) {
        return Response.badRequest(
          body: jsonEncode({
            'error': 'Калории должны быть неотрицательными целыми числами.',
          }),
          headers: _headers,
        );
      }

      await Database().clients.addCalorieTrackingEntry(
        clientId: clientId,
        date: date,
        training: training,
        consumed: consumed.toInt(),
        burned: burned.toInt(),
      );

      return Response.ok(
        jsonEncode({'status': 'ok'}),
        headers: _headers,
      );
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }
}
