import 'package:postgres/postgres.dart';
import 'package:fitman_backend/logging/app_logger.dart';

class InfrastructureSeeder {
  InfrastructureSeeder(this._connection);
  final Connection _connection;

  Future<String> createBuilding({
    required String name,
    required String address,
  }) async {
    final result = await _connection.execute(
      Sql.named('''
      INSERT INTO buildings (name, address) VALUES (@name, @address) RETURNING id;
    '''),
      parameters: {'name': name, 'address': address},
    );
    return result.first[0].toString();
  }

  Future<void> createRoomSchedule({
    required String roomId,
    required int dayOfWeek,
    required bool isWorkingDay,
    String? openTime,
    String? closeTime,
  }) async {
    await _connection.execute(
      Sql.named('''
        INSERT INTO room_schedules (
          room_id, day_of_week, is_working_day, open_time, close_time
        ) VALUES (
          CAST(@roomId AS uuid), @dayOfWeek, @isWorkingDay,
          CAST(@openTime AS time), CAST(@closeTime AS time)
        )
        ON CONFLICT (room_id, day_of_week) DO UPDATE SET
          is_working_day = EXCLUDED.is_working_day,
          open_time = EXCLUDED.open_time,
          close_time = EXCLUDED.close_time,
          updated_at = NOW()
      '''),
      parameters: {
        'roomId': roomId,
        'dayOfWeek': dayOfWeek,
        'isWorkingDay': isWorkingDay,
        'openTime': openTime,
        'closeTime': closeTime,
      },
    );
  }

  Future<String> createRoom({
    required String name,
    required String buildingId,
    required int type,
    required int floor,
    int maxCapacity = 30,
    double? area,
    int maxParallelLessons = 1,
    int maxOccupancyPercent = 100,
    double? areaPerPerson,
    bool isLoadTracked = true,
  }) async {
    final result = await _connection.execute(
      Sql.named('''
      INSERT INTO rooms (
        name, building_id, type, floor, max_capacity, area,
        max_parallel_lessons, max_occupancy_percent, area_per_person,
        is_load_tracked
      ) VALUES (
        @name, CAST(@buildingId AS uuid), @type, @floor, @maxCapacity, @area,
        @maxParallelLessons, @maxOccupancyPercent, @areaPerPerson,
        @isLoadTracked
      ) RETURNING id;
    '''),
      parameters: {
        'name': name,
        'buildingId': buildingId,
        'type': type,
        'floor': floor,
        'maxCapacity': maxCapacity,
        'area': area,
        'maxParallelLessons': maxParallelLessons,
        'maxOccupancyPercent': maxOccupancyPercent,
        'areaPerPerson': areaPerPerson,
        'isLoadTracked': isLoadTracked,
      },
    );
    return result.first[0].toString();
  }

  /// Зона внутри зала. Повторный сид обновляет параметры, а не падает.
  Future<String> createRoomZone({
    required String roomId,
    required String name,
    required int zoneType,
    int? capacity,
    double? area,
    int noiseLevel = 2,
  }) async {
    final result = await _connection.execute(
      Sql.named('''
      INSERT INTO room_zones (room_id, name, zone_type, capacity, area, noise_level)
      VALUES (
        CAST(@roomId AS uuid), @name, @zoneType, @capacity, @area, @noiseLevel
      )
      ON CONFLICT (room_id, name) DO UPDATE SET
        zone_type = EXCLUDED.zone_type,
        capacity = EXCLUDED.capacity,
        area = EXCLUDED.area,
        noise_level = EXCLUDED.noise_level,
        archived_at = NULL,
        updated_at = NOW()
      RETURNING id;
    '''),
      parameters: {
        'roomId': roomId,
        'name': name,
        'zoneType': zoneType,
        'capacity': capacity,
        'area': area,
        'noiseLevel': noiseLevel,
      },
    );
    return result.first[0].toString();
  }

