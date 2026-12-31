-- Интеграция с бухгалтерией / 1С: профили, outbox/inbox-очередь,
-- журнал, сопоставления и транзакционные триггеры постановки событий.
--
-- Секреты не хранятся в открытом виде: только шифротекст
-- (credentials_encrypted) либо имя переменной окружения
-- (credential_env_var). Мастер-ключ находится в окружении backend.
--
-- Мультитенантность проекта schema-based; company_id оставлен по общим
-- соглашениям и не используется для фильтрации (RLS в проекте не внедрён).

CREATE TABLE IF NOT EXISTS integration_1c_settings (
  id                              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name                            text NOT NULL,
  base_url                        text NOT NULL,
  auth_type                       text NOT NULL DEFAULT 'api_key',
  username                        text,
  credential_env_var              text,
  credentials_encrypted           text,
  verify_tls                      boolean NOT NULL DEFAULT true,
  timeout_seconds                 integer NOT NULL DEFAULT 30,
  is_active                       boolean NOT NULL DEFAULT false,
  auto_sync_enabled               boolean NOT NULL DEFAULT false,
  sync_interval_minutes           integer NOT NULL DEFAULT 5,
  batch_size                      integer NOT NULL DEFAULT 20,
  max_attempts                    integer NOT NULL DEFAULT 5,
  retry_base_delay_seconds        integer NOT NULL DEFAULT 60,
  retry_max_delay_seconds         integer NOT NULL DEFAULT 3600,
  dry_run                         boolean NOT NULL DEFAULT false,
  sync_clients                    boolean NOT NULL DEFAULT true,
  sync_payments                   boolean NOT NULL DEFAULT true,
  sync_subscriptions              boolean NOT NULL DEFAULT true,
  sync_services                   boolean NOT NULL DEFAULT true,
  sync_corporate_clients          boolean NOT NULL DEFAULT false,
  allow_client_updates_from_1c    boolean NOT NULL DEFAULT false,
  allow_subscription_updates_from_1c boolean NOT NULL DEFAULT false,
  service_payload_mode            text NOT NULL DEFAULT 'visit',
  payment_document_type           text NOT NULL DEFAULT 'ПоступлениеНаличных',
  payment_incoming_document_type  text NOT NULL DEFAULT 'ПоступлениеНаРасчетныйСчет',
  subscription_document_type      text NOT NULL DEFAULT 'РеализацияТоваровУслуг',
  service_document_type           text NOT NULL DEFAULT 'РеализацияТоваровУслуг',
  queue_retention_days            integer NOT NULL DEFAULT 180,
  log_retention_days              integer NOT NULL DEFAULT 180,
  async_poll_enabled              boolean NOT NULL DEFAULT true,
  poll_interval_seconds           integer NOT NULL DEFAULT 30,
  max_poll_attempts               integer NOT NULL DEFAULT 40,
  config                          jsonb NOT NULL DEFAULT '{}'::jsonb,
  last_auto_run_at                timestamptz,
  last_attempt_at                 timestamptz,
  last_success_at                 timestamptz,
  last_error                      text,
  last_test_at                    timestamptz,
  last_test_ok                    boolean,
  last_test_message               text,
  company_id                      uuid DEFAULT '00000000-0000-0000-0000-000000000000',
  created_at                      timestamptz NOT NULL DEFAULT now(),
  updated_at                      timestamptz NOT NULL DEFAULT now(),
  created_by                      uuid REFERENCES users(id),
  updated_by                      uuid REFERENCES users(id),
  CONSTRAINT chk_integration_1c_auth_type
    CHECK (auth_type IN ('api_key', 'basic', 'none')),
  CONSTRAINT chk_integration_1c_service_payload_mode
    CHECK (service_payload_mode IN ('visit')),
  CONSTRAINT chk_integration_1c_timeout
    CHECK (timeout_seconds BETWEEN 1 AND 300),
  CONSTRAINT chk_integration_1c_interval
    CHECK (sync_interval_minutes BETWEEN 1 AND 1440),
  CONSTRAINT chk_integration_1c_batch
    CHECK (batch_size BETWEEN 1 AND 500),
  CONSTRAINT chk_integration_1c_attempts
    CHECK (max_attempts BETWEEN 1 AND 100),
  CONSTRAINT chk_integration_1c_retry
    CHECK (
      retry_base_delay_seconds >= 1
      AND retry_max_delay_seconds >= retry_base_delay_seconds
    ),
  CONSTRAINT chk_integration_1c_retention
    CHECK (queue_retention_days >= 1 AND log_retention_days >= 1),
  CONSTRAINT chk_integration_1c_poll
    CHECK (poll_interval_seconds BETWEEN 5 AND 86400),
  CONSTRAINT chk_integration_1c_max_poll_attempts
    CHECK (max_poll_attempts BETWEEN 1 AND 1000),
  CONSTRAINT chk_integration_1c_url
    CHECK (base_url ~ '^https?://')
);

-- Одновременно активен только один профиль: триггеры очереди должны
-- однозначно понимать, в какую базу 1С отправлять событие.
CREATE UNIQUE INDEX IF NOT EXISTS ux_integration_1c_active_profile
  ON integration_1c_settings (is_active) WHERE is_active;

