import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Три темы ФитСинтез: брендовая, нейтральная светлая и тёмная.
abstract final class AppTheme {
  static ThemeData get branded => _build(_Tone.branded);

  static ThemeData get light => _build(_Tone.light);

  static ThemeData get dark => _build(_Tone.dark);

  static ThemeData _build(_Tone tone) {
    final isDark = tone.brightness == Brightness.dark;
    final scheme =
        ColorScheme.fromSeed(
          seedColor: tone.accent,
          brightness: tone.brightness,
        ).copyWith(
          primary: tone.primary,
          onPrimary: tone.onPrimary,
          primaryContainer: tone.accentSoft,
          onPrimaryContainer: tone.text,
          secondary: tone.accent,
          onSecondary: tone.onAccent,
          secondaryContainer: tone.accentSoft,
          onSecondaryContainer: tone.text,
          surface: tone.surface,
          onSurface: tone.text,
          error: tone.danger,
          onError: Colors.white,
          outline: tone.textMuted,
          outlineVariant: tone.border,
        );

    final base = ThemeData(
      brightness: tone.brightness,
      colorScheme: scheme,
      useMaterial3: true,
      visualDensity: VisualDensity.standard,
    );
    final textTheme = base.textTheme
        .apply(bodyColor: tone.text, displayColor: tone.text)
        .copyWith(
          titleLarge: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: tone.text,
          ),
          titleMedium: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: tone.text,
          ),
          titleSmall: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: tone.text,
          ),
          labelLarge: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: tone.text,
          ),
        );

    final inputBorder = OutlineInputBorder(
      borderRadius: const BorderRadius.all(Radius.circular(12)),
      borderSide: BorderSide(color: tone.border),
    );
    final focusedBorder = OutlineInputBorder(
      borderRadius: const BorderRadius.all(Radius.circular(12)),
      borderSide: BorderSide(color: tone.accent, width: 1.6),
    );
    final errorBorder = OutlineInputBorder(
      borderRadius: const BorderRadius.all(Radius.circular(12)),
      borderSide: BorderSide(color: tone.danger),
    );
    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
    );

    return base.copyWith(
      scaffoldBackgroundColor: tone.background,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: tone.background,
        surfaceTintColor: Colors.transparent,
        foregroundColor: tone.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(color: tone.text),
        titleTextStyle: TextStyle(
          color: tone.text,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        color: tone.surface,
        surfaceTintColor: Colors.transparent,
        shadowColor: tone.text.withAlpha(20),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.all(Radius.circular(16)),
          side: BorderSide(color: tone.border),
        ),
        clipBehavior: Clip.antiAlias,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: tone.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        border: inputBorder,
        enabledBorder: inputBorder,
        focusedBorder: focusedBorder,
        errorBorder: errorBorder,
        focusedErrorBorder: errorBorder,
        hintStyle: TextStyle(color: tone.textMuted),
        labelStyle: TextStyle(color: tone.textMuted),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStatePropertyAll(tone.primary),
          foregroundColor: WidgetStatePropertyAll(tone.onPrimary),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          ),
          shape: WidgetStatePropertyAll(buttonShape),
          textStyle: const WidgetStatePropertyAll(
            TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
          foregroundColor: WidgetStatePropertyAll(tone.text),
          side: WidgetStatePropertyAll(BorderSide(color: tone.border)),
          shape: WidgetStatePropertyAll(buttonShape),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStatePropertyAll(tone.primary),
          foregroundColor: WidgetStatePropertyAll(tone.onPrimary),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          ),
          shape: WidgetStatePropertyAll(buttonShape),
          textStyle: const WidgetStatePropertyAll(
            TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: ButtonStyle(
          foregroundColor: WidgetStatePropertyAll(tone.text),
          shape: WidgetStatePropertyAll(buttonShape),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: tone.accent,
        foregroundColor: tone.onAccent,
        elevation: 0,
        shape: const CircleBorder(),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: tone.accentSoft,
        selectedColor: tone.accent,
        disabledColor: tone.surfaceMuted,
        labelStyle: TextStyle(color: tone.text),
        side: BorderSide.none,
        shape: const StadiumBorder(),
      ),
      dividerTheme: DividerThemeData(
        color: tone.border,
        thickness: 1,
        space: 1,
      ),
      listTileTheme: ListTileThemeData(
        iconColor: tone.textMuted,
        textColor: tone.text,
        titleTextStyle: TextStyle(
          color: tone.text,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
      ),
      drawerTheme: DrawerThemeData(
        backgroundColor: tone.surface,
        surfaceTintColor: Colors.transparent,
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: tone.surface,
        selectedItemColor: tone.primary,
        unselectedItemColor: tone.textMuted,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: tone.surface,
        indicatorColor: tone.accentSoft,
        labelTextStyle: WidgetStatePropertyAll(
          textTheme.labelMedium?.copyWith(color: tone.text),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: tone.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(20)),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: tone.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(14)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: tone.snackBackground,
        contentTextStyle: TextStyle(color: tone.snackForeground),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: tone.accent,
        linearTrackColor: tone.border,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? tone.accent
              : tone.textMuted,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? tone.accentSoft
              : tone.border,
        ),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: tone.text,
        unselectedLabelColor: tone.textMuted,
        indicatorColor: tone.accent,
        dividerColor: tone.border,
      ),
      dataTableTheme: DataTableThemeData(
        headingRowColor: WidgetStatePropertyAll(tone.accentSoft),
        headingTextStyle: TextStyle(
          color: tone.text,
          fontWeight: FontWeight.w700,
        ),
        dataTextStyle: TextStyle(color: tone.text),
        dividerThickness: 0.7,
        horizontalMargin: 16,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: tone.tooltipBackground,
          borderRadius: BorderRadius.circular(8),
        ),
        textStyle: TextStyle(color: tone.tooltipForeground, fontSize: 12),
      ),
      dividerColor: tone.border,
      disabledColor: tone.textMuted.withAlpha(isDark ? 120 : 100),
    );
  }
}

