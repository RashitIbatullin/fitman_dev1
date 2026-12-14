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
            child: LayoutBuilder(
              builder: (context, constraints) {
                final carouselHeight = (constraints.maxHeight * 0.40).clamp(
                  170.0,
                  300.0,
                );
                return Column(
                  children: [
                    Expanded(
                      child: ClipRect(
                        child: SingleChildScrollView(
                          physics: const NeverScrollableScrollPhysics(),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  12,
                                  10,
                                  12,
                                  6,
                                ),
                                child: Text(
                                  headline.isEmpty
                                      ? 'ФитСинтез'
                                      : headline,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: scheme.onSurface,
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(18),
                                  child: SizedBox(
                                    height: carouselHeight,
                                    width: double.infinity,
                                    child: _PreviewHero(
                                      slide: slide,
                                      imageUrl: slide == null
                                          ? null
                                          : _fullUrl(slide.photoUrl),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 9),
                                child: _PreviewTrialBanner(),
                              ),
                              const SizedBox(height: 6),
                              const _PreviewUpcomingSection(),
                              const SizedBox(height: 8),
                              const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 9),
                                child: _PreviewLoadPanel(),
                              ),
                              const SizedBox(height: 10),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const _PreviewBottomNav(),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _PreviewTrialBanner extends StatelessWidget {
  const _PreviewTrialBanner();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: scheme.secondaryContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.card_giftcard,
                  color: scheme.onSecondaryContainer,
                  size: 16,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Пробное занятие',
                  style: TextStyle(
                    color: scheme.onSurface,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Первое знакомство с центром — бесплатно.',
            style: TextStyle(color: scheme.outline, fontSize: 8.5),
          ),
          const SizedBox(height: 8),
          Container(
            height: 29,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: scheme.primary,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Text(
              'Записаться на пробное',
              style: TextStyle(
                color: scheme.onPrimary,
                fontSize: 9.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PreviewUpcomingSection extends StatelessWidget {
  const _PreviewUpcomingSection();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    const titles = [
      'К-рор фитнес',
      'Йога',
      'Силовой тренинг',
      'Пилатес',
      'Растяжка',
    ];
    const times = [
      ('18:00', 'Сегодня'),
      ('19:00', 'Завтра'),
      ('10:00', '16 дек'),
      ('11:30', '17 дек'),
      ('17:00', '18 дек'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 10, 0),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Ближайшие занятия',
                  style: TextStyle(
                    color: scheme.onSurface,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                'Все',
                style: TextStyle(
                  color: scheme.primary,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        for (var i = 0; i < 5; i++) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 9),
            child: _PreviewUpcomingCard(
              title: titles[i],
              time: times[i].$1,
              day: times[i].$2,
            ),
          ),
          const SizedBox(height: 6),
        ],
      ],
    );
  }
}

class _PreviewUpcomingCard extends StatelessWidget {
  const _PreviewUpcomingCard({
    required this.title,
    required this.time,
    required this.day,
  });

  final String title;
  final String time;
  final String day;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: scheme.onSurface.withAlpha(14),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 43,
            padding: const EdgeInsets.symmetric(vertical: 5),
            decoration: BoxDecoration(
              color: scheme.secondaryContainer,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Column(
              children: [
                Text(
                  time,
                  style: TextStyle(
                    color: scheme.onSecondaryContainer,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  day,
                  style: TextStyle(
                    color: scheme.onSecondaryContainer.withAlpha(190),
                    fontSize: 7,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: scheme.onSurface,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PreviewBottomNav extends StatelessWidget {
  const _PreviewBottomNav();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    const items = [
      (Icons.home, 'Главная'),
      (Icons.calendar_month_outlined, 'Расписание'),
      (Icons.newspaper_outlined, 'Новости'),
      (Icons.info_outline, 'О центре'),
      (Icons.login, 'Вход'),
    ];
    return Container(
      height: 43,
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(
          top: BorderSide(color: scheme.outlineVariant.withAlpha(120)),
        ),
      ),
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++)
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    items[i].$1,
                    size: 17,
                    color: i == 0 ? scheme.primary : scheme.outline,
                  ),
                  const SizedBox(height: 1),
                  Text(
                    items[i].$2,
                    style: TextStyle(
                      color: i == 0 ? scheme.primary : scheme.outline,
                      fontSize: 7.5,
                      fontWeight: i == 0 ? FontWeight.w600 : FontWeight.normal,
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

class _PreviewHero extends StatelessWidget {
  const _PreviewHero({required this.slide, required this.imageUrl});

  final LoginPageSlide? slide;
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
        if (slide != null)
          Positioned(
            left: 12,
            right: 12,
            bottom: 10,
            child: Column(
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
  const _PreviewLoadPanel();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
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
                  'Текущая загрузка центра',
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
        ],
      ),
    );
  }
}
