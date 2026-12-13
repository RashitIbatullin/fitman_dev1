import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum AppThemeMode {
  branded(
    'Брендовая',
    'Бирюзовый фон и тёмно-синие акценты',
    Icons.auto_awesome,
  ),
  light('Светлая', 'Нейтральный светлый интерфейс', Icons.light_mode_outlined),
  dark(
    'Тёмная',
    'Тёмный интерфейс для вечерней работы',
    Icons.dark_mode_outlined,
  ),
  system('Системная', 'Как в настройках телефона', Icons.settings_brightness);

  const AppThemeMode(this.label, this.description, this.icon);

  final String label;
  final String description;
  final IconData icon;
}

class AppThemeModeNotifier extends StateNotifier<AppThemeMode> {
  AppThemeModeNotifier() : super(AppThemeMode.branded) {
    _load();
  }

  static const _key = 'app_theme_mode';

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getString(_key);
    if (stored == null) return;
    for (final mode in AppThemeMode.values) {
      if (mode.name == stored) {
        if (mounted) state = mode;
        return;
      }
    }
  }

  Future<void> setMode(AppThemeMode mode) async {
    state = mode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, mode.name);
  }
}

final appThemeModeProvider =
    StateNotifierProvider<AppThemeModeNotifier, AppThemeMode>(
      (ref) => AppThemeModeNotifier(),
    );
