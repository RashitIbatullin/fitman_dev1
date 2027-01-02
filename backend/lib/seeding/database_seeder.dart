import 'dart:io';
import 'dart:math';

import 'package:faker_dart/faker_dart.dart';
import 'package:postgres/postgres.dart';
import 'package:fitman_backend/config/app_config.dart';

import 'group_seeder.dart';
import 'infrastructure_seeder.dart';
import 'club_card_seeder.dart';
import 'recommendation_seeder.dart';
import 'russian_names_provider.dart';
import 'service_seeder.dart';
import 'static_data_seeder.dart';
import 'user_seeder.dart';
import 'client_preference_seeder.dart';
import 'exercise_seeder.dart';
import 'package:fitman_backend/logging/app_logger.dart';

class DatabaseSeeder {
  late final Connection _connection;
  final Faker _faker = Faker.instance;
  final _random = Random();
  final _russianNames = RussianNames();

  // Seeder helpers
  late final StaticDataSeeder _staticDataSeeder;
  late final UserSeeder _userSeeder;
  late final InfrastructureSeeder _infrastructureSeeder;
  late final RecommendationSeeder _recommendationSeeder;
  late final GroupSeeder _groupSeeder;
  late final ServiceSeeder _serviceSeeder;
  late final ClubCardSeeder _clubCardSeeder;
  late final ClientPreferenceSeeder _clientPreferenceSeeder;
  late final ExerciseSeeder _exerciseSeeder;

  Future<void> connect() async {
    final dbConfig = AppConfig.instance;
    final endpoint = Endpoint(
      host: dbConfig.dbHost,
      port: dbConfig.dbPort,
      database: dbConfig.dbName,
      username: dbConfig.dbUser,
      password: dbConfig.dbPass,
    );
    _connection = await Connection.open(
      endpoint,
      settings: ConnectionSettings(sslMode: SslMode.disable),
    );

    _staticDataSeeder = StaticDataSeeder(_connection);
    _userSeeder = UserSeeder(_connection, _faker);
    _infrastructureSeeder = InfrastructureSeeder(_connection);
    _recommendationSeeder = RecommendationSeeder(_connection);
    _groupSeeder = GroupSeeder(_connection);
    _serviceSeeder = ServiceSeeder(_connection, _userSeeder);
    _clubCardSeeder = ClubCardSeeder(_connection);
    _clientPreferenceSeeder = ClientPreferenceSeeder(_connection);
    _exerciseSeeder = ExerciseSeeder(_connection);

    appLog.info('📦 Connected to database: ${dbConfig.dbName}');
  }

  Future<void> close() async {
    await _connection.close();
    appLog.info('✋ Connection to database closed.');
  }

  Future<void> runDemo() async {
    await _clearDynamicData();
    await _staticDataSeeder.seed();

    appLog.info('🏢 Seeding infrastructure (buildings, rooms)...');
    final building1Id = await _infrastructureSeeder.createBuilding(
      name: 'Главный корпус',
      address: 'ул. Спортивная, д. 1',
    );
    final building2Id = await _infrastructureSeeder.createBuilding(
      name: 'Водный комплекс',
      address: 'ул. Спортивная, д. 1, стр. 2',
    );

    final rooms = await _seedRooms(building1Id, building2Id);
    appLog.info('🏡 Created ${rooms.length} rooms in 2 buildings.');

    appLog.info('👥 Seeding users and profiles...');
    final roles = await getIdsForTable('roles', keyColumn: 'name');
    final levels = await getIdsForTable('levels_training', keyColumn: 'name');
    final goals = await getIdsForTable('goals_training', keyColumn: 'name');

    final adminId = await _userSeeder.createUser(
      email: 'admin@fitman.ru',
      firstName: 'Админ',
      lastName: 'Администраторов',
      phone: '+70000000000',
      password: 'admin123',
    );
    await _userSeeder.assignRole(adminId, roles['admin']!);
    await _connection.execute(
      Sql.named('INSERT INTO admin_profiles (user_id) VALUES (@user_id)'),
      parameters: {'user_id': adminId},
    );
    appLog.info('   👤 Created Admin');

    final managerId = await _userSeeder.createUser(
      email: 'manager@fitman.ru',
      firstName: 'Менеджер',
      lastName: 'Менеджеров',
      phone: '+70000000003',
      password: 'manager123',
    );
    await _userSeeder.assignRole(managerId, roles['manager']!);
    await _userSeeder.createEmployeeProfile(
      managerId,
      specialization: 'Управление',
      workExperience: 3,
      createdBy: adminId,
    );
    await _connection.execute(
      Sql.named(
        'INSERT INTO manager_profiles (user_id, created_by) VALUES (@user_id, @created_by)',
      ),
      parameters: {'user_id': managerId, 'created_by': adminId},
    );
    appLog.info('   👤 Created Manager');

    final trainerId = await _userSeeder.createUser(
      email: 'trainer@fitman.ru',
      firstName: 'Тренер',
      lastName: 'Тренеров',
      phone: '+70000000002',
      password: 'trainer123',
    );
    await _userSeeder.assignRole(trainerId, roles['trainer']!);
    await _userSeeder.createEmployeeProfile(
      trainerId,
      specialization: 'Силовой тренинг',
      workExperience: 5,
      createdBy: adminId,
    );
    await _connection.execute(
      Sql.named(
        'INSERT INTO trainer_profiles (user_id, created_by) VALUES (@user_id, @created_by)',
      ),
      parameters: {'user_id': trainerId, 'created_by': adminId},
    );
    appLog.info('   👤 Created Trainer');

    final instructorId = await _userSeeder.createUser(
      email: 'instructor@fitman.ru',
      firstName: 'Инструктор',
      lastName: 'Инструкторова',
      phone: '+70000000001',
      gender: 1,
      password: 'instructor123',
    );
    await _userSeeder.assignRole(instructorId, roles['instructor']!);
    await _userSeeder.createEmployeeProfile(
      instructorId,
      specialization: 'Групповые занятия',
      workExperience: 2,
      createdBy: adminId,
    );
    await _connection.execute(
      Sql.named(
        'INSERT INTO instructor_profiles (user_id, created_by) VALUES (@user_id, @created_by)',
      ),
      parameters: {'user_id': instructorId, 'created_by': adminId},
    );
    appLog.info('   👤 Created Instructor');

    final clientId = await _userSeeder.createUser(
      email: 'client@fitman.ru',
      firstName: 'Клиент',
      lastName: 'Клиентов',
      phone: '+70000000004',
      gender: 0,
      password: 'client123',
    );
    await _userSeeder.assignRole(clientId, roles['client']!);
    await _connection.execute(
      Sql.named('''
      INSERT INTO client_profiles (user_id, goal_training_id, level_training_id, created_by)
      VALUES (@user_id, @goal, @level, @created_by)
      '''),
      parameters: {
        'user_id': clientId,
        'goal': goals['Набор мышечной массы и силы'],
        'level': levels['Новичок'],
        'created_by': adminId,
      },
    );
    appLog.info('   👤 Created Client');

    await _clientPreferenceSeeder.seed([clientId], createdBy: adminId);

    await _userSeeder.assign(
      managerId,
      'manager_trainers',
      'trainer_id',
      trainerId,
    );
    await _userSeeder.assign(
      managerId,
      'manager_instructors',
      'instructor_id',
      instructorId,
    );
    await _userSeeder.assign(
      managerId,
      'manager_clients',
      'client_id',
      clientId,
    );
    await _userSeeder.assign(
      instructorId,
      'instructor_clients',
      'client_id',
      clientId,
    );
    appLog.info('🔗 Created relationships between users');

    appLog.info('💆 Seeding studio services and executors...');
    await _serviceSeeder.seedStudioDirection(
      buildingId: building1Id,
      createdBy: adminId,
    );
    await _serviceSeeder.seedClubAccessServices(createdBy: adminId);
    await _clubCardSeeder.seedCards(clientIds: [clientId], createdBy: adminId);

    appLog.info('📖 Seeding recommendation data...');
    await _recommendationSeeder.seedBodyShapeRecommendations(goals, levels);
    await _recommendationSeeder.seedWhtrRefinements(goals);
    appLog.info('   📖 Created recommendation data.');

    appLog.info('🏋️ Seeding exercise catalogs...');
    // Каталог упражнений ссылается на типы оборудования; создаём их
    // идемпотентно, как и в medium-сценарии.
    await _infrastructureSeeder.seedEquipmentTypes();
    await _exerciseSeeder.seed(adminId: adminId, levels: levels, goals: goals);
  }

