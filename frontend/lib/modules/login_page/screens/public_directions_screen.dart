import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';

import '../widgets/login_page_landing_sections.dart';
import '../widgets/public_page_slogan.dart';

/// Отдельная публичная страница направлений центра.
class PublicDirectionsScreen extends StatelessWidget {
  const PublicDirectionsScreen({
    super.key,
    required this.settings,
    required this.onTrial,
  });

  final LoginPageSettings settings;
  final VoidCallback onTrial;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Направления')),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const PublicPageSlogan(
              text: 'Выберите своё направление — остальное подскажем.',
            ),
            LoginPageLandingSections(
              settings: settings,
              onTrial: onTrial,
              showUpcoming: false,
              showContacts: false,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            ),
          ],
        ),
      ),
    );
  }
}
