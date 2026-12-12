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
    final result = await _connection.execute(
      Sql.named(r'''
      INSERT INTO training_groups (name, description, training_group_type_id, primary_trainer_id, primary_instructor_id, primary_room_id, responsible_manager_id, max_participants, start_date, created_by, updated_by)
      VALUES (@name, @description, @typeId, @primary_trainer_id, @primary_instructor_id, CAST(@primary_room_id AS uuid), @responsible_manager_id, @max_participants, @start_date, @created_by, @created_by)
      RETURNING id;
    '''),
      parameters: {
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
      },
    );
    return result.first[0].toString();
  }

  Future<void> addMemberToTrainingGroup({
    required String groupId,
    required String userId,
    required String addedBy,
  }) async {
    await _connection.execute(
      Sql.named(r'''
      INSERT INTO training_group_members (training_group_id, user_id, added_by)
      VALUES (@group_id, @user_id, @added_by)
      ON CONFLICT (training_group_id, user_id) DO NOTHING;
    '''),
      parameters: {'group_id': groupId, 'user_id': userId, 'added_by': addedBy},
    );
  }

  Future<void> createGroupSchedule({
    required String groupId,
    required int dayOfWeek,
    required String startTime,
    required String endTime,
    String? roomZoneId,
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
      final existingRule = await tx.execute(
        Sql.named(r'''
          SELECT weekdays FROM group_schedule_rules
          WHERE group_id = CAST(@groupId AS uuid)
        '''),
        parameters: {'groupId': groupId},
      );
      final weekdays = <int>{dayOfWeek};
      if (existingRule.isNotEmpty) {
        final raw = existingRule.first.first;
        if (raw is List) {
          for (final value in raw) {
            if (value is num) weekdays.add(value.toInt());
          }
        } else if (raw is String) {
          final text = raw.replaceAll('{', '').replaceAll('}', '');
          for (final part in text.split(',')) {
            final value = int.tryParse(part.trim());
            if (value != null) weekdays.add(value);
          }
        }
      }
      final ordered = weekdays.toList()..sort();
      final step = switch (ordered.length) {
        1 => 5, // раз в неделю
        2 => 3, // 2 раза в неделю
        _ => 4, // 3 раза в неделю
      };
      final weekdaysSql = '{${ordered.join(',')}}';

      final ruleIdRows = await tx.execute(
        Sql.named(r'''
          INSERT INTO group_schedule_rules (
            group_id, step, weekdays, start_time, duration_minutes,
            is_active, created_by, updated_by
          ) VALUES (
            CAST(@groupId AS uuid), @step, CAST(@weekdays AS smallint[]),
            CAST(@startTime AS time), @durationMinutes, TRUE,
            CAST(@createdBy AS uuid), CAST(@createdBy AS uuid)
          )
          ON CONFLICT (group_id) DO UPDATE SET
            step = EXCLUDED.step,
            weekdays = EXCLUDED.weekdays,
            start_time = EXCLUDED.start_time,
            duration_minutes = EXCLUDED.duration_minutes,
            is_active = TRUE,
            updated_at = NOW(),
            updated_by = EXCLUDED.updated_by
          RETURNING id
        '''),
        parameters: {
          'groupId': groupId,
          'step': step,
          'weekdays': weekdaysSql,
          'startTime': startTime,
          'durationMinutes': duration,
          'createdBy': group['created_by'],
        },
      );
      final ruleId = ruleIdRows.first.first.toString();

      final slotRows = await tx.execute(
        Sql.named(r'''
          SELECT id FROM training_slots
          WHERE group_schedule_rule_id = CAST(@ruleId AS uuid)
        '''),
        parameters: {'ruleId': ruleId},
      );
      final capacityMax = ((group['max_participants'] as num?)?.toInt() ?? 2)
          .clamp(2, 100)
          .toInt();
      final slotId = slotRows.isEmpty
          ? (await tx.execute(
              Sql.named(r'''
                INSERT INTO training_slots (
                  format, trainer_id, instructor_id, venue_type, room_id,
                  room_zone_id,
                  capacity_min, capacity_max, duration_minutes,
                  group_id, plan_id, is_active, group_schedule_rule_id,
                  status, created_by, updated_by
                ) VALUES (
                  3, CAST(@trainerId AS uuid), CAST(@instructorId AS uuid),
                  @venueType, CAST(@roomId AS uuid),
                  CAST(@roomZoneId AS uuid),
                  1, @capacityMax, @durationMinutes,
                  CAST(@groupId AS uuid), CAST(@planId AS uuid), TRUE,
                  CAST(@ruleId AS uuid), 2, CAST(@createdBy AS uuid),
                  CAST(@createdBy AS uuid)
                ) RETURNING id
              '''),
              parameters: {
                'trainerId': group['primary_trainer_id'],
                'instructorId': group['primary_instructor_id'],
                'venueType': group['primary_room_id'] == null ? 2 : 1,
                'roomId': group['primary_room_id'],
                'roomZoneId': roomZoneId,
                'capacityMax': capacityMax,
                'durationMinutes': duration,
                'groupId': groupId,
                'planId': group['program_id'],
                'ruleId': ruleId,
                'createdBy': group['created_by'],
              },
            )).first.first.toString()
          : slotRows.first.first.toString();

      await tx.execute(
        Sql.named(r'''
          UPDATE training_slots
             SET trainer_id = CAST(@trainerId AS uuid),
                 instructor_id = CAST(@instructorId AS uuid),
                 room_id = CAST(@roomId AS uuid),
                 room_zone_id = COALESCE(CAST(@roomZoneId AS uuid),
                                        room_zone_id),
                 capacity_max = @capacityMax,
                 duration_minutes = @durationMinutes,
                 is_active = TRUE,
                 updated_at = NOW()
           WHERE id = CAST(@slotId AS uuid)
        '''),
        parameters: {
          'trainerId': group['primary_trainer_id'],
          'instructorId': group['primary_instructor_id'],
          'roomId': group['primary_room_id'],
          'roomZoneId': roomZoneId,
          'capacityMax': capacityMax,
          'durationMinutes': duration,
          'slotId': slotId,
        },
      );

      await tx.execute(
        Sql.named(r'''
          DELETE FROM schedule_slots
          WHERE training_slot_id = CAST(@slotId AS uuid)
        '''),
        parameters: {'slotId': slotId},
      );
      for (final weekday in ordered) {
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
            'dayOfWeek': weekday,
            'startTime': startTime,
            'endTime': endTime,
          },
        );
      }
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