  Future<void> runMediumCenter() async {
    await _clearDynamicData();
    await _staticDataSeeder.seed();

    appLog.info('🏢 Seeding infrastructure (buildings, rooms)...');
    final building1Id = await _infrastructureSeeder.createBuilding(
      name: 'Главный корпус',
      address: 'ул. Спортивная, д. 1',
    );
    final building2Id = await _infrastructureSeeder.createBuilding(
      name: 'Водный комплекс',
      address: 'ул. Спортивная, д. 1, стр. 2',
    );

    final rooms = await _seedRooms(building1Id, building2Id);
    appLog.info('🏡 Created ${rooms.length} rooms in 2 buildings.');

    appLog.info('🔩 Seeding equipment...');
    final equipmentTypes = await _infrastructureSeeder.seedEquipmentTypes();

    // Cardio
    for (var i = 1; i <= 5; i++) {
      await _infrastructureSeeder.createEquipmentItem(
        typeId: equipmentTypes['treadmill']!,
        inventoryNumber: 'ТРЕД-00$i',
        roomId: rooms['cardio']!,
      );
    }
    for (var i = 1; i <= 3; i++) {
      await _infrastructureSeeder.createEquipmentItem(
        typeId: equipmentTypes['elliptical']!,
        inventoryNumber: 'ЭЛЛ-00$i',
        roomId: rooms['cardio']!,
      );
    }
    for (var i = 1; i <= 2; i++) {
      await _infrastructureSeeder.createEquipmentItem(
        typeId: equipmentTypes['bike']!,
        inventoryNumber: 'ВЕЛО-00$i',
        roomId: rooms['cardio']!,
      );
    }

    // Спец. оборудование для бронирования.
    for (var i = 1; i <= 6; i++) {
      await _infrastructureSeeder.createEquipmentItem(
        typeId: equipmentTypes['spin_bike']!,
        inventoryNumber: 'САЙКЛ-00$i',
        roomId: rooms['group']!,
      );
    }
    for (var i = 1; i <= 2; i++) {
      await _infrastructureSeeder.createEquipmentItem(
        typeId: equipmentTypes['trampoline']!,
        inventoryNumber: 'БАТУТ-00$i',
        roomId: rooms['group']!,
      );
      await _infrastructureSeeder.createEquipmentItem(
        typeId: equipmentTypes['hammock']!,
        inventoryNumber: 'ГАМАК-00$i',
        roomId: rooms['yoga']!,
      );
      await _infrastructureSeeder.createEquipmentItem(
        typeId: equipmentTypes['reformer']!,
        inventoryNumber: 'РЕФОРМЕР-00$i',
        roomId: rooms['yoga']!,
      );
    }
    await _infrastructureSeeder.createEquipmentItem(
      typeId: equipmentTypes['rower']!,
      inventoryNumber: 'ГРЕБ-001',
      roomId: rooms['cardio']!,
    );

    // Strength Machines
    await _infrastructureSeeder.createEquipmentItem(
      typeId: equipmentTypes['leg_press']!,
      inventoryNumber: 'ЖИМ-НОГ-001',
      roomId: rooms['strength']!,
    );
    await _infrastructureSeeder.createEquipmentItem(
      typeId: equipmentTypes['leg_extension']!,
      inventoryNumber: 'РАЗГ-НОГ-001',
      roomId: rooms['strength']!,
    );
    await _infrastructureSeeder.createEquipmentItem(
      typeId: equipmentTypes['leg_curl']!,
      inventoryNumber: 'СГИБ-НОГ-001',
      roomId: rooms['strength']!,
    );
    await _infrastructureSeeder.createEquipmentItem(
      typeId: equipmentTypes['lat_pulldown']!,
      inventoryNumber: 'В-ТЯГА-001',
      roomId: rooms['strength']!,
    );
    await _infrastructureSeeder.createEquipmentItem(
      typeId: equipmentTypes['seated_row']!,
      inventoryNumber: 'Г-ТЯГА-001',
      roomId: rooms['strength']!,
    );
    await _infrastructureSeeder.createEquipmentItem(
      typeId: equipmentTypes['chest_press']!,
      inventoryNumber: 'ЖИМ-ГР-001',
      roomId: rooms['strength']!,
    );
    await _infrastructureSeeder.createEquipmentItem(
      typeId: equipmentTypes['shoulder_press']!,
      inventoryNumber: 'ЖИМ-ПЛ-001',
      roomId: rooms['strength']!,
    );
    await _infrastructureSeeder.createEquipmentItem(
      typeId: equipmentTypes['crossover']!,
      inventoryNumber: 'КРОСС-001',
      roomId: rooms['strength']!,
    );
    await _infrastructureSeeder.createEquipmentItem(
      typeId: equipmentTypes['smith_machine']!,
      inventoryNumber: 'СМИТ-001',
      roomId: rooms['strength']!,
    );
    await _infrastructureSeeder.createEquipmentItem(
      typeId: equipmentTypes['power_rack']!,
      inventoryNumber: 'РАМА-001',
      roomId: rooms['strength']!,
    );
    await _infrastructureSeeder.createEquipmentItem(
      typeId: equipmentTypes['power_rack']!,
      inventoryNumber: 'РАМА-002',
      roomId: rooms['strength']!,
    );

    // Benches & Barbells
    for (var i = 1; i <= 4; i++) {
      await _infrastructureSeeder.createEquipmentItem(
        typeId: equipmentTypes['adjustable_bench']!,
        inventoryNumber: 'СКАМ-РЕГ-00$i',
        roomId: rooms['strength']!,
      );
    }
    await _infrastructureSeeder.createEquipmentItem(
      typeId: equipmentTypes['flat_bench']!,
      inventoryNumber: 'СКАМ-ГОР-001',
      roomId: rooms['strength']!,
    );
    for (var i = 1; i <= 4; i++) {
      await _infrastructureSeeder.createEquipmentItem(
        typeId: equipmentTypes['barbell']!,
        inventoryNumber: 'ШТАНГА-00$i',
        roomId: rooms['strength']!,
      );
    }

    // Free Weights - Dumbbells & Kettlebells
    for (var i = 4; i <= 30; i += 2) {
      final weight = i.toString().padLeft(2, '0');
      await _infrastructureSeeder.createEquipmentItem(
        typeId: equipmentTypes['dumbbell']!,
        inventoryNumber: 'ГАН-$weight-01',
        roomId: rooms['strength']!,
      );
      await _infrastructureSeeder.createEquipmentItem(
        typeId: equipmentTypes['dumbbell']!,
        inventoryNumber: 'ГАН-$weight-02',
        roomId: rooms['strength']!,
      );
    }
    final kettlebellWeights = [8, 12, 16, 20, 24, 32];
    for (final weight in kettlebellWeights) {
      await _infrastructureSeeder.createEquipmentItem(
        typeId: equipmentTypes['kettlebell']!,
        inventoryNumber: 'ГИРЯ-$weight',
        roomId: rooms['strength']!,
      );
    }

    appLog.info('🔧 Created a full set of equipment items.');

    appLog.info('📦 Seeding zone inventory...');
    await _seedZoneInventory(rooms);
    appLog.info('   📦 Zone inventory seeded.');

    appLog.info('👥 Seeding users and profiles for a medium center...');
    final roles = await getIdsForTable('roles', keyColumn: 'name');
    final levels = await getIdsForTable('levels_training', keyColumn: 'name');
    final goals = await getIdsForTable('goals_training', keyColumn: 'name');
    final groupTypes = await getIdsForTable(
      'training_group_types',
      keyColumn: 'name',
    );

    // 1. Create Staff
    final adminId = await _userSeeder.createUser(
      email: 'admin@fitman.ru',
      firstName: 'Админ',
      lastName: 'Администраторов',
      phone: '+70000000000',
      password: 'admin123',
    );
    await _userSeeder.assignRole(adminId, roles['admin']!);
    await _connection.execute(
      Sql.named('INSERT INTO admin_profiles (user_id) VALUES (@user_id)'),
      parameters: {'user_id': adminId},
    );
    appLog.info('   👤 Created Admin');

    // --- Static test users from login screen ---
    final managerIdStatic = await _userSeeder.createUser(
      email: 'manager@fitman.ru',
      firstName: 'Менеджер',
      lastName: 'Менеджеров',
      phone: '+70000000003',
      password: 'manager123',
    );
    await _userSeeder.assignRole(managerIdStatic, roles['manager']!);
    await _userSeeder.createEmployeeProfile(
      managerIdStatic,
      specialization: 'Управление',
      workExperience: 3,
      createdBy: adminId,
    );
    await _connection.execute(
      Sql.named(
        'INSERT INTO manager_profiles (user_id, created_by) VALUES (@user_id, @created_by)',
      ),
      parameters: {'user_id': managerIdStatic, 'created_by': adminId},
    );
    appLog.info('   👤 Created Manager (static)');

    final trainerIdStatic = await _userSeeder.createUser(
      email: 'trainer@fitman.ru',
      firstName: 'Тренер',
      lastName: 'Тренеров',
      phone: '+70000000002',
      password: 'trainer123',
    );
    await _userSeeder.assignRole(trainerIdStatic, roles['trainer']!);
    await _userSeeder.createEmployeeProfile(
      trainerIdStatic,
      specialization: 'Силовой тренинг',
      workExperience: 5,
      createdBy: adminId,
    );
    await _connection.execute(
      Sql.named(
        'INSERT INTO trainer_profiles (user_id, created_by) VALUES (@user_id, @created_by)',
      ),
      parameters: {'user_id': trainerIdStatic, 'created_by': adminId},
    );
    appLog.info('   👤 Created Trainer (static)');

    final instructorIdStatic = await _userSeeder.createUser(
      email: 'instructor@fitman.ru',
      firstName: 'Инструктор',
      lastName: 'Инструкторова',
      phone: '+70000000001',
      gender: 1,
      password: 'instructor123',
    );
    await _userSeeder.assignRole(instructorIdStatic, roles['instructor']!);
    await _userSeeder.createEmployeeProfile(
      instructorIdStatic,
      specialization: 'Групповые занятия',
      workExperience: 2,
      createdBy: adminId,
    );
    await _connection.execute(
      Sql.named(
        'INSERT INTO instructor_profiles (user_id, created_by) VALUES (@user_id, @created_by)',
      ),
      parameters: {'user_id': instructorIdStatic, 'created_by': adminId},
    );
    appLog.info('   👤 Created Instructor (static)');

    final clientIdStatic = await _userSeeder.createUser(
      email: 'client@fitman.ru',
      firstName: 'Клиент',
      lastName: 'Клиентов',
      phone: '+70000000004',
      gender: 0,
      password: 'client123',
    );
    await _userSeeder.assignRole(clientIdStatic, roles['client']!);
    await _connection.execute(
      Sql.named('''
      INSERT INTO client_profiles (user_id, goal_training_id, level_training_id, created_by)
      VALUES (@user_id, @goal, @level, @created_by)
      '''),
      parameters: {
        'user_id': clientIdStatic,
        'goal': goals['Набор мышечной массы и силы'],
        'level': levels['Новичок'],
        'created_by': adminId,
      },
    );
    appLog.info('   👤 Created Client (static)');
    // --- End of static test users ---

    final managerIds = [
      managerIdStatic,
    ]; // Use the static manager ID for assignments

    final trainerIds = <String>[];
    for (int i = 1; i <= 5; i++) {
      final trainerId = await _userSeeder.createUser(
        email: 'trainer$i@fitman.ru',
        firstName: 'Тренер-$i',
        lastName: 'Наставников',
        phone: '+700000001${10 + i}',
        password: 'trainer123',
      );
      await _userSeeder.assignRole(trainerId, roles['trainer']!);
      await _userSeeder.createEmployeeProfile(
        trainerId,
        specialization: 'Силовой тренинг',
        workExperience: i,
        createdBy: adminId,
      );
      await _connection.execute(
        Sql.named(
          'INSERT INTO trainer_profiles (user_id, created_by) VALUES (@user_id, @created_by)',
        ),
        parameters: {'user_id': trainerId, 'created_by': adminId},
      );
      trainerIds.add(trainerId);
      appLog.info('   👤 Created Trainer $i');
    }

    final instructorIds = <String>[];
    for (int i = 1; i <= 4; i++) {
      final instructorId = await _userSeeder.createUser(
        email: 'instructor$i@fitman.ru',
        firstName: 'Инструктор-$i',
        lastName: 'Проводникова',
        gender: 1,
        phone: '+700000002${10 + i}',
        password: 'instructor123',
      );
      await _userSeeder.assignRole(instructorId, roles['instructor']!);
      await _userSeeder.createEmployeeProfile(
        instructorId,
        specialization: 'Групповые программы',
        workExperience: i,
        createdBy: adminId,
      );
      await _connection.execute(
        Sql.named(
          'INSERT INTO instructor_profiles (user_id, created_by) VALUES (@user_id, @created_by)',
        ),
        parameters: {'user_id': instructorId, 'created_by': adminId},
      );
      instructorIds.add(instructorId);
      appLog.info('   👤 Created Instructor $i');
    }

    // 2. Create Clients
    final clientIds = <String>[];
    appLog.info('   Creating 100 clients...');
    for (int i = 1; i <= 100; i++) {
      final gender = _random.nextInt(2);
      final isMale = gender == 0;
      final clientId = await _userSeeder.createUser(
        email: 'client$i@fitman.ru',
        firstName: _russianNames.firstName(isMale: isMale),
        lastName: _russianNames.lastName(isMale: isMale),
        gender: gender,
        password: 'client123',
        phone: '+7${9000000000 + i}',
      );
      await _userSeeder.assignRole(clientId, roles['client']!);
      await _connection.execute(
        Sql.named('''
        INSERT INTO client_profiles (user_id, goal_training_id, level_training_id, created_by)
        VALUES (@user_id, @goal, @level, @created_by)
      '''),
        parameters: {
          'user_id': clientId,
          'goal': goals.values.elementAt(
            _faker.datatype.number(min: 0, max: goals.length),
          ),
          'level': levels.values.elementAt(
            _faker.datatype.number(min: 0, max: levels.length),
          ),
          'created_by': adminId,
        },
      );
      clientIds.add(clientId);
      if (i % 20 == 0) stdout.write('.');
    }
    appLog.info('');
    appLog.info('   Created 100 clients.');

    await _clientPreferenceSeeder.seed([
      ...clientIds,
      clientIdStatic,
    ], createdBy: adminId);

    appLog.info('💆 Seeding studio services and executors...');
    await _serviceSeeder.seedStudioDirection(
      buildingId: building1Id,
      createdBy: adminId,
    );
    await _serviceSeeder.seedClubAccessServices(createdBy: adminId);
    await _clubCardSeeder.seedCards(
      clientIds: [clientIdStatic, ...clientIds.take(6)],
      createdBy: adminId,
    );

    // 3. Seeding support staff and competencies
    appLog.info('🛠️ Seeding support staff and competencies...');
    final supportStaffId1 = await _userSeeder.createSupportStaff(
      firstName: 'Петр',
      lastName: 'Сергеев',
      phone: '+79991112233',
      email: 'p.sergeev@techservice.com',
      employmentType: 2,
      category: 0,
      canMaintainEquipment: true,
      companyName: 'ООО "ТехСервис"',
      createdBy: adminId,
    );
    await _userSeeder.createCompetency(
      competentId: supportStaffId1,
      executorType: 1,
      name: 'Обслуживание кардио-тренажеров Matrix',
      level: 3,
      verifiedBy: adminId,
      createdBy: adminId,
    );

    final supportStaffId2 = await _userSeeder.createSupportStaff(
      firstName: 'Иван',
      lastName: 'Золотов',
      phone: '+79992223344',
      email: 'i.zolotov@clean.com',
      employmentType: 1,
      category: 1,
      canMaintainEquipment: false,
      createdBy: adminId,
    );
    await _userSeeder.createCompetency(
      competentId: supportStaffId2,
      executorType: 1,
      name: 'Уборка помещений',
      level: 2,
      verifiedBy: adminId,
      createdBy: adminId,
    );

    await _userSeeder.createCompetency(
      competentId: trainerIds[0],
      executorType: 0,
      name: 'Базовое обслуживание силовых тренажеров',
      level: 2,
      verifiedBy: adminId,
      createdBy: adminId,
    );
    await _userSeeder.createCompetency(
      competentId: trainerIds[1],
      executorType: 0,
      name: 'TRX-тренировки',
      level: 3,
      verifiedBy: adminId,
      createdBy: adminId,
    );
    await _userSeeder.createCompetency(
      competentId: instructorIds[0],
      executorType: 0,
      name: 'Проведение занятий по Йоге',
      level: 3,
      verifiedBy: adminId,
      createdBy: adminId,
    );
    appLog.info('   🛠️ Created support staff and competencies.');

    appLog.info('🏋️ Seeding exercise catalogs, sets and plans...');
    final exerciseSeed = await _exerciseSeeder.seed(
      adminId: adminId,
      levels: levels,
      goals: goals,
    );

    // 4. Create Training Groups
    appLog.info('🤸 Seeding training groups...');
    final yogaGroup = await _groupSeeder.createTrainingGroup(
      name: 'Утренняя Йога',
      description:
          'Группа для тех, кто хочет начать день с бодрости и гибкости.',
      trainingGroupTypeId: groupTypes['group']!,
      primaryTrainerId: trainerIds[0],
      primaryInstructorId: instructorIds[0],
      primaryRoomId: rooms['yoga']!,
      responsibleManagerId: managerIds[0],
      maxParticipants: 12,
      createdBy: adminId,
    );
    await _groupSeeder.createGroupSchedule(
      groupId: yogaGroup,
      dayOfWeek: 2,
      startTime: '10:00',
      endTime: '11:00',
    );
    await _groupSeeder.createGroupSchedule(
      groupId: yogaGroup,
      dayOfWeek: 4,
      startTime: '10:00',
      endTime: '11:00',
    );
    appLog.info('   🧘 Created Yoga group');

    final strengthGroup = await _groupSeeder.createTrainingGroup(
      name: 'Силовой Пауэрлифтинг',
      description:
          'Для тех, кто хочет стать сильнее. Работа с большими весами.',
      trainingGroupTypeId: groupTypes['group']!,
      primaryTrainerId: trainerIds[1],
      primaryRoomId: rooms['strength']!,
      responsibleManagerId: managerIds[0],
      createdBy: adminId,
    );
    await _groupSeeder.createGroupSchedule(
      groupId: strengthGroup,
      dayOfWeek: 1,
      startTime: '19:00',
      endTime: '20:30',
    );
    await _groupSeeder.createGroupSchedule(
      groupId: strengthGroup,
      dayOfWeek: 3,
      startTime: '19:00',
      endTime: '20:30',
    );
    await _groupSeeder.createGroupSchedule(
      groupId: strengthGroup,
      dayOfWeek: 5,
      startTime: '19:00',
      endTime: '20:30',
    );
    appLog.info('   🏋️ Created Powerlifting group');

    final crossfitGroup = await _groupSeeder.createTrainingGroup(
      name: 'CrossFit для всех',
      description: 'Интенсивные функциональные тренировки.',
      trainingGroupTypeId: groupTypes['group']!,
      primaryTrainerId: trainerIds[2],
      primaryInstructorId: instructorIds[1],
      primaryRoomId: rooms['group']!,
      responsibleManagerId: managerIds[0],
      maxParticipants: 20,
      createdBy: adminId,
    );
    await _groupSeeder.createGroupSchedule(
      groupId: crossfitGroup,
      dayOfWeek: 2,
      startTime: '18:00',
      endTime: '19:00',
    );
    await _groupSeeder.createGroupSchedule(
      groupId: crossfitGroup,
      dayOfWeek: 4,
      startTime: '18:00',
      endTime: '19:00',
    );
    appLog.info('   🤸 Created CrossFit group');

    final boxingGroup = await _groupSeeder.createTrainingGroup(
      name: 'Бокс для начинающих',
      description: 'Основы бокса, постановка удара и защита.',
      trainingGroupTypeId: groupTypes['group']!,
      primaryTrainerId: trainerIds[3],
      primaryInstructorId: instructorIds[2],
      primaryRoomId: rooms['group']!,
      responsibleManagerId: managerIds[0],
      maxParticipants: 15,
      createdBy: adminId,
    );
    await _groupSeeder.createGroupSchedule(
      groupId: boxingGroup,
      dayOfWeek: 1,
      startTime: '20:00',
      endTime: '21:00',
    );
    await _groupSeeder.createGroupSchedule(
      groupId: boxingGroup,
      dayOfWeek: 5,
      startTime: '20:00',
      endTime: '21:00',
    );
    appLog.info('   🥊 Created Boxing group');

    final pilatesGroup = await _groupSeeder.createTrainingGroup(
      name: 'Пилатес',
      description: 'Укрепление мышечного корсета и улучшение осанки.',
      trainingGroupTypeId: groupTypes['group']!,
      primaryTrainerId: trainerIds[4],
      primaryInstructorId: instructorIds[3],
      primaryRoomId: rooms['yoga']!,
      responsibleManagerId: managerIds[0],
      maxParticipants: 12,
      createdBy: adminId,
    );
    await _groupSeeder.createGroupSchedule(
      groupId: pilatesGroup,
      dayOfWeek: 3,
      startTime: '18:00',
      endTime: '19:00',
    );
    appLog.info('   🧘‍♀️ Created Pilates group');

    // Демо-группа тренера «Тренеров Тренер» — чтобы у тестового
    // аккаунта был слот каждого формата.
    final staticTrainerGroup = await _groupSeeder.createTrainingGroup(
      name: 'Группа Тренерова',
      description: 'Демонстрационная группа тренера Тренерова.',
      trainingGroupTypeId: groupTypes['group']!,
      primaryTrainerId: trainerIdStatic,
      primaryRoomId: rooms['group']!,
      responsibleManagerId: managerIds[0],
      maxParticipants: 12,
      createdBy: adminId,
    );
    await _groupSeeder.createGroupSchedule(
      groupId: staticTrainerGroup,
      dayOfWeek: 2,
      startTime: '20:00',
      endTime: '21:00',
    );
    await _groupSeeder.createGroupSchedule(
      groupId: staticTrainerGroup,
      dayOfWeek: 4,
      startTime: '20:00',
      endTime: '21:00',
    );
    appLog.info('   👤 Created Trainer group');

    // K-pop фитнес: демо-группа в функциональной зоне зала групповых
    // программ. Тренер и менеджер — статические тестовые сотрудники.
    final functionalZoneRows = await _connection.execute(
      Sql.named('''
        SELECT id FROM room_zones
         WHERE room_id = CAST(@roomId AS uuid)
           AND name = 'Функциональная зона'
         LIMIT 1
      '''),
      parameters: {'roomId': rooms['group']},
    );
    final functionalZoneId = functionalZoneRows.isEmpty
        ? null
        : functionalZoneRows.first.first.toString();
    final kpopGroup = await _groupSeeder.createTrainingGroup(
      name: 'K-pop фитнес',
      description: 'Танцевальный фитнес под музыку K-pop.',
      trainingGroupTypeId: groupTypes['group']!,
      primaryTrainerId: trainerIdStatic,
      primaryRoomId: rooms['group']!,
      responsibleManagerId: managerIds[0],
      maxParticipants: 10,
      createdBy: adminId,
    );
    for (final day in const [1, 3, 5]) {
      await _groupSeeder.createGroupSchedule(
        groupId: kpopGroup,
        dayOfWeek: day,
        startTime: '18:00',
        endTime: '19:00',
        roomZoneId: functionalZoneId,
      );
    }
    appLog.info('   🎵 Created K-pop fitness group');

    // 5. Assign members to groups
    appLog.info('   Assigning members to groups...');
    // Распределяем клиентов по группам с учётом вместимости помещений.
    for (var i = 0; i < 12; i++) {
      await _groupSeeder.addMemberToTrainingGroup(
        groupId: yogaGroup,
        userId: clientIds[i],
        addedBy: adminId,
      );
    }
    for (var i = 15; i < 30; i++) {
      await _groupSeeder.addMemberToTrainingGroup(
        groupId: strengthGroup,
        userId: clientIds[i],
        addedBy: adminId,
      );
    }
    for (var i = 30; i < 50; i++) {
      await _groupSeeder.addMemberToTrainingGroup(
        groupId: crossfitGroup,
        userId: clientIds[i],
        addedBy: adminId,
      );
    }
    for (var i = 50; i < 65; i++) {
      await _groupSeeder.addMemberToTrainingGroup(
        groupId: boxingGroup,
        userId: clientIds[i],
        addedBy: adminId,
      );
    }
    for (var i = 65; i < 77; i++) {
      await _groupSeeder.addMemberToTrainingGroup(
        groupId: pilatesGroup,
        userId: clientIds[i],
        addedBy: adminId,
      );
    }

    // K-pop фитнес: 10 участников, включая статического клиента.
    await _groupSeeder.addMemberToTrainingGroup(
      groupId: kpopGroup,
      userId: clientIdStatic,
      addedBy: adminId,
    );
    for (var i = 90; i < 99; i++) {
      await _groupSeeder.addMemberToTrainingGroup(
        groupId: kpopGroup,
        userId: clientIds[i],
        addedBy: adminId,
      );
    }
    await _serviceSeeder.seedTrainingGroupPurchases(
      groupId: kpopGroup,
      clientIds: [
        clientIdStatic,
        for (var i = 90; i < 99; i++) clientIds[i],
      ],
      createdBy: adminId,
    );

    // Мини-группы и индивидуальные занятия — обобщённые слоты,
    // а не training_groups. Участники добавляются к конкретным занятиям.
    final planStrength =
        exerciseSeed.planIds[ExerciseSeeder.planStrengthStartName];
    final planCardio = exerciseSeed.planIds[ExerciseSeeder.planCardioName];
    final planMiniGroup =
        exerciseSeed.planIds[ExerciseSeeder.planMiniGroupName];
    final planIndividualYear =
        exerciseSeed.planIds[ExerciseSeeder.planIndividualYearName];
    await _createTrainingSlot(
      format: 2,
      trainerId: trainerIds[0],
      roomId: rooms['strength']!,
      capacityMin: 2,
      capacityMax: 4,
      planId: planMiniGroup,
      weekdays: const [1, 3],
      startTime: '19:00',
      createdBy: adminId,
    );
    await _createTrainingSlot(
      format: 2,
      trainerId: trainerIds[1],
      roomId: rooms['strength']!,
      capacityMin: 2,
      capacityMax: 4,
      planId: planCardio,
      weekdays: const [2, 4],
      startTime: '18:00',
      createdBy: adminId,
    );
    await _createTrainingSlot(
      format: 1,
      trainerId: trainerIds[2],
      roomId: rooms['strength']!,
      capacityMin: 1,
      capacityMax: 1,
      planId: planIndividualYear,
      weekdays: const [5],
      startTime: '10:00',
      createdBy: adminId,
    );
    await _createTrainingSlot(
      format: 1,
      trainerId: trainerIds[3],
      roomId: rooms['strength']!,
      capacityMin: 1,
      capacityMax: 1,
      planId: planStrength,
      weekdays: const [6],
      startTime: '11:00',
      createdBy: adminId,
    );
    await _createTrainingSlot(
      format: 1,
      trainerId: trainerIdStatic,
      roomId: rooms['strength']!,
      capacityMin: 1,
      capacityMax: 1,
      planId: planIndividualYear,
      weekdays: const [1],
      startTime: '10:00',
      createdBy: adminId,
    );
    await _createTrainingSlot(
      format: 2,
      trainerId: trainerIdStatic,
      roomId: rooms['strength']!,
      capacityMin: 2,
      capacityMax: 4,
      planId: planMiniGroup,
      weekdays: const [3],
      startTime: '12:00',
      createdBy: adminId,
    );
    await _createTrainingSlot(
      format: 1,
      trainerId: trainerIds[0],
      roomId: rooms['cardio']!,
      capacityMin: 1,
      capacityMax: 1,
      planId: planCardio,
      weekdays: const [2, 4],
      startTime: '08:00',
      createdBy: adminId,
    );
    await _createTrainingSlot(
      format: 1,
      trainerId: trainerIdStatic,
      roomId: rooms['yoga']!,
      capacityMin: 1,
      capacityMax: 1,
      planId: planStrength,
      weekdays: const [3, 5],
      startTime: '17:00',
      createdBy: adminId,
    );
    await _createTrainingSlot(
      format: 2,
      trainerId: trainerIds[1],
      roomId: rooms['group']!,
      capacityMin: 2,
      capacityMax: 4,
      planId: planMiniGroup,
      weekdays: const [5],
      startTime: '19:00',
      createdBy: adminId,
    );

    appLog.info('   ✅ Members assigned.');
  }