CREATE TABLE IF NOT EXISTS integration_1c_queue (
  id                      uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  profile_id              uuid NOT NULL
                            REFERENCES integration_1c_settings(id) ON DELETE CASCADE,
  direction               text NOT NULL DEFAULT 'outgoing',
  entity_type             text NOT NULL,
  entity_id               uuid,
  external_id             text,
  operation               text NOT NULL,
  entity_version          bigint NOT NULL,
  idempotency_key         text NOT NULL,
  payload_hash            text,
  payload                 jsonb NOT NULL DEFAULT '{}'::jsonb,
  status                  text NOT NULL DEFAULT 'pending',
  attempt_count           integer NOT NULL DEFAULT 0,
  poll_attempt_count      integer NOT NULL DEFAULT 0,
  next_retry_at           timestamptz DEFAULT now(),
  last_error              text,
  last_http_status        integer,
  response                jsonb,
  correlation_id          uuid NOT NULL DEFAULT gen_random_uuid(),
  external_operation_id   text,
  origin                  text NOT NULL DEFAULT 'fitman',
  lease_until             timestamptz,
  processing_started_at   timestamptz,
  sent_at                 timestamptz,
  confirmed_at            timestamptz,
  created_at              timestamptz NOT NULL DEFAULT now(),
  updated_at              timestamptz NOT NULL DEFAULT now(),
  archived_at             timestamptz,
  CONSTRAINT uq_integration_1c_queue_idempotency
    UNIQUE (profile_id, idempotency_key),
  CONSTRAINT chk_integration_1c_direction
    CHECK (direction IN ('outgoing', 'incoming')),
  CONSTRAINT chk_integration_1c_entity_type
    CHECK (entity_type IN (
      'client', 'payment', 'refund', 'subscription',
      'service_rendered', 'corporate_client'
    )),
  CONSTRAINT chk_integration_1c_operation
    CHECK (operation IN ('create', 'update', 'delete', 'cancel', 'refund')),
  CONSTRAINT chk_integration_1c_status
    CHECK (status IN (
      'pending', 'processing', 'sent', 'confirmed', 'failed',
      'dead_letter', 'cancelled', 'skipped', 'conflict'
    )),
  CONSTRAINT chk_integration_1c_outgoing_entity
    CHECK (direction = 'incoming' OR entity_id IS NOT NULL),
  CONSTRAINT chk_integration_1c_attempts
    CHECK (attempt_count >= 0),
  CONSTRAINT chk_integration_1c_origin
    CHECK (origin IN ('fitman', '1c', 'manual'))
);

CREATE INDEX IF NOT EXISTS idx_integration_1c_queue_claim
  ON integration_1c_queue (profile_id, direction, status, next_retry_at)
  WHERE archived_at IS NULL;
CREATE INDEX IF NOT EXISTS idx_integration_1c_queue_filter
  ON integration_1c_queue (profile_id, status, entity_type, created_at DESC)
  WHERE archived_at IS NULL;
CREATE INDEX IF NOT EXISTS idx_integration_1c_queue_entity
  ON integration_1c_queue (profile_id, entity_type, entity_id, created_at);
CREATE INDEX IF NOT EXISTS idx_integration_1c_queue_operation
  ON integration_1c_queue (external_operation_id)
  WHERE external_operation_id IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_integration_1c_queue_lease
  ON integration_1c_queue (lease_until)
  WHERE status = 'processing';

CREATE TABLE IF NOT EXISTS integration_1c_logs (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  profile_id      uuid REFERENCES integration_1c_settings(id) ON DELETE SET NULL,
  queue_id        uuid REFERENCES integration_1c_queue(id) ON DELETE SET NULL,
  level           text NOT NULL DEFAULT 'info',
  event           text NOT NULL,
  entity_type     text,
  entity_id       uuid,
  message         text NOT NULL,
  details         jsonb,
  correlation_id  uuid,
  created_at      timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT chk_integration_1c_log_level
    CHECK (level IN ('info', 'warning', 'error'))
);

CREATE INDEX IF NOT EXISTS idx_integration_1c_logs_filter
  ON integration_1c_logs (created_at DESC, level, entity_type);
CREATE INDEX IF NOT EXISTS idx_integration_1c_logs_profile
  ON integration_1c_logs (profile_id, created_at DESC);

CREATE TABLE IF NOT EXISTS integration_1c_mappings (
  id                  uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  profile_id          uuid NOT NULL
                        REFERENCES integration_1c_settings(id) ON DELETE CASCADE,
  entity_type         text NOT NULL,
  local_id            text NOT NULL,
  external_id         text,
  external_code       text,
  external_title      text,
  external_version    text,
  sync_status         text NOT NULL DEFAULT 'synced',
  last_source         text,
  last_synced_at      timestamptz,
  company_id          uuid DEFAULT '00000000-0000-0000-0000-000000000000',
  created_at          timestamptz NOT NULL DEFAULT now(),
  updated_at          timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT uq_integration_1c_mapping_local
    UNIQUE (profile_id, entity_type, local_id),
  CONSTRAINT chk_integration_1c_mapping_entity
    CHECK (entity_type IN (
      'client', 'payment', 'refund', 'subscription', 'service_rendered',
      'corporate_client', 'service', 'club_card_tariff', 'payment_method',
      'document_type', 'employee', 'training_group'
    )),
  CONSTRAINT chk_integration_1c_mapping_status
    CHECK (sync_status IN ('synced', 'pending', 'conflict'))
);

