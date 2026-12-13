-- Настройка публичной страницы входа и карусель фотографий групп.
--
-- Отдельной таблицы фотографий групп в проекте нет: файлы лежат в
-- uploads/group_photos, а их публичные URL — в training_groups.photo_urls.
-- Поэтому слайд ссылается на группу и конкретный URL из её галереи.
-- Файлы не копируются: photo_url — естественный идентификатор фотографии.

CREATE TABLE IF NOT EXISTS login_page_settings (
  id SMALLINT PRIMARY KEY DEFAULT 1 CHECK (id = 1),
  is_enabled BOOLEAN NOT NULL DEFAULT TRUE,
  headline TEXT NOT NULL DEFAULT 'Твой фитнес начинается здесь',
  subheadline TEXT NOT NULL DEFAULT 'Войдите, чтобы продолжить',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE login_page_settings IS
  'Единственная запись настроек публичной страницы входа';

INSERT INTO login_page_settings (id)
VALUES (1)
ON CONFLICT (id) DO NOTHING;

CREATE TABLE IF NOT EXISTS login_page_slides (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  group_id UUID NOT NULL REFERENCES training_groups(id) ON DELETE CASCADE,
  photo_url TEXT NOT NULL,
  caption TEXT NOT NULL DEFAULT '',
  sort_order INTEGER NOT NULL DEFAULT 0 CHECK (sort_order >= 0),
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CONSTRAINT login_page_slides_photo_url_unique UNIQUE (photo_url),
  CONSTRAINT login_page_slides_caption_length
    CHECK (char_length(caption) <= 200)
);

COMMENT ON TABLE login_page_slides IS
  'Слайды карусели на странице входа; photo_url — URL из training_groups.photo_urls';

CREATE INDEX IF NOT EXISTS login_page_slides_order_idx
  ON login_page_slides (sort_order)
  WHERE is_active;
