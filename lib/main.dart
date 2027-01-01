import 'package:fitman_app/utils/my_custom_scroll_behavior.dart';
import 'package:fitman_app/utils/provider_observer.dart';
import 'package:fitman_app/widgets/auth_navigator.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:fitman_app/services/api_service.dart';
import 'package:fitman_app/theme/app_theme.dart';
import 'package:fitman_app/theme/theme_mode_provider.dart';
import 'package:fitman_app/widgets/viewing_as_banner.dart';
import 'package:fitman_app/modules/offline/widgets/offline_bootstrap.dart';
import 'package:fitman_app/modules/offline/widgets/offline_status_strip.dart';
import 'package:fitman_app/modules/users/providers/auth_provider.dart';

// Global key for the navigator
final navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Load environment from --dart-define, defaulting to 'dev'
  const env = String.fromEnvironment('env', defaultValue: 'dev');
  print('--- [ФитСинтез Build] Evironment selected: $env');

  await dotenv.load(fileName: "packages/fitman_app/.env.$env");
  print('--- [ФитСинтез Build] Attempted to load .env.$env');
  print('--- [ФитСинтез Build] Loaded BASE_URL: ${dotenv.env['BASE_URL']}');

  await initializeDateFormatting('ru', null);
  await ApiService.init();
  runApp(ProviderScope(
    observers: [SimpleProviderObserver()],
    child: const MyApp(),
  ));
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(appThemeModeProvider);
    final loggedIn = ref.watch(authProvider).value?.user != null;
    final themeMode = switch (mode) {
      AppThemeMode.dark => ThemeMode.dark,
      AppThemeMode.system => ThemeMode.system,
      _ => ThemeMode.light,
    };
    final lightTheme = mode == AppThemeMode.light
        ? AppTheme.light
        : AppTheme.branded;

    return MaterialApp(
      title: 'ФитСинтез',
      navigatorKey: navigatorKey, // Assign the global key
      scaffoldMessengerKey: rootScaffoldMessengerKey,
      theme: lightTheme,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      // Flutter Web рисует текст на canvas, поэтому браузерное выделение
      // не работает. SelectionArea включает выделение и копирование
      // обычных Text-виджетов средствами Flutter.
      builder: (context, child) => OfflineBootstrap(
        child: _StartupFocusGuard(
          child: Overlay(
            initialEntries: [
              OverlayEntry(
                builder: (context) => SelectionArea(
                  child: ViewingAsBanner(
                    navigatorKey: navigatorKey,
                    child: loggedIn
                        ? Column(
                            children: [
                              const OfflineStatusStrip(),
                              Expanded(
                                child: MediaQuery.removePadding(
                                  context: context,
                                  removeTop: true,
                                  child: child ?? const SizedBox.shrink(),
                                ),
                              ),
                            ],
                          )
                        : child ?? const SizedBox.shrink(),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      scrollBehavior: MyCustomScrollBehavior(),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('ru', ''), // Russian
      ],
      home: const AuthNavigator(),
    );
  }
}

/// Не даёт обходу фокуса читать размеры ещё не разложенных узлов на старте.
///
/// Flutter Web присылает событие фокуса окна до первой раскладки, и
/// [Overlay] с [SelectionArea] над Navigator успевает попасть в обход фокуса
/// неразложенным: `RenderBox was not laid out`. До конца первого кадра прячем
/// потомков от фокуса, затем возвращаем им фокусируемость.
/// См. https://github.com/flutter/flutter/issues/193287
class _StartupFocusGuard extends StatefulWidget {
  const _StartupFocusGuard({required this.child});

  final Widget child;

  @override
  State<_StartupFocusGuard> createState() => _StartupFocusGuardState();
}

class _StartupFocusGuardState extends State<_StartupFocusGuard> {
  final FocusNode _focusNode = FocusNode(
    debugLabel: 'StartupFocusGuard',
    canRequestFocus: false,
    skipTraversal: true,
  );
  bool _descendantsAreFocusable = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() => _descendantsAreFocusable = true);
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      focusNode: _focusNode,
      canRequestFocus: false,
      skipTraversal: true,
      descendantsAreFocusable: _descendantsAreFocusable,
      child: widget.child,
    );
  }
}
