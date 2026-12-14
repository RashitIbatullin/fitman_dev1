import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/api_service.dart';
import '../../public_info/providers/public_info_providers.dart';
import '../widgets/login_page_landing_sections.dart';

/// Информация о центре: описание, команда, направления и контакты.
///
/// Ближайшие занятия остаются на главной странице входа и здесь не
/// дублируются.
class ClubInfoScreen extends ConsumerWidget {
  const ClubInfoScreen({
    super.key,
    required this.settings,
    required this.onTrial,
  });

  final LoginPageSettings settings;
  final VoidCallback onTrial;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final staff = ref.watch(publicStaffProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('О центре')),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _AboutCenterSection(),
            staff.when(
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (error, stackTrace) => _StaffError(
                onRetry: () => ref.invalidate(publicStaffProvider),
              ),
              data: (items) => _StaffSections(items: items),
            ),
            LoginPageLandingSections(
              settings: settings,
              onTrial: onTrial,
              showUpcoming: false,
            ),
          ],
        ),
      ),
    );
  }
}

class _AboutCenterSection extends StatelessWidget {
  const _AboutCenterSection();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1100),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: scheme.surface,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.fitness_center, color: scheme.primary),
                    const SizedBox(width: 10),
                    Text(
                      'ФитСинтез',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'Фитнес-центр с индивидуальными и групповыми тренировками. '
                  'Здесь работают тренеры и инструкторы по силовой подготовке, '
                  'групповым программам, йоге и растяжке. Поможем подобрать '
                  'нагрузку, составить план и записаться на пробное занятие.',
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(height: 1.45),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StaffSections extends StatelessWidget {
  const _StaffSections({required this.items});

  final List<PublicStaffMember> items;

  @override
  Widget build(BuildContext context) {
    final trainers = items.where((item) => item.role == 'trainer').toList();
    final instructors = items
        .where((item) => item.role == 'instructor')
        .toList();
    final managers = items.where((item) => item.role == 'manager').toList();

    if (items.isEmpty) {
      return const SizedBox.shrink();
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1100),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (trainers.isNotEmpty) ...[
                _StaffGroup(
                  title: 'Тренеры',
                  items: trainers,
                  fallbackRole: 'Тренер',
                ),
                const SizedBox(height: 20),
              ],
              if (instructors.isNotEmpty) ...[
                _StaffGroup(
                  title: 'Инструкторы',
                  items: instructors,
                  fallbackRole: 'Инструктор',
                ),
                const SizedBox(height: 20),
              ],
              if (managers.isNotEmpty) ...[
                _StaffGroup(
                  title: 'Менеджеры',
                  items: managers,
                  fallbackRole: 'Менеджер',
                ),
                const SizedBox(height: 12),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _StaffGroup extends StatelessWidget {
  const _StaffGroup({
    required this.title,
    required this.items,
    required this.fallbackRole,
  });

  final String title;
  final List<PublicStaffMember> items;
  final String fallbackRole;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 10),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final item in items)
              _StaffCard(member: item, fallbackRole: fallbackRole),
          ],
        ),
      ],
    );
  }
}

class _StaffCard extends StatelessWidget {
  const _StaffCard({required this.member, required this.fallbackRole});

  final PublicStaffMember member;
  final String fallbackRole;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final role = switch (member.role) {
      'trainer' => 'Тренер',
      'instructor' => 'Инструктор',
      'manager' => 'Менеджер',
      _ => fallbackRole,
    };
    final experience = _experienceLabel(member.workExperience);
    return SizedBox(
      width: 250,
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _StaffAvatar(member: member),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      member.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: scheme.onSurface,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      member.specialization.trim().isEmpty
                          ? role
                          : member.specialization.trim(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: scheme.outline, fontSize: 12),
                    ),
                    if (experience.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        experience,
                        style: TextStyle(
                          color: scheme.primary,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StaffAvatar extends StatelessWidget {
  const _StaffAvatar({required this.member});

  final PublicStaffMember member;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final photoUrl = _fullPhotoUrl(member.photoUrl);
    final fallback = Container(
      width: 52,
      height: 52,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        shape: BoxShape.circle,
      ),
      child: Text(
        _initials(member.name),
        style: TextStyle(
          color: scheme.onSecondaryContainer,
          fontWeight: FontWeight.w800,
          fontSize: 16,
        ),
      ),
    );
    return ClipOval(
      child: SizedBox(
        width: 52,
        height: 52,
        child: photoUrl == null
            ? fallback
            : Image.network(
                photoUrl,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => fallback,
              ),
      ),
    );
  }
}

String? _fullPhotoUrl(String? url) {
  if (url == null || url.trim().isEmpty) return null;
  if (url.startsWith('http')) return url;
  final base = ApiService.baseUrl;
  return '$base/${url.startsWith('/') ? url.substring(1) : url}';
}

String _initials(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .toList();
  if (parts.isEmpty) return '?';
  if (parts.length == 1) return parts.first[0].toUpperCase();
  return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
}

String _experienceLabel(int? years) {
  if (years == null || years <= 0) return '';
  final mod10 = years % 10;
  final mod100 = years % 100;
  final word = mod10 == 1 && mod100 != 11
      ? 'год'
      : (mod10 >= 2 && mod10 <= 4 && (mod100 < 12 || mod100 > 14)
            ? 'года'
            : 'лет');
  return 'Стаж: $years $word';
}

class _StaffError extends StatelessWidget {
  const _StaffError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1100),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Не удалось загрузить информацию о команде',
                style: TextStyle(color: Theme.of(context).colorScheme.outline),
              ),
              const SizedBox(height: 8),
              OutlinedButton(onPressed: onRetry, child: const Text('Повторить')),
            ],
          ),
        ),
      ),
    );
  }
}