  Future<Map<String, String>> seedEquipmentTypes() async {
    final types = [
      // Кардиотренажеры (category 0)
      {'name': 'Беговая дорожка', 'category': 0, 'schematic_icon': 'treadmill'},
      {
        'name': 'Эллиптический тренажер',
        'category': 0,
        'schematic_icon': 'elliptical',
      },
      {'name': 'Велотренажер', 'category': 0, 'schematic_icon': 'bike'},
      {
        'name': 'Сайкл-велотренажёр',
        'category': 0,
        'schematic_icon': 'spin_bike',
        'bookable': true,
      },
      {'name': 'Степпер', 'category': 0, 'schematic_icon': 'stepper'},
      {'name': 'Гребной тренажер', 'category': 0, 'schematic_icon': 'rower'},

      // Силовые тренажеры (category 1)
      {'name': 'Кроссовер', 'category': 1, 'schematic_icon': 'crossover'},
      {
        'name': 'Тренажер для жима ногами',
        'category': 1,
        'schematic_icon': 'leg_press',
      },
      {
        'name': 'Разгибание ног',
        'category': 1,
        'schematic_icon': 'leg_extension',
      },
      {'name': 'Сгибание ног', 'category': 1, 'schematic_icon': 'leg_curl'},
      {
        'name': 'Сведение/разведение ног',
        'category': 1,
        'schematic_icon': 'adductor_abductor',
      },
      {
        'name': 'Верхняя тяга (Lat Pulldown)',
        'category': 1,
        'schematic_icon': 'lat_pulldown',
      },
      {
        'name': 'Горизонтальная тяга',
        'category': 1,
        'schematic_icon': 'seated_row',
      },
      {'name': 'Жим от груди', 'category': 1, 'schematic_icon': 'chest_press'},
      {
        'name': 'Бабочка (Pec Deck)',
        'category': 1,
        'schematic_icon': 'pec_deck',
      },
      {
        'name': 'Жим на плечи',
        'category': 1,
        'schematic_icon': 'shoulder_press',
      },
      {
        'name': 'Хаммер для груди',
        'category': 1,
        'schematic_icon': 'hammer_chest',
      },
      {'name': 'Силовая рама', 'category': 1, 'schematic_icon': 'power_rack'},
      {
        'name': 'Машина Смита',
        'category': 1,
        'schematic_icon': 'smith_machine',
      },

      // Свободные веса (category 2)
      {'name': 'Гантели', 'category': 2, 'schematic_icon': 'dumbbell'},
      {'name': 'Штанга', 'category': 2, 'schematic_icon': 'barbell'},
      {'name': 'EZ-гриф', 'category': 2, 'schematic_icon': 'ez_bar'},
      {'name': 'Диски (блины)', 'category': 2, 'schematic_icon': 'plates'},
      {'name': 'Гири', 'category': 2, 'schematic_icon': 'kettlebell'},

      // Функциональное оборудование (category 3)
      {'name': 'Петли TRX', 'category': 3, 'schematic_icon': 'trx'},
      {'name': 'Медбол', 'category': 3, 'schematic_icon': 'med_ball'},
      {'name': 'Плиобокс', 'category': 3, 'schematic_icon': 'plyo_box'},
      {
        'name': 'Эспандер (резинка)',
        'category': 3,
        'schematic_icon': 'resistance_band',
      },
      {'name': 'Скакалка', 'category': 3, 'schematic_icon': 'jump_rope'},
      {
        'name': 'Боксерский мешок',
        'category': 3,
        'schematic_icon': 'punching_bag',
      },
      {
        'name': 'Батут',
        'category': 3,
        'schematic_icon': 'trampoline',
        'bookable': true,
      },

      // Аксессуары (category 4)
      {'name': 'Коврик (мат)', 'category': 4, 'schematic_icon': 'mat'},
      {'name': 'Фитбол', 'category': 4, 'schematic_icon': 'fitball'},
      {'name': 'МФР-ролл', 'category': 4, 'schematic_icon': 'foam_roller'},
      {
        'name': 'Степ для аэробики',
        'category': 4,
        'schematic_icon': 'aerobic_step',
      },
      {
        'name': 'Скамья регулируемая',
        'category': 4,
        'schematic_icon': 'adjustable_bench',
      },
      {
        'name': 'Скамья для жима',
        'category': 4,
        'schematic_icon': 'flat_bench',
      },
      {
        'name': 'Гамак для аэройоги',
        'category': 4,
        'schematic_icon': 'hammock',
        'bookable': true,
      },
      {
        'name': 'Пилатес-реформер',
        'category': 1,
        'schematic_icon': 'reformer',
        'bookable': true,
      },
    ];
    for (final type in types) {
      await _connection.execute(
        Sql.named('''
        INSERT INTO equipment_types (
          name, category, bookable, schematic_icon
        )
        VALUES (@name, @category, @bookable, @schematic_icon)
        ON CONFLICT (name) DO UPDATE SET
          category = EXCLUDED.category,
          bookable = EXCLUDED.bookable,
          schematic_icon = EXCLUDED.schematic_icon;
      '''),
        parameters: {...type, 'bookable': type['bookable'] ?? false},
      );
    }
    return await getIdsForTable('equipment_types', keyColumn: 'schematic_icon');
  }

