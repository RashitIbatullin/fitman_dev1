import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'veyonex_logo.dart';

/// Компактный ряд управляющих кнопок для заглавных экранов ролей.
///
/// Заменяет AppBar: заголовок не дублирует содержимое экрана, но действия
/// (навигация, уведомления, выход) остаются доступными.
class DashboardTopActions extends StatelessWidget {
  const DashboardTopActions({
    super.key,
    this.leading = const [],
    required this.actions,
  });

  final List<Widget> leading;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        child: Row(children: [...leading, const Spacer(), ...actions]),
      ),
    );
  }
}

/// Единый стартовый экран ролевых дашбордов.
class DashboardWelcome extends StatelessWidget {
  const DashboardWelcome({super.key, required this.roleLabel});

  final String roleLabel;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.gradientStart, AppColors.gradientEnd],
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            Positioned(
              right: -50,
              top: -60,
              child: Container(
                width: 190,
                height: 190,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.accent.withAlpha(26),
                ),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const FitSintezLogo(height: 36, inverse: true),
                const SizedBox(height: 24),
                Text(
                  roleLabel.toUpperCase(),
                  style: const TextStyle(
                    color: AppColors.accent,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.3,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
