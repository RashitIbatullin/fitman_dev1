import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';

import '../../../services/api_service.dart';

/// Карточка сотрудника для публичных страниц «Тренеры», «Инструкторы»
/// и «Менеджеры».
class PublicStaffCard extends StatelessWidget {
  const PublicStaffCard({super.key, required this.member});

  final PublicStaffMember member;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final role = switch (member.role) {
      'trainer' => 'Тренер',
      'instructor' => 'Инструктор',
      'manager' => 'Менеджер',
      _ => 'Сотрудник',
    };
    final experience = _experienceLabel(member.workExperience);
    return SizedBox(
      width: 260,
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

class PublicStaffGrid extends StatelessWidget {
  const PublicStaffGrid({super.key, required this.items});

  final List<PublicStaffMember> items;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [for (final item in items) PublicStaffCard(member: item)],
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
