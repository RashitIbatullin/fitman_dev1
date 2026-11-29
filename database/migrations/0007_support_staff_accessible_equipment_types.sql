-- Типы оборудования, с которыми может работать вспомогательный персонал.
-- Колонка использовалась репозиторием, но отсутствовала в схеме,
-- из-за чего создание и изменение сотрудника падали.

ALTER TABLE support_staff
  ADD COLUMN IF NOT EXISTS accessible_equipment_types TEXT[] DEFAULT '{}';

COMMENT ON COLUMN support_staff.accessible_equipment_types IS
  'Типы оборудования, доступные сотруднику; пустой массив — без ограничения.';