CREATE UNIQUE INDEX IF NOT EXISTS ux_integration_1c_mapping_external
  ON integration_1c_mappings (profile_id, entity_type, external_id)
  WHERE external_id IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_integration_1c_mappings_filter
  ON integration_1c_mappings (profile_id, entity_type, local_id);

ALTER TABLE service_refunds
  ADD COLUMN IF NOT EXISTS payment_id uuid REFERENCES payments(id),
  ADD COLUMN IF NOT EXISTS external_id text;
CREATE INDEX IF NOT EXISTS idx_services_refunds_payment
  ON service_refunds (payment_id) WHERE payment_id IS NOT NULL;

-- Подтверждение проведённого документа 1С: номер, дата и время проводки.
ALTER TABLE payments
  ADD COLUMN IF NOT EXISTS external_document_number text,
  ADD COLUMN IF NOT EXISTS external_document_date timestamptz,
  ADD COLUMN IF NOT EXISTS external_posted_at timestamptz;
ALTER TABLE service_purchases
  ADD COLUMN IF NOT EXISTS external_document_number text,
  ADD COLUMN IF NOT EXISTS external_document_date timestamptz,
  ADD COLUMN IF NOT EXISTS external_posted_at timestamptz;
ALTER TABLE client_club_cards
  ADD COLUMN IF NOT EXISTS external_document_number text,
  ADD COLUMN IF NOT EXISTS external_document_date timestamptz,
  ADD COLUMN IF NOT EXISTS external_posted_at timestamptz;
ALTER TABLE service_refunds
  ADD COLUMN IF NOT EXISTS external_document_number text,
  ADD COLUMN IF NOT EXISTS external_document_date timestamptz,
  ADD COLUMN IF NOT EXISTS external_posted_at timestamptz;

COMMENT ON TABLE integration_1c_settings IS
  'Профили подключения к 1С. Секреты — только шифротекст или env-ссылка.';
COMMENT ON TABLE integration_1c_queue IS
  'Транзакционная очередь обмена: outbox для исходящих и inbox для входящих.';
COMMENT ON TABLE integration_1c_logs IS
  'Журнал синхронизации без секретов и избыточных ПДн.';
COMMENT ON TABLE integration_1c_mappings IS
  'Сопоставление локальных сущностей и справочников с объектами 1С.';

-- ---------------------------------------------------------------------------
-- Вспомогательные функции
-- ---------------------------------------------------------------------------

-- Входящая обработка выставляет транзакционный флаг: бизнес-изменения,
-- сделанные из 1С, не должны порождать обратное исходящее сообщение.
CREATE OR REPLACE FUNCTION integration_1c_is_suppressed()
RETURNS boolean
LANGUAGE sql
STABLE
AS $$
  SELECT lower(COALESCE(current_setting('fitman.integration_1c_inbound', true), ''))
    IN ('1', 'true', 'on');
$$;

CREATE OR REPLACE FUNCTION integration_1c_active_profile(p_entity_type text)
RETURNS uuid
LANGUAGE sql
STABLE
AS $$
  SELECT s.id
    FROM integration_1c_settings s
   WHERE s.is_active
     AND (
       (p_entity_type = 'client' AND s.sync_clients)
       OR (p_entity_type IN ('payment', 'refund') AND s.sync_payments)
       OR (p_entity_type = 'subscription' AND s.sync_subscriptions)
       OR (p_entity_type = 'service_rendered' AND s.sync_services)
       OR (p_entity_type = 'corporate_client' AND s.sync_corporate_clients)
     )
   ORDER BY s.created_at
   LIMIT 1;
$$;

CREATE OR REPLACE FUNCTION integration_1c_mapping_external(
  p_profile uuid,
  p_entity_type text,
  p_local_id text
)
RETURNS text
LANGUAGE sql
STABLE
AS $$
  SELECT m.external_id
    FROM integration_1c_mappings m
   WHERE m.profile_id = p_profile
     AND m.entity_type = p_entity_type
     AND m.local_id = p_local_id
   LIMIT 1;
$$;

CREATE OR REPLACE FUNCTION integration_1c_payment_source(
  p_method integer,
  p_source_system integer
)
RETURNS text
LANGUAGE sql
IMMUTABLE
AS $$
  SELECT CASE
    WHEN p_source_system = 4 THEN 'external1c'
    WHEN p_method = 1 THEN 'cash'
    WHEN p_method = 2 THEN 'terminal'
    WHEN p_method = 3 THEN 'sbp'
    WHEN p_method = 4 THEN 'transfer'
    ELSE 'unknown'
  END;
$$;