  Future<void> runLoadTest({int userCount = 100}) async {
    await _clearDynamicData();
    await _staticDataSeeder.seed();
    appLog.info('Generating $userCount users...');
    for (int i = 0; i < userCount; i++) {
      final gender = _random.nextInt(2);
      final isMale = gender == 0;
      await _userSeeder.createUser(
        email: _faker.internet.email(),
        firstName: _russianNames.firstName(isMale: isMale),
        lastName: _russianNames.lastName(isMale: isMale),
        gender: gender,
        password: 'password',
        phone: '+79${i.toString().padLeft(9, '0')}',
      );
      stdout.write('.');
    }
    appLog.info('');
    appLog.info('$userCount users created.');
  }

  Future<void> _clearDynamicData() async {
    appLog.info('🧹 Clearing all data from cascading tables...');

    // audit_log — append-only: guard-триггер блокирует TRUNCATE, который
    // приходит каскадом от users. На время очистки dev-базы отключаем
    // только этот триггер и обязательно включаем обратно.
    final auditLogExists = await _connection.execute(
      "SELECT to_regclass('public.audit_log') IS NOT NULL",
    );
    final hasAuditLog = auditLogExists.first[0] as bool;

    if (hasAuditLog) {
      await _connection.execute(
        'ALTER TABLE audit_log DISABLE TRIGGER audit_log_no_truncate',
      );
    }

    try {
      await _connection.execute(
        'TRUNCATE buildings, equipment_items, support_staff, equipment_bookings, '
        'body_shape_recommendations, whtr_refinements, users CASCADE',
      );
    } finally {
      if (hasAuditLog) {
        await _connection.execute(
          'ALTER TABLE audit_log ENABLE TRIGGER audit_log_no_truncate',
        );
      }
    }
  }

