-- Офлайн-синхронизация и внешние каналы уведомлений.
-- Миграция аддитивная: существующие in-app уведомления, чат и напоминания
-- продолжают работать без изменений. Секреты каналов хранятся только в
-- зашифрованном виде (credentials_encrypted) либо в переменных окружения.

-- ---------------------------------------------------------------------------
-- Офлайн-синхронизация: идемпотентность операций, версии и журнал изменений.
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS offline_sync_operations (
  id                      uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id                 uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  client_operation_id     text NOT NULL,
  entity_type             text NOT NULL,
  entity_id               text,
  operation               text NOT NULL,
  status                  text NOT NULL,
  error_text              text,
  server_version          bigint,
  response                jsonb NOT NULL DEFAULT '{}'::jsonb,
  local_payload           jsonb,
  server_payload          jsonb,
  created_at              timestamptz NOT NULL DEFAULT now(),
  resolved_at             timestamptz,
  resolved_by             uuid REFERENCES users(id),
  resolution              text,
  CONSTRAINT uq_offline_sync_client_operation
    UNIQUE (user_id, client_operation_id),
  CONSTRAINT chk_offline_sync_status
    CHECK (status IN ('applied', 'duplicate', 'conflict', 'rejected', 'resolved')),
  CONSTRAINT chk_offline_sync_operation
    CHECK (operation IN ('create', 'update', 'delete', 'cancel', 'start', 'finish'))
);

