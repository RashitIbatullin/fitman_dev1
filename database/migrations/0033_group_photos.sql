-- Фотографии тренировочной группы.
--
-- Как и у помещений, фото хранятся массивом публичных URL в JSONB.
-- Загружать и удалять фото могут администратор, ответственный менеджер,
-- тренер и инструктор группы — для этого отдельная сущность прав
-- `group_photos`, потому что саму группу тренер не редактирует.

ALTER TABLE training_groups
  ADD COLUMN IF NOT EXISTS photo_urls JSONB NOT NULL DEFAULT '[]'::jsonb;

COMMENT ON COLUMN training_groups.photo_urls IS
  'Публичные URL фотографий группы: /uploads/group_photos/...';

INSERT INTO role_permissions (role_name, permission, allowed)
SELECT role_name, permission, TRUE
  FROM (VALUES
    ('admin', 'group_photos.view'),
    ('admin', 'group_photos.create'),
    ('admin', 'group_photos.edit'),
    ('admin', 'group_photos.archive'),
    ('manager', 'group_photos.view'),
    ('manager', 'group_photos.create'),
    ('manager', 'group_photos.edit'),
    ('trainer', 'group_photos.view'),
    ('trainer', 'group_photos.create'),
    ('trainer', 'group_photos.edit'),
    ('instructor', 'group_photos.view'),
    ('instructor', 'group_photos.create'),
    ('instructor', 'group_photos.edit')
  ) AS seeded(role_name, permission)
ON CONFLICT (role_name, permission) DO NOTHING;
