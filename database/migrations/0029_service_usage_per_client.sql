-- Резерв услуги в занятии: один активный резерв на участника, а не на всё
-- занятие.
--
-- Прежний уникальный индекс `ux_usage_lesson (lesson_id)` разрешал только
-- один резерв на занятие, поэтому мини-группа с двумя оформленными услугами
-- падала на `duplicate key` при создании второго участника. Теперь
-- ограничение — на пару (занятие, клиент): у каждого участника свой резерв,
-- дубль для одного и того же клиента по-прежнему невозможен.

DROP INDEX IF EXISTS ux_usage_lesson;

CREATE UNIQUE INDEX IF NOT EXISTS ux_usage_lesson_client
  ON service_usages (lesson_id, client_id)
  WHERE lesson_id IS NOT NULL AND status IN (0, 1);

COMMENT ON INDEX ux_usage_lesson_client IS
  'Один активный резерв услуги на участника занятия (мини-группа — у каждого свой).';