CREATE OR REPLACE FUNCTION integration_1c_enqueue(
  p_profile uuid,
  p_direction text,
  p_entity_type text,
  p_entity_id uuid,
  p_external_id text,
  p_operation text,
  p_version bigint,
  p_payload jsonb,
  p_origin text DEFAULT 'fitman'
)
RETURNS uuid
LANGUAGE plpgsql
AS $$
DECLARE
  v_id uuid;
  v_key text;
BEGIN
  IF p_profile IS NULL THEN
    RETURN NULL;
  END IF;
  v_key := p_profile::text || ':' || p_direction || ':' || p_entity_type || ':'
    || COALESCE(p_entity_id::text, p_external_id, '') || ':'
    || p_operation || ':' || p_version::text;
  INSERT INTO integration_1c_queue (
    profile_id, direction, entity_type, entity_id, external_id, operation,
    entity_version, idempotency_key, payload, status, next_retry_at, origin
  ) VALUES (
    p_profile, p_direction, p_entity_type, p_entity_id, p_external_id,
    p_operation, p_version, v_key, COALESCE(p_payload, '{}'::jsonb),
    'pending', now(), p_origin
  )
  ON CONFLICT (profile_id, idempotency_key) DO NOTHING
  RETURNING id INTO v_id;
  RETURN v_id;
END;
$$;

-- ---------------------------------------------------------------------------
-- Снимки payload. Только необходимые для учёта поля, без паролей и документов.
-- ---------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION integration_1c_client_payload(p_user uuid)
RETURNS jsonb
LANGUAGE sql
STABLE
AS $$
  SELECT jsonb_build_object(
    'id', u.id,
    'lastName', u.last_name,
    'firstName', u.first_name,
    'middleName', u.middle_name,
    'fullName', NULLIF(btrim(concat_ws(' ', u.last_name, u.first_name, u.middle_name)), ''),
    'gender', CASE
      WHEN u.gender = 1 THEN 'male'
      WHEN u.gender = 2 THEN 'female'
      ELSE NULL
    END,
    'birthDate', u.date_of_birth,
    'phone', u.phone,
    'email', u.email,
    'registrationDate', u.created_at,
    'archived', u.archived_at IS NOT NULL
  )
  FROM users u
  WHERE u.id = p_user;
$$;

CREATE OR REPLACE FUNCTION integration_1c_payment_payload(
  p_payment uuid,
  p_profile uuid
)
RETURNS jsonb
LANGUAGE sql
STABLE
AS $$
  SELECT jsonb_build_object(
    'id', p.id,
    'clientId', p.client_id,
    'clientExternalId',
      integration_1c_mapping_external(p_profile, 'client', p.client_id::text),
    'purchaseId', p.purchase_id,
    'purchaseExternalId', CASE WHEN p.purchase_id IS NULL THEN NULL ELSE
      integration_1c_mapping_external(p_profile, 'subscription', p.purchase_id::text)
    END,
    'serviceName', s.name,
    'amount', p.amount,
    'currency', p.currency,
    'paymentSource', integration_1c_payment_source(p.method, p.source_system),
    'methodCode', p.method,
    'sourceSystemCode', p.source_system,
    'documentNumber', p.document_number,
    'statusCode', p.status,
    'externalId', p.external_id,
    'purpose', p.purpose,
    'occurredAt', p.created_at
  )
  FROM payments p
  LEFT JOIN service_purchases sp ON sp.id = p.purchase_id
  LEFT JOIN services s ON s.id = sp.service_id
  WHERE p.id = p_payment;
$$;

CREATE OR REPLACE FUNCTION integration_1c_refund_payload(
  p_refund uuid,
  p_profile uuid
)
RETURNS jsonb
LANGUAGE sql
STABLE
AS $$
  SELECT jsonb_build_object(
    'id', r.id,
    'purchaseId', r.purchase_id,
    'purchaseExternalId',
      integration_1c_mapping_external(p_profile, 'subscription', r.purchase_id::text),
    'clientId', r.client_id,
    'clientExternalId',
      integration_1c_mapping_external(p_profile, 'client', r.client_id::text),
    'amount', r.refund_amount,
    'currency', 'RUB',
    'refundMethod', CASE
      WHEN r.method = 1 THEN 'cash'
      WHEN r.method = 2 THEN 'terminal'
      WHEN r.method = 3 THEN 'external1c'
      WHEN r.method = 4 THEN 'account'
      ELSE NULL
    END,
    'reason', r.basis,
    'refundedAt', COALESCE(r.approved_at, r.updated_at, r.created_at),
    'statusCode', r.status,
    'originalPaymentId', pay.id,
    'originalPaymentExternalId', pay.external_id,
    'originalPaymentAmount', pay.amount,
    'documentNumber', r.external_id
  )
  FROM service_refunds r
  LEFT JOIN LATERAL (
    SELECT p.id, p.external_id, p.amount
      FROM payments p
     WHERE p.id = COALESCE(
       r.payment_id,
       (
         SELECT p2.id FROM payments p2
          WHERE p2.purchase_id = r.purchase_id
            AND p2.status IN (1, 3)
          ORDER BY p2.created_at DESC
          LIMIT 1
       )
     )
     LIMIT 1
  ) pay ON true
  WHERE r.id = p_refund;
$$;