  Future<String> createEquipmentItem({
    required String typeId,
    required String inventoryNumber,
    required String roomId,
    String? model,
    String? manufacturer,
  }) async {
    final result = await _connection.execute(
      Sql.named('''
      INSERT INTO equipment_items (type_id, inventory_number, room_id, status, model, manufacturer, condition_rating, bookable)
      VALUES (@type_id, @inventory_number, @room_id, 0, @model, @manufacturer, 5,
        COALESCE((SELECT bookable FROM equipment_types WHERE id = @type_id), FALSE)) RETURNING id;
    '''),
      parameters: {
        'type_id': typeId,
        'inventory_number': inventoryNumber,
        'room_id': roomId,
        'model': model,
        'manufacturer': manufacturer,
      },
    );
    return result.first[0].toString();
  }

  Future<void> createBooking({
    required String equipmentItemId,
    required String bookedById,
    required Duration startOffset,
    required Duration endOffset,
    required String createdBy,
  }) async {
    final now = DateTime.now();
    await _connection.execute(
      Sql.named('''
      INSERT INTO equipment_bookings (equipment_item_id, booked_by, start_time, end_time, purpose, created_by, updated_by)
      VALUES (@item_id, @user_id, @start, @end, 'Демо-бронирование', @created_by, @created_by)
    '''),
      parameters: {
        'item_id': equipmentItemId,
        'user_id': bookedById,
        'start': now.add(startOffset),
        'end': now.add(endOffset),
        'created_by': createdBy,
      },
    );
  }

  Future<void> seedRepairTimeStandards(
    Map<String, String> equipmentTypeIds,
    String adminId,
  ) async {
    appLog.info('   -> Seeding repair time standards...');
    final standards = [
      {
        'name': 'Замена бегового полотна',
        'equipmentTypeId': equipmentTypeIds['treadmill'],
        'duration': 4.0,
        'complexity': 1,
        'description': 'Полная замена изношенного бегового полотна на новое.',
      },
      {
        'name': 'Диагностика и смазка',
        'equipmentTypeId': equipmentTypeIds['treadmill'],
        'duration': 1.0,
        'complexity': 0,
        'description':
            'Плановая проверка, чистка и смазка движущихся частей беговой дорожки.',
      },
      {
        'name': 'Замена педалей',
        'equipmentTypeId': equipmentTypeIds['bike'],
        'duration': 0.5,
        'complexity': 0,
      },
      {
        'name': 'Замена троса',
        'equipmentTypeId': equipmentTypeIds['crossover'],
        'duration': 2.5,
        'complexity': 2,
        'description':
            'Полная замена одного из тросов силового тренажера. Требует частичной разборки.',
      },
      {
        'name': 'Перепрошивка консоли',
        'equipmentTypeId': equipmentTypeIds['elliptical'],
        'duration': 1.5,
        'complexity': 1,
      },
    ];

    for (final standard in standards) {
      await _connection.execute(
        Sql.named(r'''
        INSERT INTO repair_time_standards (name, equipment_type_id, standard_duration_hours, complexity, description, created_by, updated_by)
        VALUES (@name, @typeId, @duration, @complexity, @description, @createdBy, @updatedBy)
        ON CONFLICT (name, equipment_type_id) DO NOTHING;
      '''),
        parameters: {
          'name': standard['name'],
          'typeId': standard['equipmentTypeId'],
          'duration': standard['duration'],
          'complexity': standard['complexity'],
          'description': standard['description'],
          'createdBy': adminId,
          'updatedBy': adminId,
        },
      );
    }
    appLog.info('   ✅ Seeded ${standards.length} repair time standards.');
  }

  Future<Map<String, String>> getIdsForTable(
    String tableName, {
    String idColumn = 'id',
    required String keyColumn,
  }) async {
    final results = await _connection.execute(
      'SELECT $idColumn, $keyColumn FROM $tableName',
    );
    return {for (var row in results) row[1] as String: row[0].toString()};
  }
}
