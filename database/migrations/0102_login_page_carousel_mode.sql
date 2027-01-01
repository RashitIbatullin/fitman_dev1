-- Режим карусели страницы входа:
-- manual — слайды выбираются вручную в настройках;
-- auto — показывается галерея активной группы с ближайшим занятием.

ALTER TABLE login_page_settings
  ADD COLUMN IF NOT EXISTS carousel_mode TEXT NOT NULL DEFAULT 'manual';

ALTER TABLE login_page_settings
  DROP CONSTRAINT IF EXISTS login_page_settings_carousel_mode_check;

ALTER TABLE login_page_settings
  ADD CONSTRAINT login_page_settings_carousel_mode_check
  CHECK (carousel_mode IN ('manual', 'auto'));

COMMENT ON COLUMN login_page_settings.carousel_mode IS
  'Режим карусели: manual — ручные слайды, auto — группа с ближайшим занятием';
