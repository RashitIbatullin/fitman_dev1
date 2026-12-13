import 'dart:async';

import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../services/api_service.dart';
import '../../../utils/center_time.dart';
import '../../../widgets/veyonex_logo.dart';
import '../login_page_theme.dart';

/// Карусель страницы входа: фото групп и статичный блок информации под ним.
///
/// Текст не прокручивается вместе с фотографией: PageView двигает только
/// изображение, а описание группы или ближайшее занятие меняется под ним.
/// Без слайдов показывает градиент с логотипом.
class LoginPageCarousel extends StatefulWidget {
  const LoginPageCarousel({
    super.key,
    required this.slides,
    required this.headline,
    this.autoPlay = true,
  });

  final List<PublicLoginPageSlide> slides;
  final String headline;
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
      return _LoginPageFallback(headline: widget.headline);
    }

    final current = _current.clamp(0, widget.slides.length - 1);
    final slide = widget.slides[current];

    return Column(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(26),
            child: Listener(
              onPointerDown: (_) => _pause(),
              onPointerUp: (_) => _resume(),
              onPointerCancel: (_) => _resume(),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  PageView.builder(
                    controller: _controller,
                    itemCount: widget.slides.length,
                    onPageChanged: (index) {
                      setState(() => _current = index);
                    },
                    itemBuilder: (context, index) {
                      return _CarouselSlide(
                        imageUrl: _fullUrl(widget.slides[index].url),
                      );
                    },
                  ),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Color(0x77000000)],
                        stops: [0.62, 1],
                      ),
                    ),
                  ),
                  Positioned(
                    right: 18,
                    bottom: 14,
                    child: _CarouselDots(
                      count: widget.slides.length,
                      current: current,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 92),
          child: SizedBox(
            width: double.infinity,
            child: _SlideInfo(slide: slide),
          ),
        ),
      ],
    );
  }
}

class _CarouselSlide extends StatelessWidget {
  const _CarouselSlide({required this.imageUrl});

  final String imageUrl;

  @override
  Widget build(BuildContext context) {
    return Image.network(
      imageUrl,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) => const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [LoginPageTheme.gradientStart, LoginPageTheme.gradientEnd],
          ),
        ),
      ),
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return const ColoredBox(color: LoginPageTheme.gradientStart);
      },
    );
  }
}

/// Статичный текст под фотографией: не участвует в PageView.
class _SlideInfo extends StatelessWidget {
  const _SlideInfo({required this.slide});

  final PublicLoginPageSlide slide;

  String? get _primaryText {
    if (slide.nextLessonAt != null) {
      return 'Ближайшее занятие: ${_formatLesson(slide.nextLessonAt!)}';
    }
    if (slide.groupDescription.trim().isNotEmpty) {
      return slide.groupDescription.trim();
    }
    if (slide.caption.trim().isNotEmpty) {
      return slide.caption.trim();
    }
    return null;
  }

  String? get _secondaryText {
    if (slide.nextLessonAt != null && slide.caption.trim().isNotEmpty) {
      return slide.caption.trim();
    }
    if (slide.nextLessonAt == null &&
        slide.groupDescription.trim().isNotEmpty &&
        slide.caption.trim().isNotEmpty) {
      return slide.caption.trim();
    }
    return null;
  }

  String _formatLesson(DateTime instant) {
    final at = CenterTime.from(instant);
    final now = CenterTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(at.year, at.month, at.day);
    final prefix = switch (day.difference(today).inDays) {
      0 => 'сегодня',
      1 => 'завтра',
      _ => DateFormat('d MMMM', 'ru').format(at),
    };
    return '$prefix, ${DateFormat('HH:mm', 'ru').format(at)}';
  }

  @override
  Widget build(BuildContext context) {
    final primary = _primaryText;
    final secondary = _secondaryText;

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      child: Column(
        key: ValueKey('${slide.id}-$primary-$secondary'),
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: 18,
                height: 2,
                decoration: BoxDecoration(
                  color: LoginPageTheme.accent,
                  borderRadius: BorderRadius.circular(1),
                ),
              ),
              const SizedBox(width: 7),
              if (slide.groupName.isNotEmpty)
                Expanded(
                  child: Text(
                    slide.groupName.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: LoginPageTheme.inkMuted,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            primary ?? 'Расписание группы скоро появится',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: LoginPageTheme.ink,
              fontSize: 18,
              fontWeight: FontWeight.w800,
              height: 1.2,
            ),
          ),
          if (secondary != null) ...[
            const SizedBox(height: 3),
            Text(
              secondary,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: LoginPageTheme.inkMuted,
                fontSize: 12,
                height: 1.3,
              ),
            ),
          ],
        ],
      ),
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
                  ? LoginPageTheme.accent
                  : Colors.white.withAlpha(140),
              borderRadius: BorderRadius.circular(3),
            ),
          ),
      ],
    );
  }
}

class _LoginPageFallback extends StatelessWidget {
  const _LoginPageFallback({required this.headline});

  final String headline;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [LoginPageTheme.gradientStart, LoginPageTheme.gradientEnd],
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
                color: LoginPageTheme.accent.withAlpha(24),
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
              ],
            ),
          ),
        ],
      ),
    );
  }
}
