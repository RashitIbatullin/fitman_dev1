-- Защита от дублей при повторном/параллельном создании серии занятий.
--
-- Один слот не может иметь два активных занятия на одно и то же время.
-- Отменённые и архивные занятия не учитываются: на их время можно создать
-- замену. Основная защита от гонки — advisory-блокировки в сервисе;
-- уникальный индекс — страховка на уровне БД.
--
-- Индекс создаётся только если в базе ещё нет дублей: иначе миграция
-- остановила бы стенд, а история занятий важнее автоматической чистки.

DO $$
BEGIN
  IF EXISTS (
    SELECT 1
      FROM lessons
     WHERE training_slot_id IS NOT NULL
       AND archived_at IS NULL
       AND COALESCE(complete, 0) <> 2
     GROUP BY training_slot_id, start_plan_at
    HAVING COUNT(*) > 1
  ) THEN
    RAISE NOTICE 'В lessons есть дубли по (training_slot_id, start_plan_at): '
      'уникальный индекс не создан, разберите дубли вручную.';
  ELSE
    EXECUTE 'CREATE UNIQUE INDEX IF NOT EXISTS ux_lessons_slot_start_active '
         || 'ON lessons (training_slot_id, start_plan_at) '
         || 'WHERE training_slot_id IS NOT NULL '
         || 'AND archived_at IS NULL '
         || 'AND COALESCE(complete, 0) <> 2';
  END IF;
END $$;
