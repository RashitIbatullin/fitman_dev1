import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../leads/screens/trial_lesson_sheet.dart';
import '../../public_info/providers/public_info_providers.dart';
import '../../users/providers/auth_provider.dart';
import '../providers/login_page_providers.dart';
import '../widgets/center_photo_carousel.dart';
import '../widgets/login_page_landing_sections.dart';
import 'public_directions_screen.dart';
import 'public_staff_screen.dart';

/// Хаб публичной информации о центре: фото, слоган, разделы и контакты.
///
/// Ближайшие занятия остаются на главной странице входа и здесь не
/// дублируются. Кнопка загрузки фото показывается только администратору.
class ClubInfoScreen extends ConsumerWidget {
  const ClubInfoScreen({super.key, this.settings, this.onTrial});

  final LoginPageSettings? settings;
  final VoidCallback? onTrial;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final resolvedSettings =
        settings ??
        ref.watch(publicLoginPageProvider).valueOrNull?.settings ??
        const LoginPageSettings();
    final trialAction = onTrial ?? () => _openTrialSheet(context);
    final isAdmin =
        ref
            .watch(authProvider)
            .valueOrNull
            ?.user
            ?.roles
            .any((role) => role.name == 'admin') ??
        false;
    final photos =
        ref.watch(publicCenterPhotosProvider).valueOrNull ??
        const <CenterPhoto>[];

    return Scaffold(
      appBar: AppBar(title: const Text('О центре')),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1100),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      CenterPhotoCarousel(photos: photos, isAdmin: isAdmin),
                      const SizedBox(height: 16),
                      const _HubHero(),
                      const SizedBox(height: 16),
                      _HubTiles(
                        settings: resolvedSettings,
                        onTrial: trialAction,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            LoginPageLandingSections(
              settings: resolvedSettings,
              onTrial: trialAction,
              showUpcoming: false,
              showDirections: false,
              showContacts: true,
            ),
          ],
        ),
      ),
    );
  }
}

class _HubHero extends StatelessWidget {
  const _HubHero();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: scheme.onSurface.withAlpha(14),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Твой ритм. Твоя сила. Твой центр.',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'ФитСинтез — место, где тренировка становится привычкой, '
            'а результат — частью жизни. Индивидуальные и групповые '
            'форматы, опытные тренеры и поддержка на каждом этапе.',
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(height: 1.45),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: const [
              _HeroChip(icon: Icons.person_outline, label: 'Индивидуально'),
              _HeroChip(icon: Icons.groups_outlined, label: 'Группы'),
              _HeroChip(icon: Icons.workspace_premium_outlined, label: 'Опыт'),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeroChip extends StatelessWidget {
  const _HeroChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: scheme.onSecondaryContainer),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: scheme.onSecondaryContainer,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _HubTiles extends StatelessWidget {
  const _HubTiles({required this.settings, required this.onTrial});

  final LoginPageSettings settings;
  final VoidCallback onTrial;

  @override
  Widget build(BuildContext context) {
    final tiles = [
      _HubTileData(
        icon: Icons.explore_outlined,
        title: 'Направления',
        slogan: 'Выберите своё направление — остальное подскажем.',
        onTap: () => _open(
          context,
          PublicDirectionsScreen(settings: settings, onTrial: onTrial),
        ),
      ),
      _HubTileData(
        icon: Icons.fitness_center,
        title: 'Тренеры',
        slogan: 'Опыт, внимание и программа, собранная под вас.',
        onTap: () => _open(
          context,
          const PublicStaffScreen(
            role: 'trainer',
            title: 'Тренеры',
            slogan: 'Опыт, внимание и программа, собранная под вас.',
          ),
        ),
      ),
      _HubTileData(
        icon: Icons.groups_outlined,
        title: 'Инструкторы',
        slogan: 'Энергия группы и поддержка на каждом занятии.',
        onTap: () => _open(
          context,
          const PublicStaffScreen(
            role: 'instructor',
            title: 'Инструкторы',
            slogan: 'Энергия группы и поддержка на каждом занятии.',
          ),
        ),
      ),
      _HubTileData(
        icon: Icons.support_agent,
        title: 'Менеджеры',
        slogan: 'Помогут с расписанием, абонементом и любым вопросом.',
        onTap: () => _open(
          context,
          const PublicStaffScreen(
            role: 'manager',
            title: 'Менеджеры',
            slogan: 'Помогут с расписанием, абонементом и любым вопросом.',
          ),
        ),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 760;
        final width = wide ? (constraints.maxWidth - 12) / 2 : constraints.maxWidth;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final tile in tiles)
              SizedBox(width: width, child: _HubTile(data: tile)),
          ],
        );
      },
    );
  }

  void _open(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }
}

class _HubTileData {
  const _HubTileData({
    required this.icon,
    required this.title,
    required this.slogan,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String slogan;
  final VoidCallback onTap;
}

class _HubTile extends StatelessWidget {
  const _HubTile({required this.data});

  final _HubTileData data;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: data.onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: scheme.secondaryContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(data.icon, color: scheme.onSecondaryContainer),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      data.title,
                      style: TextStyle(
                        color: scheme.onSurface,
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      data.slogan,
                      style: TextStyle(
                        color: scheme.outline,
                        fontSize: 12,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Icon(Icons.chevron_right, color: scheme.outline),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> _openTrialSheet(BuildContext context) async {
  final sent = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => const TrialLessonSheet(),
  );
  if (sent == true && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Заявка отправлена. Администратор свяжется с вами.'),
        backgroundColor: Colors.green,
      ),
    );
  }
}
