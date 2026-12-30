import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'partner_company.model.g.dart';

/// Компания-партнёр и закреплённые за ней клиенты.
@JsonSerializable()
class PartnerCompany extends Equatable {
  final String? id;
  final String name;
  final String? description;
  final String? inn;
  final String? contactName;
  final String? contactPhone;
  final String? contactEmail;
  final String? contractNumber;
  final DateTime? contractStartsOn;
  final DateTime? contractEndsOn;
  final bool isActive;
  final List<String> clientIds;
  final int clientCount;
  final DateTime? archivedAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const PartnerCompany({
    this.id,
    required this.name,
    this.description,
    this.inn,
    this.contactName,
    this.contactPhone,
    this.contactEmail,
    this.contractNumber,
    this.contractStartsOn,
    this.contractEndsOn,
    this.isActive = true,
    this.clientIds = const [],
    this.clientCount = 0,
    this.archivedAt,
    this.createdAt,
    this.updatedAt,
  });

  factory PartnerCompany.fromJson(Map<String, dynamic> json) =>
      _$PartnerCompanyFromJson(json);

  Map<String, dynamic> toJson() => _$PartnerCompanyToJson(this);

  @override
  List<Object?> get props => [
        id,
        name,
        description,
        inn,
        contactName,
        contactPhone,
        contactEmail,
        contractNumber,
        contractStartsOn,
        contractEndsOn,
        isActive,
        clientIds,
        clientCount,
        archivedAt,
        createdAt,
        updatedAt,
      ];
}

/// Статусы корпоративной брони.
abstract final class CorporateBookingStatus {
  static const int active = 1;
  static const int cancelled = 2;
}

/// Статус оплаты корпоративной брони.
abstract final class CorporateBookingPaymentStatus {
  static const int notRequired = 0;
  static const int paid = 1;
  static const int debt = 2;
}

/// Бронь слота под юрлицо: зал/зона и/или тренер на период.
@JsonSerializable()
class CorporateSlotBooking extends Equatable {
  final String? id;
  final String partnerCompanyId;
  final String? partnerCompanyName;
  final String? roomId;
  final String? roomName;
  final String? roomZoneId;
  final String? roomZoneName;
  final String? trainerId;
  final String? trainerName;
  final String? instructorId;
  final String? instructorName;
  final String title;
  final String? purpose;
  final DateTime periodStart;
  final DateTime periodEnd;
  final List<int> weekdays;
  final int startHour;
  final int startMinute;
  final int durationMinutes;
  final int capacity;
  final double pricePerSession;
  final int paymentStatus;
  final int status;
  final String? notes;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const CorporateSlotBooking({
    this.id,
    required this.partnerCompanyId,
    this.partnerCompanyName,
    this.roomId,
    this.roomName,
    this.roomZoneId,
    this.roomZoneName,
    this.trainerId,
    this.trainerName,
    this.instructorId,
    this.instructorName,
    required this.title,
    this.purpose,
    required this.periodStart,
    required this.periodEnd,
    required this.weekdays,
    this.startHour = 9,
    this.startMinute = 0,
    this.durationMinutes = 60,
    this.capacity = 1,
    this.pricePerSession = 0,
    this.paymentStatus = CorporateBookingPaymentStatus.notRequired,
    this.status = CorporateBookingStatus.active,
    this.notes,
    this.createdAt,
    this.updatedAt,
  });

  factory CorporateSlotBooking.fromJson(Map<String, dynamic> json) =>
      _$CorporateSlotBookingFromJson(json);

  Map<String, dynamic> toJson() => _$CorporateSlotBookingToJson(this);

  bool get isActive => status == CorporateBookingStatus.active;

  /// Даты брони по дням недели в пределах периода.
  List<DateTime> occurrences({int limit = 370}) {
    final start = DateTime(periodStart.year, periodStart.month, periodStart.day);
    final end = DateTime(periodEnd.year, periodEnd.month, periodEnd.day);
    final days = weekdays.toSet();
    final result = <DateTime>[];
    var cursor = start;
    while (!cursor.isAfter(end) && result.length < limit) {
      if (days.contains(cursor.weekday)) result.add(cursor);
      cursor = cursor.add(const Duration(days: 1));
    }
    return result;
  }

  @override
  List<Object?> get props => [
        id,
        partnerCompanyId,
        partnerCompanyName,
        roomId,
        roomName,
        roomZoneId,
        roomZoneName,
        trainerId,
        trainerName,
        instructorId,
        instructorName,
        title,
        purpose,
        periodStart,
        periodEnd,
        weekdays,
        startHour,
        startMinute,
        durationMinutes,
        capacity,
        pricePerSession,
        paymentStatus,
        status,
        notes,
        createdAt,
        updatedAt,
      ];
}

/// История рассылки участникам аналитической группы.
@JsonSerializable()
class AnalyticGroupMailing extends Equatable {
  final String id;
  final String groupId;
  final String title;
  final String body;
  final int recipientsCount;
  final String? authorName;
  final DateTime? createdAt;

  const AnalyticGroupMailing({
    required this.id,
    required this.groupId,
    required this.title,
    required this.body,
    this.recipientsCount = 0,
    this.authorName,
    this.createdAt,
  });

  factory AnalyticGroupMailing.fromJson(Map<String, dynamic> json) =>
      _$AnalyticGroupMailingFromJson(json);

  Map<String, dynamic> toJson() => _$AnalyticGroupMailingToJson(this);

  @override
  List<Object?> get props => [
        id,
        groupId,
        title,
        body,
        recipientsCount,
        authorName,
        createdAt,
      ];
}