CREATE INDEX IF NOT EXISTS idx_offline_sync_operations_user_created
  ON offline_sync_operations (user_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_offline_sync_operations_conflicts
  ON offline_sync_operations (user_id, created_at DESC)
  WHERE status = 'conflict';

CREATE TABLE IF NOT EXISTS offline_entity_versions (
  entity_type             text NOT NULL,
  entity_id               text NOT NULL,
  version                 bigint NOT NULL DEFAULT 1,
  updated_at              timestamptz NOT NULL DEFAULT now(),
  updated_by              uuid REFERENCES users(id),
  PRIMARY KEY (entity_type, entity_id),
  CONSTRAINT chk_offline_entity_version CHECK (version > 0)
);

CREATE TABLE IF NOT EXISTS offline_sync_changes (
  seq                     bigserial PRIMARY KEY,
  entity_type             text NOT NULL,
  entity_id               text NOT NULL,
  operation               text NOT NULL,
  version                 bigint NOT NULL,
  changed_by              uuid REFERENCES users(id),
  changed_at              timestamptz NOT NULL DEFAULT now(),
  payload                 jsonb NOT NULL DEFAULT '{}'::jsonb
);

CREATE INDEX IF NOT EXISTS idx_offline_sync_changes_changed
  ON offline_sync_changes (changed_at DESC);

CREATE TABLE IF NOT EXISTS offline_lesson_facts (
  lesson_id               uuid PRIMARY KEY REFERENCES lessons(id) ON DELETE CASCADE,
  exercise_overrides      jsonb NOT NULL DEFAULT '[]'::jsonb,
  updated_at              timestamptz NOT NULL DEFAULT now(),
  updated_by              uuid REFERENCES users(id)
);

-- Локальный id сообщения, отправленного офлайн: повтор не создаёт дубль.
ALTER TABLE messages
  ADD COLUMN IF NOT EXISTS client_operation_id text;
CREATE UNIQUE INDEX IF NOT EXISTS ux_messages_sender_client_operation
  ON messages (sender_id, client_operation_id)
  WHERE client_operation_id IS NOT NULL;

-- ---------------------------------------------------------------------------
-- Внешние каналы: настройки, шаблоны, предпочтения, устройства и очередь.
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS notification_channel_settings (
  id                      uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  channel                 text NOT NULL UNIQUE,
  enabled                 boolean NOT NULL DEFAULT false,
  test_mode               boolean NOT NULL DEFAULT false,
  provider                text NOT NULL DEFAULT 'none',
  config                  jsonb NOT NULL DEFAULT '{}'::jsonb,
  credentials_encrypted   text,
  credential_env_var      text,
  timeout_seconds         integer NOT NULL DEFAULT 30,
  max_attempts            integer NOT NULL DEFAULT 5,
  batch_size              integer NOT NULL DEFAULT 20,
  retry_base_seconds      integer NOT NULL DEFAULT 60,
  retry_max_seconds       integer NOT NULL DEFAULT 3600,
  rate_limit_per_minute   integer NOT NULL DEFAULT 60,
  daily_limit             integer,
  last_test_at            timestamptz,
  last_test_ok            boolean,
  last_test_message       text,
  created_at              timestamptz NOT NULL DEFAULT now(),
  updated_at              timestamptz NOT NULL DEFAULT now(),
  updated_by              uuid REFERENCES users(id),
  CONSTRAINT chk_notification_channel
    CHECK (channel IN ('email', 'sms', 'push')),
  CONSTRAINT chk_notification_channel_timeout
    CHECK (timeout_seconds BETWEEN 1 AND 300),
  CONSTRAINT chk_notification_channel_attempts
    CHECK (max_attempts BETWEEN 1 AND 20),
  CONSTRAINT chk_notification_channel_batch
    CHECK (batch_size BETWEEN 1 AND 500),
  CONSTRAINT chk_notification_channel_retry
    CHECK (retry_base_seconds >= 1 AND retry_max_seconds >= retry_base_seconds),
  CONSTRAINT chk_notification_channel_rate
    CHECK (rate_limit_per_minute BETWEEN 1 AND 100000),
  CONSTRAINT chk_notification_channel_daily
    CHECK (daily_limit IS NULL OR daily_limit BETWEEN 1 AND 10000000)
);

INSERT INTO notification_channel_settings
  (channel, enabled, provider, config, batch_size, max_attempts)
VALUES
  ('email', false, 'smtp', '{"port":587,"tls":true,"starttls":true,"from_name":"ФитСинтез","reply_to":""}'::jsonb, 20, 5),
  ('sms', false, 'http', '{"method":"POST","headers":{},"success_path":"status","success_values":["ok","accepted","queued"],"external_id_path":"id","auth":{"type":"bearer"}}'::jsonb, 50, 5),
  ('push', false, 'fcm_http_v1', '{}'::jsonb, 100, 5)
ON CONFLICT (channel) DO NOTHING;

CREATE TABLE IF NOT EXISTS notification_templates (
  id                      uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  event_type              text NOT NULL,
  channel                 text NOT NULL,
  locale                  text NOT NULL DEFAULT 'ru',
  subject                 text,
  body                    text NOT NULL,
  html_body               text,
  is_active               boolean NOT NULL DEFAULT true,
  is_default              boolean NOT NULL DEFAULT false,
  version                 integer NOT NULL DEFAULT 1,
  created_at              timestamptz NOT NULL DEFAULT now(),
  updated_at              timestamptz NOT NULL DEFAULT now(),
  updated_by              uuid REFERENCES users(id),
  CONSTRAINT uq_notification_template
    UNIQUE (event_type, channel, locale),
  CONSTRAINT chk_notification_template_channel
    CHECK (channel IN ('email', 'sms', 'push', 'in_app')),
  CONSTRAINT uq_notification_template_default
    UNIQUE (event_type, channel, locale, is_default) DEFERRABLE INITIALLY DEFERRED
);

CREATE TABLE IF NOT EXISTS notification_preferences (
  user_id                       uuid PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
  notifications_enabled         boolean NOT NULL DEFAULT true,
  quiet_hours_start             smallint,
  quiet_hours_end               smallint,
  timezone                      text NOT NULL DEFAULT 'Asia/Yekaterinburg',
  lesson_reminder_minutes       integer,
  service_email_consent         boolean NOT NULL DEFAULT true,
  service_sms_consent           boolean NOT NULL DEFAULT true,
  marketing_email_consent       boolean NOT NULL DEFAULT false,
  marketing_sms_consent         boolean NOT NULL DEFAULT false,
  updated_at                    timestamptz NOT NULL DEFAULT now(),
  updated_by                    uuid REFERENCES users(id),
  CONSTRAINT chk_notification_preferences_quiet
    CHECK (
      (quiet_hours_start IS NULL AND quiet_hours_end IS NULL)
      OR (
        quiet_hours_start BETWEEN 0 AND 23
        AND quiet_hours_end BETWEEN 0 AND 23
      )
    ),
  CONSTRAINT chk_notification_preferences_reminder
    CHECK (lesson_reminder_minutes IS NULL OR lesson_reminder_minutes BETWEEN 5 AND 10080)
);

CREATE TABLE IF NOT EXISTS notification_role_defaults (
  role_name               text NOT NULL,
  event_type              text NOT NULL,
  channel                 text NOT NULL,
  enabled                 boolean NOT NULL DEFAULT false,
  updated_at              timestamptz NOT NULL DEFAULT now(),
  updated_by              uuid REFERENCES users(id),
  PRIMARY KEY (role_name, event_type, channel),
  CONSTRAINT chk_notification_role_defaults_channel
    CHECK (channel IN ('in_app', 'email', 'sms', 'push'))
);

-- Пользовательские переопределения. Нет строки — действует значение роли
-- из notification_role_defaults; нет и его — безопасное значение false,
-- кроме in-app.
CREATE TABLE IF NOT EXISTS notification_channel_preferences (
  user_id                 uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  event_type              text NOT NULL,
  channel                 text NOT NULL,
  enabled                 boolean NOT NULL,
  updated_at              timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (user_id, event_type, channel),
  CONSTRAINT chk_notification_channel_preferences_channel
    CHECK (channel IN ('in_app', 'email', 'sms', 'push'))
);

INSERT INTO notification_role_defaults (role_name, event_type, channel, enabled)
SELECT r.name, e.event_type, c.channel,
       CASE
         WHEN c.channel = 'in_app' THEN true
         WHEN e.event_type = 'lesson_reminder' AND c.channel = 'push' THEN true
         WHEN e.event_type IN ('lesson_cancelled', 'lesson_rescheduled',
                               'lesson_room_changed', 'chat_message') AND c.channel = 'push' THEN true
         WHEN e.event_type IN ('login_lead', 'slot_booking', 'integration_1c_error',
                               'group_announcement') AND c.channel = 'email'
              AND r.name IN ('admin', 'manager') THEN true
         ELSE false
       END
  FROM (VALUES ('admin'), ('manager'), ('trainer'), ('instructor'), ('client')) AS r(name)
 CROSS JOIN (VALUES
   ('lesson_scheduled'), ('lesson_cancelled'), ('lesson_rescheduled'),
   ('lesson_room_changed'), ('lesson_reminder'), ('closure_cancelled'),
   ('group_announcement'), ('slot_booking'), ('login_lead'), ('chat_message'),
   ('integration_1c_error'), ('other')
 ) AS e(event_type)
 CROSS JOIN (VALUES ('in_app'), ('email'), ('sms'), ('push')) AS c(channel)
ON CONFLICT (role_name, event_type, channel) DO NOTHING;

-- Шаблоны по умолчанию: событие работает сразу после включения канала,
-- а администратор может отредактировать текст без изменения кода.
INSERT INTO notification_templates
  (event_type, channel, locale, subject, body, html_body, is_active, is_default)
SELECT e.event_type, c.channel, 'ru',
       CASE WHEN c.channel = 'email' THEN '{{title}}' ELSE NULL END,
       CASE
         WHEN e.event_type = 'lesson_reminder' AND c.channel = 'push'
           THEN '{{client_name}}, напоминание: {{lesson_title}} в {{training_time}}'
         ELSE '{{body}}'
       END,
       CASE
         WHEN c.channel = 'email'
           THEN '<p>{{body}}</p>'
         ELSE NULL
       END,
       true, true
  FROM (VALUES
    ('lesson_scheduled'), ('lesson_cancelled'), ('lesson_rescheduled'),
    ('lesson_room_changed'), ('lesson_reminder'), ('closure_cancelled'),
    ('group_announcement'), ('slot_booking'), ('login_lead'), ('chat_message'),
    ('integration_1c_error'), ('other')
  ) AS e(event_type)
 CROSS JOIN (VALUES ('email'), ('sms'), ('push')) AS c(channel)
ON CONFLICT (event_type, channel, locale) DO NOTHING;

CREATE TABLE IF NOT EXISTS notification_devices (
  id                      uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id                 uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  platform                text NOT NULL,
  token_hash              text NOT NULL,
  token_encrypted         text NOT NULL,
  app_version             text,
  is_active               boolean NOT NULL DEFAULT true,
  last_seen_at            timestamptz NOT NULL DEFAULT now(),
  created_at              timestamptz NOT NULL DEFAULT now(),
  updated_at              timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT chk_notification_device_platform
    CHECK (platform IN ('android', 'ios', 'web')),
  CONSTRAINT uq_notification_device_token UNIQUE (token_hash)
);

CREATE INDEX IF NOT EXISTS idx_notification_devices_user
  ON notification_devices (user_id) WHERE is_active;

CREATE TABLE IF NOT EXISTS notification_campaigns (
  id                      uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  group_id                uuid NOT NULL REFERENCES analytic_groups(id) ON DELETE CASCADE,
  analytic_mailing_id     uuid REFERENCES analytic_group_mailings(id) ON DELETE SET NULL,
  title                   text NOT NULL,
  body                    text NOT NULL,
  channels                text[] NOT NULL DEFAULT ARRAY['in_app'],
  status                  text NOT NULL DEFAULT 'draft',
  filters                 jsonb NOT NULL DEFAULT '{}'::jsonb,
  recipients_count        integer NOT NULL DEFAULT 0,
  in_app_count            integer NOT NULL DEFAULT 0,
  email_count             integer NOT NULL DEFAULT 0,
  sms_count               integer NOT NULL DEFAULT 0,
  push_count              integer NOT NULL DEFAULT 0,
  sent_count              integer NOT NULL DEFAULT 0,
  delivered_count         integer NOT NULL DEFAULT 0,
  failed_count            integer NOT NULL DEFAULT 0,
  suppressed_count        integer NOT NULL DEFAULT 0,
  scheduled_at            timestamptz,
  started_at              timestamptz,
  completed_at            timestamptz,
  cancelled_at            timestamptz,
  created_by              uuid REFERENCES users(id),
  created_at              timestamptz NOT NULL DEFAULT now(),
  updated_at              timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT chk_notification_campaign_status
    CHECK (status IN ('draft', 'scheduled', 'sending', 'completed', 'cancelled', 'failed')),
  CONSTRAINT chk_notification_campaign_channels
    CHECK (
      channels <@ ARRAY['in_app', 'email', 'sms', 'push']::text[]
      AND cardinality(channels) > 0
    ),
  CONSTRAINT chk_notification_campaign_counts
    CHECK (recipients_count >= 0 AND sent_count >= 0 AND failed_count >= 0 AND suppressed_count >= 0)
);

CREATE INDEX IF NOT EXISTS idx_notification_campaigns_group
  ON notification_campaigns (group_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_notification_campaigns_schedule
  ON notification_campaigns (status, scheduled_at)
  WHERE status IN ('scheduled', 'sending');

CREATE TABLE IF NOT EXISTS notification_campaign_recipients (
  campaign_id             uuid NOT NULL REFERENCES notification_campaigns(id) ON DELETE CASCADE,
  user_id                 uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  channels                text[] NOT NULL DEFAULT '{}'::text[],
  created_at              timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (campaign_id, user_id)
);

CREATE TABLE IF NOT EXISTS notification_deliveries (
  id                      uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  event_type              text NOT NULL,
  recipient_user_id       uuid REFERENCES users(id) ON DELETE SET NULL,
  channel                 text NOT NULL,
  template_code           text NOT NULL,
  event_key               text NOT NULL,
  dedupe_key              text NOT NULL,
  recipient_masked        text,
  payload                 jsonb NOT NULL DEFAULT '{}'::jsonb,
  status                  text NOT NULL DEFAULT 'pending',
  attempt_count           integer NOT NULL DEFAULT 0,
  next_retry_at           timestamptz NOT NULL DEFAULT now(),
  last_error              text,
  error_code              text,
  external_id             text,
  correlation_id          uuid NOT NULL DEFAULT gen_random_uuid(),
  campaign_id             uuid REFERENCES notification_campaigns(id) ON DELETE SET NULL,
  device_id               uuid REFERENCES notification_devices(id) ON DELETE SET NULL,
  rate_limit_key          text NOT NULL DEFAULT 'default',
  http_status             integer,
  lease_until             timestamptz,
  sent_at                 timestamptz,
  delivered_at            timestamptz,
  created_at              timestamptz NOT NULL DEFAULT now(),
  updated_at              timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT uq_notification_delivery_dedupe UNIQUE (dedupe_key),
  CONSTRAINT chk_notification_delivery_channel
    CHECK (channel IN ('email', 'sms', 'push')),
  CONSTRAINT chk_notification_delivery_status
    CHECK (status IN (
      'pending', 'processing', 'sent', 'delivered', 'failed',
      'dead_letter', 'cancelled', 'suppressed'
    ))
);

CREATE INDEX IF NOT EXISTS idx_notification_deliveries_claim
  ON notification_deliveries (channel, status, next_retry_at)
  WHERE status IN ('pending', 'failed');
CREATE INDEX IF NOT EXISTS idx_notification_deliveries_lease
  ON notification_deliveries (lease_until) WHERE status = 'processing';
CREATE INDEX IF NOT EXISTS idx_notification_deliveries_filter
  ON notification_deliveries (created_at DESC, channel, status, event_type);
CREATE INDEX IF NOT EXISTS idx_notification_deliveries_campaign
  ON notification_deliveries (campaign_id) WHERE campaign_id IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_notification_deliveries_user
  ON notification_deliveries (recipient_user_id, created_at DESC);

-- Ежедневные счётчики для лимитов канала. Счётчик обновляется при claim,
-- поэтому ограничение действует даже при нескольких экземплярах воркера.
CREATE TABLE IF NOT EXISTS notification_channel_usage (
  channel                 text NOT NULL,
  day                     date NOT NULL,
  sent_count              integer NOT NULL DEFAULT 0,
  PRIMARY KEY (channel, day)
);

-- Права администратора на новый ресурс. Новые установки получают права из
-- PermissionSeeder, а здесь дополняем только уже заполненную матрицу.
INSERT INTO role_permissions (role_name, permission, allowed)
SELECT 'admin', permission, true
  FROM (
    VALUES
      ('notification_channels.view'), ('notification_channels.create'),
      ('notification_channels.edit'), ('notification_channels.archive')
  ) AS defaults(permission)
 WHERE EXISTS (SELECT 1 FROM role_permissions LIMIT 1)
ON CONFLICT (role_name, permission) DO NOTHING;

COMMENT ON TABLE offline_sync_operations IS
  'Идемпотентные результаты push-операций офлайн-клиента; конфликты хранятся здесь же';
COMMENT ON TABLE notification_deliveries IS
  'Исходящая очередь Email/SMS/Push: transactional outbox и журнал доставки';
COMMENT ON COLUMN notification_deliveries.dedupe_key IS
  'Ключ идемпотентности: событие + получатель/устройство + канал + шаблон/этап';
