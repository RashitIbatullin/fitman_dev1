import 'dart:convert';

import 'package:postgres/postgres.dart';
import '../../../config/database.dart';
import '../../../errors/app_exception.dart';
import 'package:fitman_common/custom/time_of_day_custom.dart';
import 'package:fitman_common/modules/groups/analytic_group.model.dart';
import 'package:fitman_common/modules/groups/group_schedule.model.dart';
import 'package:fitman_common/modules/groups/group_schedule_rule.model.dart';
import 'package:fitman_common/modules/groups/training_group.model.dart';
import 'package:fitman_common/modules/groups/training_group_type.model.dart';
import 'package:fitman_common/modules/groups/training_group_replacement_employee.model.dart';
import 'package:fitman_common/modules/groups/training_group_user_remove.model.dart';
import 'package:fitman_common/modules/groups/group_movement.model.dart';

/// Запись доменной истории перемещений и исключений из группы.
///
/// Возвращается из репозитория, чтобы сервис записал аудит по той же строке
/// внутри своей транзакции.
class GroupHistoryEntry {
  const GroupHistoryEntry({
    required this.tableName,
    required this.id,
    required this.values,
  });

  final String tableName;
  final String id;
  final Map<String, Object?> values;
}

class GroupRepository {
  final Database _db;

  GroupRepository(this._db);
  // --- Training Group Methods ---

  Future<List<TrainingGroup>> getAllTrainingGroups({
    String? searchQuery,
    String? groupTypeId,
    bool? isActive,
    bool? isArchived,
    String? trainerId,
    String? instructorId,
    String? managerId,
    String? userId,
  }) async {
    final conn = await _db.connection;
    final List<String> whereClauses = [];
    final Map<String, dynamic> parameters = {};
    if (userId != null) parameters['userId'] = userId;

    if (searchQuery != null && searchQuery.isNotEmpty) {
      whereClauses.add('name ILIKE @searchQuery');
      parameters['searchQuery'] = '%$searchQuery%';
    }

    if (groupTypeId != null) {
      whereClauses.add('training_group_type_id = @groupTypeId');
      parameters['groupTypeId'] = groupTypeId;
    }

    if (isActive != null) {
      whereClauses.add('is_active = @isActive');
      parameters['isActive'] = isActive;
    }

    if (isArchived != null) {
      if (isArchived) {
        whereClauses.add('archived_at IS NOT NULL');
      } else {
        whereClauses.add('archived_at IS NULL');
      }
    } else {
      // By default, only show non-archived groups if isArchived is not specified
      whereClauses.add('archived_at IS NULL');
    }

    if (trainerId != null) {
      whereClauses.add('primary_trainer_id = @trainerId');
      parameters['trainerId'] = trainerId;
    }

    if (instructorId != null) {
      whereClauses.add('primary_instructor_id = @instructorId');
      parameters['instructorId'] = instructorId;
    }

    if (managerId != null) {
      whereClauses.add('responsible_manager_id = @managerId');
      parameters['managerId'] = managerId;
    }

    final whereString = whereClauses.isNotEmpty
        ? 'WHERE ${whereClauses.join(' AND ')}'
        : '';

    final rawQuery =
        '''
      SELECT tg.*, COUNT(tgm.id)::int AS current_participants,
             (SELECT COUNT(*)::int FROM notifications n
               WHERE n.group_id = tg.id
                 AND n.user_id = CAST(@userId AS uuid)
                 AND n.type = 'group_announcement'
                 AND n.read_at IS NULL) AS announcements_count
      FROM training_groups tg
      LEFT JOIN training_group_members tgm ON tg.id = tgm.training_group_id
      $whereString
      GROUP BY tg.id
      ORDER BY tg.name ASC
    ''';

    final results = await conn.execute(
      Sql.named(rawQuery),
      parameters: parameters,
    );
    return results.map((row) {
      final map = row.toColumnMap();
      return TrainingGroup.fromJson(map);
    }).toList();
  }

  /// Группы клиента: только те, где он состоит, с числом непрочитанных
  /// объявлений. Клиент видит свои группы без прав сотрудника.
  Future<List<TrainingGroup>> getClientGroups(String clientId) async {
    final conn = await _db.connection;
    final results = await conn.execute(
      Sql.named('''
        SELECT tg.*, COUNT(member.id)::int AS current_participants,
               (SELECT COUNT(*)::int FROM notifications n
                 WHERE n.group_id = tg.id
                   AND n.user_id = CAST(@clientId AS uuid)
                   AND n.type = 'group_announcement'
                   AND n.read_at IS NULL) AS announcements_count
          FROM training_groups tg
          JOIN training_group_members mine
            ON mine.training_group_id = tg.id
           AND mine.user_id = CAST(@clientId AS uuid)
           AND mine.left_at IS NULL
          LEFT JOIN training_group_members member
            ON member.training_group_id = tg.id
           AND member.left_at IS NULL
         WHERE tg.archived_at IS NULL
         GROUP BY tg.id
         ORDER BY tg.name ASC
      '''),
      parameters: {'clientId': clientId},
    );
    return results.map((row) {
      final map = row.toColumnMap();
      return TrainingGroup.fromJson(map);
    }).toList();
  }

