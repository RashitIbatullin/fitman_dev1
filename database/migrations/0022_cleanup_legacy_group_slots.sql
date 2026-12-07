-- Убираем групповые слоты старого формата (без правила серии).
-- Пустые слоты удаляем; слоты с историей занятий архивируем, чтобы
-- не потерять занятия, но убрать их из активного списка.
DELETE FROM training_slots ts
WHERE ts.format = 3
  AND ts.group_schedule_rule_id IS NULL
  AND NOT EXISTS (
    SELECT 1 FROM lessons l WHERE l.training_slot_id = ts.id
  );

UPDATE training_slots ts
   SET archived_at = COALESCE(ts.archived_at, NOW()),
       updated_at = NOW()
 WHERE ts.format = 3
   AND ts.group_schedule_rule_id IS NULL
   AND EXISTS (
     SELECT 1 FROM lessons l WHERE l.training_slot_id = ts.id
   );
