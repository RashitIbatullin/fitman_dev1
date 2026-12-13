-- Новости, которые показываются на странице входа.

CREATE TABLE IF NOT EXISTS login_news (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  title TEXT NOT NULL,
  body TEXT NOT NULL,
  is_published BOOLEAN NOT NULL DEFAULT FALSE,
  published_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE login_news IS
  'Новости страницы входа: публикуются администратором';

CREATE INDEX IF NOT EXISTS login_news_published_idx
  ON login_news (is_published, published_at DESC);
