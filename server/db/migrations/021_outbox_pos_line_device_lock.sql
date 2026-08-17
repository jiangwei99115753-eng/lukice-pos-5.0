-- Drain 5.0 outbox only; ingest lock fields for admin device list.

ALTER TABLE wa_outbox ADD COLUMN IF NOT EXISTS pos_line TEXT NOT NULL DEFAULT '5.0';
CREATE INDEX IF NOT EXISTS idx_wa_outbox_pos_line_status ON wa_outbox (pos_line, status);

ALTER TABLE devices ADD COLUMN IF NOT EXISTS lock_status TEXT;
ALTER TABLE devices ADD COLUMN IF NOT EXISTS fail_count INTEGER;

UPDATE wa_targets SET pos_line = '4.0' WHERE pos_line IS NULL AND shop_key LIKE '4.0:%';
UPDATE wa_targets SET pos_line = '2.0' WHERE pos_line IS NULL AND shop_key LIKE '2.0:%';
UPDATE wa_targets SET pos_line = '5.0' WHERE pos_line IS NULL;