CREATE OR REPLACE FUNCTION integration_1c_subscription_payload(
  p_purchase uuid,
  p_profile uuid
)
RETURNS jsonb
LANGUAGE sql
STABLE
AS $$
  SELECT jsonb_build_object(
    'objectType', 'service_purchase',
    'id', sp.id,
    'clientId', sp.client_id,
    'clientExternalId',
      integration_1c_mapping_external(p_profile, 'client', sp.client_id::text),
    'serviceId', sp.service_id,
    'serviceExternalId',
      integration_1c_mapping_external(p_profile, 'service', sp.service_id::text),
    'serviceCode', s.code,
    'serviceName', s.name,
    'purchasePrice', sp.purchase_price,
    'discountPercent', sp.discount_percent,
    'discountAmount', sp.discount_amount,
    'finalPrice', sp.final_price,
    'currency', COALESCE(s.currency, 'RUB'),
    'purchaseDate', sp.purchase_date,
    'activationDate', sp.activation_date,
    'expiryDate', sp.actual_expiry_date,
    'totalUses', sp.total_uses,
    'usedUses', sp.used_uses,
    'statusCode', sp.status,
    'statusName', CASE sp.status
      WHEN 0 THEN 'draft'
      WHEN 1 THEN 'active'
      WHEN 2 THEN 'frozen'
      WHEN 3 THEN 'exhausted'
      WHEN 4 THEN 'expired'
      WHEN 5 THEN 'cancelled'
      WHEN 6 THEN 'refunded'
      ELSE 'unknown'
    END,
    'paymentStatusCode', sp.payment_status,
    'paymentSource', CASE
      WHEN sp.payment_source = 2 THEN 'cash'
      WHEN sp.payment_source = 3 THEN 'terminal'
      WHEN sp.payment_source = 4 THEN 'external1c'
      WHEN sp.payment_source = 6 THEN 'sbp'
      WHEN sp.payment_source = 7 THEN 'transfer'
      WHEN sp.payment_source = 1 THEN 'account'
      ELSE NULL
    END,
    'documentNumber', sp.invoice_number
  )
  FROM service_purchases sp
  JOIN services s ON s.id = sp.service_id
  WHERE sp.id = p_purchase;
$$;

CREATE OR REPLACE FUNCTION integration_1c_card_payload(
  p_card uuid,
  p_profile uuid
)
RETURNS jsonb
LANGUAGE sql
STABLE
AS $$
  SELECT jsonb_build_object(
    'objectType', 'club_card',
    'id', c.id,
    'clientId', c.client_id,
    'clientExternalId',
      integration_1c_mapping_external(p_profile, 'client', c.client_id::text),
    'tariffId', c.tariff_id,
    'tariffExternalId',
      integration_1c_mapping_external(p_profile, 'club_card_tariff', c.tariff_id::text),
    'tariffName', c.tariff_name,
    'cardNumber', c.card_number,
    'price', c.price,
    'currency', 'RUB',
    'purchaseDate', c.purchase_date,
    'activationDate', c.activation_date,
    'expiryDate', c.expires_at,
    'statusCode', c.status,
    'statusName', CASE c.status
      WHEN 0 THEN 'sold'
      WHEN 1 THEN 'active'
      WHEN 2 THEN 'frozen'
      WHEN 3 THEN 'expired'
      WHEN 4 THEN 'exhausted'
      WHEN 5 THEN 'blocked'
      WHEN 6 THEN 'closed'
      ELSE 'unknown'
    END,
    'paymentStatusCode', c.payment_status,
    'paymentSource', CASE
      WHEN c.payment_source = 2 THEN 'cash'
      WHEN c.payment_source = 3 THEN 'terminal'
      WHEN c.payment_source = 4 THEN 'external1c'
      WHEN c.payment_source = 6 THEN 'sbp'
      WHEN c.payment_source = 7 THEN 'transfer'
      WHEN c.payment_source = 1 THEN 'account'
      ELSE NULL
    END,
    'services', COALESCE((
      SELECT jsonb_agg(jsonb_build_object(
        'serviceId', ccs.service_id,
        'serviceExternalId',
          integration_1c_mapping_external(p_profile, 'service', ccs.service_id::text),
        'serviceCode', s.code,
        'serviceName', s.name,
        'usageLimitMode', ccs.usage_limit_mode,
        'visitLimit', ccs.visit_limit
      ) ORDER BY ccs.sort_order)
      FROM client_club_card_services ccs
      JOIN services s ON s.id = ccs.service_id
      WHERE ccs.card_id = c.id
    ), '[]'::jsonb)
  )
  FROM client_club_cards c
  WHERE c.id = p_card;
$$;

