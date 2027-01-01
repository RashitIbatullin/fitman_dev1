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
  static const String autoSlidePrefix = 'auto:';

  final LoginPageRepository _repository;

  Future<LoginPageAdminData> getAdminData() => _repository.getAdminData();

  Future<PublicLoginPageData> getPublicData() async {
    final settings = await _repository.getSettings();
    if (!settings.isEnabled) {
      return PublicLoginPageData(settings: settings);
    }
    final slides = settings.carouselMode == LoginPageCarouselMode.auto
        ? await _getAutoSlides()
        : await _repository.getSlides(onlyActive: true);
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

  /// Фото слайда: ручного из `login_page_slides` или автоматического из
  /// галереи группы с ближайшим занятием.
  Future<LoginPageSlide?> getSlideForPhoto(String id) async {
    final autoId = _parseAutoSlideId(id);
    if (autoId != null) {
      return _repository.getActiveAutoSlide(
        groupId: autoId.groupId,
        index: autoId.index,
      );
    }
    return _repository.getActiveSlideById(id);
  }

  Future<List<LoginPageSlide>> _getAutoSlides() async {
    final group = await _repository.getNearestScheduledGroup();
    if (group == null) return const [];
    final photos = group.photoUrls.take(maxSlides).toList();
    return [
      for (var index = 0; index < photos.length; index++)
        LoginPageSlide(
          id: _autoSlideId(group.id, index),
          groupId: group.id,
          groupName: group.name,
          groupDescription: group.description,
          photoUrl: photos[index],
          sortOrder: index,
          nextLessonAt: group.nextLessonAt,
        ),
    ];
  }

  String _autoSlideId(String groupId, int index) =>
      '$autoSlidePrefix$groupId:$index';

  ({String groupId, int index})? _parseAutoSlideId(String id) {
    if (!id.startsWith(autoSlidePrefix)) return null;
    final rest = id.substring(autoSlidePrefix.length);
    final separator = rest.lastIndexOf(':');
    if (separator <= 0) return null;
    final groupId = rest.substring(0, separator);
    final index = int.tryParse(rest.substring(separator + 1));
    if (index == null || index < 0) return null;
    return (groupId: groupId, index: index);
  }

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
    final isAuto = settings.carouselMode == LoginPageCarouselMode.auto;
    if (!isAuto && slides.length > maxSlides) {
      throw const ValidationException(
        'В карусели может быть не более $maxSlides слайдов',
      );
    }
    if (contactPhone.length > maxContactPhoneLength ||
        contactAddress.length > maxContactAddressLength ||
        contactHours.length > maxContactHoursLength) {
      throw const ValidationException('Контакты центра слишком длинные');
    }

    final normalized = <LoginPageSlide>[];
    if (!isAuto) {
      final groups = await _repository.getGroups();
      final groupsById = {for (final group in groups) group.id: group};
      final photoUrls = <String>{};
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
    }

    // В авторежиме ручной список слайдов не меняется — он пригодится
    // после переключения обратно.
    final effectiveSlides = isAuto ? await _repository.getSlides() : normalized;
    return _repository.replace(
      settings.copyWith(
        headline: headline,
        contactPhone: contactPhone,
        contactAddress: contactAddress,
        contactHours: contactHours,
      ),
      effectiveSlides,
    );
  }
}
