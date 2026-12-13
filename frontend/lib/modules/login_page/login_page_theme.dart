import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';

/// Палитра страницы входа, собранная вокруг бирюзового ядра логотипа.
abstract final class LoginPageTheme {
  /// Общий светлый фон страницы.
  static const Color background = AppColors.background;

  /// Основной тёмно-синий цвет логотипа.
  static const Color ink = AppColors.ink;

  /// Приглушённый текст на светлом фоне.
  static const Color inkMuted = AppColors.inkMuted;

  /// Бирюзовый акцент из центра логотипа.
  static const Color accent = AppColors.accent;

  /// Мягкая бирюза для плашек и чипов.
  static const Color accentSoft = AppColors.accentSoft;

  /// Тёмная панель загрузки и расписания.
  static const Color panel = AppColors.panel;

  /// Начало градиента без фотографий.
  static const Color gradientStart = AppColors.gradientStart;

  /// Конец градиента без фотографий.
  static const Color gradientEnd = AppColors.gradientEnd;
}
