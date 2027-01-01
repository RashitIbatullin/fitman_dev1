import 'dart:convert';

import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/login_page/services/login_page_service.dart';
import 'package:fitman_backend/security/access_policy.dart';
import 'package:fitman_backend/services/photo_service.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:mime/mime.dart';
import 'package:shelf/shelf.dart';

/// Публичная страница входа и её админская настройка.
class LoginPageController {
  LoginPageController(
    this._service, {
    PhotoService photoService = const PhotoService(),
  }) : _photoService = photoService;

  final LoginPageService _service;
  final PhotoService _photoService;

  Future<Response> getPublic(Request request) async {
    try {
      final data = await _service.getPublicData();
      return _json(data.toJson());
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  /// Отдаёт только фото активного слайда. Прямой `/uploads/...` остаётся
  /// публичным для существующих экранов групп, но карусель ходит сюда:
  /// так публичная ссылка перестаёт работать сразу после выключения слайда.
  Future<Response> getPublicPhoto(Request request, String id) async {
    try {
      final slide = await _service.getSlideForPhoto(id);
      if (slide == null) {
        throw const NotFoundException('Слайд не найден');
      }
      final file = await _photoService.findPhotoFile(slide.photoUrl);
      if (file == null) {
        throw const NotFoundException('Фотография не найдена');
      }
      return Response.ok(
        file.openRead(),
        headers: {
          'Content-Type':
              lookupMimeType(file.path) ?? 'application/octet-stream',
          'Cache-Control': 'public, max-age=86400',
          'X-Content-Type-Options': 'nosniff',
        },
      );
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> getAdmin(Request request) async {
    try {
      _requireAdmin(request);
      final data = await _service.getAdminData();
      return _json(data.toJson());
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> updateAdmin(Request request) async {
    try {
      _requireAdmin(request);
      final raw = jsonDecode(await request.readAsString());
      if (raw is! Map<String, dynamic>) {
        throw const ValidationException('Ожидается JSON-объект');
      }
      final rawMode = raw['carousel_mode']?.toString();
      if (rawMode != null && rawMode != 'manual' && rawMode != 'auto') {
        throw const ValidationException('Некорректный режим карусели');
      }
      final settings = LoginPageSettings(
        isEnabled: raw['is_enabled'] as bool? ?? true,
        carouselMode: rawMode == 'auto'
            ? LoginPageCarouselMode.auto
            : LoginPageCarouselMode.manual,
        headline: raw['headline']?.toString() ?? '',
        contactPhone: raw['contact_phone']?.toString() ?? '',
        contactAddress: raw['contact_address']?.toString() ?? '',
        contactHours: raw['contact_hours']?.toString() ?? '',
      );
      final rawSlides = raw['slides'];
      if (rawSlides != null && rawSlides is! List) {
        throw const ValidationException('Поле slides должно быть массивом');
      }
      final slides = <LoginPageSlide>[
        for (final item in (rawSlides as List? ?? const []))
          if (item is Map<String, dynamic>)
            LoginPageSlide.fromJson(item)
          else
            throw const ValidationException('Некорректный слайд'),
      ];
      final data = await _service.save(settings: settings, slides: slides);
      return _json(data.toJson());
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  User _requireAdmin(Request request) {
    final user = request.context['user'] as User?;
    if (user == null) {
      throw const UnauthorizedException('Требуется авторизация');
    }
    if (!AccessPolicy.isAdmin(user)) {
      throw const ForbiddenException('Доступно только администратору');
    }
    return user;
  }

  Response _json(Map<String, dynamic> body) {
    return Response.ok(
      jsonEncode(body),
      headers: {'Content-Type': 'application/json'},
    );
  }
}
