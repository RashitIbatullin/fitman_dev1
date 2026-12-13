-- Подзаголовок страницы входа больше не используется: на его месте
-- показываются текущая загрузка центра и кнопка расписания.

ALTER TABLE login_page_settings
  DROP COLUMN IF EXISTS subheadline;
