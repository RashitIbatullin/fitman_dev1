import 'package:flutter/material.dart';
import 'package:fitman_common/modules/groups/analytic_group.model.dart';
import 'package:intl/intl.dart';

class AnalyticGroupCard extends StatelessWidget {
  final AnalyticGroup group;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onNotify;

  const AnalyticGroupCard({
    super.key,
    required this.group,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
    required this.onNotify,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final infoItems = <Widget>[
      _buildInfoItem(
        context,
        Icons.category_outlined,
        'Тип: ${_analyticGroupTypeToString(group.type)}',
      ),
      _buildInfoItem(
        context,
        Icons.sync,
        'Автообновление: ${group.isAutoUpdate ? 'Да' : 'Нет'}',
      ),
      _buildInfoItem(
        context,
        Icons.group_outlined,
        'Участников: ${group.clientIds.length}',
      ),
      if (group.lastUpdatedAt != null)
        _buildInfoItem(
          context,
          Icons.update,
          'Обновлено: ${DateFormat('dd.MM.yyyy HH:mm').format(group.lastUpdatedAt!)}',
        ),
      if (group.archivedAt != null)
        _buildInfoItem(
          context,
          Icons.archive_outlined,
          'В архиве с: ${DateFormat('dd.MM.yyyy HH:mm').format(group.archivedAt!)}',
        ),
    ];

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 4, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      group.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  PopupMenuButton<String>(
                    padding: EdgeInsets.zero,
                    tooltip: 'Действия',
                    onSelected: (value) {
                      if (value == 'edit') {
                        onEdit();
                      } else if (value == 'notify') {
                        onNotify();
                      } else if (value == 'delete') {
                        onDelete();
                      }
                    },
                    itemBuilder: (BuildContext context) =>
                        <PopupMenuEntry<String>>[
                          const PopupMenuItem<String>(
                            value: 'edit',
                            child: Text('Редактировать'),
                          ),
                          if (group.archivedAt == null)
                            const PopupMenuItem<String>(
                              value: 'notify',
                              child: Text('Рассылка участникам'),
                            ),
                          if (group.archivedAt == null)
                            const PopupMenuItem<String>(
                              value: 'delete',
                              child: Text(
                                'Архивировать',
                                style: TextStyle(color: Colors.red),
                              ),
                            ),
                        ],
                    child: const SizedBox(
                      width: 32,
                      height: 32,
                      child: Icon(Icons.more_vert, size: 20),
                    ),
                  ),
                ],
              ),
              if (group.description != null && group.description!.isNotEmpty)
                Text(
                  group.description!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              const SizedBox(height: 4),
              Wrap(spacing: 12, runSpacing: 2, children: infoItems),
            ],
          ),
        ),
      ),
    );
  }

  String _analyticGroupTypeToString(AnalyticGroupType type) {
    switch (type) {
      case AnalyticGroupType.corporate:
        return 'Корпоративная';
      case AnalyticGroupType.demographic:
        return 'Демографическая';
      case AnalyticGroupType.financial:
        return 'Финансовая';
      case AnalyticGroupType.behavioral:
        return 'Поведенческая';
      case AnalyticGroupType.custom:
        return 'Произвольная';
    }
  }

  Widget _buildInfoItem(BuildContext context, IconData icon, String text) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: theme.colorScheme.primary),
        const SizedBox(width: 4),
        Text(
          text,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
