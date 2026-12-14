import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../theme/app_colors.dart';
import '../../../utils/center_time.dart';
import '../../../services/api_service.dart';
import '../../public_info/providers/public_info_providers.dart';
import '../../public_info/screens/today_schedule_screen.dart';

/// Продающие блоки под формой входа: занятия, направления и контакты.
class LoginPageLandingSections extends ConsumerWidget {
  const LoginPageLandingSections({
    super.key,
    required this.settings,
    required this.onTrial,
    this.showUpcoming = true,
    this.showDirections = true,
    this.showContacts = true,
    this.padding = const EdgeInsets.fromLTRB(16, 8, 16, 32),
  });

  final LoginPageSettings settings;
  final VoidCallback onTrial;
  final bool showUpcoming;
  final bool showDirections;
  final bool showContacts;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final upcoming = ref.watch(publicUpcomingLessonsProvider);
    final directions = ref.watch(publicDirectionsProvider);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1100),
        child: Padding(
          padding: padding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (showUpcoming)
                upcoming.maybeWhen(
                  data: (items) => items.isEmpty
                      ? const SizedBox.shrink()
                      : _UpcomingSection(items: items),
                  orElse: () => const SizedBox.shrink(),
                ),
              if (showDirections)
                directions.maybeWhen(
                  data: (items) => items.isEmpty
                      ? const SizedBox.shrink()
                      : _DirectionsSection(items: items, onTrial: onTrial),
                  orElse: () => const SizedBox.shrink(),
                ),
              if (showContacts && _hasContacts)
                _ContactsSection(settings: settings),
            ],
          ),
        ),
      ),
    );
  }

  bool get _hasContacts =>
      settings.contactPhone.trim().isNotEmpty ||
      settings.contactAddress.trim().isNotEmpty ||
      settings.contactHours.trim().isNotEmpty;
}

class _UpcomingSection extends StatelessWidget {
  const _UpcomingSection({required this.items});

  final List<PublicScheduleLesson> items;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Ближайшие занятия',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              TextButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (context) => const TodayScheduleScreen(),
                    ),
                  );
                },
                child: const Text('Все'),
              ),
            ],
          ),
          const SizedBox(height: 6),
          for (final lesson in items) ...[
            _UpcomingLessonCard(lesson: lesson),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}

class _UpcomingLessonCard extends StatelessWidget {
  const _UpcomingLessonCard({required this.lesson});

  final PublicScheduleLesson lesson;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final at = CenterTime.from(lesson.startAt);
    final now = CenterTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(at.year, at.month, at.day);
    final dayLabel = switch (day.difference(today).inDays) {
      0 => 'Сегодня',
      1 => 'Завтра',
      _ => DateFormat('d MMMM', 'ru').format(at),
    };

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 58,
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                color: scheme.secondaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  Text(
                    DateFormat('HH:mm', 'ru').format(at),
                    style: TextStyle(
                      color: scheme.onSecondaryContainer,
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                  Text(
                    dayLabel,
                    style: TextStyle(
                      color: scheme.onSecondaryContainer.withAlpha(190),
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    lesson.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: scheme.onSurface,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    [
                      if (lesson.roomName?.trim().isNotEmpty == true)
                        lesson.roomName!.trim(),
                      if (lesson.freeSpots > 0) 'свободно ${lesson.freeSpots}',
                    ].join(' · '),
                    style: TextStyle(color: scheme.outline, fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DirectionsSection extends StatelessWidget {
  const _DirectionsSection({required this.items, required this.onTrial});

  final List<PublicDirection> items;
  final VoidCallback onTrial;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Направления', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          SizedBox(
            height: 224,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                return _DirectionCard(
                  direction: items[index],
                  onTrial: onTrial,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _DirectionCard extends StatelessWidget {
  const _DirectionCard({required this.direction, required this.onTrial});

  final PublicDirection direction;
  final VoidCallback onTrial;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: 220,
      child: Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTrial,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 100,
                width: double.infinity,
                child: direction.photoUrl == null
                    ? DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              AppColors.gradientStart,
                              AppColors.gradientEnd,
                            ],
                          ),
                        ),
                        child: Center(
                          child: Icon(
                            Icons.fitness_center,
                            color: scheme.secondary,
                            size: 30,
                          ),
                        ),
                      )
                    : Image.network(
                        _fullUrl(direction.photoUrl!),
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => ColoredBox(
                          color: AppColors.gradientEnd,
                          child: Center(
                            child: Icon(
                              Icons.fitness_center,
                              color: scheme.secondary,
                            ),
                          ),
                        ),
                      ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      direction.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: scheme.onSurface,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      direction.description.isEmpty
                          ? 'Групповые тренировки'
                          : direction.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: scheme.outline,
                        fontSize: 12,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      direction.nextLessonAt == null
                          ? 'Записаться на пробное'
                          : 'Ближайшее: ${_nextLesson(direction.nextLessonAt!)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: scheme.onSurface,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _fullUrl(String url) {
    if (url.startsWith('http')) return url;
    return '${ApiService.baseUrl}/${url.startsWith('/') ? url.substring(1) : url}';
  }

  String _nextLesson(DateTime instant) {
    return DateFormat('d MMM, HH:mm', 'ru').format(CenterTime.from(instant));
  }
}

class _ContactsSection extends StatelessWidget {
  const _ContactsSection({required this.settings});

  final LoginPageSettings settings;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Контакты', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            if (settings.contactPhone.trim().isNotEmpty)
              _ContactLine(
                icon: Icons.phone_outlined,
                text: settings.contactPhone.trim(),
              ),
            if (settings.contactAddress.trim().isNotEmpty)
              _ContactLine(
                icon: Icons.location_on_outlined,
                text: settings.contactAddress.trim(),
                onTap: () =>
                    _openAddress(context, settings.contactAddress.trim()),
              ),
            if (settings.contactHours.trim().isNotEmpty)
              _ContactLine(
                icon: Icons.schedule,
                text: settings.contactHours.trim(),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _openAddress(BuildContext context, String address) async {
    final uri = Uri.parse(
      'https://yandex.ru/maps/?text=${Uri.encodeComponent(address)}',
    );
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не удалось открыть карту')),
      );
    }
  }
}

class _ContactLine extends StatelessWidget {
  const _ContactLine({required this.icon, required this.text, this.onTap});

  final IconData icon;
  final String text;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final content = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: scheme.outline),
        const SizedBox(width: 8),
        Expanded(
          child: onTap == null
              ? SelectableText(
                  text,
                  style: TextStyle(
                    color: scheme.onSurface,
                    fontSize: 13,
                    height: 1.35,
                  ),
                )
              : Text(
                  text,
                  style: TextStyle(
                    color: scheme.primary,
                    fontSize: 13,
                    height: 1.35,
                    decoration: TextDecoration.underline,
                  ),
                ),
        ),
        if (onTap != null) ...[
          const SizedBox(width: 6),
          Icon(Icons.open_in_new, size: 15, color: scheme.primary),
        ],
      ],
    );
    if (onTap == null) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: content,
      );
    }
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: content,
      ),
    );
  }
}
