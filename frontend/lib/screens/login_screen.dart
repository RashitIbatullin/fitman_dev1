import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../modules/login_page/providers/login_page_providers.dart';
import '../modules/login_page/login_page_theme.dart';
import '../modules/login_page/widgets/login_page_carousel.dart';
import '../modules/login_page/widgets/login_page_landing_sections.dart';
import '../modules/login_page/screens/club_info_screen.dart';
import '../modules/leads/screens/trial_lesson_sheet.dart';
import '../modules/public_info/providers/public_info_providers.dart';
import '../modules/public_info/screens/today_schedule_screen.dart';
import '../modules/news/screens/news_list_screen.dart';
import '../modules/users/providers/auth_provider.dart';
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
  bool _obscurePassword = true;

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
        Navigator.of(context).maybePop();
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
    final settings =
        publicPage.valueOrNull?.settings ?? const LoginPageSettings();
    final slides =
        publicPage.valueOrNull?.slides ?? const <PublicLoginPageSlide>[];
    final isMobile = MediaQuery.sizeOf(context).width < 900;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      bottomNavigationBar: isMobile ? _buildMobileNav(context, settings) : null,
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
              );
            }
            return _buildNarrow(
              context,
              constraints,
              settings,
              slides,
              centerLoad,
            );
          },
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
                          ? 'ФитСинтез'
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
                        _wideNavButton(
                          'Расписание',
                          _openTodaySchedule,
                        ),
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
                        showHeadline: false,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildTrialBanner(context),
                    const SizedBox(height: 4),
                    LoginPageLandingSections(
                      settings: settings,
                      onTrial: _openTrial,
                      showDirections: false,
                      showContacts: false,
                      padding: const EdgeInsets.fromLTRB(0, 8, 0, 0),
                    ),
                    const SizedBox(height: 8),
                    _buildHeroActions(context, centerLoad),
                    const SizedBox(height: 4),
                    LoginPageLandingSections(
                      settings: settings,
                      onTrial: _openTrial,
                      showUpcoming: false,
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
              settings.headline.isEmpty ? 'ФитСинтез' : settings.headline,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: SizedBox(
              height: carouselHeight,
              width: double.infinity,
              child: _buildCarousel(settings, slides, showHeadline: false),
            ),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: _buildTrialBanner(context),
          ),
          const SizedBox(height: 4),
          LoginPageLandingSections(
            settings: settings,
            onTrial: _openTrial,
            showDirections: false,
            showContacts: false,
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: _buildHeroActions(context, centerLoad),
          ),
          const SizedBox(height: 4),
          LoginPageLandingSections(
            settings: settings,
            onTrial: _openTrial,
            showUpcoming: false,
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroActions(
    BuildContext context,
    AsyncValue<CenterLoad> centerLoad,
  ) {
    final percent = centerLoad.valueOrNull?.percent;
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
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
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withAlpha(18),
                ),
                child: Icon(Icons.insights, color: scheme.secondary, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Текущая загрузка центра',
                      style: TextStyle(
                        color: Colors.white.withAlpha(190),
                        fontSize: 12,
                      ),
                    ),
                    Text(
                      percent == null ? '—' : '$percent%',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        height: 1.1,
                      ),
                    ),
                  ],
                ),
              ),
              if (centerLoad.isLoading)
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: scheme.secondary,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: percent == null ? 0 : percent / 100,
              minHeight: 5,
              backgroundColor: Colors.white.withAlpha(30),
              valueColor: AlwaysStoppedAnimation(scheme.secondary),
            ),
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

  Widget _buildTrialBanner(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: scheme.secondaryContainer,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.card_giftcard,
                    color: scheme.onSecondaryContainer,
                    size: 21,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Пробное занятие',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Первое знакомство с центром — бесплатно.',
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: scheme.outline),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _openTrial,
                child: const Text('Записаться на пробное'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openLoginForm() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheetContext) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
            child: _buildLoginCard(
              sheetContext,
              ref.read(authProvider),
              mobile: true,
            ),
          ),
        );
      },
    );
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
        builder: (context) =>
            ClubInfoScreen(settings: settings, onTrial: _openTrial),
      ),
    );
  }

  Future<void> _openTrial() async {
    final sent = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => const TrialLessonSheet(),
    );
    if (sent == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Заявка отправлена. Администратор свяжется с вами.'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  Widget _buildLoginCard(
    BuildContext context,
    AsyncValue<AuthState> authState, {
    bool mobile = false,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final loginError = ref.watch(loginErrorProvider);
    final loginInProgress =
        ref.watch(loginInProgressProvider) || authState.isLoading;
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
              TextFormField(
                controller: _passwordController,
                obscureText: _obscurePassword,
                textInputAction: TextInputAction.done,
                autofillHints: kDebugMode
                    ? const [AutofillHints.password]
                    : null,
                onFieldSubmitted: (_) => _handleLogin(),
                decoration: InputDecoration(
                  labelText: 'Пароль',
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    tooltip: _obscurePassword
                        ? 'Показать пароль'
                        : 'Скрыть пароль',
                    onPressed: () => setState(
                      () => _obscurePassword = !_obscurePassword,
                    ),
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                  ),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) return 'Введите пароль';
                  if (value.length < 6) {
                    return 'Пароль должен быть не менее 6 символов';
                  }
                  return null;
                },
              ),
              if (loginError != null && loginError.isNotEmpty) ...[
                SizedBox(height: mobile ? 10 : 12),
                Text(
                  loginError,
                  style: TextStyle(
                    color: scheme.error,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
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
                  '+70000000004',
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
    super.dispose();
  }
}
