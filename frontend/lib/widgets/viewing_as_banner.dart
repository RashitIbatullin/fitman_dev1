import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../modules/users/providers/auth_provider.dart';
import '../modules/users/providers/viewing_as_provider.dart';

/// Постоянная плашка режима просмотра другого пользователя.
///
/// Оборачивает всё приложение, поэтому остаётся видимой на любой глубине
/// навигации внутри карточки сотрудника или клиента.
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
    final auth = ref.watch(authProvider).valueOrNull;
    final actor = auth?.user;
    final actorRole = auth?.selectedRole;
    final actorLabel = [
      if (actor != null) actor.fullName,
      if (actorRole != null) actorRole.title,
    ].join(' · ');
    final title = viewing.isEditing
        ? 'Редактирование: ${viewing.user.fullName}'
        : 'Просмотр: ${viewing.user.fullName}';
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
              padding: const EdgeInsets.fromLTRB(12, 6, 4, 6),
              child: Row(
                children: [
                  Icon(
                    viewing.isEditing
                        ? Icons.edit_outlined
                        : Icons.visibility_outlined,
                    size: 18,
                    color: scheme.onTertiaryContainer,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$title · $roleLabel',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: scheme.onTertiaryContainer,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (actorLabel.isNotEmpty)
                          Text(
                            'Вы работаете как: $actorLabel',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: scheme.onTertiaryContainer.withAlpha(210),
                              fontSize: 11,
                            ),
                          ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () => _exitViewing(ref, viewing),
                    style: TextButton.styleFrom(
                      foregroundColor: scheme.onTertiaryContainer,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: const Size(0, 32),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text(
                      'Выйти из просмотра',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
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
