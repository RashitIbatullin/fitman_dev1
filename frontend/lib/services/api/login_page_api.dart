import 'package:fitman_common/fitman_common.dart';

import 'base_api.dart';

/// Публичная страница входа и её настройка в админке.
class LoginPageApiService extends BaseApiService {
  LoginPageApiService({super.client});

  Future<PublicLoginPageData> getPublicPage() async {
    final data = await get('/api/public/login-page');
    return PublicLoginPageData.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<LoginPageAdminData> getAdminPage() async {
    final data = await get('/api/admin/login-page');
    return LoginPageAdminData.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<LoginPageAdminData> saveAdminPage({
    required bool isEnabled,
    required LoginPageCarouselMode carouselMode,
    required String headline,
    required String contactPhone,
    required String contactAddress,
    required String contactHours,
    required List<LoginPageSlide> slides,
  }) async {
    final data = await put(
      '/api/admin/login-page',
      body: {
        'is_enabled': isEnabled,
        'carousel_mode': carouselMode.name,
        'headline': headline,
        'contact_phone': contactPhone,
        'contact_address': contactAddress,
        'contact_hours': contactHours,
        'slides': [for (final slide in slides) slide.toJson()],
      },
    );
    return LoginPageAdminData.fromJson(Map<String, dynamic>.from(data as Map));
  }
}
