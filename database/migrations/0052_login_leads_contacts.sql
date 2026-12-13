-- Заявки на пробное занятие со страницы входа и контакты клуба.

ALTER TABLE login_page_settings
  ADD COLUMN IF NOT EXISTS contact_phone TEXT NOT NULL DEFAULT '',
  ADD COLUMN IF NOT EXISTS contact_address TEXT NOT NULL DEFAULT '',
  ADD COLUMN IF NOT EXISTS contact_hours TEXT NOT NULL DEFAULT '';

CREATE TABLE IF NOT EXISTS login_leads (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL,
  phone TEXT NOT NULL,
  direction TEXT NOT NULL DEFAULT '',
  comment TEXT NOT NULL DEFAULT '',
  consent BOOLEAN NOT NULL DEFAULT TRUE,
  status SMALLINT NOT NULL DEFAULT 0 CHECK (status IN (0, 1)),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  processed_at TIMESTAMPTZ,
  processed_by UUID REFERENCES users(id)
);

COMMENT ON TABLE login_leads IS
  'Заявки на пробное занятие со страницы входа';

CREATE INDEX IF NOT EXISTS login_leads_status_idx
  ON login_leads (status, created_at DESC);
