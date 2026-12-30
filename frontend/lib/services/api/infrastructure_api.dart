import 'package:http/http.dart' as http;
import 'package:fitman_common/fitman_common.dart';
import 'base_api.dart';

/// Service class for infrastructure-related APIs (Rooms, Buildings, Equipment).
class InfrastructureApiService extends BaseApiService {
  InfrastructureApiService({super.client});

  // --- Room Methods ---

  Future<List<Room>> getAllRooms({
    String? buildingId,
    int? roomType,
    bool? isActive,
    bool? isArchived,
  }) async {
    final queryParams = <String, String>{};
    if (buildingId != null) queryParams['buildingId'] = buildingId;
    if (roomType != null) queryParams['roomType'] = roomType.toString();
    if (isActive != null) queryParams['isActive'] = isActive.toString();
    if (isArchived != null) queryParams['isArchived'] = isArchived.toString();

    final data = await get(
      '/api/rooms',
      queryParams: queryParams.isNotEmpty ? queryParams : null,
    );
    return (data as List).map((json) => Room.fromJson(json)).toList();
  }

  Future<Room> getRoomById(String id) async {
    final data = await get('/api/rooms/$id');
    return Room.fromJson(data);
  }

  Future<Room> createRoom(Room room) async {
    final data = await post('/api/rooms', body: room.toJson());
    return Room.fromJson(data);
  }

  Future<Room> updateRoom(String id, Room room) async {
    final data = await put('/api/rooms/$id', body: room.toJson());
    return Room.fromJson(data);
  }

  Future<void> deleteRoom(String id) async {
    await delete('/api/rooms/$id');
  }

  Future<Map<String, dynamic>> getRoomTimeline(
    String roomId,
    DateTime date,
  ) async {
    return await get(
      '/api/rooms/$roomId/timeline',
      queryParams: {'date': date.toIso8601String().substring(0, 10)},
    );
  }

  Future<Map<String, dynamic>> getCenterTimeline(
    DateTime from,
    int days,
  ) async {
    return await get(
      '/api/rooms/timeline/center',
      queryParams: {
        'from': from.toIso8601String().substring(0, 10),
        'days': days.toString(),
      },
    );
  }

  // --- Room Zones ---

  Future<List<RoomZone>> getRoomZones(
    String roomId, {
    bool includeArchived = false,
  }) async {
    final data = await get(
      '/api/rooms/$roomId/zones',
      queryParams: includeArchived ? {'includeArchived': 'true'} : null,
    );
    return (data as List).map((json) => RoomZone.fromJson(json)).toList();
  }

  Future<RoomZone> createRoomZone(String roomId, RoomZone zone) async {
    final data = await post('/api/rooms/$roomId/zones', body: zone.toJson());
    return RoomZone.fromJson(data);
  }

  Future<RoomZone> updateRoomZone(
    String roomId,
    String zoneId,
    RoomZone zone,
  ) async {
    final data = await put(
      '/api/rooms/$roomId/zones/$zoneId',
      body: zone.toJson(),
    );
    return RoomZone.fromJson(data);
  }

  Future<void> archiveRoomZone(String roomId, String zoneId) async {
    await delete('/api/rooms/$roomId/zones/$zoneId');
  }

