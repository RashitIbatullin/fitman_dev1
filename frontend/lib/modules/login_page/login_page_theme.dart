import 'package:flutter/material.dart';

/// Палитра страницы входа, собранная вокруг бирюзового ядра логотипа.
abstract final class LoginPageTheme {
  /// Общий светлый фон страницы.
  static const Color background = Color(0xFFE9FAFE);

  /// Основной тёмно-синий цвет логотипа.
  static const Color ink = Color(0xFF1A2B4C);

  /// Приглушённый текст на светлом фоне.
  static const Color inkMuted = Color(0xFF5F7089);

  /// Бирюзовый акцент из центра логотипа.
  static const Color accent = Color(0xFF00D4FF);

  /// Мягкая бирюза для плашек и чипов.
  static const Color accentSoft = Color(0xFFD7F6FF);

  /// Тёмная панель загрузки и расписания.
  static const Color panel = Color(0xFF13253D);

  /// Начало градиента без фотографий.
  static const Color gradientStart = Color(0xFF0A1728);

  /// Конец градиента без фотографий.
  static const Color gradientEnd = Color(0xFF1A2B4C);
}