class _Tone {
  const _Tone({
    required this.brightness,
    required this.background,
    required this.surface,
    required this.surfaceMuted,
    required this.text,
    required this.textMuted,
    required this.border,
    required this.accent,
    required this.accentSoft,
    required this.primary,
    required this.onPrimary,
    required this.onAccent,
    required this.danger,
    required this.snackBackground,
    required this.snackForeground,
    required this.tooltipBackground,
    required this.tooltipForeground,
  });

  final Brightness brightness;
  final Color background;
  final Color surface;
  final Color surfaceMuted;
  final Color text;
  final Color textMuted;
  final Color border;
  final Color accent;
  final Color accentSoft;
  final Color primary;
  final Color onPrimary;
  final Color onAccent;
  final Color danger;
  final Color snackBackground;
  final Color snackForeground;
  final Color tooltipBackground;
  final Color tooltipForeground;

  static const branded = _Tone(
    brightness: Brightness.light,
    background: AppColors.background,
    surface: AppColors.surface,
    surfaceMuted: AppColors.surfaceMuted,
    text: AppColors.ink,
    textMuted: AppColors.inkMuted,
    border: AppColors.border,
    accent: AppColors.accent,
    accentSoft: AppColors.accentSoft,
    primary: AppColors.ink,
    onPrimary: Colors.white,
    onAccent: AppColors.ink,
    danger: AppColors.danger,
    snackBackground: AppColors.ink,
    snackForeground: Colors.white,
    tooltipBackground: AppColors.ink,
    tooltipForeground: Colors.white,
  );

  static const light = _Tone(
    brightness: Brightness.light,
    background: Color(0xFFF3F6F9),
    surface: Colors.white,
    surfaceMuted: Color(0xFFEDF2F6),
    text: Color(0xFF1B2635),
    textMuted: Color(0xFF66788C),
    border: Color(0xFFDCE4EB),
    accent: Color(0xFF00A8C8),
    accentSoft: Color(0xFFE1F6FB),
    primary: Color(0xFF25364D),
    onPrimary: Colors.white,
    onAccent: Color(0xFF06212B),
    danger: Color(0xFFC0392B),
    snackBackground: Color(0xFF25364D),
    snackForeground: Colors.white,
    tooltipBackground: Color(0xFF25364D),
    tooltipForeground: Colors.white,
  );

  static const dark = _Tone(
    brightness: Brightness.dark,
    background: Color(0xFF08111F),
    surface: Color(0xFF101C2C),
    surfaceMuted: Color(0xFF16263A),
    text: Color(0xFFE6F2F7),
    textMuted: Color(0xFF96ACBD),
    border: Color(0xFF263B4D),
    accent: Color(0xFF00D4FF),
    accentSoft: Color(0xFF103243),
    primary: Color(0xFF00D4FF),
    onPrimary: Color(0xFF06212B),
    onAccent: Color(0xFF06212B),
    danger: Color(0xFFFF6B6B),
    snackBackground: Color(0xFF16263A),
    snackForeground: Color(0xFFE6F2F7),
    tooltipBackground: Color(0xFF16263A),
    tooltipForeground: Color(0xFFE6F2F7),
  );
}
