-- Фотографии для публичной страницы «О центре».
--
-- Загружаются только администратором. Файлы лежат в uploads/center_photos,
-- в БД хранится публичный URL и порядок показа.

CREATE TABLE IF NOT EXISTS center_photos (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  photo_url TEXT NOT NULL UNIQUE,
  caption TEXT NOT NULL DEFAULT '',
  sort_order INT NOT NULL DEFAULT 0,
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  created_by UUID REFERENCES users(id)
);

CREATE INDEX IF NOT EXISTS center_photos_order_idx
  ON center_photos (is_active, sort_order, created_at);

COMMENT ON TABLE center_photos IS
  'Фотографии страницы «О центре» на публичной странице входа';
COMMENT ON COLUMN center_photos.photo_url IS
  'Публичный URL файла в uploads/center_photos';
COMMENT ON COLUMN center_photos.sort_order IS
  'Порядок показа в карусели';
