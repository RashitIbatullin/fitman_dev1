-- Этап 2: рабочая карточка заявки на пробное занятие.
--
-- Аддитивная миграция: старые поля не удаляются, статус 1 («обработана»)
-- сохраняет смысл и становится «связались». Backfill идемпотентный:
-- история создаётся только для заявок без события created.

ALTER TABLE login_leads
  ADD COLUMN IF NOT EXISTS assignee_id UUID REFERENCES users(id),
  ADD COLUMN IF NOT EXISTS client_id UUID REFERENCES users(id),
  ADD COLUMN IF NOT EXISTS trial_slot_id UUID REFERENCES training_slots(id)
    ON DELETE SET NULL,
  ADD COLUMN IF NOT EXISTS trial_lesson_id UUID REFERENCES lessons(id)
    ON DELETE SET NULL,
  ADD COLUMN IF NOT EXISTS next_contact_at TIMESTAMPTZ,
  ADD COLUMN IF NOT EXISTS status_changed_at TIMESTAMPTZ,
  ADD COLUMN IF NOT EXISTS status_changed_by UUID REFERENCES users(id),
  ADD COLUMN IF NOT EXISTS updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW();

-- Новые статусы: 0 новая, 1 связались, 2 записан на пробное,
-- 3 пришёл, 4 купил, 5 отказ.
ALTER TABLE login_leads
  DROP CONSTRAINT IF EXISTS login_leads_status_check;
ALTER TABLE login_leads
  ADD CONSTRAINT login_leads_status_check CHECK (status BETWEEN 0 AND 5);

-- Старый «обработан» означал, что менеджер уже связался с клиентом.
-- Назначаем его ответственным, чтобы не потерять историю.
UPDATE login_leads
   SET assignee_id = processed_by,
       status_changed_at = COALESCE(processed_at, created_at),
       status_changed_by = processed_by
 WHERE status = 1
   AND processed_by IS NOT NULL
   AND assignee_id IS NULL;

UPDATE login_leads
   SET status_changed_at = COALESCE(processed_at, created_at)
 WHERE status = 1
   AND status_changed_at IS NULL;

CREATE INDEX IF NOT EXISTS login_leads_created_idx
  ON login_leads (created_at DESC);
CREATE INDEX IF NOT EXISTS login_leads_assignee_idx
  ON login_leads (assignee_id, created_at DESC);
CREATE INDEX IF NOT EXISTS login_leads_next_contact_idx
  ON login_leads (next_contact_at)
  WHERE next_contact_at IS NOT NULL;
CREATE INDEX IF NOT EXISTS login_leads_phone_idx
  ON login_leads (phone);
CREATE INDEX IF NOT EXISTS login_leads_client_idx
  ON login_leads (client_id)
  WHERE client_id IS NOT NULL;

-- История действий и комментарии. Отдельная таблица, чтобы карточка
-- показывала полный след работы, а не только последнее состояние.
CREATE TABLE IF NOT EXISTS login_lead_events (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  lead_id UUID NOT NULL REFERENCES login_leads(id) ON DELETE CASCADE,
  type TEXT NOT NULL CHECK (type IN (
    'created',
    'status_changed',
    'assignee_changed',
    'comment',
    'contact_scheduled',
    'trial_booked',
    'converted',
    'processed'
  )),
  body TEXT NOT NULL DEFAULT '',
  old_status SMALLINT,
  new_status SMALLINT,
  actor_id UUID REFERENCES users(id),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS login_lead_events_lead_idx
  ON login_lead_events (lead_id, created_at DESC);

COMMENT ON TABLE login_leads IS
  'Заявки на пробное занятие со страницы входа';
COMMENT ON COLUMN login_leads.status IS
  '0 новая, 1 связались, 2 записан на пробное, 3 пришёл, 4 купил, 5 отказ';
COMMENT ON COLUMN login_leads.assignee_id IS
  'Ответственный менеджер';
COMMENT ON COLUMN login_leads.client_id IS
  'Клиент, созданный или привязанный при конверсии';
COMMENT ON COLUMN login_leads.trial_slot_id IS
  'Слот записи на пробное занятие';
COMMENT ON COLUMN login_leads.trial_lesson_id IS
  'Конкретное занятие записи на пробное';
COMMENT ON COLUMN login_leads.next_contact_at IS
  'Дата следующего контакта с клиентом';
COMMENT ON TABLE login_lead_events IS
  'История заявки: статусы, назначения, комментарии, запись и конверсия';

-- Старые заявки получают событие создания, чтобы история не начиналась
-- с пустого места. Повторный запуск не создаёт дублей.
INSERT INTO login_lead_events (lead_id, type, body, new_status, created_at)
SELECT l.id,
       'created',
       'Заявка получена с публичной страницы',
       l.status,
       l.created_at
  FROM login_leads l
 WHERE NOT EXISTS (
   SELECT 1
     FROM login_lead_events e
    WHERE e.lead_id = l.id
      AND e.type = 'created'
 );

-- Ссылка из уведомления на заявку: переход в карточку из колокольчика.
ALTER TABLE notifications
  ADD COLUMN IF NOT EXISTS lead_id UUID REFERENCES login_leads(id)
    ON DELETE CASCADE;

CREATE INDEX IF NOT EXISTS idx_notifications_lead
  ON notifications (lead_id)
  WHERE lead_id IS NOT NULL;

COMMENT ON COLUMN notifications.lead_id IS
  'Заявка, к которой относится уведомление (переход в карточку)';
