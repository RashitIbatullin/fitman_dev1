import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'theme_mode_provider.dart';

Future<void> showThemeModeDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (context) => const _ThemeModeDialog(),
  );
}

class _ThemeModeDialog extends ConsumerWidget {
  const _ThemeModeDialog();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(appThemeModeProvider);
    return AlertDialog(
      title: const Text('Тема оформления'),
      contentPadding: const EdgeInsets.fromLTRB(0, 12, 0, 8),
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final mode in AppThemeMode.values)
              ListTile(
                leading: Icon(mode.icon),
                title: Text(mode.label),
                subtitle: Text(mode.description),
                trailing: mode == selected
                    ? const Icon(Icons.check, color: Colors.green)
                    : null,
                onTap: () async {
                  await ref.read(appThemeModeProvider.notifier).setMode(mode);
                  if (context.mounted) Navigator.pop(context);
                },
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Закрыть'),
        ),
      ],
    );
  }
}
