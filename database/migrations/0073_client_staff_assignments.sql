-- Назначение сотрудников клиенту: менеджер (обязательный в карточке),
-- тренер и инструктор (необязательные). Храним выбранных сотрудников
-- в профиле клиента, а связи manager_clients / instructor_clients
-- поддерживаем для существующих выборок менеджера.
ALTER TABLE client_profiles
    ADD COLUMN IF NOT EXISTS manager_id UUID REFERENCES users(id) ON DELETE SET NULL,
    ADD COLUMN IF NOT EXISTS trainer_id UUID REFERENCES users(id) ON DELETE SET NULL,
    ADD COLUMN IF NOT EXISTS instructor_id UUID REFERENCES users(id) ON DELETE SET NULL;

-- Переносим уже существующие назначения менеджера и инструктора.
UPDATE client_profiles cp
SET manager_id = (
    SELECT mc.manager_id
    FROM manager_clients mc
    WHERE mc.client_id = cp.user_id
    ORDER BY mc.created_at, mc.manager_id
    LIMIT 1
)
WHERE cp.manager_id IS NULL
  AND EXISTS (
      SELECT 1 FROM manager_clients mc WHERE mc.client_id = cp.user_id
  );

UPDATE client_profiles cp
SET instructor_id = (
    SELECT ic.instructor_id
    FROM instructor_clients ic
    WHERE ic.client_id = cp.user_id
    ORDER BY ic.created_at, ic.instructor_id
    LIMIT 1
)
WHERE cp.instructor_id IS NULL
  AND EXISTS (
      SELECT 1 FROM instructor_clients ic WHERE ic.client_id = cp.user_id
  );
