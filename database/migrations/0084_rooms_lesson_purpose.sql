-- Признак is_load_tracked теперь означает «Предназначено для занятий»:
-- такие помещения участвуют в загрузке центра и отчёте «Статистика занятий».
-- Кабинеты массажа и косметологии не предназначены для тренировочных занятий:
-- снимаем признак, уменьшаем площадь и вместимость до 3 человек.

COMMENT ON COLUMN rooms.is_load_tracked IS
  'Предназначено для занятий: учитывается в загрузке центра и отчёте по занятиям';

UPDATE rooms
SET
  is_load_tracked = FALSE,
  max_capacity = 3,
  area = 18,
  updated_at = NOW()
WHERE name = 'Кабинет массажа'
  AND archived_at IS NULL;

UPDATE rooms
SET
  is_load_tracked = FALSE,
  max_capacity = 3,
  area = 16,
  updated_at = NOW()
WHERE name = 'Кабинет косметологии'
  AND archived_at IS NULL;
