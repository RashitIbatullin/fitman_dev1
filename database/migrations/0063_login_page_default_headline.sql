-- Заголовок страницы входа по умолчанию: «Фитнес менеджер».
-- Существующие пользовательские заголовки не меняются: обновляется только
-- строка, где осталось прежнее значение по умолчанию.

ALTER TABLE login_page_settings
  ALTER COLUMN headline SET DEFAULT 'Фитнес менеджер';

UPDATE login_page_settings
   SET headline = 'Фитнес менеджер',
       updated_at = NOW()
 WHERE headline = 'Твой фитнес начинается здесь';
