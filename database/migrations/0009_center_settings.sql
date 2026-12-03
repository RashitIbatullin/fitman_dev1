-- Настройки центра: часовой пояс, в котором отображается расписание.
CREATE TABLE IF NOT EXISTS center_settings (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  singleton BOOLEAN NOT NULL DEFAULT TRUE UNIQUE CHECK (singleton),
  timezone TEXT NOT NULL DEFAULT 'Asia/Yekaterinburg',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_by UUID
);

INSERT INTO center_settings (timezone)
SELECT 'Asia/Yekaterinburg'
WHERE NOT EXISTS (SELECT 1 FROM center_settings);
