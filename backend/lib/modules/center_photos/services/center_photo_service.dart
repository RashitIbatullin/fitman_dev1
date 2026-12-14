import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/center_photos/repositories/center_photo_repository.dart';
import 'package:fitman_backend/services/photo_service.dart';
import 'package:fitman_common/fitman_common.dart';

/// Загрузка и удаление фотографий страницы «О центре».
class CenterPhotoService {
  CenterPhotoService(
    this._repository, {
    PhotoService photoService = const PhotoService(),
  }) : _photoService = photoService;

  static const int maxPhotos = 12;
  static const int maxFileBytes = 10 * 1024 * 1024;
  static const int maxCaptionLength = 200;
  static const Set<String> _allowedExtensions = {
    'jpg',
    'jpeg',
    'png',
    'webp',
  };

  final CenterPhotoRepository _repository;
  final PhotoService _photoService;

  Future<List<CenterPhoto>> getPublic() => _repository.getActive();

  Future<CenterPhoto> upload({
    required List<int> fileBytes,
    required String fileName,
    required String actorId,
    String caption = '',
  }) async {
    if (fileBytes.isEmpty) {
      throw const ValidationException('Файл фотографии пустой');
    }
    if (fileBytes.length > maxFileBytes) {
      throw const ValidationException('Фотография больше 10 МБ');
    }
    final normalizedFileName = fileName.trim();
    final dot = normalizedFileName.lastIndexOf('.');
    final extension = dot < 0
        ? ''
        : normalizedFileName.substring(dot + 1).toLowerCase();
    if (!_allowedExtensions.contains(extension)) {
      throw const ValidationException(
        'Поддерживаются фотографии JPG, PNG и WebP',
      );
    }
    final normalizedCaption = caption.trim();
    if (normalizedCaption.length > maxCaptionLength) {
      throw const ValidationException('Подпись к фотографии слишком длинная');
    }
    if (await _repository.count() >= maxPhotos) {
      throw const ValidationException(
        'В карусели может быть не более $maxPhotos фотографий',
      );
    }

    final photoUrl = await _photoService.savePhoto(
      subDirectory: 'center_photos',
      fileName: normalizedFileName,
      fileBytes: fileBytes,
    );
    try {
      return await _repository.create(
        photoUrl: photoUrl,
        caption: normalizedCaption,
        actorId: actorId,
      );
    } catch (error) {
      await _photoService.deletePhotoFile(photoUrl);
      rethrow;
    }
  }

  Future<void> delete(String id) async {
    _validateUuid(id);
    final photo = await _repository.getById(id);
    if (photo == null) {
      throw const NotFoundException('Фотография не найдена');
    }
    await _repository.delete(id);
    await _photoService.deletePhotoFile(photo.url);
  }

  void _validateUuid(String value) {
    final pattern = RegExp(
      r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-'
      r'[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
    );
    if (!pattern.hasMatch(value)) {
      throw const ValidationException('Некорректная фотография');
    }
  }
}