  /// Помещения демо-центра: разная вместимость, метраж и политика
  /// совместного использования. В зале групповых — три зоны.
  Future<Map<String, String>> _seedRooms(
    String building1Id,
    String building2Id,
  ) async {
    final rooms = {
      'reception': await _infrastructureSeeder.createRoom(
        name: 'Ресепшен',
        buildingId: building1Id,
        type: 9,
        floor: 1,
        maxCapacity: 10,
        area: 50,
        isLoadTracked: false,
      ),
      'cardio': await _infrastructureSeeder.createRoom(
        name: 'Кардио-зал',
        buildingId: building1Id,
        type: 1,
        floor: 2,
        maxCapacity: 25,
        area: 180,
        maxParallelLessons: 2,
        maxOccupancyPercent: 80,
        areaPerPerson: 5,
      ),
      'strength': await _infrastructureSeeder.createRoom(
        name: 'Силовой зал',
        buildingId: building1Id,
        type: 2,
        floor: 2,
        maxCapacity: 30,
        area: 260,
        maxParallelLessons: 2,
        maxOccupancyPercent: 80,
        areaPerPerson: 6,
      ),
      'group': await _infrastructureSeeder.createRoom(
        name: 'Зал групповых программ',
        buildingId: building1Id,
        type: 0,
        floor: 3,
        maxCapacity: 40,
        area: 300,
        maxParallelLessons: 3,
        maxOccupancyPercent: 80,
        areaPerPerson: 4,
      ),
      'yoga': await _infrastructureSeeder.createRoom(
        name: 'Студия йоги',
        buildingId: building1Id,
        type: 4,
        floor: 3,
        maxCapacity: 15,
        area: 80,
        maxOccupancyPercent: 80,
        areaPerPerson: 4,
      ),
      'pool': await _infrastructureSeeder.createRoom(
        name: 'Бассейн 25м',
        buildingId: building2Id,
        type: 6,
        floor: 1,
        maxCapacity: 20,
        area: 300,
        maxOccupancyPercent: 80,
        areaPerPerson: 5,
      ),
    };
    await _seedRoomSchedules(rooms);

    await _infrastructureSeeder.createRoomZone(
      roomId: rooms['group']!,
      name: 'Функциональная зона',
      zoneType: 4,
      capacity: 12,
      area: 90,
      noiseLevel: 3,
    );
    await _infrastructureSeeder.createRoomZone(
      roomId: rooms['group']!,
      name: 'Зона растяжки',
      zoneType: 5,
      capacity: 10,
      area: 70,
      noiseLevel: 1,
    );
    await _infrastructureSeeder.createRoomZone(
      roomId: rooms['group']!,
      name: 'Зона единоборств',
      zoneType: 9,
      capacity: 10,
      area: 80,
      noiseLevel: 3,
    );

    return rooms;
  }

