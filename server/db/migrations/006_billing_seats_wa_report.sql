-- Per-device billing seats + WA daily/monthly flags + report scheduler settings.

UPDATE merchant_billing SET device_id = '' WHERE device_id IS NULL;
ALTER TABLE merchant_billing ALTER COLUMN device_id SET DEFAULT '';
ALTER TABLE merchant_billing ALTER COLUMN device_id SET NOT NULL;

DELETE FROM merchant_billing a
USING merchant_billing b
WHERE a.ctid < b.ctid
  AND a.user_id = b.user_id
  AND a.device_id = b.device_id;

ALTER TABLE merchant_billing DROP CONSTRAINT IF EXISTS merchant_billing_pkey;
ALTER TABLE merchant_billing ADD PRIMARY KEY (user_id, device_id);

ALTER TABLE wa_targets ADD COLUMN IF NOT EXISTS send_daily BOOLEAN NOT NULL DEFAULT true;
ALTER TABLE wa_targets ADD COLUMN IF NOT EXISTS send_monthly BOOLEAN NOT NULL DEFAULT true;

CREATE TABLE IF NOT EXISTS wa_report_settings (
  id TEXT PRIMARY KEY DEFAULT 'default',
  enabled BOOLEAN NOT NULL DEFAULT true,
  hour INTEGER NOT NULL DEFAULT 23,
  time_zone TEXT NOT NULL DEFAULT 'Asia/Vientiane',
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
INSERT INTO wa_report_settings (id) VALUES ('default') ON CONFLICT DO NOTHING;
