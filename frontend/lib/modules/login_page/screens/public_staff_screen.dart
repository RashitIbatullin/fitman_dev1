import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../public_info/providers/public_info_providers.dart';
import '../widgets/public_page_slogan.dart';
import '../widgets/public_staff_card.dart';

/// Отдельная публичная страница команды: тренеры, инструкторы или менеджеры.
class PublicStaffScreen extends ConsumerWidget {
  const PublicStaffScreen({
    super.key,
    required this.role,
    required this.title,
    required this.slogan,
  });

  final String role;
  final String title;
  final String slogan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final staff = ref.watch(publicStaffProvider);
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PublicPageSlogan(text: slogan),
            staff.when(
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (error, stackTrace) => _Message(
                text: 'Не удалось загрузить список',
                actionLabel: 'Повторить',
                onAction: () => ref.invalidate(publicStaffProvider),
              ),
              data: (items) {
                final filtered = items
                    .where((item) => item.role == role)
                    .toList();
                if (filtered.isEmpty) {
                  return const _Message(text: 'Список пока пуст');
                }
                return Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1100),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                      child: PublicStaffGrid(items: filtered),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({
    required this.text,
    this.actionLabel,
    this.onAction,
  });

  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              text,
              style: TextStyle(color: Theme.of(context).colorScheme.outline),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: onAction,
                child: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
