import 'package:carousel_slider/carousel_slider.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../../../services/api_service.dart';

/// Вкладка «Фото» карточки группы: карусель и загрузка.
class GroupPhotosTab extends StatefulWidget {
  const GroupPhotosTab({
    super.key,
    required this.groupId,
    required this.photoUrls,
    required this.canEdit,
    required this.onChanged,
  });

  final String groupId;
  final List<String> photoUrls;
  final bool canEdit;

  /// Вызывается после загрузки/удаления, чтобы перечитать карточку.
  final Future<void> Function() onChanged;

  @override
  State<GroupPhotosTab> createState() => _GroupPhotosTabState();
}

class _GroupPhotosTabState extends State<GroupPhotosTab> {
  /// Лимит совпадает с проверкой backend.
  static const int _maxPhotoBytes = 10 * 1024 * 1024;

  bool _busy = false;
  late List<String> _photoUrls;

  @override
  void initState() {
    super.initState();
    _photoUrls = List.of(widget.photoUrls);
  }

  @override
  void didUpdateWidget(covariant GroupPhotosTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_samePhotoUrls(oldWidget.photoUrls, widget.photoUrls)) {
      _photoUrls = List.of(widget.photoUrls);
    }
  }

  bool _samePhotoUrls(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  String _fullUrl(String photoUrl) {
    if (photoUrl.startsWith('http')) return photoUrl;
    final base = ApiService.baseUrl;
    return '$base/${photoUrl.startsWith('/') ? photoUrl.substring(1) : photoUrl}';
  }

  Future<void> _pickAndUpload() async {
    // file_picker 13: pickFiles() по умолчанию позволяет выбрать несколько файлов.
    final files = await FilePicker.pickFiles(type: FileType.image);
    if (files.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Выбор фото отменён или файл недоступен')),
      );
      return;
    }
    setState(() => _busy = true);
    var uploaded = 0;
    final uploadedUrls = <String>[];
    final failed = <String>[];
    String? lastError;
    try {
      for (final file in files) {
        try {
          final size = file.lengthSync() ?? await file.length();
          if (size != null && size > _maxPhotoBytes) {
            throw const FormatException('Фотография больше 10 МБ');
          }
          final bytes = await file.readAsBytes();
          final photoUrl = await ApiService.uploadGroupPhoto(
            groupId: widget.groupId,
            photoBytes: bytes,
            fileName: file.name,
          );
          uploaded++;
          uploadedUrls.add(photoUrl);
        } catch (error) {
          failed.add(file.name);
          lastError = error.toString();
        }
      }
      if (uploadedUrls.isNotEmpty && mounted) {
        setState(() => _photoUrls = [..._photoUrls, ...uploadedUrls]);
      }
      if (uploaded > 0) {
        try {
          await widget.onChanged();
        } catch (_) {
          // Фото уже загружены; ошибку перечитывания карточки не показываем.
        }
      }
      if (!mounted) return;
      final message = failed.isEmpty
          ? (uploaded == 1 ? 'Фото загружено' : 'Загружено фото: $uploaded')
          : uploaded == 0
              ? 'Ошибка загрузки фото: ${lastError ?? failed.join(', ')}'
              : 'Загружено: $uploaded, не удалось: ${failed.join(', ')}';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: failed.isEmpty ? null : Colors.orange,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Ошибка загрузки фото: $error')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _remove(String photoUrl) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Удалить фото?'),
        content: const Text('Вы уверены, что хотите удалить это фото?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Отмена'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await ApiService.removeGroupPhoto(
        groupId: widget.groupId,
        photoUrl: photoUrl,
      );
      if (!mounted) return;
      setState(() => _photoUrls.remove(photoUrl));
      await widget.onChanged();
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Фото удалено')));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Ошибка удаления фото: $error')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_photoUrls.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.photo_library_outlined,
              size: 56,
              color: Colors.grey,
            ),
            const SizedBox(height: 12),
            const Text('Нет фотографий'),
            if (widget.canEdit) ...[
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: _busy ? null : _pickAndUpload,
                icon: const Icon(Icons.add_a_photo),
                label: const Text('Добавить фото'),
              ),
            ],
          ],
        ),
      );
    }

    return Stack(
      children: [
        ListView(
          padding: const EdgeInsets.symmetric(vertical: 16),
          children: [
            CarouselSlider(
              items: [
                for (final photoUrl in _photoUrls)
                  Builder(
                    builder: (context) => Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: ColoredBox(
                            color: Colors.black12,
                            child: Image.network(
                              _fullUrl(photoUrl),
                              // contain, а не cover: фото не обрезается
                              // сверху и снизу, поля заполняются фоном.
                              fit: BoxFit.contain,
                              width: double.infinity,
                              height: double.infinity,
                              errorBuilder: (context, error, stackTrace) =>
                                  Container(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.surfaceContainerHighest,
                                    alignment: Alignment.center,
                                    child: const Icon(
                                      Icons.broken_image,
                                      size: 48,
                                    ),
                                  ),
                            ),
                          ),
                        ),
                        if (widget.canEdit)
                          Positioned(
                            top: 8,
                            right: 8,
                            child: IconButton(
                              onPressed: _busy ? null : () => _remove(photoUrl),
                              style: IconButton.styleFrom(
                                backgroundColor: Colors.black.withAlpha(120),
                              ),
                              icon: const Icon(
                                Icons.delete,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
              options: CarouselOptions(
                height: 400,
                enlargeCenterPage: true,
                autoPlay: _photoUrls.length > 1,
                aspectRatio: 16 / 9,
                autoPlayCurve: Curves.fastOutSlowIn,
                enableInfiniteScroll: _photoUrls.length > 1,
                autoPlayAnimationDuration: const Duration(milliseconds: 800),
                viewportFraction: 0.8,
              ),
            ),
            const SizedBox(height: 20),
            if (widget.canEdit)
              Center(
                child: ElevatedButton.icon(
                  onPressed: _busy ? null : _pickAndUpload,
                  icon: const Icon(Icons.add_a_photo),
                  label: const Text('Добавить фото'),
                ),
              ),
          ],
        ),
        if (_busy)
          const Positioned.fill(
            child: ColoredBox(
              color: Color(0x22000000),
              child: Center(child: CircularProgressIndicator()),
            ),
          ),
      ],
    );
  }
}