CREATE OR REPLACE FUNCTION integration_1c_service_rendered_payload(
  p_usage uuid,
  p_profile uuid
)
RETURNS jsonb
LANGUAGE sql
STABLE
AS $$
  SELECT jsonb_build_object(
    'id', su.id,
    'clientId', su.client_id,
    'clientExternalId',
      integration_1c_mapping_external(p_profile, 'client', su.client_id::text),
    'purchaseId', su.purchase_id,
    'purchaseExternalId',
      integration_1c_mapping_external(p_profile, 'subscription', su.purchase_id::text),
    'serviceId', sp.service_id,
    'serviceExternalId',
      integration_1c_mapping_external(p_profile, 'service', sp.service_id::text),
    'serviceCode', s.code,
    'serviceName', s.name,
    'lessonId', su.lesson_id,
    'visitId', su.visit_id,
    'lessonStartAt', COALESCE(l.start_fact_at, l.start_plan_at, su.consumed_at),
    'durationMinutes', COALESCE(
      ts.duration_minutes,
      s.duration_minutes,
      CASE
        WHEN l.start_plan_at IS NOT NULL AND l.finish_plan_at IS NOT NULL
          THEN round(extract(epoch FROM (l.finish_plan_at - l.start_plan_at)) / 60)::integer
        ELSE NULL
      END
    ),
    'trainerId', COALESCE(l.trainer_id, l.instructor_id),
    'trainerName', NULLIF(btrim(concat_ws(' ',
      tr.last_name, tr.first_name, tr.middle_name)), ''),
    'trainerLevel', (
      SELECT max(es.level)
        FROM employee_specializations es
       WHERE es.employee_id = COALESCE(l.trainer_id, l.instructor_id)
    ),
    'trainerExternalId', CASE
      WHEN COALESCE(l.trainer_id, l.instructor_id) IS NULL THEN NULL
      ELSE integration_1c_mapping_external(
        p_profile, 'employee', COALESCE(l.trainer_id, l.instructor_id)::text
      )
    END,
    'groupId', l.group_id,
    'groupExternalId', CASE
      WHEN l.group_id IS NULL THEN NULL
      ELSE integration_1c_mapping_external(p_profile, 'training_group', l.group_id::text)
    END,
    'complexityCoefficient', COALESCE(
      l.complexity_coefficient,
      tgt.complexity_coefficient,
      1.00
    ),
    'consumedAt', su.consumed_at,
    'consumedBy', su.consumed_by
  )
  FROM service_usages su
  JOIN service_purchases sp ON sp.id = su.purchase_id
  JOIN services s ON s.id = sp.service_id
  LEFT JOIN lessons l ON l.id = su.lesson_id
  LEFT JOIN training_slots ts ON ts.id = l.training_slot_id
  LEFT JOIN training_groups tg ON tg.id = l.group_id
  LEFT JOIN training_group_types tgt ON tgt.id = tg.training_group_type_id
  LEFT JOIN users tr ON tr.id = COALESCE(l.trainer_id, l.instructor_id)
  WHERE su.id = p_usage;
$$;

-- ---------------------------------------------------------------------------
-- Триггеры постановки исходящих событий
-- ---------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION integration_1c_users_outbox()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
  v_profile uuid;
  v_operation text;
  v_is_client boolean;
BEGIN
  IF integration_1c_is_suppressed() THEN
    RETURN NEW;
  END IF;

  SELECT EXISTS (
    SELECT 1
      FROM user_roles ur
      JOIN roles r ON r.id = ur.role_id
     WHERE ur.user_id = NEW.id AND r.name = 'client'
  ) INTO v_is_client;
  IF NOT v_is_client THEN
    RETURN NEW;
  END IF;

  IF TG_OP = 'INSERT' THEN
    v_operation := 'create';
  ELSE
    IF OLD.archived_at IS NULL AND NEW.archived_at IS NOT NULL THEN
      v_operation := 'delete';
    ELSIF OLD.archived_at IS NOT NULL AND NEW.archived_at IS NULL THEN
      v_operation := 'update';
    ELSIF (
      OLD.last_name, OLD.first_name, OLD.middle_name, OLD.gender,
      OLD.date_of_birth, OLD.phone, OLD.email, OLD.archived_at
    ) IS NOT DISTINCT FROM (
      NEW.last_name, NEW.first_name, NEW.middle_name, NEW.gender,
      NEW.date_of_birth, NEW.phone, NEW.email, NEW.archived_at
    ) THEN
      RETURN NEW;
    ELSE
      v_operation := 'update';
    END IF;
  END IF;

  v_profile := integration_1c_active_profile('client');
  IF v_profile IS NULL THEN
    RETURN NEW;
  END IF;
  PERFORM integration_1c_enqueue(
    v_profile, 'outgoing', 'client', NEW.id, NULL, v_operation,
    txid_current(), integration_1c_client_payload(NEW.id)
  );
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS integration_1c_users_outbox ON users;
CREATE TRIGGER integration_1c_users_outbox
  AFTER INSERT OR UPDATE ON users
  FOR EACH ROW EXECUTE FUNCTION integration_1c_users_outbox();

CREATE OR REPLACE FUNCTION integration_1c_user_roles_outbox()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
  v_profile uuid;
  v_user_id uuid;
  v_role_id uuid;
  v_operation text;
