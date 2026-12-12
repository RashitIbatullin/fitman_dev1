import 'package:fitman_common/fitman_common.dart';
import 'package:fitman_common/modules/groups/training_group.model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../modules/users/providers/users_provider.dart';
import '../../../../utils/center_time.dart';
import '../../providers/group_providers.dart';
import '../../screens/training/removal_history_view.dart';
import '../../screens/training/replacement_history_view.dart';

/// Вкладка «История» карточки группы: перемещения, замены, удаления.
class GroupHistoryTab extends StatefulWidget {
  const GroupHistoryTab({super.key, required this.groupId});

  final String groupId;

  @override
  State<GroupHistoryTab> createState() => _GroupHistoryTabState();
}

class _GroupHistoryTabState extends State<GroupHistoryTab> {
  int _index = 0;

  static const _labels = ['Перемещения', 'Замены', 'Удаления'];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Wrap(
              spacing: 6,
              children: [
                for (var index = 0; index < _labels.length; index++)
                  ChoiceChip(
                    label: Text(_labels[index]),
                    selected: _index == index,
                    onSelected: (_) => setState(() => _index = index),
                  ),
              ],
            ),
          ),
        ),
        Expanded(
          child: switch (_index) {
            0 => _MovementHistoryView(groupId: widget.groupId),
            1 => ReplacementHistoryView(groupId: widget.groupId),
            _ => RemovalHistoryView(groupId: widget.groupId),
          },
        ),
      ],
    );
  }
}

class _MovementHistoryView extends ConsumerWidget {
  const _MovementHistoryView({required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final movementsAsync = ref.watch(groupMovementsProvider(groupId));
    final allUsers = ref.watch(usersProvider).users;
    final allGroupsAsync = ref.watch(trainingGroupsProvider());

    String getUserName(String userId) {
      final user = allUsers.firstWhere(
        (u) => u.id == userId,
        orElse: () => User.fromJson({
          'id': userId,
          'first_name': 'Неизвестный',
          'last_name': 'Пользователь',
        }),
      );
      return user.fullName;
    }

    return allGroupsAsync.when(
      data: (allGroups) {
        String getGroupName(String? groupId) {
          if (groupId == null) return 'N/A';
          final group = allGroups.firstWhere(
            (g) => g.id == groupId,
            orElse: () => TrainingGroup(
              id: groupId,
              name: 'Неизвестная группа',
              trainingGroupTypeId: '',
              maxParticipants: 0,
              startDate: DateTime.now(),
            ),
          );
          return group.name;
        }

        return movementsAsync.when(
          data: (movements) {
            if (movements.isEmpty) {
              return const Center(child: Text('История перемещений пуста.'));
            }
            return ListView.builder(
              itemCount: movements.length,
              itemBuilder: (context, index) {
                final movement = movements[index];
                final movedUser = getUserName(movement.userId);
                final movedBy = getUserName(movement.movedByUserId);
                final date = DateFormat(
                  'dd.MM.yyyy HH:mm',
                ).format(movement.movementDate.toCenter());
                final reason =
                    movement.reason == null || movement.reason!.isEmpty
                    ? ''
                    : '\nПричина: ${movement.reason}';

                final String title;
                final String subtitle;
                if (movement.fromGroupId != null &&
                    movement.toGroupId != null) {
                  title = 'Клиент: $movedUser перемещен';
                  subtitle =
                      'Из: ${getGroupName(movement.fromGroupId)}\n'
                      'В: ${getGroupName(movement.toGroupId)}\n'
                      'Дата: $date$reason\nИнициатор: $movedBy';
                } else {
                  title = 'Клиент: $movedUser добавлен в группу';
                  subtitle =
                      'В: ${getGroupName(movement.toGroupId)}\n'
                      'Дата: $date$reason\nИнициатор: $movedBy';
                }

                return Card(
                  margin: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  child: ListTile(title: Text(title), subtitle: Text(subtitle)),
                );
              },
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stack) =>
              Center(child: Text('Ошибка загрузки истории: $error')),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) =>
          Center(child: Text('Ошибка загрузки групп: $error')),
    );
  }
}
