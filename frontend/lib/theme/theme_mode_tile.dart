import 'package:flutter/material.dart';

import 'theme_mode_dialog.dart';

/// Пункт меню «Тема оформления» для бургер-меню любой роли.
class ThemeModeTile extends StatelessWidget {
  const ThemeModeTile({super.key});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: const Icon(Icons.palette_outlined),
      title: const Text('Тема оформления'),
      onTap: () {
        Navigator.pop(context);
        showThemeModeDialog(context);
      },
    );
  }
}
