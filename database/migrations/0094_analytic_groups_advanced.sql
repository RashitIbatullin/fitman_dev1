-- Аналитические группы: логика объединения условий, компании-партнёры
-- и журнал массовых рассылок участникам.

ALTER TABLE analytic_groups
  ADD COLUMN IF NOT EXISTS condition_logic TEXT NOT NULL DEFAULT 'all';

CREATE TABLE IF NOT EXISTS partner_companies (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL,
  description TEXT,
  is_active BOOLEAN NOT NULL DEFAULT true,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  archived_at TIMESTAMPTZ
);

CREATE UNIQUE INDEX IF NOT EXISTS idx_partner_companies_active_name
  ON partner_companies (LOWER(name))
  WHERE archived_at IS NULL;

CREATE TABLE IF NOT EXISTS partner_company_clients (
  partner_company_id UUID NOT NULL
    REFERENCES partner_companies(id) ON DELETE CASCADE,
  client_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  PRIMARY KEY (partner_company_id, client_id)
);

CREATE INDEX IF NOT EXISTS idx_partner_company_clients_client
  ON partner_company_clients (client_id);

CREATE TABLE IF NOT EXISTS analytic_group_mailings (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  group_id UUID NOT NULL REFERENCES analytic_groups(id) ON DELETE CASCADE,
  title TEXT NOT NULL,
  body TEXT NOT NULL,
  recipients_count INTEGER NOT NULL DEFAULT 0,
  sent_by UUID REFERENCES users(id),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_analytic_group_mailings_group
  ON analytic_group_mailings (group_id, created_at DESC);

COMMENT ON COLUMN analytic_groups.condition_logic IS
  'Логика объединения условий: all — И, any — ИЛИ.';
COMMENT ON TABLE partner_companies IS
  'Компании-партнёры для корпоративных аналитических групп.';
COMMENT ON TABLE analytic_group_mailings IS
  'Массовые рассылки участникам аналитических групп (in-app уведомления).';
