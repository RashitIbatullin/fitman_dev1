import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/api_service.dart';
import '../../public_info/providers/public_info_providers.dart';

/// Карусель фотографий страницы «О центре».
///
/// Кнопка загрузки и удаления показывается только администратору.
class CenterPhotoCarousel extends ConsumerStatefulWidget {
  const CenterPhotoCarousel({
    super.key,
    required this.photos,
    required this.isAdmin,
  });

  final List<CenterPhoto> photos;
  final bool isAdmin;

  @override
  ConsumerState<CenterPhotoCarousel> createState() =>
      _CenterPhotoCarouselState();
}

class _CenterPhotoCarouselState extends ConsumerState<CenterPhotoCarousel> {
  final PageController _controller = PageController();
  Timer? _timer;
  int _current = 0;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _restartTimer();
  }

  @override
  void didUpdateWidget(covariant CenterPhotoCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.photos.length != widget.photos.length) {
      if (_current >= widget.photos.length) {
        _current = 0;
      }
      _restartTimer();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _restartTimer() {
    _timer?.cancel();
    if (widget.photos.length <= 1) return;
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted || !_controller.hasClients) return;
      final next = (_current + 1) % widget.photos.length;
      _controller.animateToPage(
        next,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOutCubic,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final photos = widget.photos;
    final height = MediaQuery.sizeOf(context).width >= 700 ? 340.0 : 210.0;
    return SizedBox(
      height: height,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (photos.isEmpty)
              _EmptyPhoto()
            else
              PageView.builder(
                controller: _controller,
                itemCount: photos.length,
                onPageChanged: (index) => setState(() => _current = index),
                itemBuilder: (context, index) {
                  final photo = photos[index];
                  return _PhotoSlide(
                    photo: photo,
                    onDelete: widget.isAdmin
                        ? () => _deletePhoto(photo)
                        : null,
                  );
                },
              ),
            if (photos.length > 1)
              Positioned(
                left: 0,
                right: 0,
                bottom: 10,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var index = 0; index < photos.length; index++)
                      Container(
                        width: index == _current ? 16 : 6,
                        height: 5,
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        decoration: BoxDecoration(
                          color: index == _current
                              ? scheme.secondary
                              : Colors.white.withAlpha(150),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                  ],
                ),
              ),
            if (widget.isAdmin)
              Positioned(
                top: 10,
                right: 10,
                child: _AdminButton(
                  icon: Icons.upload_outlined,
                  label: _busy ? 'Загрузка...' : 'Загрузить фото',
                  onPressed: _busy ? null : _uploadPhoto,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _uploadPhoto() async {
    final platformFile = await FilePicker.pickFile(type: FileType.image);
    if (platformFile == null || !mounted) return;
    setState(() => _busy = true);
    try {
      final bytes = await platformFile.readAsBytes();
      await ApiService.uploadCenterPhoto(bytes, platformFile.name);
      if (!mounted) return;
      ref.invalidate(publicCenterPhotosProvider);
      _showMessage('Фотография добавлена');
    } catch (error) {
      if (mounted) _showError('Не удалось загрузить фото: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _deletePhoto(CenterPhoto photo) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Удалить фотографию?'),
        content: const Text('Фото пропадёт с публичной страницы «О центре».'),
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
    try {
      await ApiService.deleteCenterPhoto(photo.id);
      if (!mounted) return;
      ref.invalidate(publicCenterPhotosProvider);
      _showMessage('Фотография удалена');
    } catch (error) {
      if (mounted) _showError('Не удалось удалить фото: $error');
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }
}

class _PhotoSlide extends StatelessWidget {
  const _PhotoSlide({required this.photo, this.onDelete});

  final CenterPhoto photo;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final imageUrl = _fullUrl(photo.url);
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.network(
          imageUrl,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => _EmptyPhoto(),
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.transparent, Color(0xAA000000)],
              stops: [0.55, 1],
            ),
          ),
        ),
        if (photo.caption.trim().isNotEmpty)
          Positioned(
            left: 16,
            right: 16,
            bottom: 26,
            child: Text(
              photo.caption.trim(),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        if (onDelete != null)
          Positioned(
            top: 10,
            left: 10,
            child: _AdminButton(
              icon: Icons.delete_outline,
              label: 'Удалить',
              onPressed: onDelete,
            ),
          ),
      ],
    );
  }
}

class _EmptyPhoto extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0E2A47), Color(0xFF1C6E8C)],
        ),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.photo_library_outlined, size: 40, color: scheme.secondary),
            const SizedBox(height: 8),
            const Text(
              'Фотографии центра скоро появятся',
              style: TextStyle(color: Colors.white70, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}

class _AdminButton extends StatelessWidget {
  const _AdminButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surface.withAlpha(230),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: scheme.primary),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  color: scheme.primary,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _fullUrl(String url) {
  if (url.startsWith('http')) return url;
  final base = ApiService.baseUrl;
  return '$base/${url.startsWith('/') ? url.substring(1) : url}';
}
