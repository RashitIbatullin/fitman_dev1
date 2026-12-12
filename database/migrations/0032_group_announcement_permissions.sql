-- Объявления групп — отдельная сущность прав.
--
-- Тренер и инструктор группы не редактируют саму группу, но могут
-- публиковать и скрывать её объявления. Права на конкретную группу
-- проверяет GroupAnnouncementService: администратор, ответственный
-- менеджер, тренер и инструктор этой группы.

INSERT INTO role_permissions (role_name, permission, allowed)
SELECT role_name, permission, TRUE
  FROM (VALUES
    ('admin', 'group_announcements.view'),
    ('admin', 'group_announcements.create'),
    ('admin', 'group_announcements.edit'),
    ('admin', 'group_announcements.archive'),
    ('manager', 'group_announcements.view'),
    ('manager', 'group_announcements.create'),
    ('manager', 'group_announcements.edit'),
    ('trainer', 'group_announcements.view'),
    ('trainer', 'group_announcements.create'),
    ('trainer', 'group_announcements.edit'),
    ('instructor', 'group_announcements.view'),
    ('instructor', 'group_announcements.create'),
    ('instructor', 'group_announcements.edit')
  ) AS seeded(role_name, permission)
ON CONFLICT (role_name, permission) DO NOTHING;
