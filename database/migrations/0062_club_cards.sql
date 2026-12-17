-- Клубные карты: тарифы (виды карт), включённые услуги, окна доступа,
-- выпущенные карты, их лимиты, заморозки и журнал операций.
--
-- Существующие таблицы и поля не изменяются. Остаток по услугам не хранится
-- отдельным изменяемым полем: он считается по журналу
-- client_club_card_operations (списания минус возвраты).

-- Номер карты: человекочитаемая последовательность CC-000001.
CREATE SEQUENCE IF NOT EXISTS client_club_card_number_seq;

-- 1. Тарифы (виды) клубных карт.
CREATE TABLE IF NOT EXISTS club_card_tariffs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name VARCHAR(200) NOT NULL,
  description TEXT,
  price NUMERIC(12,2) NOT NULL DEFAULT 0,
  validity_days INTEGER NOT NULL,
  -- 0 — безлимит, 1 — общий лимит, 2 — лимиты по услугам.
  visit_limit_mode SMALLINT NOT NULL DEFAULT 0,
  visit_limit INTEGER,
  freeze_allowed BOOLEAN NOT NULL DEFAULT false,
  freeze_min_days INTEGER NOT NULL DEFAULT 0,
  freeze_max_days INTEGER NOT NULL DEFAULT 0,
  is_active BOOLEAN NOT NULL DEFAULT true,
  archived_at TIMESTAMPTZ,
  archived_by UUID REFERENCES users(id),
  archived_reason TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  created_by UUID REFERENCES users(id),
  updated_by UUID REFERENCES users(id),
  company_id UUID DEFAULT '00000000-0000-0000-0000-000000000000',
  CONSTRAINT chk_club_card_tariffs_name CHECK (length(trim(name)) > 0),
  CONSTRAINT chk_club_card_tariffs_price CHECK (price >= 0),
  CONSTRAINT chk_club_card_tariffs_validity CHECK (validity_days > 0),
  CONSTRAINT chk_club_card_tariffs_limit_mode CHECK (visit_limit_mode IN (0, 1, 2)),
  CONSTRAINT chk_club_card_tariffs_limit CHECK (
    (visit_limit_mode = 1 AND visit_limit IS NOT NULL AND visit_limit > 0)
    OR (visit_limit_mode <> 1 AND visit_limit IS NULL)
  ),
  CONSTRAINT chk_club_card_tariffs_freeze CHECK (
    (freeze_allowed = false AND freeze_min_days = 0 AND freeze_max_days = 0)
    OR (
      freeze_allowed = true
      AND freeze_min_days >= 1
      AND freeze_max_days >= freeze_min_days
      AND freeze_max_days <= 365
    )
  )
);

CREATE INDEX IF NOT EXISTS idx_club_card_tariffs_active
  ON club_card_tariffs (is_active) WHERE archived_at IS NULL;

-- 2. Включённые в тариф услуги. Каталог services не дублируется.
CREATE TABLE IF NOT EXISTS club_card_tariff_services (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  tariff_id UUID NOT NULL REFERENCES club_card_tariffs(id) ON DELETE CASCADE,
  service_id UUID NOT NULL REFERENCES services(id),
  -- 0 — безлимит, 1 — лимит за весь срок карты.
  usage_limit_mode SMALLINT NOT NULL DEFAULT 0,
  visit_limit INTEGER,
  sort_order INTEGER NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  created_by UUID REFERENCES users(id),
  updated_by UUID REFERENCES users(id),
  UNIQUE (tariff_id, service_id),
  CONSTRAINT chk_club_card_tariff_services_mode CHECK (usage_limit_mode IN (0, 1)),
  CONSTRAINT chk_club_card_tariff_services_limit CHECK (
    (usage_limit_mode = 1 AND visit_limit IS NOT NULL AND visit_limit > 0)
    OR (usage_limit_mode = 0 AND visit_limit IS NULL)
  )
);

CREATE INDEX IF NOT EXISTS idx_club_card_tariff_services_tariff
  ON club_card_tariff_services (tariff_id, sort_order);

-- 3. Временные окна доступа тарифа.
CREATE TABLE IF NOT EXISTS club_card_tariff_schedules (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  tariff_id UUID NOT NULL REFERENCES club_card_tariffs(id) ON DELETE CASCADE,
  weekday SMALLINT NOT NULL,
  time_from TIME NOT NULL,
  time_to TIME NOT NULL,
  is_active BOOLEAN NOT NULL DEFAULT true,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  created_by UUID REFERENCES users(id),
  updated_by UUID REFERENCES users(id),
  CONSTRAINT chk_club_card_tariff_schedules_weekday CHECK (weekday BETWEEN 1 AND 7),
  CONSTRAINT chk_club_card_tariff_schedules_time CHECK (time_to > time_from)
);

CREATE INDEX IF NOT EXISTS idx_club_card_tariff_schedules_tariff
  ON club_card_tariff_schedules (tariff_id, weekday, time_from);

