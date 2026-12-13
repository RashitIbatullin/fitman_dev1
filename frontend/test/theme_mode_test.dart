import 'package:fitman_app/theme/app_theme.dart';
import 'package:fitman_app/theme/theme_mode_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('темы имеют ожидаемую яркость', () {
    expect(AppTheme.branded.brightness, Brightness.light);
    expect(AppTheme.light.brightness, Brightness.light);
    expect(AppTheme.dark.brightness, Brightness.dark);
    expect(
      AppTheme.branded.scaffoldBackgroundColor,
      isNot(AppTheme.light.scaffoldBackgroundColor),
    );
  });

  test('сохранённая тема загружается при старте', () async {
    SharedPreferences.setMockInitialValues({'app_theme_mode': 'dark'});
    final notifier = AppThemeModeNotifier();
    await Future<void>.delayed(Duration.zero);

    expect(notifier.state, AppThemeMode.dark);
  });

  test('выбор темы сохраняется', () async {
    SharedPreferences.setMockInitialValues({});
    final notifier = AppThemeModeNotifier();
    await notifier.setMode(AppThemeMode.light);

    final prefs = await SharedPreferences.getInstance();
    expect(notifier.state, AppThemeMode.light);
    expect(prefs.getString('app_theme_mode'), 'light');
  });
}
