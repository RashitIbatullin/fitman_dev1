import 'package:flutter/material.dart';
import '../../modules/users/screens/user_list_screen.dart';

class UserListPage extends StatelessWidget {
  const UserListPage({
    super.key,
    this.title = 'Пользователи',
    this.initialFilter,
  });

  final String title;
  final String? initialFilter;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: UserListScreen(
        initialFilter: initialFilter ?? 'all',
        showToolbar: true,
      ),
    );
  }
}
