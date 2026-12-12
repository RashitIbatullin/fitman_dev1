import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/audit/audit_service.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/groups/repositories/group_repository.dart';
import 'package:fitman_backend/modules/notifications/services/notification_service.dart';
import 'package:fitman_common/fitman_common.dart';

/// Объявления тренировочной группы.
///
/// Публикуют администратор, менеджер группы, а также тренер и инструктор
/// этой группы. Скрыть объявление может автор, тренер/инструктор группы,
/// менеджер или администратор.
class GroupAnnouncementService {
  GroupAnnouncementService(
    this._repository,
    this._database, {
    AuditService auditService = const AuditService(),
    NotificationService? notifications,
  }) : _auditService = auditService,
       _notifications = notifications;

  final GroupRepository _repository;
  final Database _database;
  final AuditService _auditService;
  final NotificationService? _notifications;

  Future<List<GroupAnnouncement>> list(
    String groupId, {
    bool includeArchived = false,
  }) async {
    final rows = await _repository.getGroupAnnouncements(
      groupId,
      includeArchived: includeArchived,
    );
    return [for (final row in rows) GroupAnnouncement.fromJson(row)];
  }

  Future<GroupAnnouncement> create(
    String groupId, {
    required User user,
    required String body,
    String? title,
    bool isPinned = false,
    required AuditContext audit,
  }) async {
    final text = body.trim();
    if (text.isEmpty) {
      throw const ValidationException('Текст объявления не может быть пустым');
    }
    final normalizedTitle = title?.trim();
    if (normalizedTitle != null && normalizedTitle.length > 255) {
      throw const ValidationException('Заголовок не длиннее 255 символов');
    }
    final group = await _repository.getGroupScheduleContext(groupId);
    if (group == null) {
      throw const NotFoundException('Группа не найдена');
    }
    _ensureCanPublish(user, group);

    return _database.runTx((session) async {
      final id = await _repository.insertGroupAnnouncement(
        groupId: groupId,
        authorId: user.id,
        title: normalizedTitle == null || normalizedTitle.isEmpty
            ? null
            : normalizedTitle,
        body: text,
        isPinned: isPinned,
        session: session,
      );
      final row = await _repository.getGroupAnnouncement(id, session: session);
      final announcement = GroupAnnouncement.fromJson(row!);
      await _auditService.record(
        session: session,
        tableName: 'group_announcements',
        rowPk: id,
        action: 'INSERT',
        context: audit,
        newValues: announcement.toJson(),
      );

      final memberIds = await _repository.groupMemberIds(
        groupId,
        session: session,
      );
      await _notifications?.notifyUsers(
        session,
        userIds: {
          ...memberIds,
          if (group['primary_trainer_id'] != null)
            group['primary_trainer_id'].toString(),
          if (group['primary_instructor_id'] != null)
            group['primary_instructor_id'].toString(),
          if (group['responsible_manager_id'] != null)
            group['responsible_manager_id'].toString(),
        },
        type: NotificationType.groupAnnouncement,
        title: 'Объявление группы «${group['name']}»',
        body: [
          if (announcement.title != null) announcement.title!,
          announcement.body,
        ].join('\n'),
        excludeUserId: user.id,
        groupId: groupId,
      );
      return announcement;
    });
  }

  /// Скрывает (архивирует) объявление.
  Future<GroupAnnouncement> hide(
    String announcementId, {
    String? groupId,
    required User user,
    required AuditContext audit,
  }) async {
    final old = await _repository.getGroupAnnouncement(announcementId);
    if (old == null) {
      throw const NotFoundException('Объявление не найдено');
    }
    if (groupId != null && old['group_id'].toString() != groupId) {
      throw const NotFoundException('Объявление не найдено в этой группе');
    }
    if (old['archived_at'] != null) {
      throw const ConflictException('Объявление уже скрыто');
    }
    final targetGroupId = old['group_id'].toString();
    final group = await _repository.getGroupScheduleContext(targetGroupId);
    if (group == null) {
      throw const NotFoundException('Группа не найдена');
    }
    _ensureCanPublish(user, group);

    return _database.runTx((session) async {
      await _repository.archiveGroupAnnouncement(
        id: announcementId,
        userId: user.id,
        session: session,
      );
      final row = await _repository.getGroupAnnouncement(
        announcementId,
        session: session,
      );
      final announcement = GroupAnnouncement.fromJson(row!);
      await _auditService.record(
        session: session,
        tableName: 'group_announcements',
        rowPk: announcementId,
        action: 'UPDATE',
        context: audit,
        oldValues: GroupAnnouncement.fromJson(old).toJson(),
        newValues: announcement.toJson(),
        reason: 'Объявление скрыто',
      );
      return announcement;
    });
  }

  /// Отмечает уведомления об объявлениях группы прочитанными.
  ///
  /// Вызывается, когда сотрудник открыл вкладку «Объявления».
  Future<int> markRead(String groupId, {required User user}) async {
    final notifications = _notifications;
    if (notifications == null) return 0;
    return notifications.markGroupAnnouncementsRead(user.id, groupId);
  }

  void _ensureCanPublish(User user, Map<String, dynamic> group) {
    final roles = user.roles.map((role) => role.name).toSet();
    if (roles.contains('admin')) return;
    if (roles.contains('manager') &&
        group['responsible_manager_id']?.toString() == user.id) {
      return;
    }
    // Тренер и инструктор группы не редактируют группу, но объявления
    // публиковать могут.
    final trainerId = group['primary_trainer_id']?.toString();
    final instructorId = group['primary_instructor_id']?.toString();
    if (user.id == trainerId || user.id == instructorId) return;
    throw const ForbiddenException(
      'Публиковать объявления может администратор, ответственный менеджер, '
      'тренер или инструктор группы',
    );
  }
}
