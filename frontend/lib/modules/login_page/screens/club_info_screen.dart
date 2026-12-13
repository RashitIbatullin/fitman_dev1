import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';

import '../widgets/login_page_landing_sections.dart';

/// Дополнительная информация о центре, не растягивающая страницу входа.
class ClubInfoScreen extends StatelessWidget {
  const ClubInfoScreen({
    super.key,
    required this.settings,
    required this.onTrial,
  });

  final LoginPageSettings settings;
  final VoidCallback onTrial;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('О центре')),
      body: SingleChildScrollView(
        child: LoginPageLandingSections(settings: settings, onTrial: onTrial),
      ),
    );
  }
}
