import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../modules/login_page/providers/login_page_providers.dart';
import '../modules/login_page/login_page_theme.dart';
import '../modules/login_page/widgets/login_page_carousel.dart';
import '../modules/login_page/widgets/login_page_landing_sections.dart';
import '../modules/login_page/screens/club_info_screen.dart';
import '../modules/public_info/providers/public_info_providers.dart';
import '../modules/public_info/screens/today_schedule_screen.dart';
import '../modules/news/screens/news_list_screen.dart';
import '../modules/users/providers/auth_provider.dart';
import '../utils/app_exit.dart';
import '../widgets/veyonex_logo.dart';
import 'register_screen.dart';

/// Адаптивная страница входа: карусель фото групп и форма.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final ValueNotifier<bool> _obscurePassword = ValueNotifier(true);
  bool _isLoginSheetOpen = false;
  DateTime? _lastBackPressed;

  /// Двойное нажатие «Назад» на странице входа закрывает приложение.
  Future<void> _handleBackPressed() async {
    final now = DateTime.now();
    final last = _lastBackPressed;
    if (last != null && now.difference(last) <= const Duration(seconds: 2)) {
      await exitApp();
      return;
    }
    _lastBackPressed = now;
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Для выхода нажмите кнопку «назад» ещё раз'),
        ),
      );
  }

  @override
  void initState() {
    super.initState();
    if (kDebugMode) {
      _phoneController.text = '+70000000000';
      _passwordController.text = 'admin123';
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<AuthState>>(authProvider, (_, state) {
      if (state is AsyncError) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Ошибка входа: ${state.error}')));
      }
      if (state.valueOrNull?.user != null) {
        // После успешного входа убираем прежнюю подсказку о выходе.
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        // Закрываем шторку входа или экран регистрации, открытые поверх
        // страницы входа. На широком экране она сама — корневой маршрут:
        // maybePop() попал бы в PopScope и показал подсказку о выходе
        // после успешного входа.
        final route = ModalRoute.of(context);
        if (route != null && !route.isCurrent) {
          Navigator.of(context).maybePop();
        }
      }
    });
    ref.listen<String?>(loginErrorProvider, (previous, next) {
      if (next == null || next.isEmpty || next == previous) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(next), backgroundColor: Colors.red),
      );
    });

    final authState = ref.watch(authProvider);
    final publicPage = ref.watch(publicLoginPageProvider);
    final centerLoad = ref.watch(publicCenterLoadProvider);
    final upcomingLessons = ref.watch(publicUpcomingLessonsProvider);
    final hasUpcomingLessons = upcomingLessons.valueOrNull?.isNotEmpty ?? false;
    final settings =
        publicPage.valueOrNull?.settings ?? const LoginPageSettings();
    final slides =
        publicPage.valueOrNull?.slides ?? const <PublicLoginPageSlide>[];
    final isMobile = MediaQuery.sizeOf(context).width < 900;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _handleBackPressed();
      },
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        bottomNavigationBar: isMobile
            ? _buildMobileNav(context, settings)
            : null,
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth >= 900) {
                return _buildWide(
                  context,
                  settings,
                  slides,
                  authState,
                  centerLoad,
                  hasUpcomingLessons,
                );
              }
              return _buildNarrow(
                context,
                constraints,
                settings,
                slides,
                centerLoad,
                hasUpcomingLessons,
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildCarousel(
    LoginPageSettings settings,
    List<PublicLoginPageSlide> slides, {
    bool autoPlay = true,
    bool showHeadline = true,
  }) {
    return LoginPageCarousel(
      slides: slides,
      headline: settings.headline,
      autoPlay: autoPlay,
      showHeadline: showHeadline,
    );
  }

  Widget _buildWide(
    BuildContext context,
    LoginPageSettings settings,
    List<PublicLoginPageSlide> slides,
    AsyncValue<AuthState> authState,
    AsyncValue<CenterLoad> centerLoad,
    bool hasUpcomingLessons,
  ) {
    return Row(
      children: [
        Expanded(
          flex: 6,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final carouselHeight = (constraints.maxHeight * 0.55).clamp(
                320.0,
                560.0,
              );
              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 20, 16, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      settings.headline.isEmpty
                          ? 'Фитнес-центр'
                          : settings.headline,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      children: [
                        _wideNavButton('Расписание', _openTodaySchedule),
                        _wideNavButton('Новости', _openNewsList),
                        _wideNavButton(
                          'О центре',
                          () => _openClubInfo(settings),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: carouselHeight,
                      child: _buildCarousel(
                        settings,
                        slides,
                        autoPlay: !_isLoginSheetOpen,
                        showHeadline: false,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildHeroActions(context, centerLoad, hasUpcomingLessons),
                    const SizedBox(height: 4),
                    LoginPageLandingSections(
                      settings: settings,
                      showDirections: false,
                      showContacts: false,
                      padding: const EdgeInsets.fromLTRB(0, 8, 0, 0),
                    ),
                    const SizedBox(height: 8),
                    LoginPageLandingSections(
                      settings: settings,
                      showUpcoming: false,
                      showDirections: false,
                      padding: const EdgeInsets.fromLTRB(0, 8, 0, 24),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        Expanded(
          flex: 5,
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 430),
                child: _buildLoginCard(context, authState),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _wideNavButton(String label, VoidCallback onPressed) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.compact,
      ),
      child: Text(label),
    );
  }

  Widget _buildNarrow(
    BuildContext context,
    BoxConstraints constraints,
    LoginPageSettings settings,
    List<PublicLoginPageSlide> slides,
    AsyncValue<CenterLoad> centerLoad,
    bool hasUpcomingLessons,
  ) {
    final height = constraints.maxHeight;
    final carouselHeight = (height * 0.45).clamp(320.0, 420.0);

    return SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom + 16,
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Text(
              settings.headline.isEmpty ? 'Фитнес-центр' : settings.headline,
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: SizedBox(
              height: carouselHeight,
              width: double.infinity,
              child: _buildCarousel(
                settings,
                slides,
                autoPlay: !_isLoginSheetOpen,
                showHeadline: false,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: _buildHeroActions(context, centerLoad, hasUpcomingLessons),
          ),
          const SizedBox(height: 4),
          LoginPageLandingSections(
            settings: settings,
            showDirections: false,
            showContacts: false,
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
          ),
          const SizedBox(height: 8),
          LoginPageLandingSections(
            settings: settings,
            showUpcoming: false,
            showDirections: false,
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroActions(
    BuildContext context,
    AsyncValue<CenterLoad> centerLoad,
    bool hasUpcomingLessons,
  ) {
    if (!hasUpcomingLessons) {
      return const SizedBox.shrink();
    }
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final load = centerLoad.valueOrNull;
    final percent = load?.percent;
    final isOpen = load?.isOpen ?? false;
    final statusText = load?.statusText;
    final statusLabel = statusText == null || statusText.isEmpty
        ? (centerLoad.isLoading ? 'Загрузка данных…' : 'Нет данных')
        : statusText;
    final icon = load == null
        ? Icons.hourglass_empty_rounded
        : isOpen
        ? Icons.lock_open_rounded
        : Icons.lock_outline_rounded;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
      decoration: BoxDecoration(
        color: isDark ? scheme.surfaceContainerHighest : LoginPageTheme.panel,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(24),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Центр',
                  style: TextStyle(
                    color: Colors.white.withAlpha(160),
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(18),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      Icon(icon, size: 16, color: Colors.white),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          statusLabel,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          _WelcomeLoadRing(
            percent: percent,
            foreground: Colors.white,
            accent: scheme.secondary,
          ),
        ],
      ),
    );
  }

  Widget _buildMobileNav(BuildContext context, LoginPageSettings settings) {
    final scheme = Theme.of(context).colorScheme;
    return BottomNavigationBar(
      currentIndex: 0,
      type: BottomNavigationBarType.fixed,
      backgroundColor: scheme.surface,
      selectedItemColor: scheme.primary,
      unselectedItemColor: scheme.outline,
      selectedFontSize: 10,
      unselectedFontSize: 10,
      iconSize: 20,
      elevation: 8,
      onTap: (index) {
        switch (index) {
          case 1:
            _openTodaySchedule();
          case 2:
            _openNewsList();
          case 3:
            _openClubInfo(settings);
          case 4:
            _openLoginForm();
        }
      },
      items: const [
        BottomNavigationBarItem(
          icon: Icon(Icons.home_outlined),
          activeIcon: Icon(Icons.home),
          label: 'Главная',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.calendar_month_outlined),
          activeIcon: Icon(Icons.calendar_month),
          label: 'Расписание',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.newspaper_outlined),
          activeIcon: Icon(Icons.newspaper),
          label: 'Новости',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.info_outline),
          activeIcon: Icon(Icons.info),
          label: 'О центре',
        ),
        BottomNavigationBarItem(icon: Icon(Icons.login), label: 'Вход'),
      ],
    );
  }

  Future<void> _openLoginForm() async {
    if (_isLoginSheetOpen) return;
    setState(() => _isLoginSheetOpen = true);
    try {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        builder: (sheetContext) {
          return Consumer(
            builder: (sheetContext, sheetRef, _) {
              return Padding(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                  child: _buildLoginCard(
                    sheetContext,
                    sheetRef.watch(authProvider),
                    mobile: true,
                    providerRef: sheetRef,
                  ),
                ),
              );
            },
          );
        },
      );
    } finally {
      if (mounted) {
        setState(() => _isLoginSheetOpen = false);
      }
    }
  }

  void _openTodaySchedule() {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (context) => const TodayScheduleScreen(),
      ),
    );
  }

  void _openNewsList() {
    Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (context) => const NewsListScreen()),
    );
  }

  void _openClubInfo(LoginPageSettings settings) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (context) => ClubInfoScreen(settings: settings),
      ),
    );
  }

  Widget _buildLoginCard(
    BuildContext context,
    AsyncValue<AuthState> authState, {
    bool mobile = false,
    WidgetRef? providerRef,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final sourceRef = providerRef ?? ref;
    final loginError = sourceRef.watch(loginErrorProvider);
    final loginInProgress =
        sourceRef.watch(loginInProgressProvider) || authState.isLoading;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        mobile ? 22 : 32,
        mobile ? 20 : 32,
        mobile ? 22 : 32,
        mobile ? 16 : 32,
      ),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: scheme.onSurface.withAlpha(20),
            blurRadius: 30,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: AutofillGroup(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  FitSintezLogo(height: mobile ? 44 : 48),
                  const Spacer(),
                  if (kDebugMode)
                    IconButton(
                      tooltip: 'Тестовые пользователи',
                      onPressed: _showTestUsers,
                      icon: const Icon(Icons.bug_report_outlined, size: 20),
                    ),
                ],
              ),
              SizedBox(height: mobile ? 12 : 22),
              Text(
                'Вход в систему',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: scheme.onSurface,
                ),
              ),
              if (!mobile) ...[
                const SizedBox(height: 6),
                Text(
                  'Введите телефон или email и пароль',
                  style: TextStyle(fontSize: 14, color: scheme.outline),
                ),
              ],
              if (loginError != null && loginError.isNotEmpty) ...[
                SizedBox(height: mobile ? 8 : 12),
                Text(
                  loginError,
                  style: TextStyle(
                    color: scheme.error,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              SizedBox(height: mobile ? 12 : 22),
              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: kDebugMode
                    ? const [AutofillHints.username]
                    : null,
                decoration: const InputDecoration(
                  labelText: 'Телефон или email',
                  hintText: '+7 900 000-00-00 или name@example.ru',
                  prefixIcon: Icon(Icons.person_outline),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Введите телефон или email';
                  }
                  return null;
                },
              ),
              SizedBox(height: mobile ? 12 : 14),
              ValueListenableBuilder<bool>(
                valueListenable: _obscurePassword,
                builder: (context, obscured, _) {
                  return TextFormField(
                    controller: _passwordController,
                    obscureText: obscured,
                    textInputAction: TextInputAction.done,
                    autofillHints: kDebugMode
                        ? const [AutofillHints.password]
                        : null,
                    onFieldSubmitted: (_) => _handleLogin(),
                    decoration: InputDecoration(
                      labelText: 'Пароль',
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        tooltip: obscured ? 'Показать пароль' : 'Скрыть пароль',
                        onPressed: () => _obscurePassword.value = !obscured,
                        icon: Icon(
                          obscured
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Введите пароль';
                      }
                      if (value.length < 6) {
                        return 'Пароль должен быть не менее 6 символов';
                      }
                      return null;
                    },
                  );
                },
              ),
              SizedBox(height: mobile ? 16 : 20),
              SizedBox(
                width: double.infinity,
                height: mobile ? 48 : 52,
                child: FilledButton(
                  onPressed: loginInProgress ? null : _handleLogin,
                  style: FilledButton.styleFrom(
                    backgroundColor: scheme.primary,
                    foregroundColor: scheme.onPrimary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: loginInProgress
                      ? SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: scheme.onPrimary,
                          ),
                        )
                      : const Text(
                          'Войти',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      'Нет аккаунта?',
                      style: TextStyle(color: scheme.outline),
                    ),
                  ),
                  TextButton(
                    onPressed: _openRegister,
                    child: const Text('Зарегистрируйтесь'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showTestUsers() async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _testUserChip(
                  sheetContext,
                  '+70000000000',
                  'admin123',
                  'Админ',
                ),
                _testUserChip(
                  sheetContext,
                  '+70000000001',
                  'instructor123',
                  'Инструктор',
                ),
                _testUserChip(
                  sheetContext,
                  '+70000000002',
                  'trainer123',
                  'Тренер',
                ),
                _testUserChip(
                  sheetContext,
                  '+70000000003',
                  'manager123',
                  'Менеджер',
                ),
                _testUserChip(
                  sheetContext,
                  '+79370000004',
                  'client123',
                  'Клиент',
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _testUserChip(
    BuildContext sheetContext,
    String phone,
    String password,
    String label,
  ) {
    final scheme = Theme.of(context).colorScheme;
    return ActionChip(
      label: Text(label),
      visualDensity: VisualDensity.compact,
      backgroundColor: scheme.secondaryContainer,
      labelStyle: TextStyle(color: scheme.onSecondaryContainer),
      side: BorderSide.none,
      onPressed: () {
        Navigator.pop(sheetContext);
        _phoneController.text = phone;
        _passwordController.text = password;
        _handleLogin();
      },
    );
  }

  void _openRegister() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const RegisterScreen()),
    );
  }

  void _handleLogin() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    ref
        .read(authProvider.notifier)
        .login(_phoneController.text.trim(), _passwordController.text);
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _passwordController.dispose();
    _obscurePassword.dispose();
    super.dispose();
  }
}

class _WelcomeLoadRing extends StatelessWidget {
  const _WelcomeLoadRing({
    required this.percent,
    required this.foreground,
    required this.accent,
  });

  final int? percent;
  final Color foreground;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final value = ((percent ?? 0).clamp(0, 100)) / 100;
    return SizedBox(
      width: 74,
      height: 74,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: value),
        duration: const Duration(milliseconds: 700),
        curve: Curves.easeOutCubic,
        builder: (context, animated, _) {
          return Stack(
            alignment: Alignment.center,
            children: [
              SizedBox.expand(
                child: CircularProgressIndicator(
                  value: animated,
                  strokeWidth: 6,
                  backgroundColor: foreground.withValues(alpha: 0.2),
                  valueColor: AlwaysStoppedAnimation<Color>(accent),
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    percent == null ? '—' : '${(animated * 100).round()}%',
                    style: TextStyle(
                      color: foreground,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    'загрузка',
                    style: TextStyle(
                      color: foreground.withValues(alpha: 0.76),
                      fontSize: 9,
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}