BEGIN
  IF integration_1c_is_suppressed() THEN
    RETURN COALESCE(NEW, OLD);
  END IF;
  IF TG_OP = 'DELETE' THEN
    v_user_id := OLD.user_id;
    v_role_id := OLD.role_id;
    v_operation := 'delete';
  ELSE
    v_user_id := NEW.user_id;
    v_role_id := NEW.role_id;
    v_operation := 'create';
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM roles r WHERE r.id = v_role_id AND r.name = 'client'
  ) THEN
    RETURN COALESCE(NEW, OLD);
  END IF;
  v_profile := integration_1c_active_profile('client');
  IF v_profile IS NULL THEN
    RETURN COALESCE(NEW, OLD);
  END IF;
  PERFORM integration_1c_enqueue(
    v_profile, 'outgoing', 'client', v_user_id, NULL, v_operation,
    txid_current(), integration_1c_client_payload(v_user_id)
  );
  RETURN COALESCE(NEW, OLD);
END;
$$;

DROP TRIGGER IF EXISTS integration_1c_user_roles_outbox ON user_roles;
CREATE TRIGGER integration_1c_user_roles_outbox
  AFTER INSERT OR DELETE ON user_roles
  FOR EACH ROW EXECUTE FUNCTION integration_1c_user_roles_outbox();

CREATE OR REPLACE FUNCTION integration_1c_payments_outbox()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
  v_profile uuid;
  v_operation text;
BEGIN
  IF integration_1c_is_suppressed() THEN
    RETURN NEW;
  END IF;
  IF TG_OP = 'INSERT' THEN
    IF NEW.status <> 1 THEN
      RETURN NEW;
    END IF;
    v_operation := 'create';
  ELSE
    IF (
      OLD.client_id, OLD.purchase_id, OLD.amount, OLD.currency, OLD.method,
      OLD.source_system, OLD.document_number, OLD.status, OLD.external_id,
      OLD.purpose
    ) IS NOT DISTINCT FROM (
      NEW.client_id, NEW.purchase_id, NEW.amount, NEW.currency, NEW.method,
      NEW.source_system, NEW.document_number, NEW.status, NEW.external_id,
      NEW.purpose
    ) THEN
      RETURN NEW;
    END IF;
    v_operation := 'update';
  END IF;
  v_profile := integration_1c_active_profile('payment');
  IF v_profile IS NULL THEN
    RETURN NEW;
  END IF;
  PERFORM integration_1c_enqueue(
    v_profile, 'outgoing', 'payment', NEW.id, NEW.external_id, v_operation,
    txid_current(), integration_1c_payment_payload(NEW.id, v_profile)
  );
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS integration_1c_payments_outbox ON payments;
CREATE TRIGGER integration_1c_payments_outbox
  AFTER INSERT OR UPDATE ON payments
  FOR EACH ROW EXECUTE FUNCTION integration_1c_payments_outbox();

CREATE OR REPLACE FUNCTION integration_1c_service_purchases_outbox()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
  v_profile uuid;
  v_operation text;
BEGIN
  IF integration_1c_is_suppressed() THEN
    RETURN NEW;
  END IF;
  IF TG_OP = 'INSERT' THEN
    v_operation := 'create';
  ELSIF OLD.status <> 5 AND NEW.status = 5 THEN
    v_operation := 'cancel';
  ELSIF OLD.status <> 6 AND NEW.status = 6 THEN
    v_operation := 'refund';
  ELSIF (
    OLD.client_id, OLD.service_id, OLD.purchase_price, OLD.discount_percent,
    OLD.discount_amount, OLD.final_price, OLD.payment_status, OLD.payment_source,
    OLD.activation_date, OLD.expiry_date, OLD.actual_expiry_date,
    OLD.total_uses, OLD.used_uses, OLD.status, OLD.invoice_number
  ) IS NOT DISTINCT FROM (
    NEW.client_id, NEW.service_id, NEW.purchase_price, NEW.discount_percent,
    NEW.discount_amount, NEW.final_price, NEW.payment_status, NEW.payment_source,
    NEW.activation_date, NEW.expiry_date, NEW.actual_expiry_date,
    NEW.total_uses, NEW.used_uses, NEW.status, NEW.invoice_number
  ) THEN
    RETURN NEW;
  ELSE
    v_operation := 'update';
  END IF;
  v_profile := integration_1c_active_profile('subscription');
  IF v_profile IS NULL THEN
    RETURN NEW;
  END IF;
  PERFORM integration_1c_enqueue(
    v_profile, 'outgoing', 'subscription', NEW.id, NULL, v_operation,
    txid_current(), integration_1c_subscription_payload(NEW.id, v_profile)
  );
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS integration_1c_service_purchases_outbox ON service_purchases;
CREATE TRIGGER integration_1c_service_purchases_outbox
  AFTER INSERT OR UPDATE ON service_purchases
  FOR EACH ROW EXECUTE FUNCTION integration_1c_service_purchases_outbox();

CREATE OR REPLACE FUNCTION integration_1c_service_refunds_outbox()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
  v_profile uuid;
