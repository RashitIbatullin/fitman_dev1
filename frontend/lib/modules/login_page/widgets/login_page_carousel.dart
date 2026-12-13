import 'dart:async';

import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';

import '../../../services/api_service.dart';
import '../../../widgets/veyonex_logo.dart';

/// Карусель страницы входа: фото групп, заголовок и точки.
///
/// Без слайдов показывает градиент с логотипом, а не пустой экран.
class LoginPageCarousel extends StatefulWidget {
  const LoginPageCarousel({
    super.key,
    required this.slides,
    required this.headline,
    required this.subheadline,
    this.autoPlay = true,
  });

  final List<PublicLoginPageSlide> slides;
  final String headline;
  final String subheadline;
  final bool autoPlay;

  @override
  State<LoginPageCarousel> createState() => _LoginPageCarouselState();
}

class _LoginPageCarouselState extends State<LoginPageCarousel> {
  late final PageController _controller;
  Timer? _timer;
  int _current = 0;
  bool _paused = false;

  bool get _canAutoPlay => widget.autoPlay && widget.slides.length > 1;

  @override
  void initState() {
    super.initState();
    _controller = PageController();
    _restartTimer();
  }

  @override
  void didUpdateWidget(covariant LoginPageCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.slides.length != widget.slides.length ||
        oldWidget.autoPlay != widget.autoPlay) {
      if (_current >= widget.slides.length) {
        _current = 0;
      }
      _restartTimer();
    }
  }

  void _restartTimer() {
    _timer?.cancel();
    if (!_canAutoPlay) return;
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted || _paused || !_controller.hasClients) return;
      final next = (_current + 1) % widget.slides.length;
      _controller.animateToPage(
        next,
        duration: const Duration(milliseconds: 650),
        curve: Curves.easeInOutCubic,
      );
    });
  }

  void _pause() {
    _paused = true;
  }

  void _resume() {
    _paused = false;
  }

  String _fullUrl(String url) {
    if (url.startsWith('http')) return url;
    final base = ApiService.baseUrl;
    return '$base/${url.startsWith('/') ? url.substring(1) : url}';
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.slides.isEmpty) {
      return _LoginPageFallback(
        headline: widget.headline,
        subheadline: widget.subheadline,
      );
    }

    return Listener(
      onPointerDown: (_) => _pause(),
      onPointerUp: (_) => _resume(),
      onPointerCancel: (_) => _resume(),
      child: Stack(
        fit: StackFit.expand,
        children: [
          PageView.builder(
            controller: _controller,
            itemCount: widget.slides.length,
            onPageChanged: (index) => setState(() => _current = index),
            itemBuilder: (context, index) {
              final slide = widget.slides[index];
              return _CarouselSlide(
                slide: slide,
                headline: widget.headline,
                imageUrl: _fullUrl(slide.url),
              );
            },
          ),
          Positioned(
            left: 24,
            right: 24,
            bottom: 20,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    widget.subheadline,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withAlpha(220),
                      fontSize: 13,
                      height: 1.35,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                _CarouselDots(count: widget.slides.length, current: _current),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CarouselSlide extends StatelessWidget {
  const _CarouselSlide({
    required this.slide,
    required this.headline,
    required this.imageUrl,
  });

  final PublicLoginPageSlide slide;
  final String headline;
  final String imageUrl;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.network(
          imageUrl,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF13212B), Color(0xFF314B3E)],
              ),
            ),
          ),
          loadingBuilder: (context, child, progress) {
            if (progress == null) return child;
            return const ColoredBox(color: Color(0xFF13212B));
          },
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x99000000), Color(0x22000000), Color(0xDD000000)],
              stops: [0, 0.42, 1],
            ),
          ),
        ),
        Positioned(
          left: 24,
          right: 24,
          bottom: 58,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (slide.groupName.isNotEmpty)
                Text(
                  slide.groupName.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFFB8E986),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.4,
                  ),
                ),
              const SizedBox(height: 8),
              Text(
                headline,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  height: 1.08,
                ),
              ),
              if (slide.caption.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  slide.caption,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withAlpha(230),
                    fontSize: 14,
                    height: 1.35,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _CarouselDots extends StatelessWidget {
  const _CarouselDots({required this.count, required this.current});

  final int count;
  final int current;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var index = 0; index < count; index++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            margin: const EdgeInsets.only(left: 5),
            width: index == current ? 18 : 6,
            height: 6,
            decoration: BoxDecoration(
              color: index == current
                  ? const Color(0xFFB8E986)
                  : Colors.white.withAlpha(110),
              borderRadius: BorderRadius.circular(3),
            ),
          ),
      ],
    );
  }
}

class _LoginPageFallback extends StatelessWidget {
  const _LoginPageFallback({required this.headline, required this.subheadline});

  final String headline;
  final String subheadline;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF13212B), Color(0xFF314B3E)],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            right: -70,
            top: -50,
            child: Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFB8E986).withAlpha(18),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const VeyonexLogo(height: 52, inverse: true),
                const SizedBox(height: 32),
                Text(
                  headline,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                    height: 1.08,
                  ),
                ),
                if (subheadline.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    subheadline,
                    style: TextStyle(
                      color: Colors.white.withAlpha(205),
                      fontSize: 15,
                      height: 1.45,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