  /// Графики помещений с небольшими вариациями по дням недели.
  /// Количественный инвентарь зон: коврики, степы, мячи и т. п.
  Future<void> _seedZoneInventory(Map<String, String> rooms) async {
    final entries = <Map<String, Object?>>[
      // Зал целиком: кардио.
      {
        'room': rooms['cardio'],
        'zone': null,
        'type': 'Беговая дорожка',
        'quantity': 5,
      },
      {
        'room': rooms['cardio'],
        'zone': null,
        'type': 'Эллиптический тренажер',
        'quantity': 3,
      },
      {
        'room': rooms['cardio'],
        'zone': null,
        'type': 'Велотренажер',
        'quantity': 2,
      },
      {
        'room': rooms['cardio'],
        'zone': null,
        'type': 'Гребной тренажер',
        'quantity': 1,
      },
      {'room': rooms['cardio'], 'zone': null, 'type': 'Степпер', 'quantity': 2},
      // Зал целиком: силовой.
      {
        'room': rooms['strength'],
        'zone': null,
        'type': 'Гантели',
        'quantity': 15,
      },
      {
        'room': rooms['strength'],
        'zone': null,
        'type': 'Штанга',
        'quantity': 4,
      },
      {
        'room': rooms['strength'],
        'zone': null,
        'type': 'Скамья регулируемая',
        'quantity': 4,
      },
      {
        'room': rooms['strength'],
        'zone': null,
        'type': 'Скамья для жима',
        'quantity': 2,
      },
      {'room': rooms['strength'], 'zone': null, 'type': 'Гири', 'quantity': 6},
      // Студия йоги без зон.
      {
        'room': rooms['yoga'],
        'zone': null,
        'type': 'Коврик (мат)',
        'quantity': 15,
      },
      {'room': rooms['yoga'], 'zone': null, 'type': 'Фитбол', 'quantity': 8},
      {'room': rooms['yoga'], 'zone': null, 'type': 'МФР-ролл', 'quantity': 10},
      {
        'room': rooms['group'],
        'zone': 'Функциональная зона',
        'type': 'Коврик (мат)',
        'quantity': 20,
        'notes': 'Основной запас для групповых программ',
      },
      {
        'room': rooms['group'],
        'zone': 'Функциональная зона',
        'type': 'Степ для аэробики',
        'quantity': 15,
      },
      {
        'room': rooms['group'],
        'zone': 'Функциональная зона',
        'type': 'Фитбол',
        'quantity': 10,
      },
      {
        'room': rooms['group'],
        'zone': 'Функциональная зона',
        'type': 'Скакалка',
        'quantity': 15,
      },
      {
        'room': rooms['group'],
        'zone': 'Зона растяжки',
        'type': 'Коврик (мат)',
        'quantity': 15,
      },
      {
        'room': rooms['group'],
        'zone': 'Зона растяжки',
        'type': 'МФР-ролл',
        'quantity': 10,
      },
      {
        'room': rooms['group'],
        'zone': 'Зона растяжки',
        'type': 'Фитбол',
        'quantity': 8,
      },
      {
        'room': rooms['group'],
        'zone': 'Зона единоборств',
        'type': 'Скакалка',
        'quantity': 10,
      },
      {
        'room': rooms['group'],
        'zone': 'Зона единоборств',
        'type': 'Коврик (мат)',
        'quantity': 10,
      },
    ];
    for (final entry in entries) {
      final zone = entry['zone'];
      final sql = zone == null
          ? '''
          INSERT INTO room_zone_inventory (
            room_id, equipment_type_id, quantity, notes
          )
          SELECT r.id, t.id, @quantity, @notes
            FROM rooms r
            JOIN equipment_types t ON t.name = @type
           WHERE r.id = CAST(@roomId AS uuid)
          ON CONFLICT (room_id, equipment_type_id)
            WHERE room_id IS NOT NULL DO UPDATE SET
            quantity = EXCLUDED.quantity,
            notes = EXCLUDED.notes,
            updated_at = NOW()
        '''
          : '''
          INSERT INTO room_zone_inventory (
            zone_id, equipment_type_id, quantity, notes
          )
          SELECT z.id, t.id, @quantity, @notes
            FROM room_zones z
            JOIN rooms r ON r.id = z.room_id
            JOIN equipment_types t ON t.name = @type
           WHERE z.room_id = CAST(@roomId AS uuid)
             AND z.name = @zone
          ON CONFLICT (zone_id, equipment_type_id) DO UPDATE SET
            quantity = EXCLUDED.quantity,
            notes = EXCLUDED.notes,
            updated_at = NOW()
        ''';
      final parameters = <String, Object?>{
        'roomId': entry['room'],
        'type': entry['type'],
        'quantity': entry['quantity'],
        'notes': entry['notes'],
      };
      if (zone != null) {
        parameters['zone'] = zone;
      }
      await _connection.execute(Sql.named(sql), parameters: parameters);
    }
  }

