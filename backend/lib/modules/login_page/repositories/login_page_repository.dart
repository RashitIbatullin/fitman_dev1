import 'dart:convert';

import 'package:fitman_backend/config/database.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:postgres/postgres.dart';

/// Хранилище настроек страницы входа и выбранных фотографий групп.
///
/// Отдельной таблицы фотографий в проекте нет: галерея группы — JSONB-массив
/// URL в `training_groups.photo_urls`. Слайд хранит `group_id` и `photo_url`,
/// то есть ссылается на уже существующий файл, а не копирует его.
abstract class LoginPageRepository {
  Future<LoginPageSettings> getSettings({Session? session});

  Future<List<LoginPageSlide>> getSlides({
    Session? session,
    bool onlyActive = false,
  });

  Future<List<LoginPageGroupOption>> getGroups({Session? session});

  /// Активная группа с фотографиями, у которой ближайшее занятие по расписанию.
  Future<LoginPageGroupOption?> getNearestScheduledGroup({Session? session});

  /// Фото из галереи активной группы для автоматической карусели.
  Future<LoginPageSlide?> getActiveAutoSlide({
    required String groupId,
    required int index,
    Session? session,
  });

  Future<LoginPageAdminData> getAdminData();

  Future<LoginPageAdminData> replace(
    LoginPageSettings settings,
    List<LoginPageSlide> slides,
  );

  Future<LoginPageSlide?> getActiveSlideById(String id);
}

class LoginPageRepositoryImpl implements LoginPageRepository {
  LoginPageRepositoryImpl(this._db);

