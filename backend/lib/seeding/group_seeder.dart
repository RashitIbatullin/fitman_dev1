import 'package:postgres/postgres.dart';

class GroupSeeder {
  GroupSeeder(this._connection);
  final Connection _connection;

  Future<String> createTrainingGroup({
    required String name,
    required String description,
    required String trainingGroupTypeId,
    required String primaryTrainerId,
    String? primaryInstructorId,
    String? primaryRoomId,
    String? responsibleManagerId,
    int maxParticipants = 15,
    required String createdBy,
  }) async {
    final result = await _connection.execute(Sql.named(r'''
      INSERT INTO training_groups (name, description, training_group_type_id, primary_trainer_id, primary_instructor_id, primary_room_id, responsible_manager_id, max_participants, start_date, created_by, updated_by)
      VALUES (@name, @description, @typeId, @primary_trainer_id, @primary_instructor_id, CAST(@primary_room_id AS uuid), @responsible_manager_id, @max_participants, @start_date, @created_by, @created_by)
      RETURNING id;
    '''), parameters: {
      'name': name,
      'description': description,
      'typeId': trainingGroupTypeId,
      'primary_trainer_id': primaryTrainerId,
      'primary_instructor_id': primaryInstructorId,
      'primary_room_id': primaryRoomId,
      'responsible_manager_id': responsibleManagerId,
      'max_participants': maxParticipants,
      'start_date': DateTime.now(),
      'created_by': createdBy,
    });
    return result.first[0].toString();
  }

  Future<void> addMemberToTrainingGroup({
    required String groupId,
    required String userId,
    required String addedBy,
  }) async {
    await _connection.execute(Sql.named(r'''
      INSERT INTO training_group_members (training_group_id, user_id, added_by)
      VALUES (@group_id, @user_id, @added_by)
      ON CONFLICT (training_group_id, user_id) DO NOTHING;
    '''), parameters: {
      'group_id': groupId,
      'user_id': userId,
      'added_by': addedBy,
    });
  }

  Future<void> createGroupSchedule({
    required String groupId,
    required int dayOfWeek,
    required String startTime,
    required String endTime,
  }) async {
    await _connection.runTx((tx) async {
      final groupRows = await tx.execute(
        Sql.named(r'''
          SELECT g.primary_trainer_id, g.primary_instructor_id,
                 g.primary_room_id, g.max_participants, g.program_id,
                 g.created_by, t.name AS type_name
          FROM training_groups g
          JOIN training_group_types t ON t.id = g.training_group_type_id
          WHERE g.id = CAST(@groupId AS uuid)
        '''),
        parameters: {'groupId': groupId},
      );
      if (groupRows.isEmpty) return;
      final group = groupRows.first.toColumnMap();
      if (group['type_name'] != 'group') return;

      final duration = _minutesBetween(startTime, endTime);
      final inserted = await tx.execute(
        Sql.named(r'''
          INSERT INTO training_slots (
            format, trainer_id, instructor_id, venue_type, room_id,
            capacity_min, capacity_max, duration_minutes,
            group_id, plan_id, is_active, created_by, updated_by
          ) VALUES (
            3, CAST(@trainerId AS uuid), CAST(@instructorId AS uuid),
            @venueType, CAST(@roomId AS uuid),
            1, @capacityMax, @durationMinutes,
            CAST(@groupId AS uuid), CAST(@planId AS uuid),
            TRUE, CAST(@createdBy AS uuid), CAST(@createdBy AS uuid)
          ) RETURNING id
        '''),
        parameters: {
          'trainerId': group['primary_trainer_id'],
          'instructorId': group['primary_instructor_id'],
          'venueType': group['primary_room_id'] == null ? 2 : 1,
          'roomId': group['primary_room_id'],
          'capacityMax': ((group['max_participants'] as num?)?.toInt() ?? 2)
                  .clamp(2, 100)
              .toInt(),
          'durationMinutes': duration,
          'groupId': groupId,
          'planId': group['program_id'],
          'createdBy': group['created_by'],
        },
      );
      final slotId = inserted.first.first.toString();
      await tx.execute(
        Sql.named(r'''
          INSERT INTO schedule_slots (
            training_slot_id, day_of_week, start_time, end_time
          ) VALUES (
            CAST(@slotId AS uuid), @dayOfWeek,
            CAST(@startTime AS time), CAST(@endTime AS time)
          )
        '''),
        parameters: {
          'slotId': slotId,
          'dayOfWeek': dayOfWeek,
          'startTime': startTime,
          'endTime': endTime,
        },
      );
    });
  }

  static int _minutesBetween(String start, String end) {
    int minutes(String value) {
      final parts = value.split(':');
      return int.parse(parts[0]) * 60 + int.parse(parts[1]);
    }

    final duration = minutes(end) - minutes(start);
    return duration.clamp(5, 480).toInt();
  }
}
