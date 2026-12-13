import 'dart:async';

import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../services/api_service.dart';
import '../../../utils/center_time.dart';
import '../../../widgets/veyonex_logo.dart';
import '../login_page_theme.dart';

/// Карусель страницы входа: фото группы и статичный заголовок под ним.
///
/// На фотографии показаны название группы и ближайшее занятие, а настроенный
/// заголовок не участвует в PageView и стоит ниже фотографии.
class LoginPageCarousel extends StatefulWidget {
  const LoginPageCarousel({
    super.key,
    required this.slides,
    required this.headline,
    this.onAbout,
    this.autoPlay = true,
    this.showHeadline = true,
  });

  final List<PublicLoginPageSlide> slides;
  final String headline;
  final VoidCallback? onAbout;
  final bool autoPlay;
  final bool showHeadline;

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
        showHeadline: widget.showHeadline,
      );
    }

    final current = _current.clamp(0, widget.slides.length - 1);

    final carousel = ClipRRect(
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
                final item = widget.slides[index];
                return _CarouselSlide(
                  slide: item,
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
              top: 14,
              child: _CarouselDots(
                count: widget.slides.length,
                current: current,
              ),
            ),
          ],
        ),
      ),
    );

    if (!widget.showHeadline) {
      return carousel;
    }

    return Column(
      children: [
        Expanded(child: carousel),
        const SizedBox(height: 12),
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: SizedBox(
            width: double.infinity,
            child: _HeroHeadline(
              headline: widget.headline,
              onAbout: widget.onAbout,
            ),
          ),
        ),
      ],
    );
  }
}

class _CarouselSlide extends StatelessWidget {
  const _CarouselSlide({required this.slide, required this.imageUrl});

  final PublicLoginPageSlide slide;
  final String imageUrl;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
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
                colors: [
                  LoginPageTheme.gradientStart,
                  LoginPageTheme.gradientEnd,
                ],
              ),
            ),
          ),
          loadingBuilder: (context, child, progress) {
            if (progress == null) return child;
            return const ColoredBox(color: LoginPageTheme.gradientStart);
          },
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.transparent, Color(0xDD000000)],
              stops: [0.45, 1],
            ),
          ),
        ),
        Positioned(
          left: 20,
          right: 20,
          bottom: 18,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (slide.groupName.isNotEmpty)
                Text(
                  slide.groupName.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: scheme.secondary,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                  ),
                ),
              const SizedBox(height: 5),
              Text(
                _lessonText,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  height: 1.15,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String get _lessonText {
    final next = slide.nextLessonAt;
    if (next == null) {
      if (slide.groupDescription.trim().isNotEmpty) {
        return slide.groupDescription.trim();
      }
      return 'Расписание группы скоро появится';
    }
    final at = CenterTime.from(next);
    final now = CenterTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(at.year, at.month, at.day);
    final prefix = switch (day.difference(today).inDays) {
      0 => 'сегодня',
      1 => 'завтра',
      _ => DateFormat('d MMMM', 'ru').format(at),
    };
    return 'Ближайшее занятие: $prefix, ${DateFormat('HH:mm', 'ru').format(at)}';
  }
}

/// Заголовок под фотографией: не участвует в PageView и не листается.
class _HeroHeadline extends StatelessWidget {
  const _HeroHeadline({required this.headline, this.onAbout});

  final String headline;
  final VoidCallback? onAbout;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            headline,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: scheme.onSurface,
              fontSize: 18,
              fontWeight: FontWeight.w800,
              height: 1.15,
            ),
          ),
        ),
        if (onAbout != null)
          TextButton(
            onPressed: onAbout,
            style: TextButton.styleFrom(
              minimumSize: Size.zero,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text(
              'О клубе',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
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
    final scheme = Theme.of(context).colorScheme;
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
                  ? scheme.secondary
                  : Colors.white.withAlpha(140),
              borderRadius: BorderRadius.circular(3),
            ),
          ),
      ],
    );
  }
}

class _LoginPageFallback extends StatelessWidget {
  const _LoginPageFallback({
    required this.headline,
    required this.showHeadline,
  });

  final String headline;
  final bool showHeadline;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxHeight < 260;
        final padding = compact ? 18.0 : 28.0;
        final logoHeight = compact ? 36.0 : 52.0;
        final gap = compact ? 14.0 : 32.0;
        final headlineSize = compact ? 22.0 : 32.0;

        return DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                LoginPageTheme.gradientStart,
                LoginPageTheme.gradientEnd,
              ],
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
                padding: EdgeInsets.all(padding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    FitSintezLogo(height: logoHeight, inverse: true),
                    if (showHeadline) ...[
                      SizedBox(height: gap),
                      Text(
                        headline,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: headlineSize,
                          fontWeight: FontWeight.w800,
                          height: 1.08,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
