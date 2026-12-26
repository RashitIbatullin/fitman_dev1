import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../users/providers/auth_provider.dart';
import 'role_selection_dialog.dart';
import 'package:fitman_common/fitman_common.dart';

class RoleDialogManager extends ConsumerStatefulWidget {
  final User user;
  const RoleDialogManager({super.key, required this.user});

  @override
  ConsumerState<RoleDialogManager> createState() => _RoleDialogManagerState();

  static Future<Role?> show(BuildContext context, List<Role> roles) {
    return showDialog<Role?>(
      context: context,
      builder: (context) => RoleSelectionDialog(roles: roles),
    );
  }
}

class _RoleDialogManagerState extends ConsumerState<RoleDialogManager> {
  @override
  void initState() {
    super.initState();
    // Показываем диалог сразу после построения первого кадра
    WidgetsBinding.instance.addPostFrameCallback((_) => _showRoleDialog());
  }

  void _showRoleDialog() {
    showDialog(
      context: context,
      barrierDismissible: false, // Пользователь обязан сделать выбор
      builder: (context) => RoleSelectionDialog(roles: widget.user.roles),
    ).then((selectedRole) async {
      if (selectedRole != null) {
        ref.read(authProvider.notifier).setSelectedRole(selectedRole);
      } else {
        // Если диалог был закрыт без выбора (например, системной кнопкой назад),
        // разлогиниваем пользователя, чтобы не оставаться в неопределенном состоянии.
        await ref.read(authProvider.notifier).logout();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    // Этот виджет просто отображает пустой экран с индикатором загрузки,
    // пока диалог выбора роли активен.
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}

/// Пункт бургер-меню «Сменить роль»: показывается только при нескольких ролях.
class SwitchRoleDrawerTile extends ConsumerWidget {
  const SwitchRoleDrawerTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authValue = ref.watch(authProvider).value;
    final user = authValue?.user;
    if (user == null || user.roles.length < 2) {
      return const SizedBox.shrink();
    }
    final selectedRole = authValue?.selectedRole;
    return ListTile(
      leading: const Icon(Icons.switch_account_outlined),
      title: const Text('Сменить роль'),
      subtitle: selectedRole == null ? null : Text(selectedRole.title),
      onTap: () async {
        final navigator = Navigator.of(context);
        final authNotifier = ref.read(authProvider.notifier);
        navigator.pop(); // закрываем бургер-меню
        final role = await RoleDialogManager.show(
          navigator.context,
          user.roles,
        );
        if (role != null && role.name != selectedRole?.name) {
          authNotifier.setSelectedRole(role);
        }
      },
    );
  }
}
