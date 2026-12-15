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
      theme: lightTheme,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      // Flutter Web рисует текст на canvas, поэтому браузерное выделение
      // не работает. SelectionArea включает выделение и копирование
      // обычных Text-виджетов средствами Flutter.
      builder: (context, child) => Overlay(
        initialEntries: [
          OverlayEntry(
            builder: (context) => SelectionArea(
              child: ViewingAsBanner(
                navigatorKey: navigatorKey,
                child: child ?? const SizedBox.shrink(),
              ),
            ),
          ),
        ],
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
