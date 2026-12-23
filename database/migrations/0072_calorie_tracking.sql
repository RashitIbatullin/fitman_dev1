-- Учёт калорий: записи клиента о потреблённых и затраченных калориях.
CREATE TABLE IF NOT EXISTS calorie_tracking_entries (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    date TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    training VARCHAR(255) NOT NULL DEFAULT '',
    consumed INTEGER NOT NULL DEFAULT 0 CHECK (consumed >= 0),
    burned INTEGER NOT NULL DEFAULT 0 CHECK (burned >= 0),
    company_id UUID DEFAULT '00000000-0000-0000-0000-000000000000',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    created_by UUID REFERENCES users(id),
    updated_by UUID REFERENCES users(id),
    archived_at TIMESTAMPTZ,
    archived_by UUID REFERENCES users(id)
);

CREATE INDEX IF NOT EXISTS idx_calorie_tracking_entries_user_date
    ON calorie_tracking_entries (user_id, date DESC)
    WHERE archived_at IS NULL;