  Future<bool> isGroupMember(String groupId, String userId) async {
    final conn = await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        SELECT 1 FROM training_group_members
         WHERE training_group_id = CAST(@groupId AS uuid)
           AND user_id = CAST(@userId AS uuid)
           AND left_at IS NULL
         LIMIT 1
      '''),
      parameters: {'groupId': groupId, 'userId': userId},
    );
    return result.isNotEmpty;
  }

  Future<TrainingGroup?> getTrainingGroupById(
    String id, {
    Session? session,
    bool includeArchived = false,
  }) async {
    final conn = session ?? await _db.connection;
    final archiveFilter = includeArchived ? '' : 'AND tg.archived_at IS NULL';
    final results = await conn.execute(
      Sql.named('''
        SELECT tg.*, COUNT(tgm.id)::int AS current_participants,
               (SELECT COUNT(*)::int FROM group_announcements a
                 WHERE a.group_id = tg.id AND a.archived_at IS NULL)
                 AS announcements_count
        FROM training_groups tg
        LEFT JOIN training_group_members tgm ON tg.id = tgm.training_group_id
        WHERE tg.id = @id $archiveFilter
        GROUP BY tg.id
      '''),
      parameters: {'id': id},
    );
    if (results.isEmpty) return null;
    return TrainingGroup.fromJson(results.first.toColumnMap());
  }

  Future<TrainingGroup> createTrainingGroup(
    TrainingGroup group,
    String creatorId, {
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        INSERT INTO training_groups (
          name, description, training_group_type_id, primary_trainer_id, primary_instructor_id,
          primary_room_id,
          responsible_manager_id, program_id, goal_id, level_id,
          max_participants, start_date, end_date,
          is_active, chat_id, created_by, updated_by
        )
        VALUES (
          @name, @description, @training_group_type_id, @primary_trainer_id, @primary_instructor_id,
          CAST(@primary_room_id AS uuid),
          @responsible_manager_id, @program_id, @goal_id, @level_id,
          @max_participants, @start_date, @end_date,
          @is_active, @chat_id, @created_by, @updated_by
        )
        RETURNING *
      '''),
      parameters: {
        'name': group.name,
        'description': group.description,
        'training_group_type_id': group.trainingGroupTypeId,
        'primary_trainer_id': group.primaryTrainerId,
        'primary_instructor_id': group.primaryInstructorId,
        'primary_room_id': group.primaryRoomId,
        'responsible_manager_id': group.responsibleManagerId,
        'program_id': group.programId,
        'goal_id': group.goalId,
        'level_id': group.levelId,
        'max_participants': group.maxParticipants,

        'start_date': group.startDate.toIso8601String(),
        'end_date': group.endDate?.toIso8601String(),
        'is_active': group.isActive,
        'chat_id': group.chatId,
        'created_by': creatorId,
        'updated_by': creatorId,
      },
    );
    return TrainingGroup.fromJson(result.first.toColumnMap());
  }

  Future<TrainingGroup> updateTrainingGroup(
    TrainingGroup group,
    String updaterId, {
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    // 1. Get current state of the group
    final currentGroupResult = await conn.execute(
      Sql.named(
        'SELECT primary_trainer_id, primary_instructor_id, responsible_manager_id FROM training_groups WHERE id = @id',
      ),
      parameters: {'id': group.id},
    );
    if (currentGroupResult.isEmpty) {
      throw ArgumentError('Group not found.');
    }
    final currentGroup = currentGroupResult.first.toColumnMap();

    // 2. Update the group
    final result = await conn.execute(
      Sql.named('''
          UPDATE training_groups
          SET
            name = @name,
            description = @description,
            training_group_type_id = @training_group_type_id,
            primary_trainer_id = @primary_trainer_id,
            primary_instructor_id = @primary_instructor_id,
            primary_room_id = CAST(@primary_room_id AS uuid),
            responsible_manager_id = @responsible_manager_id,
            program_id = @program_id,
            goal_id = @goal_id,
            level_id = @level_id,
            max_participants = @max_participants,
            start_date = @start_date,
            end_date = @end_date,
            is_active = @is_active,
            chat_id = @chat_id,
            updated_by = @updated_by,
            updated_at = NOW()
          WHERE id = @id
          RETURNING *
        '''),
      parameters: {
        'id': group.id,
        'name': group.name,
        'description': group.description,
        'training_group_type_id': group.trainingGroupTypeId,
        'primary_trainer_id': group.primaryTrainerId,
        'primary_instructor_id': group.primaryInstructorId,
        'primary_room_id': group.primaryRoomId,
        'responsible_manager_id': group.responsibleManagerId,
        'program_id': group.programId,
        'goal_id': group.goalId,
        'level_id': group.levelId,
        'max_participants': group.maxParticipants,
        'start_date': group.startDate.toIso8601String(),
        'end_date': group.endDate?.toIso8601String(),
        'is_active': group.isActive,
        'chat_id': group.chatId,
        'updated_by': updaterId,
      },
    );
    final updatedGroup = TrainingGroup.fromJson(result.first.toColumnMap());

    // 3. Log changes in staff
    final staffFields = {
      'primary_trainer_id': 'trainer',
      'primary_instructor_id': 'instructor',
      'responsible_manager_id': 'manager',
    };

    for (final entry in staffFields.entries) {
      final fieldName = entry.key;
      final oldStaffId = currentGroup[fieldName] as String?;
      final newStaffId = _getStaffIdByField(group, fieldName);

      if (oldStaffId != newStaffId) {
        if (oldStaffId != null && newStaffId != null) {
          await conn.execute(
            Sql.named(r'''
                INSERT INTO training_group_replacement_employees (
                  group_id, old_employee_id, new_employee_id, date, reason, initiator_id
                )
                VALUES (
                  @groupId, @oldStaffId, @newStaffId, NOW(), @reason, @initiatorId
                )
              '''),
            parameters: {
              'groupId': group.id,
              'oldStaffId': oldStaffId,
              'newStaffId': newStaffId,
              'reason': 'Автоматическое обновление персонала группы',
              'initiatorId': updaterId,
            },
          );
        } else if (oldStaffId != null && newStaffId == null) {
          await conn.execute(
            Sql.named(r'''
                INSERT INTO training_group_users_remove (
                  group_id, user_id, user_role, removed_at, reason, initiator_id
                )
                VALUES (
                  @groupId, @userId, @userRole, NOW(), @reason, @initiatorId
                )
              '''),
            parameters: {
              'groupId': group.id,
              'userId': oldStaffId,
              'userRole': entry.value,
              'reason': 'Автоматическое обновление персонала группы',
              'initiatorId': updaterId,
            },
          );
        }
      }
    }

    return updatedGroup;
  }

  String? _getStaffIdByField(TrainingGroup group, String fieldName) {
    switch (fieldName) {
      case 'primary_trainer_id':
        return group.primaryTrainerId;
      case 'primary_instructor_id':
        return group.primaryInstructorId;
      case 'responsible_manager_id':
        return group.responsibleManagerId;
      default:
        return null;
    }
  }

  Future<void> deleteTrainingGroup(
    String id,
    String archiverId, {
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    await conn.execute(
      Sql.named('''
        UPDATE training_groups
        SET archived_at = NOW(), archived_by = @archiverId
        WHERE id = @id
      '''),
      parameters: {'id': id, 'archiverId': archiverId},
    );
  }

  Future<List<TrainingGroupType>> getAllTrainingGroupTypes() async {
    final conn = await _db.connection;
    final results = await conn.execute(
      'SELECT * FROM training_group_types ORDER BY id',
    );
    return results
        .map((row) => TrainingGroupType.fromJson(row.toColumnMap()))
        .toList();
  }

  // --- Analytic Group Methods ---

  AnalyticGroup _analyticGroupFromRow(ResultRow row) {
    final map = Map<String, dynamic>.from(row.toColumnMap());
    // Колонка в БД называется client_ids_cache, а контракт JSON — client_ids.
    map['client_ids'] = map['client_ids_cache'] ?? const <dynamic>[];
    if (map['conditions'] is List) {
      map['conditions'] = (map['conditions'] as List)
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
    }
    if (map['metadata'] is Map) {
      map['metadata'] = Map<String, dynamic>.from(map['metadata'] as Map);
    }
    return AnalyticGroup.fromJson(map);
  }

  Future<List<AnalyticGroup>> getAllAnalyticGroups({bool? isArchived}) async {
    final conn = await _db.connection;
    final String whereString;
    if (isArchived == true) {
      whereString = 'WHERE archived_at IS NOT NULL';
    } else if (isArchived == false) {
      whereString = 'WHERE archived_at IS NULL';
    } else {
      whereString = '';
    }
    final results = await conn.execute(
      Sql.named('SELECT * FROM analytic_groups $whereString ORDER BY name, id'),
    );
    return results.map(_analyticGroupFromRow).toList();
  }

  Future<AnalyticGroup?> getAnalyticGroupById(String id) async {
    final conn = await _db.connection;
    final results = await conn.execute(
      Sql.named('SELECT * FROM analytic_groups WHERE id = @id'),
      parameters: {'id': id},
    );
    if (results.isEmpty) return null;
    return _analyticGroupFromRow(results.first);
  }

  Future<AnalyticGroup> createAnalyticGroup(
    AnalyticGroup group,
    String creatorId,
  ) async {
    final conn = await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        INSERT INTO analytic_groups (
          name, description, type, is_auto_update, conditions, metadata,
          condition_logic, client_ids_cache, last_updated_at,
          created_by, updated_by
        )
        VALUES (
          @name, @description, @type, @is_auto_update,
          CAST(@conditions AS jsonb), CAST(@metadata AS jsonb),
          @condition_logic, CAST(@client_ids_cache AS jsonb), @last_updated_at,
          @created_by, @updated_by
        )
        RETURNING *
      '''),
      parameters: {
        'name': group.name,
        'description': group.description,
        'type': group.type.index,
        'is_auto_update': group.isAutoUpdate,
        'conditions': jsonEncode(
          group.conditions.map((e) => e.toJson()).toList(),
        ),
        'condition_logic': group.conditionLogic,
        'metadata': group.metadata == null ? null : jsonEncode(group.metadata),
        'client_ids_cache': jsonEncode(group.clientIds),
        'last_updated_at': group.lastUpdatedAt,
        'created_by': creatorId,
        'updated_by': creatorId,
      },
    );
    return _analyticGroupFromRow(result.first);
  }

  Future<AnalyticGroup> updateAnalyticGroup(
    AnalyticGroup group,
    String? updaterId,
  ) async {
    final conn = await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        UPDATE analytic_groups
        SET
          name = @name,
          description = @description,
          type = @type,
          is_auto_update = @is_auto_update,
          conditions = CAST(@conditions AS jsonb),
          condition_logic = @condition_logic,
          metadata = CAST(@metadata AS jsonb),
          client_ids_cache = CAST(@client_ids_cache AS jsonb),
          last_updated_at = @last_updated_at,
          archived_at = @archived_at,
          archived_by = @archived_by,
          updated_by = COALESCE(@updaterId, updated_by),
          updated_at = NOW()
        WHERE id = @id
        RETURNING *
      '''),
      parameters: {
        'id': group.id,
        'name': group.name,
        'description': group.description,
        'type': group.type.index,
        'is_auto_update': group.isAutoUpdate,
        'conditions': jsonEncode(
          group.conditions.map((e) => e.toJson()).toList(),
        ),
        'condition_logic': group.conditionLogic,
        'metadata': group.metadata == null ? null : jsonEncode(group.metadata),
        'client_ids_cache': jsonEncode(group.clientIds),
        'last_updated_at': group.lastUpdatedAt,
        'archived_at': group.archivedAt,
        'archived_by': group.archivedAt == null
            ? null
            : (group.archivedBy ?? updaterId),
        'updaterId': updaterId,
      },
    );
    if (result.isEmpty) {
      throw NotFoundException('Аналитическая группа не найдена');
    }
    return _analyticGroupFromRow(result.first);
  }

  Future<void> deleteAnalyticGroup(String id, String archiverId) async {
    final conn = await _db.connection;
    final updated = await conn.execute(
      Sql.named('''
        UPDATE analytic_groups
        SET archived_at = COALESCE(archived_at, NOW()),
            archived_by = COALESCE(archived_by, @archiverId),
            updated_by = @archiverId,
            updated_at = NOW()
        WHERE id = @id
        RETURNING id
      '''),
      parameters: {'id': id, 'archiverId': archiverId},
    );
    if (updated.isEmpty) {
      throw NotFoundException('Аналитическая группа не найдена');
    }
  }

  // --- Training Group Member Methods ---

  // --- Training Group Member Methods ---

  Future<List<String>> getTrainingGroupMembers(String groupId) async {
    final conn = await _db.connection;
    final results = await conn.execute(
      Sql.named(
        'SELECT user_id FROM training_group_members WHERE training_group_id = @groupId',
      ),
      parameters: {'groupId': groupId},
    );
    return results.map((row) => row[0] as String).toList();
  }

  Future<String?> addTrainingGroupMember(
    String groupId,
    String userId,
    String addedById, {
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        INSERT INTO training_group_members (training_group_id, user_id, added_by)
        VALUES (@groupId, @userId, @addedBy)
        ON CONFLICT (training_group_id, user_id) DO NOTHING
        RETURNING id
      '''),
      parameters: {'groupId': groupId, 'userId': userId, 'addedBy': addedById},
    );
    if (result.isEmpty) {
      return null;
    }
    return result.first.first.toString();
  }

  Future<String?> removeTrainingGroupMember(
    String groupId,
    String userId, {
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        DELETE FROM training_group_members
        WHERE training_group_id = @groupId AND user_id = @userId
        RETURNING id
      '''),
      parameters: {'groupId': groupId, 'userId': userId},
    );
    if (result.isEmpty) {
      return null;
    }
    return result.first.first.toString();
  }

  // --- Group Movement Methods ---

  // --- Replacement Methods ---

  Future<void> replaceStaff({
    required String groupId,
    required String oldStaffId,
    required String newStaffId,
    required String role,
    required String reason,
    required String initiatorId,
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    // 1. Update the group
    final column = role == 'trainer'
        ? 'primary_trainer_id'
        : role == 'instructor'
        ? 'primary_instructor_id'
        : 'responsible_manager_id';

    await conn.execute(
      Sql.named(
        'UPDATE training_groups SET $column = @newStaffId WHERE id = @groupId',
      ),
      parameters: {'newStaffId': newStaffId, 'groupId': groupId},
    );

    // 2. Log the replacement in training_group_replacement_employees
    await conn.execute(
      Sql.named(r'''
        INSERT INTO training_group_replacement_employees (
          group_id, old_employee_id, new_employee_id, date, reason, initiator_id
        )
        VALUES (
          @groupId, @oldEmployeeId, @newEmployeeId, NOW(), @reason, @initiatorId
        )
      '''),
      parameters: {
        'groupId': groupId,
        'oldEmployeeId': oldStaffId,
        'newEmployeeId': newStaffId,
        'reason': reason,
        'initiatorId': initiatorId,
      },
    );
  }

  Future<void> removeStaff({
    required String groupId,
    required String staffId,
    required String role,
    required String reason,
    required String initiatorId,
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    // 1. Update the group (set to null)
    final column = role == 'trainer'
        ? 'primary_trainer_id'
        : role == 'instructor'
        ? 'primary_instructor_id'
        : 'responsible_manager_id';

    await conn.execute(
      Sql.named(
        'UPDATE training_groups SET $column = NULL WHERE id = @groupId',
      ),
      parameters: {'groupId': groupId},
    );

    // 2. Log the removal in training_group_users_remove
    await conn.execute(
      Sql.named(r'''
        INSERT INTO training_group_users_remove (
          group_id, user_id, user_role, removed_at, reason, initiator_id
        )
        VALUES (
          @groupId, @userId, @userRole, NOW(), @reason, @initiatorId
        )
      '''),
      parameters: {
        'groupId': groupId,
        'userId': staffId,
        'userRole': role,
        'reason': reason,
        'initiatorId': initiatorId,
      },
    );
  }

  Future<List<TrainingGroupReplacementEmployee>> getReplacementsForGroup(
    String groupId,
  ) async {
    final conn = await _db.connection;
    final results = await conn.execute(
      Sql.named('''
        SELECT * FROM training_group_replacement_employees
        WHERE group_id = @groupId AND new_employee_id IS NOT NULL
        ORDER BY date DESC
      '''),
      parameters: {'groupId': groupId},
    );
    return results
        .map(
          (row) => TrainingGroupReplacementEmployee.fromJson(row.toColumnMap()),
        )
        .toList();
  }

  Future<List<TrainingGroupUserRemove>> getRemovalsForGroup(
    String groupId,
  ) async {
    final conn = await _db.connection;
    final results = await conn.execute(
      Sql.named('''
        SELECT * FROM training_group_users_remove
        WHERE group_id = @groupId
        ORDER BY removed_at DESC
      '''),
      parameters: {'groupId': groupId},
    );
    return results
        .map((row) => TrainingGroupUserRemove.fromJson(row.toColumnMap()))
        .toList();
  }

  Future<List<GroupMovement>> getMovementsForUser(String userId) async {
    final conn = await _db.connection;
    final results = await conn.execute(
      Sql.named('''
        SELECT * FROM training_group_member_movements
        WHERE user_id = @userId
          AND NOT (from_group_id IS NOT NULL AND to_group_id IS NULL)
        ORDER BY movement_date DESC
      '''),
      parameters: {'userId': userId},
    );
    return results
        .map((row) => GroupMovement.fromJson(row.toColumnMap()))
        .toList();
  }

  Future<List<GroupMovement>> getMovementsForGroup(String groupId) async {
    final conn = await _db.connection;
    final results = await conn.execute(
      Sql.named('''
        SELECT * FROM training_group_member_movements
        WHERE (from_group_id = @groupId OR to_group_id = @groupId)
          AND NOT (from_group_id IS NOT NULL AND to_group_id IS NULL)
        ORDER BY movement_date DESC
      '''),
      parameters: {'groupId': groupId},
    );
    return results
        .map((row) => GroupMovement.fromJson(row.toColumnMap()))
        .toList();
  }

  Future<GroupHistoryEntry> moveClient({
    required String clientId,
    String? fromGroupId,
    String? toGroupId,
    required String reason,
    required String movedByUserId,
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    // 1. Validation: Check capacity of the target group
    if (toGroupId != null) {
      final toGroupResult = await conn.execute(
        Sql.named(
          'SELECT max_participants FROM training_groups WHERE id = @id',
        ),
        parameters: {'id': toGroupId},
      );

      if (toGroupResult.isEmpty) {
        throw ArgumentError('Target group not found.');
      }
      final maxParticipants =
          toGroupResult.first.toColumnMap()['max_participants'] as int;

      final currentMembersResult = await conn.execute(
        Sql.named(
          'SELECT COUNT(*) as count FROM training_group_members WHERE training_group_id = @id',
        ),
        parameters: {'id': toGroupId},
      );
      final currentParticipants =
          currentMembersResult.first.toColumnMap()['count'] as int;

      if (currentParticipants >= maxParticipants) {
        throw StateError('The target group is already full.');
      }
    }

    // 2. Update membership
    if (fromGroupId != null) {
      await conn.execute(
        Sql.named(
          'DELETE FROM training_group_members WHERE training_group_id = @fromGroupId AND user_id = @clientId',
        ),
        parameters: {'fromGroupId': fromGroupId, 'clientId': clientId},
      );
    }
    if (toGroupId != null) {
      await conn.execute(
        Sql.named(
          'INSERT INTO training_group_members (training_group_id, user_id, added_by) VALUES (@toGroupId, @clientId, @addedBy)',
        ),
        parameters: {
          'toGroupId': toGroupId,
          'clientId': clientId,
          'addedBy': movedByUserId,
        },
      );
    }

    // 3. Log the movement or removal
    if (fromGroupId != null && toGroupId == null) {
      final result = await conn.execute(
        Sql.named(r'''
          INSERT INTO training_group_users_remove (
            group_id, user_id, user_role, removed_at, reason, initiator_id
          )
          VALUES (
            @groupId, @userId, 'client', NOW(), @reason, @initiatorId
          )
          RETURNING id
        '''),
        parameters: {
          'groupId': fromGroupId,
          'userId': clientId,
          'reason': reason,
          'initiatorId': movedByUserId,
        },
      );
      return GroupHistoryEntry(
        tableName: 'training_group_users_remove',
        id: result.first.first.toString(),
        values: {
          'group_id': fromGroupId,
          'user_id': clientId,
          'user_role': 'client',
          'reason': reason,
        },
      );
    }

    final result = await conn.execute(
      Sql.named(r'''
        INSERT INTO training_group_member_movements (
          user_id, from_group_id, to_group_id,
          movement_date, reason, moved_by_user_id
        )
        VALUES (
          @userId, @fromGroupId, @toGroupId,
          @movementDate, @reason, @movedByUserId
        )
        RETURNING id
      '''),
      parameters: {
        'userId': clientId,
        'fromGroupId': fromGroupId,
        'toGroupId': toGroupId,
        'movementDate': DateTime.now().toUtc(),
        'reason': reason,
        'movedByUserId': movedByUserId,
      },
    );
    return GroupHistoryEntry(
      tableName: 'training_group_member_movements',
      id: result.first.first.toString(),
      values: {
        'user_id': clientId,
        'from_group_id': fromGroupId,
        'to_group_id': toGroupId,
        'reason': reason,
      },
    );
  }

  // --- Group Schedule Slot Methods ---
  //
  // Групповые слоты живут в обобщённых training_slots (format 3) +
  // schedule_slots. Один слот — одно недельное окно.

  Future<List<GroupSchedule>> getGroupSchedules(String groupId) async {
    final conn = await _db.connection;
    final results = await conn.execute(
      Sql.named('''
        SELECT ts.id, ts.group_id, ss.day_of_week,
               ss.start_time, ss.end_time,
               (ts.is_active AND COALESCE(ss.is_active, TRUE)) AS is_active
        FROM training_slots ts
        JOIN schedule_slots ss ON ss.training_slot_id = ts.id
        WHERE ts.group_id = CAST(@groupId AS uuid)
          AND ts.format = 3
          AND ts.archived_at IS NULL
        ORDER BY ss.day_of_week, ss.start_time
      '''),
      parameters: {'groupId': groupId},
    );
    return results.map((row) {
      final map = row.toColumnMap();
      return GroupSchedule(
        id: map['id'].toString(),
        groupId: (map['group_id'] ?? groupId).toString(),
        dayOfWeek: (map['day_of_week'] as num).toInt(),
        startTime: TimeOfDayCustom.parse(_timeText(map['start_time'])),
        endTime: TimeOfDayCustom.parse(_timeText(map['end_time'])),
        isActive: map['is_active'] == true,
      );
    }).toList();
  }

  Future<GroupSchedule> createGroupSchedule(GroupSchedule slot) async {
    final group = await _loadGroupForSchedule(slot.groupId);
    if (group == null) {
      throw const ValidationException('Группа не найдена');
    }
    final typeName = group['type_name']?.toString();
    if (typeName != 'group') {
      throw const ValidationException(
        'Расписание доступно только для групповых тренировок',
      );
    }
    final duration = _minutesBetween(slot.startTime, slot.endTime);
    if (duration < 5 || duration > 480) {
      throw const ValidationException(
        'Длительность должна быть от 5 до 480 минут',
      );
    }
    final maxParticipants = (group['max_participants'] as num?)?.toInt() ?? 2;

    final conn = await _db.connection;
    return conn.runTx((session) async {
      final inserted = await session.execute(
        Sql.named('''
          INSERT INTO training_slots (
            format, trainer_id, instructor_id, venue_type, room_id,
            capacity_min, capacity_max, duration_minutes,
            group_id, plan_id, is_active, created_by, updated_by
          ) VALUES (
            3,
            CAST(@trainerId AS uuid), CAST(@instructorId AS uuid),
            @venueType, CAST(@roomId AS uuid),
            1, @capacityMax, @durationMinutes,
            CAST(@groupId AS uuid), CAST(@planId AS uuid),
            @isActive, CAST(@createdBy AS uuid), CAST(@createdBy AS uuid)
          ) RETURNING id
        '''),
        parameters: {
          'trainerId': group['primary_trainer_id'],
          'instructorId': group['primary_instructor_id'],
          'venueType': 1,
          'roomId': null,
          'capacityMax': maxParticipants < 2 ? 2 : maxParticipants,
          'durationMinutes': duration,
          'groupId': slot.groupId,
          'planId': group['program_id'],
          'isActive': slot.isActive,
          'createdBy': group['created_by'],
        },
      );
      final slotId = inserted.first.first.toString();
      await session.execute(
        Sql.named('''
          INSERT INTO schedule_slots (
            training_slot_id, day_of_week, start_time, end_time, is_active
          ) VALUES (
            CAST(@slotId AS uuid), @dayOfWeek,
            CAST(@startTime AS time), CAST(@endTime AS time), @isActive
          )
        '''),
        parameters: {
          'slotId': slotId,
          'dayOfWeek': slot.dayOfWeek,
          'startTime': slot.startTime.toJson(),
          'endTime': slot.endTime.toJson(),
          'isActive': slot.isActive,
        },
      );
      return GroupSchedule(
        id: slotId,
        groupId: slot.groupId,
        dayOfWeek: slot.dayOfWeek,
        startTime: slot.startTime,
        endTime: slot.endTime,
        isActive: slot.isActive,
      );
    });
  }

  Future<GroupSchedule> updateGroupSchedule(GroupSchedule slot) async {
    final id = slot.id;
    if (id == null || id.isEmpty) {
      throw const ValidationException('Не указан слот расписания');
    }
    final duration = _minutesBetween(slot.startTime, slot.endTime);
    if (duration < 5 || duration > 480) {
      throw const ValidationException(
        'Длительность должна быть от 5 до 480 минут',
      );
    }
    final conn = await _db.connection;
    return conn.runTx((session) async {
      final updated = await session.execute(
        Sql.named('''
          UPDATE training_slots
             SET duration_minutes = @durationMinutes,
                 is_active = @isActive,
                 updated_at = NOW()
           WHERE id = CAST(@id AS uuid) AND format = 3
             AND archived_at IS NULL
           RETURNING group_id
        '''),
        parameters: {
          'id': id,
          'durationMinutes': duration,
          'isActive': slot.isActive,
        },
      );
      if (updated.isEmpty) {
        throw const NotFoundException('Слот расписания не найден');
      }
      await session.execute(
        Sql.named('''
          UPDATE schedule_slots
             SET day_of_week = @dayOfWeek,
                 start_time = CAST(@startTime AS time),
                 end_time = CAST(@endTime AS time),
                 is_active = @isActive,
                 updated_at = NOW()
           WHERE training_slot_id = CAST(@slotId AS uuid)
        '''),
        parameters: {
          'slotId': id,
          'dayOfWeek': slot.dayOfWeek,
          'startTime': slot.startTime.toJson(),
          'endTime': slot.endTime.toJson(),
          'isActive': slot.isActive,
        },
      );
      return GroupSchedule(
        id: id,
        groupId: (updated.first[0] ?? slot.groupId).toString(),
        dayOfWeek: slot.dayOfWeek,
        startTime: slot.startTime,
        endTime: slot.endTime,
        isActive: slot.isActive,
      );
    });
  }

  Future<void> deleteGroupSchedule(String id) async {
    final conn = await _db.connection;
    await conn.execute(
      Sql.named('''
        DELETE FROM training_slots
        WHERE id = CAST(@id AS uuid) AND format = 3
      '''),
      parameters: {'id': id},
    );
  }

  // --- Group Schedule Rule ---

  Future<GroupScheduleRule?> getGroupScheduleRule(String groupId) async {
    final conn = await _db.connection;
    final rows = await conn.execute(
      Sql.named('''
        SELECT r.id, r.group_id, r.step, r.weekdays, r.start_time,
               r.duration_minutes, r.is_active
        FROM group_schedule_rules r
        WHERE r.group_id = CAST(@groupId AS uuid)
      '''),
      parameters: {'groupId': groupId},
    );
    if (rows.isEmpty) return null;
    return _ruleFromRow(rows.first.toColumnMap());
  }

  Future<GroupScheduleRule> saveGroupScheduleRule(
    GroupScheduleRule rule, {
    String? actorId,
  }) async {
    final group = await _loadGroupForSchedule(rule.groupId);
    if (group == null) {
      throw const NotFoundException('Группа не найдена');
    }
    if (group['type_name'] != 'group') {
      throw const ValidationException(
        'Расписание доступно только для групповых тренировок',
      );
    }
    final weekdays = rule.weekdays.isEmpty
        ? '{}'
        : '{${rule.weekdays.join(',')}}';

    final conn = await _db.connection;
    return conn.runTx((session) async {
      final ruleRows = await session.execute(
        Sql.named('''
          INSERT INTO group_schedule_rules (
            group_id, step, weekdays, start_time, duration_minutes,
            is_active, created_by, updated_by
          ) VALUES (
            CAST(@groupId AS uuid), @step, CAST(@weekdays AS smallint[]),
            CAST(@startTime AS time), @durationMinutes, @isActive,
            CAST(@actorId AS uuid), CAST(@actorId AS uuid)
          )
          ON CONFLICT (group_id) DO UPDATE SET
            step = EXCLUDED.step,
            weekdays = EXCLUDED.weekdays,
            start_time = EXCLUDED.start_time,
            duration_minutes = EXCLUDED.duration_minutes,
            is_active = EXCLUDED.is_active,
            updated_at = NOW(),
            updated_by = EXCLUDED.updated_by
          RETURNING id
        '''),
        parameters: {
          'groupId': rule.groupId,
          'step': rule.step,
          'weekdays': weekdays,
          'startTime': rule.startTime.toJson(),
          'durationMinutes': rule.durationMinutes,
          'isActive': rule.isActive,
          'actorId': actorId,
        },
      );
      final ruleId = ruleRows.first.first.toString();
      final capacityMax = ((group['max_participants'] as num?)?.toInt() ?? 2)
          .clamp(2, 100);

      final existing = await session.execute(
        Sql.named('''
          SELECT id FROM training_slots
          WHERE group_schedule_rule_id = CAST(@ruleId AS uuid)
            AND archived_at IS NULL
        '''),
        parameters: {'ruleId': ruleId},
      );
      late String slotId;
      if (existing.isEmpty) {
        final inserted = await session.execute(
          Sql.named('''
            INSERT INTO training_slots (
              format, trainer_id, instructor_id, venue_type, room_id,
              capacity_min, capacity_max, duration_minutes,
              group_id, plan_id, is_active, group_schedule_rule_id,
              created_by, updated_by
            ) VALUES (
              3, CAST(@trainerId AS uuid), CAST(@instructorId AS uuid),
              1, CAST(@roomId AS uuid), 1, @capacityMax, @durationMinutes,
              CAST(@groupId AS uuid), CAST(@planId AS uuid), @isActive,
              CAST(@ruleId AS uuid), CAST(@actorId AS uuid),
              CAST(@actorId AS uuid)
            ) RETURNING id
          '''),
          parameters: {
            'trainerId': group['primary_trainer_id'],
            'instructorId': group['primary_instructor_id'],
            'roomId': group['primary_room_id'],
            'capacityMax': capacityMax.toInt(),
            'durationMinutes': rule.durationMinutes,
            'groupId': rule.groupId,
            'planId': group['program_id'],
            'isActive': rule.isActive,
            'ruleId': ruleId,
            'actorId': actorId,
          },
        );
        slotId = inserted.first.first.toString();
      } else {
        slotId = existing.first.first.toString();
        await session.execute(
          Sql.named('''
            UPDATE training_slots
               SET duration_minutes = @durationMinutes,
                   capacity_max = @capacityMax,
                   trainer_id = CAST(@trainerId AS uuid),
                   instructor_id = CAST(@instructorId AS uuid),
                   room_id = CAST(@roomId AS uuid),
                   group_id = CAST(@groupId AS uuid),
                   plan_id = CAST(@planId AS uuid),
                   is_active = @isActive,
                   updated_at = NOW(),
                   updated_by = CAST(@actorId AS uuid)
             WHERE group_schedule_rule_id = CAST(@ruleId AS uuid)
               AND archived_at IS NULL
          '''),
          parameters: {
            'durationMinutes': rule.durationMinutes,
            'capacityMax': capacityMax.toInt(),
            'trainerId': group['primary_trainer_id'],
            'instructorId': group['primary_instructor_id'],
            'roomId': group['primary_room_id'],
            'groupId': rule.groupId,
            'planId': group['program_id'],
            'isActive': rule.isActive,
            'ruleId': ruleId,
            'actorId': actorId,
          },
        );
      }

      final scheduleDays = switch (rule.step) {
        1 => const [1, 2, 3, 4, 5, 6, 7],
        3 || 4 || 5 => rule.weekdays,
        _ => const <int>[],
      };
      await session.execute(
        Sql.named(
          'DELETE FROM schedule_slots WHERE training_slot_id = CAST(@slotId AS uuid)',
        ),
        parameters: {'slotId': slotId},
      );
      for (final day in scheduleDays) {
        await session.execute(
          Sql.named('''
            INSERT INTO schedule_slots (
              training_slot_id, day_of_week, start_time, end_time
            ) VALUES (
              CAST(@slotId AS uuid), @dayOfWeek,
              CAST(@startTime AS time),
              CAST(@startTime AS time) + make_interval(mins => @duration)
            )
          '''),
          parameters: {
            'slotId': slotId,
            'dayOfWeek': day,
            'startTime': rule.startTime.toJson(),
            'duration': rule.durationMinutes,
          },
        );
      }

      return GroupScheduleRule(
        id: ruleId,
        groupId: rule.groupId,
        step: rule.step,
        weekdays: rule.weekdays,
        startTime: rule.startTime,
        durationMinutes: rule.durationMinutes,
        isActive: rule.isActive,
      );
    });
  }

  Future<Map<String, dynamic>?> getGroupScheduleContext(String groupId) async {
    final conn = await _db.connection;
    final rows = await conn.execute(
      Sql.named('''
        SELECT g.id, g.name, g.start_date, g.end_date,
               g.max_participants, g.primary_trainer_id,
               g.primary_instructor_id, g.primary_room_id,
               g.responsible_manager_id,
               rm.name AS room_name,
               NULLIF(TRIM(CONCAT_WS(' ', tr.last_name, tr.first_name,
                                     tr.middle_name)), '') AS trainer_name,
               g.created_by
        FROM training_groups g
        LEFT JOIN rooms rm ON rm.id = g.primary_room_id
        LEFT JOIN users tr ON tr.id = g.primary_trainer_id
        WHERE g.id = CAST(@groupId AS uuid) AND g.archived_at IS NULL
      '''),
      parameters: {'groupId': groupId},
    );
    return rows.isEmpty ? null : rows.first.toColumnMap();
  }

  Future<void> addPhotoUrl(
    String groupId,
    String photoUrl, {
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    await conn.execute(
      Sql.named('''
        UPDATE training_groups SET
          photo_urls = COALESCE(photo_urls, '[]'::jsonb)
            || to_jsonb(CAST(@photoUrl AS text)),
          updated_at = NOW()
        WHERE id = CAST(@groupId AS uuid) AND archived_at IS NULL
      '''),
      parameters: {'groupId': groupId, 'photoUrl': photoUrl},
    );
  }

  Future<void> removePhotoUrl(
    String groupId,
    String photoUrl, {
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    await conn.execute(
      Sql.named('''
        UPDATE training_groups SET
          photo_urls = COALESCE((
            SELECT jsonb_agg(value)
              FROM jsonb_array_elements(COALESCE(photo_urls, '[]'::jsonb))
             WHERE value <> to_jsonb(CAST(@photoUrl AS text))
          ), '[]'::jsonb),
          updated_at = NOW()
        WHERE id = CAST(@groupId AS uuid) AND archived_at IS NULL
      '''),
      parameters: {'groupId': groupId, 'photoUrl': photoUrl},
    );
  }

  // --- Group announcements ---

  /// Объявления группы: закреплённые сверху, затем по дате публикации.
  Future<List<Map<String, dynamic>>> getGroupAnnouncements(
    String groupId, {
    bool includeArchived = false,
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final archiveFilter = includeArchived ? '' : 'AND a.archived_at IS NULL';
    final result = await conn.execute(
      Sql.named('''
        SELECT a.*,
               g.name AS group_name,
               NULLIF(TRIM(CONCAT_WS(' ', u.last_name, u.first_name,
                                     u.middle_name)), '') AS author_name
        FROM group_announcements a
        JOIN training_groups g ON g.id = a.group_id
        JOIN users u ON u.id = a.author_id
        WHERE a.group_id = CAST(@groupId AS uuid) $archiveFilter
        ORDER BY a.is_pinned DESC, a.published_at DESC
      '''),
      parameters: {'groupId': groupId},
    );
    final announcements = <Map<String, dynamic>>[];
    for (final row in result) {
      final map = row.toColumnMap();
      map['id'] = map['id'].toString();
      map['group_id'] = map['group_id'].toString();
      map['author_id'] = map['author_id'].toString();
      announcements.add(map);
    }
    return announcements;
  }

  Future<Map<String, dynamic>?> getGroupAnnouncement(
    String id, {
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        SELECT a.*,
               g.name AS group_name,
               NULLIF(TRIM(CONCAT_WS(' ', u.last_name, u.first_name,
                                     u.middle_name)), '') AS author_name
        FROM group_announcements a
        JOIN training_groups g ON g.id = a.group_id
        JOIN users u ON u.id = a.author_id
        WHERE a.id = CAST(@id AS uuid)
      '''),
      parameters: {'id': id},
    );
    if (result.isEmpty) return null;
    final map = result.first.toColumnMap();
    map['id'] = map['id'].toString();
    map['group_id'] = map['group_id'].toString();
    map['author_id'] = map['author_id'].toString();
    return map;
  }

  Future<String> insertGroupAnnouncement({
    required String groupId,
    required String authorId,
    required String? title,
    required String body,
    required bool isPinned,
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        INSERT INTO group_announcements (
          group_id, author_id, title, body, is_pinned
        ) VALUES (
          CAST(@groupId AS uuid), CAST(@authorId AS uuid),
          @title, @body, @isPinned
        ) RETURNING id
      '''),
      parameters: {
        'groupId': groupId,
        'authorId': authorId,
        'title': title,
        'body': body,
        'isPinned': isPinned,
      },
    );
    return result.first.first.toString();
  }

  Future<void> archiveGroupAnnouncement({
    required String id,
    required String userId,
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    await conn.execute(
      Sql.named('''
        UPDATE group_announcements SET
          archived_at = NOW(),
          archived_by = CAST(@userId AS uuid),
          updated_at = NOW()
        WHERE id = CAST(@id AS uuid) AND archived_at IS NULL
      '''),
      parameters: {'id': id, 'userId': _idOrNull(userId)},
    );
  }

  static String? _idOrNull(String? id) {
    if (id == null || id.isEmpty) return null;
    return id;
  }

  /// Ближайшие реальные занятия группы (не отменённые и не архивные).
  Future<List<Map<String, dynamic>>> upcomingGroupLessons(
    String slotId, {
    int limit = 5,
  }) async {
    final conn = await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        SELECT id, start_plan_at, complete FROM lessons
         WHERE training_slot_id = CAST(@slotId AS uuid)
           AND archived_at IS NULL
           AND COALESCE(complete, 0) <> 2
           AND start_plan_at >= NOW()
         ORDER BY start_plan_at
         LIMIT @limit
      '''),
      parameters: {'slotId': slotId, 'limit': limit},
    );
    return result.map((row) => row.toColumnMap()).toList();
  }

  /// Идентификаторы участников группы, которым адресуются объявления.
  Future<List<String>> groupMemberIds(
    String groupId, {
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        SELECT user_id FROM training_group_members
         WHERE training_group_id = CAST(@groupId AS uuid)
           AND left_at IS NULL
      '''),
      parameters: {'groupId': groupId},
    );
    return [for (final row in result) row[0].toString()];
  }

  Future<String?> getGroupRuleSlotId(String groupId) async {
    final conn = await _db.connection;
    final rows = await conn.execute(
      Sql.named('''
        SELECT id FROM training_slots
        WHERE group_id = CAST(@groupId AS uuid)
          AND group_schedule_rule_id IS NOT NULL
          AND archived_at IS NULL
        LIMIT 1
      '''),
      parameters: {'groupId': groupId},
    );
    return rows.isEmpty ? null : rows.first.first.toString();
  }

  /// Начала уже созданных занятий слота — чтобы повторная генерация
  /// не плодила дубли при продлении серии.
  Future<Set<int>> lessonStartsForSlot(
    String slotId, {
    required DateTime from,
    required DateTime to,
  }) async {
    final conn = await _db.connection;
    final rows = await conn.execute(
      Sql.named('''
        SELECT start_plan_at FROM lessons
        WHERE training_slot_id = CAST(@slotId AS uuid)
          AND start_plan_at >= @from
          AND start_plan_at < @to
      '''),
      parameters: {'slotId': slotId, 'from': from, 'to': to},
    );
    return {
      for (final row in rows) (row.first as DateTime).millisecondsSinceEpoch,
    };
  }

  static GroupScheduleRule _ruleFromRow(Map<String, dynamic> row) {
    final rawWeekdays = row['weekdays'];
    final weekdays = <int>[];
    if (rawWeekdays is List) {
      for (final value in rawWeekdays) {
        if (value is num) weekdays.add(value.toInt());
      }
    } else if (rawWeekdays is String) {
      final text = rawWeekdays.replaceAll('{', '').replaceAll('}', '');
      for (final part in text.split(',')) {
        final value = int.tryParse(part.trim());
        if (value != null) weekdays.add(value);
      }
    }
    return GroupScheduleRule(
      id: row['id'].toString(),
      groupId: row['group_id'].toString(),
      step: (row['step'] as num).toInt(),
      weekdays: weekdays,
      startTime: TimeOfDayCustom.parse(_timeText(row['start_time'])),
      durationMinutes: (row['duration_minutes'] as num).toInt(),
      isActive: row['is_active'] == true,
    );
  }

  Future<Map<String, dynamic>?> _loadGroupForSchedule(String groupId) async {
    final conn = await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        SELECT g.primary_trainer_id, g.primary_instructor_id,
               g.primary_room_id, g.max_participants, g.program_id,
               g.created_by, t.name AS type_name
        FROM training_groups g
        JOIN training_group_types t ON t.id = g.training_group_type_id
        WHERE g.id = CAST(@groupId AS uuid) AND g.archived_at IS NULL
      '''),
      parameters: {'groupId': groupId},
    );
    if (result.isEmpty) return null;
    return result.first.toColumnMap();
  }

  static int _minutesBetween(TimeOfDayCustom start, TimeOfDayCustom end) {
    return (end.hour * 60 + end.minute) - (start.hour * 60 + start.minute);
  }

  static String _timeText(Object? value) {
    if (value is Time) {
      return '${value.hour.toString().padLeft(2, '0')}:'
          '${value.minute.toString().padLeft(2, '0')}';
    }
    final text = value?.toString() ?? '';
    return text.length >= 5 ? text.substring(0, 5) : text;
  }
}
