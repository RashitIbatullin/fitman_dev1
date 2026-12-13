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
    });

    final authState = ref.watch(authProvider);
    final publicPage = ref.watch(publicLoginPageProvider);
    final centerLoad = ref.watch(publicCenterLoadProvider);
    final settings =
        publicPage.valueOrNull?.settings ?? const LoginPageSettings();
    final slides =
        publicPage.valueOrNull?.slides ?? const <PublicLoginPageSlide>[];

    return Theme(
      data: Theme.of(context).copyWith(
        colorScheme: Theme.of(context).colorScheme.copyWith(
          primary: LoginPageTheme.accent,
          onPrimary: LoginPageTheme.ink,
          secondary: LoginPageTheme.accent,
        ),
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
          focusedBorder: OutlineInputBorder(
            borderSide: BorderSide(color: LoginPageTheme.accent, width: 2),
          ),
        ),
      ),
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        backgroundColor: LoginPageTheme.background,
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth >= 900) {
                return _buildWide(
                  context,
                  constraints,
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
                authState,
                centerLoad,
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
  }) {
    return LoginPageCarousel(
      slides: slides,
      headline: settings.headline,
      onAbout: () => _openClubInfo(settings),
      autoPlay: autoPlay,
    );
  }

  Widget _buildWide(
    BuildContext context,
    BoxConstraints constraints,
    LoginPageSettings settings,
    List<PublicLoginPageSlide> slides,
    AsyncValue<AuthState> authState,
    AsyncValue<CenterLoad> centerLoad,
  ) {
    return SingleChildScrollView(
      child: Column(
        children: [
          SizedBox(
            height: constraints.maxHeight,
            child: Row(
              children: [
                Expanded(
                  flex: 6,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        Expanded(child: _buildCarousel(settings, slides)),
                        const SizedBox(height: 12),
                        _buildHeroActions(context, centerLoad),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  flex: 5,
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 40,
                        vertical: 24,
                      ),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 430),
                        child: _buildLoginCard(context, authState),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          LoginPageLandingSections(settings: settings, onTrial: _openTrial),
        ],
      ),
    );
  }

  Widget _buildNarrow(
    BuildContext context,
    BoxConstraints constraints,
    LoginPageSettings settings,
    List<PublicLoginPageSlide> slides,
    AsyncValue<AuthState> authState,
    AsyncValue<CenterLoad> centerLoad,
  ) {
    final height = constraints.maxHeight;
    final carouselHeight = height < 700 ? 210.0 : 230.0;

    return SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom + 16,
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: SizedBox(
              height: carouselHeight,
              width: double.infinity,
              child: _buildCarousel(settings, slides),
            ),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: _buildHeroActions(context, centerLoad),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: _buildLoginCard(context, authState, mobile: true),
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
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: LoginPageTheme.panel,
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
                child: const Icon(
                  Icons.insights,
                  color: LoginPageTheme.accent,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Текущая загрузка клуба',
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
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: LoginPageTheme.accent,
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
              valueColor: const AlwaysStoppedAnimation(LoginPageTheme.accent),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _openTrial,
                  icon: const Icon(Icons.card_giftcard, size: 16),
                  label: const Text('Пробное'),
                  style: FilledButton.styleFrom(
                    backgroundColor: LoginPageTheme.accent,
                    foregroundColor: LoginPageTheme.ink,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 10,
                    ),
                    textStyle: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: FilledButton.icon(
                  onPressed: _openTodaySchedule,
                  icon: const Icon(Icons.calendar_month_outlined, size: 16),
                  label: const Text('Расписание'),
                  style: FilledButton.styleFrom(
                    backgroundColor: LoginPageTheme.accent,
                    foregroundColor: LoginPageTheme.ink,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 10,
                    ),
                    textStyle: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: FilledButton.icon(
                  onPressed: _openNewsList,
                  icon: const Icon(Icons.newspaper_outlined, size: 16),
                  label: const Text('Новости'),
                  style: FilledButton.styleFrom(
                    backgroundColor: LoginPageTheme.accent,
                    foregroundColor: LoginPageTheme.ink,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 10,
                    ),
                    textStyle: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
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
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        mobile ? 22 : 32,
        mobile ? 20 : 32,
        mobile ? 22 : 32,
        mobile ? 16 : 32,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: LoginPageTheme.ink.withAlpha(20),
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
                  VeyonexLogo(height: mobile ? 44 : 48),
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
                  color: LoginPageTheme.ink,
                ),
              ),
              if (!mobile) ...[
                const SizedBox(height: 6),
                Text(
                  'Введите телефон или email и пароль',
                  style: TextStyle(
                    fontSize: 14,
                    color: LoginPageTheme.inkMuted,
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
                  border: OutlineInputBorder(),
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
                obscureText: true,
                textInputAction: TextInputAction.done,
                autofillHints: kDebugMode
                    ? const [AutofillHints.password]
                    : null,
                onFieldSubmitted: (_) => _handleLogin(),
                decoration: const InputDecoration(
                  labelText: 'Пароль',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.lock_outline),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) return 'Введите пароль';
                  if (value.length < 6) {
                    return 'Пароль должен быть не менее 6 символов';
                  }
                  return null;
                },
              ),
              SizedBox(height: mobile ? 16 : 20),
              SizedBox(
                width: double.infinity,
                height: mobile ? 48 : 52,
                child: FilledButton(
                  onPressed: authState.isLoading ? null : _handleLogin,
                  style: FilledButton.styleFrom(
                    backgroundColor: LoginPageTheme.ink,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: authState.isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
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
                      style: TextStyle(color: LoginPageTheme.inkMuted),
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
    return ActionChip(
      label: Text(label),
      visualDensity: VisualDensity.compact,
      backgroundColor: LoginPageTheme.accentSoft,
      labelStyle: const TextStyle(color: LoginPageTheme.ink),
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
