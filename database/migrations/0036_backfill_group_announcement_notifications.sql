-- Досоздаём уведомления об объявлениях групп, которые были опубликованы
-- до появления рассылки (или до добавления менеджера/участников в
-- получатели). Без этого объявление видно во вкладке группы, но его нет
-- в общем списке уведомлений.
--
-- Уже существующие уведомления не дублируем: сравниваем получателя,
-- группу и текст. Исторические уведомления помечаем прочитанными, чтобы
-- они не подняли счётчик задним числом.

INSERT INTO notifications (
  user_id, type, title, body, group_id, created_at, read_at
)
SELECT recipients.user_id,
       'group_announcement',
       'Объявление группы «' || g.name || '»',
       COALESCE(a.title || E'\n', '') || a.body,
       g.id,
       a.published_at,
       NOW()
  FROM group_announcements a
  JOIN training_groups g ON g.id = a.group_id
  JOIN LATERAL (
    SELECT gm.user_id
      FROM training_group_members gm
     WHERE gm.training_group_id = a.group_id
       AND gm.left_at IS NULL
    UNION
    SELECT g.primary_trainer_id
     WHERE g.primary_trainer_id IS NOT NULL
    UNION
    SELECT g.primary_instructor_id
     WHERE g.primary_instructor_id IS NOT NULL
    UNION
    SELECT g.responsible_manager_id
     WHERE g.responsible_manager_id IS NOT NULL
  ) recipients ON TRUE
 WHERE a.archived_at IS NULL
   AND recipients.user_id <> a.author_id
   AND NOT EXISTS (
     SELECT 1
       FROM notifications n
      WHERE n.user_id = recipients.user_id
        AND n.type = 'group_announcement'
        AND n.group_id = g.id
        AND n.body = COALESCE(a.title || E'\n', '') || a.body
   );