-- 4. Выпущенные карты клиентов.
CREATE TABLE IF NOT EXISTS client_club_cards (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  client_id UUID NOT NULL REFERENCES users(id),
  tariff_id UUID NOT NULL REFERENCES club_card_tariffs(id),
  tariff_name VARCHAR(200) NOT NULL,
  card_number VARCHAR(50) NOT NULL UNIQUE
    DEFAULT ('CC-' || lpad(nextval('client_club_card_number_seq')::text, 6, '0')),
  -- 0 продана, 1 активна, 2 заморожена, 3 истекла, 4 исчерпана,
  -- 5 заблокирована, 6 закрыта. Архив — отдельные поля archived_*.
  status SMALLINT NOT NULL DEFAULT 0,
  status_before_block SMALLINT,
  purchase_date TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  activation_date TIMESTAMPTZ,
  expires_at TIMESTAMPTZ,
  price NUMERIC(12,2) NOT NULL DEFAULT 0,
  payment_status SMALLINT NOT NULL DEFAULT 0,
  payment_source SMALLINT,
  visit_limit_mode SMALLINT NOT NULL DEFAULT 0,
  visit_limit INTEGER,
  freeze_allowed BOOLEAN NOT NULL DEFAULT false,
  freeze_min_days INTEGER NOT NULL DEFAULT 0,
  freeze_max_days INTEGER NOT NULL DEFAULT 0,
  validity_days INTEGER NOT NULL,
  qr_version INTEGER NOT NULL DEFAULT 1,
  blocked_reason TEXT,
  blocked_at TIMESTAMPTZ,
  closed_reason TEXT,
  closed_at TIMESTAMPTZ,
  archived_at TIMESTAMPTZ,
  archived_by UUID REFERENCES users(id),
  archived_reason TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  created_by UUID REFERENCES users(id),
  updated_by UUID REFERENCES users(id),
  company_id UUID DEFAULT '00000000-0000-0000-0000-000000000000',
  CONSTRAINT chk_client_club_cards_status CHECK (status BETWEEN 0 AND 6),
  CONSTRAINT chk_client_club_cards_price CHECK (price >= 0),
  CONSTRAINT chk_client_club_cards_limit_mode CHECK (visit_limit_mode IN (0, 1, 2)),
  CONSTRAINT chk_client_club_cards_limit CHECK (
    (visit_limit_mode = 1 AND visit_limit IS NOT NULL AND visit_limit > 0)
    OR (visit_limit_mode <> 1 AND visit_limit IS NULL)
  ),
  CONSTRAINT chk_client_club_cards_freeze CHECK (
    (freeze_allowed = false AND freeze_min_days = 0 AND freeze_max_days = 0)
    OR (
      freeze_allowed = true
      AND freeze_min_days >= 1
      AND freeze_max_days >= freeze_min_days
    )
  ),
  CONSTRAINT chk_client_club_cards_validity CHECK (validity_days > 0),
  CONSTRAINT chk_client_club_cards_qr_version CHECK (qr_version > 0)
);

CREATE INDEX IF NOT EXISTS idx_client_club_cards_client
  ON client_club_cards (client_id, archived_at, status);
CREATE INDEX IF NOT EXISTS idx_client_club_cards_tariff
  ON client_club_cards (tariff_id);
CREATE INDEX IF NOT EXISTS idx_client_club_cards_status
  ON client_club_cards (status) WHERE archived_at IS NULL;

-- 5. Снимок включённых услуг и лимитов на момент выпуска карты.
CREATE TABLE IF NOT EXISTS client_club_card_services (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  card_id UUID NOT NULL REFERENCES client_club_cards(id) ON DELETE CASCADE,
  service_id UUID NOT NULL REFERENCES services(id),
  usage_limit_mode SMALLINT NOT NULL DEFAULT 0,
  visit_limit INTEGER,
  sort_order INTEGER NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  created_by UUID REFERENCES users(id),
  updated_by UUID REFERENCES users(id),
  UNIQUE (card_id, service_id),
  CONSTRAINT chk_client_club_card_services_mode CHECK (usage_limit_mode IN (0, 1)),
  CONSTRAINT chk_client_club_card_services_limit CHECK (
    (usage_limit_mode = 1 AND visit_limit IS NOT NULL AND visit_limit > 0)
    OR (usage_limit_mode = 0 AND visit_limit IS NULL)
  )
);

CREATE INDEX IF NOT EXISTS idx_client_club_card_services_card
  ON client_club_card_services (card_id, sort_order);

-- 6. Снимок временных окон доступа выпущенной карты.
CREATE TABLE IF NOT EXISTS client_club_card_schedules (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  card_id UUID NOT NULL REFERENCES client_club_cards(id) ON DELETE CASCADE,
  weekday SMALLINT NOT NULL,
  time_from TIME NOT NULL,
  time_to TIME NOT NULL,
  is_active BOOLEAN NOT NULL DEFAULT true,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  created_by UUID REFERENCES users(id),
  updated_by UUID REFERENCES users(id),
  CONSTRAINT chk_client_club_card_schedules_weekday CHECK (weekday BETWEEN 1 AND 7),
  CONSTRAINT chk_client_club_card_schedules_time CHECK (time_to > time_from)
);

