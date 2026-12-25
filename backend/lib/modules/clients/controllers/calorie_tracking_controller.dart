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

      // Свои записи или записи клиента — сотрудникам центра.
      final clientId = request.url.queryParameters['clientId'] ?? user.id;
      if (clientId != user.id && !AccessPolicy.isStaff(user)) {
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

      // Запись для себя или для выбранного клиента (сотрудники центра).
      final rawClientId = (data['clientId'] as String?)?.trim();
      final clientId = rawClientId == null || rawClientId.isEmpty
          ? user.id
          : rawClientId;
      if (clientId != user.id && !AccessPolicy.isStaff(user)) {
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
      final rawLessonId = (data['lessonId'] as String?)?.trim();
      final lessonId = rawLessonId == null || rawLessonId.isEmpty
          ? null
          : rawLessonId;
      final isStaff = AccessPolicy.isStaff(user);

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
          return Response.badRequest(
            body: jsonEncode({'error': 'Занятие не найдено.'}),
            headers: _headers,
          );
        }
        if (lesson['is_draft'] == true || lesson['status'] != 'completed') {
          return Response.badRequest(
            body: jsonEncode({
              'error': 'Затраченные калории можно внести только за завершённое занятие.',
            }),
            headers: _headers,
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
        return Response.badRequest(
          body: jsonEncode({
            'error': 'Для записи калорий выберите завершённое занятие.',
          }),
          headers: _headers,
        );
      }

      await Database().clients.addCalorieTrackingEntry(
        clientId: clientId,
        createdBy: user.id,
        date: effectiveDate,
        training: effectiveTraining,
        consumed: consumed.toInt(),
        burned: effectiveBurned,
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
