import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../modules/users/providers/viewing_as_provider.dart';

/// Компактная кнопка выхода из режима просмотра другого пользователя.
///
/// Оборачивает всё приложение и показывается поверх него, поэтому остаётся
/// доступной на любой глубине навигации, не занимая место в шапке.
class ViewingAsBanner extends ConsumerWidget {
  const ViewingAsBanner({
    super.key,
    required this.navigatorKey,
    required this.child,
  });

  final GlobalKey<NavigatorState> navigatorKey;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final viewing = ref.watch(viewingAsProvider);
    if (viewing == null) return child;

    final scheme = Theme.of(context).colorScheme;
    final title = viewing.isEditing
        ? 'Редактирование: ${viewing.user.fullName}'
        : 'Просмотр: ${viewing.user.fullName}';
    final roleLabel = viewing.role.title.trim().isNotEmpty
        ? viewing.role.title.trim()
        : viewing.role.name;

    return Stack(
      fit: StackFit.expand,
      children: [
        child,
        Positioned(
          right: 12,
          top: MediaQuery.paddingOf(context).top + kToolbarHeight + 8,
          child: Semantics(
            label: '$title · $roleLabel',
            button: true,
            child: Material(
              elevation: 4,
              color: scheme.tertiaryContainer,
              borderRadius: BorderRadius.circular(24),
              child: InkWell(
                onTap: () => _exitViewing(ref, viewing),
                borderRadius: BorderRadius.circular(24),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.logout,
                        size: 16,
                        color: scheme.onTertiaryContainer,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Выйти из просмотра',
                        style: TextStyle(
                          color: scheme.onTertiaryContainer,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _exitViewing(WidgetRef ref, ViewingAsContext viewing) {
    final navigator = navigatorKey.currentState;
    final originRoute = viewing.originRoute;
    ref.read(viewingAsProvider.notifier).state = viewing.previous;
    if (navigator == null) return;
    if (originRoute != null) {
      navigator.popUntil((route) => identical(route, originRoute));
    } else {
      navigator.popUntil((route) => route.isFirst);
    }
  }
}
