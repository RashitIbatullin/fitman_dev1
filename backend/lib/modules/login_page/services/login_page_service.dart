import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/login_page/repositories/login_page_repository.dart';
import 'package:fitman_common/fitman_common.dart';

/// Бизнес-правила страницы входа: лимит слайдов, уникальность фото,
/// принадлежность фотографии активной группе.
class LoginPageService {
  LoginPageService(this._repository);

  static const int maxSlides = 5;
  static const int maxHeadlineLength = 120;
  static const int maxContactPhoneLength = 40;
  static const int maxContactAddressLength = 200;
  static const int maxContactHoursLength = 120;
  static const int maxCaptionLength = 200;

  final LoginPageRepository _repository;

  Future<LoginPageAdminData> getAdminData() => _repository.getAdminData();

  Future<PublicLoginPageData> getPublicData() async {
    final settings = await _repository.getSettings();
    if (!settings.isEnabled) {
      return PublicLoginPageData(settings: settings);
    }
    final slides = await _repository.getSlides(onlyActive: true);
    return PublicLoginPageData(
      settings: settings,
      slides: [
        for (final slide in slides)
          PublicLoginPageSlide(
            id: slide.id ?? '',
            url: '/api/public/login-page/slides/${slide.id}/photo',
            caption: slide.caption,
            groupName: slide.groupName,
            groupDescription: slide.groupDescription,
            nextLessonAt: slide.nextLessonAt,
          ),
      ],
    );
  }

  Future<LoginPageSlide?> getSlideForPhoto(String id) =>
      _repository.getActiveSlideById(id);

  Future<LoginPageAdminData> save({
    required LoginPageSettings settings,
    required List<LoginPageSlide> slides,
  }) async {
    final headline = settings.headline.trim();
    final contactPhone = settings.contactPhone.trim();
    final contactAddress = settings.contactAddress.trim();
    final contactHours = settings.contactHours.trim();
    if (headline.isEmpty) {
      throw const ValidationException('Укажите заголовок страницы входа');
    }
    if (headline.length > maxHeadlineLength) {
      throw const ValidationException(
        'Заголовок — не более $maxHeadlineLength символов',
      );
    }
    if (slides.length > maxSlides) {
      throw const ValidationException(
        'В карусели может быть не более $maxSlides слайдов',
      );
    }
    if (contactPhone.length > maxContactPhoneLength ||
        contactAddress.length > maxContactAddressLength ||
        contactHours.length > maxContactHoursLength) {
      throw const ValidationException('Контакты центра слишком длинные');
    }

    final groups = await _repository.getGroups();
    final groupsById = {for (final group in groups) group.id: group};
    final photoUrls = <String>{};
    final normalized = <LoginPageSlide>[];

    for (var index = 0; index < slides.length; index++) {
      final slide = slides[index];
      final photoUrl = slide.photoUrl.trim();
      final caption = slide.caption.trim();
      if (!photoUrl.startsWith('/uploads/group_photos/') ||
          photoUrl.contains('..') ||
          photoUrl.contains('\\')) {
        throw const ValidationException('Некорректный URL фотографии');
      }
      if (!photoUrls.add(photoUrl)) {
        throw const ValidationException(
          'Одна и та же фотография не может встречаться дважды',
        );
      }
      if (caption.length > maxCaptionLength) {
        throw const ValidationException(
          'Подпись слайда — не более $maxCaptionLength символов',
        );
      }
      final group = groupsById[slide.groupId];
      if (group == null) {
        throw const ValidationException(
          'Группа недоступна: архивная или скрытая',
        );
      }
      if (!group.photoUrls.contains(photoUrl)) {
        throw const ValidationException(
          'Фотография не принадлежит выбранной группе',
        );
      }
      normalized.add(
        slide.copyWith(
          groupName: group.name,
          photoUrl: photoUrl,
          caption: caption,
          sortOrder: index,
        ),
      );
    }

    return _repository.replace(
      settings.copyWith(
        headline: headline,
        contactPhone: contactPhone,
        contactAddress: contactAddress,
        contactHours: contactHours,
      ),
      normalized,
    );
  }
}
