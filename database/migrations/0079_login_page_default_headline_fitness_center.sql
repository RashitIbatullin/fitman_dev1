-- Заголовок страницы входа по умолчанию: «Фитнес-центр».
-- Пользовательские заголовки, изменённые в настройках, не затрагиваются:
-- заменяется только прежний дефолт «Фитнес менеджер».

ALTER TABLE login_page_settings
  ALTER COLUMN headline SET DEFAULT 'Фитнес-центр';

UPDATE login_page_settings
SET headline = 'Фитнес-центр',
    updated_at = NOW()
WHERE headline = 'Фитнес менеджер';