CREATE INDEX IF NOT EXISTS idx_client_club_card_schedules_card
  ON client_club_card_schedules (card_id, weekday, time_from);

-- 7. Заморозки карты. Активная заморозка у карты может быть только одна.
CREATE TABLE IF NOT EXISTS client_club_card_freezes (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  card_id UUID NOT NULL REFERENCES client_club_cards(id) ON DELETE CASCADE,
  starts_at TIMESTAMPTZ NOT NULL,
  ends_at TIMESTAMPTZ NOT NULL,
  actual_ends_at TIMESTAMPTZ,
  days INTEGER NOT NULL,
  reason TEXT,
  -- 1 — активна, 2 — завершена.
  status SMALLINT NOT NULL DEFAULT 1,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  created_by UUID REFERENCES users(id),
  updated_by UUID REFERENCES users(id),
  CONSTRAINT chk_client_club_card_freezes_status CHECK (status IN (1, 2)),
  CONSTRAINT chk_client_club_card_freezes_days CHECK (days > 0),
  CONSTRAINT chk_client_club_card_freezes_period CHECK (ends_at > starts_at)
);

CREATE UNIQUE INDEX IF NOT EXISTS ux_client_club_card_freezes_active
  ON client_club_card_freezes (card_id) WHERE status = 1;
CREATE INDEX IF NOT EXISTS idx_client_club_card_freezes_card
  ON client_club_card_freezes (card_id, starts_at DESC);

-- 8. Неизменяемый журнал операций карты.
CREATE TABLE IF NOT EXISTS client_club_card_operations (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  card_id UUID NOT NULL REFERENCES client_club_cards(id) ON DELETE CASCADE,
  -- 1 продажа, 2 активация, 3 заморозка, 4 разморозка, 5 продление,
  -- 6 блокировка, 7 разблокировка, 8 закрытие, 9 списание, 10 возврат,
  -- 11 оплата, 12 архивация, 13 деархивация.
  kind SMALLINT NOT NULL,
  service_id UUID REFERENCES services(id),
  quantity INTEGER NOT NULL DEFAULT 0,
  days INTEGER,
  amount NUMERIC(12,2),
  payment_source SMALLINT,
  reason TEXT,
  occurred_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  created_by UUID REFERENCES users(id),
  CONSTRAINT chk_client_club_card_operations_kind CHECK (kind BETWEEN 1 AND 13),
  CONSTRAINT chk_client_club_card_operations_quantity CHECK (quantity >= 0),
  CONSTRAINT chk_client_club_card_operations_days CHECK (days IS NULL OR days > 0),
  CONSTRAINT chk_client_club_card_operations_amount CHECK (amount IS NULL OR amount >= 0)
);

CREATE INDEX IF NOT EXISTS idx_client_club_card_operations_card
  ON client_club_card_operations (card_id, occurred_at DESC, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_client_club_card_operations_service
  ON client_club_card_operations (card_id, service_id, kind);

COMMENT ON TABLE club_card_tariffs IS 'Виды (тарифы) клубных карт';
COMMENT ON TABLE client_club_cards IS 'Выпущенные клубные карты клиентов';
COMMENT ON TABLE client_club_card_services IS
  'Снимок включённых услуг и лимитов карты; остаток считается по журналу операций';
COMMENT ON TABLE client_club_card_operations IS
  'Журнал операций клубной карты: продажа, активация, заморозка, списание, возврат и др.';

-- 9. Права новых сущностей для существующей заполненной матрицы.
-- На пустой матрице ничего не пишем: её заполнит PermissionSeeder из
-- AccessPolicy, иначе в БД оказались бы только новые права.
INSERT INTO role_permissions (role_name, permission, allowed)
SELECT v.role_name, v.permission, TRUE
FROM (VALUES
  ('admin', 'catalog.club_cards.view'),
  ('admin', 'catalog.club_cards.create'),
  ('admin', 'catalog.club_cards.edit'),
  ('admin', 'catalog.club_cards.archive'),
  ('manager', 'catalog.club_cards.view'),
  ('manager', 'catalog.club_cards.create'),
  ('manager', 'catalog.club_cards.edit'),
  ('manager', 'catalog.club_cards.archive'),
  ('trainer', 'catalog.club_cards.view'),
  ('instructor', 'catalog.club_cards.view'),
  ('admin', 'client_club_cards.view'),
  ('admin', 'client_club_cards.create'),
  ('admin', 'client_club_cards.edit'),
  ('admin', 'client_club_cards.archive'),
  ('manager', 'client_club_cards.view'),
  ('manager', 'client_club_cards.create'),
  ('manager', 'client_club_cards.edit'),
  ('manager', 'client_club_cards.archive'),
  ('trainer', 'client_club_cards.view'),
  ('instructor', 'client_club_cards.view')
) AS v(role_name, permission)
WHERE EXISTS (SELECT 1 FROM role_permissions)
ON CONFLICT (role_name, permission) DO UPDATE SET
  allowed = TRUE,
  updated_at = NOW();