  Future<List<RoomZoneInventory>> getRoomZoneInventory(
    String roomId,
    String zoneId,
  ) async {
    final data = await get('/api/rooms/$roomId/zones/$zoneId/inventory');
    return (data as List)
        .map((json) => RoomZoneInventory.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  Future<RoomZoneInventory> saveRoomZoneInventory(
    String roomId,
    String zoneId, {
    required String equipmentTypeId,
    required int quantity,
    String? notes,
  }) async {
    final data = await post(
      '/api/rooms/$roomId/zones/$zoneId/inventory',
      body: {
        'equipment_type_id': equipmentTypeId,
        'quantity': quantity,
        if (notes != null && notes.isNotEmpty) 'notes': notes,
      },
    );
    return RoomZoneInventory.fromJson(data);
  }

  Future<void> deleteRoomZoneInventory(
    String roomId,
    String zoneId,
    String inventoryId,
  ) async {
    await delete('/api/rooms/$roomId/zones/$zoneId/inventory/$inventoryId');
  }

  Future<List<RoomZoneInventoryCheck>> getRoomZoneInventoryChecks(
    String roomId,
    String zoneId,
  ) async {
    final data = await get('/api/rooms/$roomId/zones/$zoneId/inventory/checks');
    return (data as List)
        .map(
          (json) => RoomZoneInventoryCheck.fromJson(
            (json as Map).cast<String, dynamic>(),
          ),
        )
        .toList();
  }

  Future<RoomZoneInventoryCheck> checkRoomZoneInventory(
    String roomId,
    String zoneId, {
    required List<RoomZoneInventoryCheckItem> items,
    String? notes,
  }) async {
    final data = await post(
      '/api/rooms/$roomId/zones/$zoneId/inventory/checks',
      body: {
        'items': [
          for (final item in items)
            {
              'equipment_type_id': item.equipmentTypeId,
              'actual_quantity': item.actualQuantity,
              if (item.notes != null) 'notes': item.notes,
            },
        ],
        if (notes != null && notes.isNotEmpty) 'notes': notes,
      },
    );
    return RoomZoneInventoryCheck.fromJson(data);
  }

  Future<List<RoomZoneInventory>> getRoomInventory(String roomId) async {
    final data = await get('/api/rooms/$roomId/inventory');
    return (data as List)
        .map((json) => RoomZoneInventory.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  Future<RoomZoneInventory> saveRoomInventory(
    String roomId, {
    required String equipmentTypeId,
    required int quantity,
    String? notes,
  }) async {
    final data = await post(
      '/api/rooms/$roomId/inventory',
      body: {
        'equipment_type_id': equipmentTypeId,
        'quantity': quantity,
        if (notes != null && notes.isNotEmpty) 'notes': notes,
      },
    );
    return RoomZoneInventory.fromJson(data);
  }

  Future<void> deleteRoomInventory(String roomId, String inventoryId) async {
    await delete('/api/rooms/$roomId/inventory/$inventoryId');
  }

  Future<List<RoomZoneInventoryCheck>> getRoomInventoryChecks(
    String roomId,
  ) async {
    final data = await get('/api/rooms/$roomId/inventory/checks');
    return (data as List)
        .map(
          (json) => RoomZoneInventoryCheck.fromJson(
            (json as Map).cast<String, dynamic>(),
          ),
        )
        .toList();
  }

  Future<RoomZoneInventoryCheck> checkRoomInventory(
    String roomId, {
    required List<RoomZoneInventoryCheckItem> items,
    String? notes,
  }) async {
    final data = await post(
      '/api/rooms/$roomId/inventory/checks',
      body: {
        'items': [
          for (final item in items)
            {
              'equipment_type_id': item.equipmentTypeId,
              'actual_quantity': item.actualQuantity,
              if (item.notes != null) 'notes': item.notes,
            },
        ],
        if (notes != null && notes.isNotEmpty) 'notes': notes,
      },
    );
    return RoomZoneInventoryCheck.fromJson(data);
  }

  // --- Building Methods ---

  Future<List<Building>> getAllBuildings({bool? isArchived}) async {
    final queryParams = <String, String>{};
    if (isArchived != null) queryParams['isArchived'] = isArchived.toString();

    final data = await get(
      '/api/buildings',
      queryParams: queryParams.isNotEmpty ? queryParams : null,
    );
    return (data as List).map((json) => Building.fromJson(json)).toList();
  }

  Future<Building> getBuildingById(String id) async {
    final data = await get('/api/buildings/$id');
    return Building.fromJson(data);
  }

  Future<Building> createBuilding(Building building) async {
    final data = await post('/api/buildings', body: building.toJson());
    return Building.fromJson(data);
  }

  Future<Building> updateBuilding(String id, Building building) async {
    final data = await put('/api/buildings/$id', body: building.toJson());
    return Building.fromJson(data);
  }

  Future<void> deleteBuilding(String id) async {
    await delete('/api/buildings/$id');
  }

  // --- Equipment Item Methods ---

  Future<List<EquipmentItem>> getAllEquipmentItems({
    String? roomId,
    bool? isArchived,
  }) async {
    final queryParams = <String, String>{};
    if (roomId != null) queryParams['roomId'] = roomId;
    if (isArchived != null) {
      queryParams['includeArchived'] = isArchived.toString();
    }

    final data = await get(
      '/api/equipment/items',
      queryParams: queryParams.isNotEmpty ? queryParams : null,
    );
    return (data as List).map((json) => EquipmentItem.fromJson(json)).toList();
  }

  Future<EquipmentItem> getEquipmentItemById(String id) async {
    final data = await get('/api/equipment/items/$id');
    return EquipmentItem.fromJson(data);
  }

  Future<void> archiveEquipmentItem(String id, String reason) async {
    await put('/api/equipment/items/$id/archive', body: {'reason': reason});
  }

  Future<void> unarchiveEquipmentItem(String id) async {
    await put('/api/equipment/items/$id/unarchive', body: {});
  }

  Future<EquipmentItem> createEquipmentItem(EquipmentItem equipmentItem) async {
    final data = await post(
      '/api/equipment/items',
      body: equipmentItem.toJson(),
    );
    return EquipmentItem.fromJson(data);
  }

  Future<EquipmentItem> updateEquipmentItem(
    String id,
    EquipmentItem equipmentItem,
  ) async {
    final data = await put(
      '/api/equipment/items/$id',
      body: equipmentItem.toJson(),
    );
    return EquipmentItem.fromJson(data);
  }

  // --- Equipment bookings ---

  Future<List<EquipmentBooking>> getEquipmentBookings({
    String? equipmentItemId,
  }) async {
    final data = await get(
      '/api/bookings/equipment',
      queryParams: equipmentItemId == null
          ? null
          : {'equipment_item_id': equipmentItemId},
    );
    return (data as List)
        .map((json) => EquipmentBooking.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  Future<EquipmentBookingAvailability> checkEquipmentBookingAvailability({
    required String equipmentItemId,
    required DateTime startTime,
    required DateTime endTime,
    String? excludeBookingId,
  }) async {
    final data = await get(
      '/api/bookings/equipment/availability',
      queryParams: {
        'equipment_item_id': equipmentItemId,
        'start': startTime.toUtc().toIso8601String(),
        'end': endTime.toUtc().toIso8601String(),
        'exclude_booking_id': ?excludeBookingId,
      },
    );
    return EquipmentBookingAvailability.fromJson(data as Map<String, dynamic>);
  }

  Future<EquipmentBooking> createEquipmentBooking(
    EquipmentBooking booking, {
    bool allowQueue = false,
  }) async {
    final data = await post(
      '/api/bookings/equipment',
      body: {...booking.toJson(), 'allow_queue': allowQueue},
    );
    return EquipmentBooking.fromJson(data as Map<String, dynamic>);
  }

  Future<EquipmentBooking> updateEquipmentBooking(
    EquipmentBooking booking, {
    bool allowQueue = false,
  }) async {
    final data = await put(
      '/api/bookings/equipment/${booking.id}',
      body: {...booking.toJson(), 'allow_queue': allowQueue},
    );
    return EquipmentBooking.fromJson(data as Map<String, dynamic>);
  }

  Future<EquipmentBooking> cancelEquipmentBooking(String id) async {
    final data = await post(
      '/api/bookings/equipment/$id/cancel',
      body: const {},
    );
    return EquipmentBooking.fromJson(data as Map<String, dynamic>);
  }

  Future<EquipmentBooking> completeEquipmentBooking(String id) async {
    final data = await post(
      '/api/bookings/equipment/$id/complete',
      body: const {},
    );
    return EquipmentBooking.fromJson(data as Map<String, dynamic>);
  }

  // --- Equipment Type Methods ---

  Future<List<EquipmentType>> getAllEquipmentTypes({
    EquipmentCategory? category,
    bool? isArchived,
  }) async {
    final queryParams = <String, String>{};
    if (category != null) queryParams['category'] = category.index.toString();
    if (isArchived != null) {
      queryParams['includeArchived'] = isArchived.toString();
    }

    final data = await get(
      '/api/equipment/types',
      queryParams: queryParams.isNotEmpty ? queryParams : null,
    );
    return (data as List).map((json) => EquipmentType.fromJson(json)).toList();
  }

  Future<EquipmentType> getEquipmentTypeById(String id) async {
    final data = await get('/api/equipment/types/$id');
    return EquipmentType.fromJson(data);
  }

  Future<EquipmentType> createEquipmentType(EquipmentType equipmentType) async {
    final data = await post(
      '/api/equipment/types',
      body: equipmentType.toJson(),
    );
    return EquipmentType.fromJson(data);
  }

  Future<EquipmentType> updateEquipmentType(
    String id,
    EquipmentType equipmentType,
  ) async {
    final data = await put(
      '/api/equipment/types/$id',
      body: equipmentType.toJson(),
    );
    return EquipmentType.fromJson(data);
  }

  Future<void> deleteEquipmentType(String id) async {
    await delete('/api/equipment/types/$id');
  }

  Future<void> archiveEquipmentType(String id, String reason) async {
    await put('/api/equipment/types/$id/archive', body: {'reason': reason});
  }

  Future<void> unarchiveEquipmentType(String id) async {
    await put('/api/equipment/types/$id/unarchive', body: {});
  }

  Future<String> uploadRoomPhoto({
    required String roomId,
    required List<int> photoBytes,
    required String fileName,
  }) async {
    final file = http.MultipartFile.fromBytes(
      'photo',
      photoBytes,
      filename: fileName,
    );
    final response = await multipartPost(
      '/api/rooms/$roomId/photos',
      fields: {},
      file: file,
    );
    return response['url'] as String;
  }

  // ADDED METHOD
  Future<void> removeRoomPhoto({
    required String roomId,
    required String photoUrl,
  }) async {
    await delete('/api/rooms/$roomId/photos', body: {'photoUrl': photoUrl});
  }

  Future<String> uploadEquipmentPhoto({
    required String equipmentId,
    required List<int> photoBytes,
    required String fileName,
  }) async {
    print('ApiService: Calling uploadEquipmentPhoto for $equipmentId');
    final file = http.MultipartFile.fromBytes(
      'photo',
      photoBytes,
      filename: fileName,
    );
    final response = await multipartPost(
      '/api/equipment/items/$equipmentId/photos',
      fields: {},
      file: file,
    );
    return response['url'] as String;
  }

  Future<void> removeEquipmentPhoto({
    required String equipmentId,
    required String photoUrl,
  }) async {
    await delete(
      '/api/equipment/items/$equipmentId/photos',
      body: {'photoUrl': photoUrl},
    );
  }
}
