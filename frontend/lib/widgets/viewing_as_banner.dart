import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../modules/users/providers/viewing_as_provider.dart';

/// Компактная верхняя строка режима просмотра другого пользователя.
///
/// Показывается над приложением, поэтому остаётся доступной на любой глубине
/// навигации и не перекрывает шапку или контент экрана.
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
        ? 'Редактирование: ${viewing.user.shortName}'
        : 'Просмотр: ${viewing.user.shortName}';
    final roleLabel = viewing.role.title.trim().isNotEmpty
        ? viewing.role.title.trim()
        : viewing.role.name;

    return Column(
      children: [
        Material(
          color: scheme.tertiaryContainer,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
              child: Row(
                children: [
                  Icon(
                    viewing.isEditing
                        ? Icons.edit_outlined
                        : Icons.visibility_outlined,
                    size: 16,
                    color: scheme.onTertiaryContainer,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '$title · $roleLabel',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: scheme.onTertiaryContainer,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Semantics(
                    label: 'Выйти из просмотра',
                    button: true,
                    child: TextButton.icon(
                      onPressed: () => _exitViewing(ref, viewing),
                      style: TextButton.styleFrom(
                        foregroundColor: scheme.onTertiaryContainer,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        minimumSize: const Size(0, 28),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      icon: const Icon(Icons.logout, size: 15),
                      label: const Text(
                        'Выйти',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Expanded(
          child: MediaQuery.removePadding(
            context: context,
            removeTop: true,
            child: child,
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
