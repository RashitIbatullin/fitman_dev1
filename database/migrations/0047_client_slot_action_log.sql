-- Журнал действий клиента по записи на слот.
--
-- Ограничивает «тыканье»: записаться/отменить можно не чаще одного
-- раза в час по всем тренерам и слотам.

CREATE TABLE IF NOT EXISTS client_slot_action_log (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  client_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  slot_id UUID REFERENCES training_slots(id) ON DELETE SET NULL,
  action VARCHAR(20) NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_client_slot_action_log_client
  ON client_slot_action_log (client_id, created_at DESC);