BEGIN
  IF integration_1c_is_suppressed() THEN
    RETURN NEW;
  END IF;
  IF NEW.status <> 2 THEN
    RETURN NEW;
  END IF;
  IF TG_OP = 'UPDATE' AND OLD.status = 2 THEN
    RETURN NEW;
  END IF;
  v_profile := integration_1c_active_profile('refund');
  IF v_profile IS NULL THEN
    RETURN NEW;
  END IF;
  PERFORM integration_1c_enqueue(
    v_profile, 'outgoing', 'refund', NEW.id, NEW.external_id, 'refund',
    txid_current(), integration_1c_refund_payload(NEW.id, v_profile)
  );
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS integration_1c_service_refunds_outbox ON service_refunds;
CREATE TRIGGER integration_1c_service_refunds_outbox
  AFTER INSERT OR UPDATE ON service_refunds
  FOR EACH ROW EXECUTE FUNCTION integration_1c_service_refunds_outbox();

CREATE OR REPLACE FUNCTION integration_1c_club_cards_outbox()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
  v_profile uuid;
  v_operation text;
BEGIN
  IF integration_1c_is_suppressed() THEN
    RETURN NEW;
  END IF;
  IF TG_OP = 'INSERT' THEN
    v_operation := 'create';
  ELSIF OLD.status <> 6 AND NEW.status = 6 THEN
    v_operation := 'cancel';
  ELSIF (
    OLD.client_id, OLD.tariff_id, OLD.tariff_name, OLD.status,
    OLD.purchase_date, OLD.activation_date, OLD.expires_at, OLD.price,
    OLD.payment_status, OLD.payment_source, OLD.card_number
  ) IS NOT DISTINCT FROM (
    NEW.client_id, NEW.tariff_id, NEW.tariff_name, NEW.status,
    NEW.purchase_date, NEW.activation_date, NEW.expires_at, NEW.price,
    NEW.payment_status, NEW.payment_source, NEW.card_number
  ) THEN
    RETURN NEW;
  ELSE
    v_operation := 'update';
  END IF;
  v_profile := integration_1c_active_profile('subscription');
  IF v_profile IS NULL THEN
    RETURN NEW;
  END IF;
  PERFORM integration_1c_enqueue(
    v_profile, 'outgoing', 'subscription', NEW.id, NULL, v_operation,
    txid_current(), integration_1c_card_payload(NEW.id, v_profile)
  );
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS integration_1c_club_cards_outbox ON client_club_cards;
CREATE TRIGGER integration_1c_club_cards_outbox
  AFTER INSERT OR UPDATE ON client_club_cards
  FOR EACH ROW EXECUTE FUNCTION integration_1c_club_cards_outbox();

CREATE OR REPLACE FUNCTION integration_1c_service_usages_outbox()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
  v_profile uuid;
  v_operation text;
BEGIN
  IF integration_1c_is_suppressed() THEN
    RETURN NEW;
  END IF;
  IF TG_OP = 'INSERT' THEN
    IF NEW.status <> 1 THEN
      RETURN NEW;
    END IF;
    v_operation := 'create';
  ELSE
    IF OLD.status = 1 AND NEW.status <> 1 THEN
      v_operation := 'cancel';
    ELSIF OLD.status <> 1 AND NEW.status = 1 THEN
      v_operation := 'create';
    ELSE
      RETURN NEW;
    END IF;
  END IF;
  v_profile := integration_1c_active_profile('service_rendered');
  IF v_profile IS NULL THEN
    RETURN NEW;
  END IF;
  PERFORM integration_1c_enqueue(
    v_profile, 'outgoing', 'service_rendered', NEW.id, NULL, v_operation,
    txid_current(), integration_1c_service_rendered_payload(NEW.id, v_profile)
  );
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS integration_1c_service_usages_outbox ON service_usages;
CREATE TRIGGER integration_1c_service_usages_outbox
  AFTER INSERT OR UPDATE ON service_usages
  FOR EACH ROW EXECUTE FUNCTION integration_1c_service_usages_outbox();

CREATE OR REPLACE FUNCTION integration_1c_partner_companies_outbox()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
  v_profile uuid;
  v_operation text;
BEGIN
  IF integration_1c_is_suppressed() THEN
    RETURN NEW;
  END IF;
  IF TG_OP = 'INSERT' THEN
    v_operation := 'create';
  ELSIF OLD.archived_at IS NULL AND NEW.archived_at IS NOT NULL THEN
    v_operation := 'delete';
  ELSIF (OLD.name, OLD.description, OLD.is_active, OLD.archived_at)
    IS NOT DISTINCT FROM (NEW.name, NEW.description, NEW.is_active, NEW.archived_at) THEN
    RETURN NEW;
  ELSE
    v_operation := 'update';
  END IF;
  v_profile := integration_1c_active_profile('corporate_client');
  IF v_profile IS NULL THEN
    RETURN NEW;
  END IF;
  PERFORM integration_1c_enqueue(
    v_profile, 'outgoing', 'corporate_client', NEW.id, NULL, v_operation,
    txid_current(),
    jsonb_build_object(
      'id', NEW.id,
      'name', NEW.name,
      'description', NEW.description,
      'isActive', NEW.is_active,
      'archived', NEW.archived_at IS NOT NULL
    )
  );
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS integration_1c_partner_companies_outbox ON partner_companies;
CREATE TRIGGER integration_1c_partner_companies_outbox
  AFTER INSERT OR UPDATE ON partner_companies
  FOR EACH ROW EXECUTE FUNCTION integration_1c_partner_companies_outbox();