  final Database _db;
  static final RegExp _uuidPattern = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-'
    r'[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  @override
  Future<LoginPageSettings> getSettings({Session? session}) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute('''
      SELECT id, is_enabled, carousel_mode, headline, contact_phone,
             contact_address, contact_hours, updated_at
        FROM login_page_settings
       WHERE id = 1
      ''');
    if (result.isEmpty) {
      return const LoginPageSettings();
    }
    final row = result.first.toColumnMap();
    final rawMode = row['carousel_mode'] as String?;
    return LoginPageSettings(
      id: (row['id'] as num).toInt(),
      isEnabled: row['is_enabled'] as bool? ?? true,
      carouselMode: rawMode == 'auto'
          ? LoginPageCarouselMode.auto
          : LoginPageCarouselMode.manual,
      headline: row['headline'] as String? ?? '',
      contactPhone: row['contact_phone'] as String? ?? '',
      contactAddress: row['contact_address'] as String? ?? '',
      contactHours: row['contact_hours'] as String? ?? '',
      updatedAt: row['updated_at'] as DateTime?,
    );
  }

  @override
  Future<List<LoginPageSlide>> getSlides({
    Session? session,
    bool onlyActive = false,
  }) async {
    final conn = session ?? await _db.connection;
    final filters = <String>[];
    if (onlyActive) {
      filters.add('s.is_active');
      filters.add('g.archived_at IS NULL');
      filters.add('COALESCE(g.is_active, TRUE)');
    }
    final where = filters.isEmpty ? '' : 'WHERE ${filters.join(' AND ')}';
    final result = await conn.execute('''
      SELECT s.id, s.group_id, g.name AS group_name,
             COALESCE(g.description, '') AS group_description,
             s.photo_url, s.caption, s.sort_order, s.is_active,
             next_lesson.start_plan_at AS next_lesson_at
        FROM login_page_slides s
        JOIN training_groups g ON g.id = s.group_id
        LEFT JOIN LATERAL (
          SELECT l.start_plan_at
            FROM lessons l
           WHERE l.group_id = s.group_id
             AND l.archived_at IS NULL
             AND COALESCE(l.complete, 0) <> 2
             AND l.cancelled_at IS NULL
             AND l.published_at IS NOT NULL
             AND l.start_plan_at >= NOW()
           ORDER BY l.start_plan_at
           LIMIT 1
        ) next_lesson ON TRUE
       $where
       ORDER BY s.sort_order, s.created_at
      ''');
    return [for (final row in result) _slideFromRow(row.toColumnMap())];
  }

  @override
  Future<List<LoginPageGroupOption>> getGroups({Session? session}) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute('''
      SELECT g.id, g.name, COALESCE(g.description, '') AS description,
             g.photo_urls, next_lesson.start_plan_at AS next_lesson_at
        FROM training_groups g
        LEFT JOIN LATERAL (
          SELECT l.start_plan_at
            FROM lessons l
           WHERE l.group_id = g.id
             AND l.archived_at IS NULL
             AND COALESCE(l.complete, 0) <> 2
             AND l.cancelled_at IS NULL
             AND l.published_at IS NOT NULL
             AND l.start_plan_at >= NOW()
           ORDER BY l.start_plan_at
           LIMIT 1
        ) next_lesson ON TRUE
       WHERE g.archived_at IS NULL
         AND COALESCE(g.is_active, TRUE)
       ORDER BY
         (COALESCE(jsonb_array_length(g.photo_urls), 0) > 0) DESC,
         g.name
      ''');
    return [for (final row in result) _groupFromRow(row.toColumnMap())];
  }

  @override
  Future<LoginPageGroupOption?> getNearestScheduledGroup({
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute('''
      SELECT g.id, g.name, COALESCE(g.description, '') AS description,
             g.photo_urls, next_lesson.start_plan_at AS next_lesson_at
        FROM training_groups g
        JOIN LATERAL (
          SELECT l.start_plan_at
            FROM lessons l
           WHERE l.group_id = g.id
             AND l.archived_at IS NULL
             AND COALESCE(l.complete, 0) <> 2
             AND l.cancelled_at IS NULL
             AND l.published_at IS NOT NULL
             AND l.start_plan_at >= NOW()
           ORDER BY l.start_plan_at
           LIMIT 1
        ) next_lesson ON TRUE
       WHERE g.archived_at IS NULL
         AND COALESCE(g.is_active, TRUE)
         AND COALESCE(jsonb_array_length(g.photo_urls), 0) > 0
       ORDER BY next_lesson.start_plan_at, g.name
       LIMIT 1
      ''');
    if (result.isEmpty) return null;
    return _groupFromRow(result.first.toColumnMap());
  }

  @override
  Future<LoginPageSlide?> getActiveAutoSlide({
    required String groupId,
    required int index,
    Session? session,
  }) async {
    if (!_uuidPattern.hasMatch(groupId) || index < 0) return null;
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        SELECT g.id, g.name, COALESCE(g.description, '') AS description,
               g.photo_urls, next_lesson.start_plan_at AS next_lesson_at
          FROM training_groups g
          LEFT JOIN LATERAL (
            SELECT l.start_plan_at
              FROM lessons l
             WHERE l.group_id = g.id
               AND l.archived_at IS NULL
               AND COALESCE(l.complete, 0) <> 2
               AND l.cancelled_at IS NULL
               AND l.published_at IS NOT NULL
               AND l.start_plan_at >= NOW()
             ORDER BY l.start_plan_at
             LIMIT 1
          ) next_lesson ON TRUE
         WHERE g.id = CAST(@groupId AS uuid)
           AND g.archived_at IS NULL
           AND COALESCE(g.is_active, TRUE)
         LIMIT 1
      '''),
      parameters: {'groupId': groupId},
    );
    if (result.isEmpty) return null;
    final row = result.first.toColumnMap();
    final photos = _photoUrls(row['photo_urls']);
    if (index >= photos.length) return null;
    return LoginPageSlide(
      id: 'auto:$groupId:$index',
      groupId: groupId,
      groupName: row['name'] as String? ?? '',
      groupDescription: row['description'] as String? ?? '',
      photoUrl: photos[index],
      sortOrder: index,
      nextLessonAt: row['next_lesson_at'] as DateTime?,
    );
  }

  @override
  Future<LoginPageAdminData> getAdminData() async {
    final conn = await _db.connection;
    return LoginPageAdminData(
      settings: await getSettings(session: conn),
      slides: await getSlides(session: conn),
      groups: await getGroups(session: conn),
    );
  }

  @override
  Future<LoginPageAdminData> replace(
    LoginPageSettings settings,
    List<LoginPageSlide> slides,
  ) {
    return _db.runTx((session) async {
      await session.execute(
        Sql.named('''
          INSERT INTO login_page_settings
            (id, is_enabled, carousel_mode, headline, contact_phone,
             contact_address, contact_hours, updated_at)
          VALUES (1, @enabled, @mode, @headline, @phone, @address, @hours,
            NOW())
          ON CONFLICT (id) DO UPDATE SET
            is_enabled = EXCLUDED.is_enabled,
            carousel_mode = EXCLUDED.carousel_mode,
            headline = EXCLUDED.headline,
            contact_phone = EXCLUDED.contact_phone,
            contact_address = EXCLUDED.contact_address,
            contact_hours = EXCLUDED.contact_hours,
            updated_at = NOW()
        '''),
        parameters: {
          'enabled': settings.isEnabled,
          'mode': settings.carouselMode.name,
          'headline': settings.headline,
          'phone': settings.contactPhone,
          'address': settings.contactAddress,
          'hours': settings.contactHours,
        },
      );

      await session.execute('DELETE FROM login_page_slides');
      for (var index = 0; index < slides.length; index++) {
        final slide = slides[index];
        await session.execute(
          Sql.named('''
            INSERT INTO login_page_slides
              (group_id, photo_url, caption, sort_order, is_active)
            VALUES (
              CAST(@groupId AS uuid), @photoUrl, @caption,
              @sortOrder, @isActive
            )
          '''),
          parameters: {
            'groupId': slide.groupId,
            'photoUrl': slide.photoUrl,
            'caption': slide.caption,
            'sortOrder': index,
            'isActive': slide.isActive,
          },
        );
      }

      return LoginPageAdminData(
        settings: await getSettings(session: session),
        slides: await getSlides(session: session),
        groups: await getGroups(session: session),
      );
    });
  }

  @override
  Future<LoginPageSlide?> getActiveSlideById(String id) async {
    if (!_uuidPattern.hasMatch(id)) return null;
    final conn = await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        SELECT s.id, s.group_id, g.name AS group_name,
               COALESCE(g.description, '') AS group_description,
               s.photo_url, s.caption, s.sort_order, s.is_active,
               next_lesson.start_plan_at AS next_lesson_at
          FROM login_page_slides s
          JOIN training_groups g ON g.id = s.group_id
          LEFT JOIN LATERAL (
            SELECT l.start_plan_at
              FROM lessons l
             WHERE l.group_id = s.group_id
               AND l.archived_at IS NULL
               AND COALESCE(l.complete, 0) <> 2
               AND l.cancelled_at IS NULL
               AND l.published_at IS NOT NULL
               AND l.start_plan_at >= NOW()
             ORDER BY l.start_plan_at
             LIMIT 1
          ) next_lesson ON TRUE
         WHERE s.id = CAST(@id AS uuid)
           AND s.is_active
           AND s.photo_url LIKE '/uploads/group_photos/%'
           AND g.archived_at IS NULL
           AND COALESCE(g.is_active, TRUE)
         LIMIT 1
      '''),
      parameters: {'id': id},
    );
    if (result.isEmpty) return null;
    return _slideFromRow(result.first.toColumnMap());
  }

  LoginPageSlide _slideFromRow(Map<String, dynamic> row) {
    return LoginPageSlide(
      id: row['id'].toString(),
      groupId: row['group_id'].toString(),
      groupName: row['group_name'] as String? ?? '',
      groupDescription: row['group_description'] as String? ?? '',
      photoUrl: row['photo_url'] as String,
      caption: row['caption'] as String? ?? '',
      sortOrder: (row['sort_order'] as num?)?.toInt() ?? 0,
      isActive: row['is_active'] as bool? ?? true,
      nextLessonAt: row['next_lesson_at'] as DateTime?,
    );
  }

  LoginPageGroupOption _groupFromRow(Map<String, dynamic> row) {
    return LoginPageGroupOption(
      id: row['id'].toString(),
      name: row['name'] as String? ?? '',
      description: row['description'] as String? ?? '',
      photoUrls: _photoUrls(row['photo_urls']),
      nextLessonAt: row['next_lesson_at'] as DateTime?,
    );
  }

  List<String> _photoUrls(Object? raw) {
    if (raw is List) {
      return [for (final item in raw) item.toString()];
    }
    if (raw is String && raw.isNotEmpty) {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return [for (final item in decoded) item.toString()];
      }
    }
    return const [];
  }
}
