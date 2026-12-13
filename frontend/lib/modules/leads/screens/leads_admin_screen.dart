import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../services/api_service.dart';
import '../../../utils/center_time.dart';
import '../providers/leads_providers.dart';

class LeadsAdminScreen extends ConsumerWidget {
  const LeadsAdminScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final leads = ref.watch(adminLeadsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Заявки на пробное')),
      body: leads.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Не удалось загрузить заявки: $error',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () => ref.invalidate(adminLeadsProvider),
                  child: const Text('Повторить'),
                ),
              ],
            ),
          ),
        ),
        data: (items) {
          if (items.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.mark_email_read_outlined,
                    size: 44,
                    color: Theme.of(context).colorScheme.outline,
                  ),
                  const SizedBox(height: 12),
                  const Text('Новых заявок нет'),
                ],
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(adminLeadsProvider);
              await ref.read(adminLeadsProvider.future);
            },
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final lead = items[index];
                return _LeadCard(
                  lead: lead,
                  onToggleProcessed: () => _toggle(context, ref, lead),
                );
              },
            ),
          );
        },
      ),
    );
  }

  Future<void> _toggle(
    BuildContext context,
    WidgetRef ref,
    LoginLead lead,
  ) async {
    final id = lead.id;
    if (id == null) return;
    try {
      await ApiService.setLeadProcessed(id, !lead.isProcessed);
      ref.invalidate(adminLeadsProvider);
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Не удалось изменить статус: $error'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}

class _LeadCard extends StatelessWidget {
  const _LeadCard({required this.lead, required this.onToggleProcessed});

  final LoginLead lead;
  final VoidCallback onToggleProcessed;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme;
    final color = lead.isProcessed
        ? Theme.of(context).colorScheme.outline
        : Colors.green.shade700;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 6, 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          lead.name,
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                      ),
                      _StatusChip(
                        label: lead.isProcessed ? 'Обработана' : 'Новая',
                        color: color,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    lead.phone,
                    style: TextStyle(
                      color: accent.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (lead.direction.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text('Направление: ${lead.direction}'),
                  ],
                  if (lead.comment.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      lead.comment,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.outline,
                        fontSize: 13,
                      ),
                    ),
                  ],
                  if (lead.createdAt != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      DateFormat(
                        'd MMMM yyyy, HH:mm',
                        'ru',
                      ).format(CenterTime.from(lead.createdAt!)),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.outline,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            PopupMenuButton<String>(
              tooltip: 'Действия',
              onSelected: (value) {
                if (value == 'toggle') onToggleProcessed();
              },
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: 'toggle',
                  child: Text(
                    lead.isProcessed
                        ? 'Вернуть в новые'
                        : 'Отметить обработанной',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withAlpha(20),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
