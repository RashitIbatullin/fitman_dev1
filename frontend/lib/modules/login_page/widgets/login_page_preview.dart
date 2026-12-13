import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../services/api_service.dart';
import '../../../utils/center_time.dart';
import '../../../widgets/veyonex_logo.dart';
import '../login_page_theme.dart';

/// Телефонный предпросмотр актуальной страницы входа.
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
    final scheme = Theme.of(context).colorScheme;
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
          child: ColoredBox(
            color: Theme.of(context).scaffoldBackgroundColor,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(9, 9, 9, 0),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: SizedBox(
                      height: 188,
                      width: double.infinity,
                      child: _PreviewHero(
                        slide: slide,
                        headline: headline,
                        imageUrl: slide == null
                            ? null
                            : _fullUrl(slide.photoUrl),
                      ),
                    ),
                  ),
                ),
                if (slide != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 7, 10, 2),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            headline,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: scheme.onSurface,
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Text(
                          'О клубе',
                          style: TextStyle(
                            color: scheme.outline,
                            fontSize: 8,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                _PreviewLoadPanel(),
                Expanded(
                  child: Container(
                    margin: const EdgeInsets.fromLTRB(9, 8, 9, 9),
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
                    decoration: BoxDecoration(
                      color: scheme.surface,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: scheme.onSurface.withAlpha(16),
                          blurRadius: 14,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const FitSintezLogo(height: 24),
                        const SizedBox(height: 10),
                        Text(
                          'Вход в систему',
                          style: TextStyle(
                            color: scheme.onSurface,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 10),
                        _PreviewField(label: 'Телефон или email'),
                        const SizedBox(height: 6),
                        _PreviewField(label: 'Пароль'),
                        const SizedBox(height: 10),
                        Container(
                          height: 34,
                          width: double.infinity,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: scheme.primary,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            'Войти',
                            style: TextStyle(
                              color: scheme.onPrimary,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Нет аккаунта? Зарегистрируйтесь',
                          style: TextStyle(color: scheme.outline, fontSize: 8),
                        ),
                        const Spacer(),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PreviewHero extends StatelessWidget {
  const _PreviewHero({
    required this.slide,
    required this.headline,
    required this.imageUrl,
  });

  final LoginPageSlide? slide;
  final String headline;
  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Stack(
      fit: StackFit.expand,
      children: [
        if (imageUrl == null)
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
            child: Center(child: FitSintezLogo(height: 34, inverse: true)),
          )
        else
          Image.network(
            imageUrl!,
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
          ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.transparent, Color(0xCC000000)],
              stops: [0.5, 1],
            ),
          ),
        ),
        Positioned(
          left: 12,
          right: 12,
          bottom: 10,
          child: slide == null
              ? Text(
                  headline,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (slide!.groupName.isNotEmpty)
                      Text(
                        slide!.groupName.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: scheme.secondary,
                          fontSize: 7,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1,
                        ),
                      ),
                    const SizedBox(height: 3),
                    Text(
                      _lessonText(slide!),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        height: 1.15,
                      ),
                    ),
                  ],
                ),
        ),
        if (slide != null)
          const Positioned(
            right: 10,
            top: 10,
            child: Row(
              children: [
                _PreviewDot(active: true),
                _PreviewDot(active: false),
                _PreviewDot(active: false),
              ],
            ),
          ),
      ],
    );
  }

  String _lessonText(LoginPageSlide slide) {
    final next = slide.nextLessonAt;
    if (next == null) {
      return slide.groupDescription.trim().isEmpty
          ? 'Расписание группы скоро появится'
          : slide.groupDescription.trim();
    }
    return 'Ближайшее занятие: '
        '${DateFormat('d MMMM, HH:mm', 'ru').format(CenterTime.from(next))}';
  }
}

class _PreviewDot extends StatelessWidget {
  const _PreviewDot({required this.active});

  final bool active;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: active ? 12 : 5,
      height: 4,
      margin: const EdgeInsets.only(left: 3),
      decoration: BoxDecoration(
        color: active ? scheme.secondary : Colors.white.withAlpha(140),
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }
}

class _PreviewLoadPanel extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.fromLTRB(9, 7, 9, 0),
      padding: const EdgeInsets.fromLTRB(10, 9, 10, 9),
      decoration: BoxDecoration(
        color: isDark ? scheme.surfaceContainerHighest : LoginPageTheme.panel,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withAlpha(18),
                ),
                child: Icon(Icons.insights, color: scheme.secondary, size: 14),
              ),
              const SizedBox(width: 7),
              const Expanded(
                child: Text(
                  'Текущая загрузка клуба',
                  style: TextStyle(color: Colors.white70, fontSize: 8),
                ),
              ),
              const Text(
                '5%',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: LinearProgressIndicator(
              value: 0.05,
              minHeight: 3,
              backgroundColor: Colors.white.withAlpha(50),
              valueColor: AlwaysStoppedAnimation(scheme.secondary),
            ),
          ),
          const SizedBox(height: 7),
          Row(
            children: [
              _PreviewAction(label: 'Пробное', icon: Icons.card_giftcard),
              const SizedBox(width: 4),
              _PreviewAction(
                label: 'Расписание',
                icon: Icons.calendar_month_outlined,
              ),
              const SizedBox(width: 4),
              _PreviewAction(label: 'Новости', icon: Icons.newspaper_outlined),
            ],
          ),
        ],
      ),
    );
  }
}

class _PreviewAction extends StatelessWidget {
  const _PreviewAction({required this.label, required this.icon});

  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Expanded(
      child: Container(
        height: 26,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: scheme.secondary,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 9, color: scheme.onSecondary),
            const SizedBox(width: 2),
            Text(
              label,
              style: TextStyle(
                color: scheme.onSecondary,
                fontSize: 7,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PreviewField extends StatelessWidget {
  const _PreviewField({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      height: 30,
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 9),
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        border: Border.all(color: scheme.outline.withAlpha(90)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(label, style: TextStyle(color: scheme.outline, fontSize: 8)),
    );
  }
}