  Future<void> _seedRoomSchedules(Map<String, String> rooms) async {
    final configs = <String, Map<String, Object?>>{
      'reception': {
        'week': '08:00-22:00',
        'sat': '09:00-21:00',
        'sun': '09:00-21:00',
      },
      'cardio': {
        'week': '07:00-23:00',
        'sat': '08:00-22:00',
        'sun': '08:00-22:00',
      },
      'strength': {
        'week': '07:00-23:00',
        'sat': '09:00-21:00',
        'sun': '09:00-21:00',
      },
      'group': {
        'week': '09:00-22:00',
        'sat': '10:00-20:00',
        'sun': '10:00-20:00',
      },
      'yoga': {'week': '10:00-21:00', 'sat': '10:00-18:00', 'sun': null},
      'pool': {'week': '07:00-22:00', 'sat': '08:00-21:00', 'sun': null},
    };

    for (final entry in configs.entries) {
      final roomId = rooms[entry.key];
      if (roomId == null) continue;
      for (var day = 1; day <= 7; day++) {
        final raw = day >= 6
            ? entry.value[day == 6 ? 'sat' : 'sun']?.toString()
            : entry.value['week']?.toString();
        final parts = raw?.split('-');
        final isWorkingDay = parts != null && parts.length == 2;
        await _infrastructureSeeder.createRoomSchedule(
          roomId: roomId,
          dayOfWeek: day,
          isWorkingDay: isWorkingDay,
          openTime: isWorkingDay ? parts[0] : null,
          closeTime: isWorkingDay ? parts[1] : null,
        );
      }
    }
    appLog.info('🗓️ Created room schedules with weekday/weekend variations.');
  }

