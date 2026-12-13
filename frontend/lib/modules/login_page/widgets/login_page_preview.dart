import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';

import '../../../services/api_service.dart';
import '../../../utils/center_time.dart';
import '../../../widgets/veyonex_logo.dart';
import '../login_page_theme.dart';

/// Телефонный предпросмотр страницы входа для админского экрана.
class LoginPagePreview extends StatelessWidget {
  const LoginPagePreview({
    super.key,
    required this.headline,
    required this.slides,
    required this.isEnabled,
  });

  final String headline;
  final List<LoginPageSlide> slides;
  final bool isEnabled;

  String _fullUrl(String url) {
    if (url.startsWith('http')) return url;
    final base = ApiService.baseUrl;
    return '$base/${url.startsWith('/') ? url.substring(1) : url}';
  }

  @override
  Widget build(BuildContext context) {
    final active = isEnabled
        ? slides.where((slide) => slide.isActive).toList()
        : const <LoginPageSlide>[];
    final slide = active.isEmpty ? null : active.first;

    return AspectRatio(
      aspectRatio: 9 / 19.5,
      child: Container(
        decoration: BoxDecoration(
          color: LoginPageTheme.gradientStart,
          borderRadius: BorderRadius.circular(38),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(40),
              blurRadius: 28,
              offset: const Offset(0, 14),
            ),
          ],
        ),
        padding: const EdgeInsets.all(7),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(31),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (slide == null)
                const DecoratedBox(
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
                )
              else
                Image.network(
                  _fullUrl(slide.photoUrl),
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) =>
                      const DecoratedBox(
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
                ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0x88000000),
                      Color(0x11000000),
                      Color(0xCC000000),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 20,
                right: 20,
                top: 28,
                child: const VeyonexLogo(height: 24, inverse: true),
              ),
              if (slide != null)
                Positioned(
                  left: 18,
                  right: 18,
                  bottom: 304,
                  child: _PreviewPhotoCaption(slide: slide),
                ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 236,
                child: _PreviewHeroHeadline(
                  headline: headline,
                  caption: slide?.caption ?? '',
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 22),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(24),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Вход в систему',
                        style: TextStyle(
                          color: LoginPageTheme.ink,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _PreviewField(label: 'Телефон или email'),
                      const SizedBox(height: 8),
                      _PreviewField(label: 'Пароль'),
                      const SizedBox(height: 12),
                      Container(
                        height: 38,
                        width: double.infinity,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: LoginPageTheme.ink,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: const Text(
                          'Войти',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PreviewPhotoCaption extends StatelessWidget {
  const _PreviewPhotoCaption({required this.slide});

  final LoginPageSlide slide;

  @override
  Widget build(BuildContext context) {
    final next = slide.nextLessonAt;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (slide.groupName.isNotEmpty)
          Text(
            slide.groupName.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: LoginPageTheme.accent,
              fontSize: 8,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.1,
            ),
          ),
        const SizedBox(height: 3),
        Text(
          next == null
              ? (slide.groupDescription.trim().isNotEmpty
                    ? slide.groupDescription.trim()
                    : 'Расписание группы скоро появится')
              : 'Ближайшее занятие: ${_formatNextLesson(next)}',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 13,
            fontWeight: FontWeight.w800,
            height: 1.15,
          ),
        ),
      ],
    );
  }
}

class _PreviewHeroHeadline extends StatelessWidget {
  const _PreviewHeroHeadline({required this.headline, required this.caption});

  final String headline;
  final String caption;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: LoginPageTheme.background,
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            headline.isEmpty ? 'Вход' : headline,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: LoginPageTheme.ink,
              fontSize: 14,
              fontWeight: FontWeight.w800,
              height: 1.15,
            ),
          ),
          if (caption.trim().isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              caption.trim(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: LoginPageTheme.inkMuted,
                fontSize: 9,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

String _formatNextLesson(DateTime instant) {
  return CenterTime.format(instant, 'd MMMM, HH:mm', locale: 'ru');
}

class _PreviewField extends StatelessWidget {
  const _PreviewField({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 38,
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        border: Border.all(color: LoginPageTheme.ink.withAlpha(55)),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: const TextStyle(color: LoginPageTheme.inkMuted, fontSize: 10),
      ),
    );
  }
}