  /// Создаёт обобщённый слот (individual/semi/group) без участников.
  Future<String> _createTrainingSlot({
    required int format,
    required String trainerId,
    String? instructorId,
    required String roomId,
    required int capacityMin,
    required int capacityMax,
    required String createdBy,
    String? groupId,
    String? planId,
    int durationMinutes = 60,
    List<int> weekdays = const [],
    String startTime = '10:00',
  }) async {
    final result = await _connection.execute(
      Sql.named('''
        INSERT INTO training_slots (
          format, trainer_id, instructor_id, venue_type, room_id,
          capacity_min, capacity_max, duration_minutes,
          group_id, plan_id, status, created_by, updated_by
        ) VALUES (
          @format, CAST(@trainerId AS uuid), CAST(@instructorId AS uuid),
          1, CAST(@roomId AS uuid), @capacityMin, @capacityMax,
          @durationMinutes, CAST(@groupId AS uuid), CAST(@planId AS uuid),
          2, CAST(@createdBy AS uuid), CAST(@createdBy AS uuid)
        ) RETURNING id
      '''),
      parameters: {
        'format': format,
        'trainerId': trainerId,
        'instructorId': instructorId,
        'roomId': roomId,
        'capacityMin': capacityMin,
        'capacityMax': capacityMax,
        'durationMinutes': durationMinutes,
        'groupId': groupId,
        'planId': planId,
        'createdBy': createdBy,
      },
    );
    final slotId = result.first.first.toString();
    for (final day in weekdays) {
      await _connection.execute(
        Sql.named('''
          INSERT INTO schedule_slots (
            training_slot_id, day_of_week, start_time, end_time
          ) VALUES (
            CAST(@slotId AS uuid), @day, CAST(@startTime AS time),
            CAST(CAST(@startTime AS time)
                 + (@durationMinutes * interval '1 minute') AS time)
          )
        '''),
        parameters: {
          'slotId': slotId,
          'day': day,
          'startTime': startTime,
          'durationMinutes': durationMinutes,
        },
      );
    }
    return slotId;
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
