-- 一套 5.0 PG：ingest 2.0/4.0/5.0 时用 pos_line 区分，PK 仍是原 id（非写线 ingest 会加 line 前缀）。

ALTER TABLE users ADD COLUMN IF NOT EXISTS pos_line TEXT NOT NULL DEFAULT '5.0';
ALTER TABLE devices ADD COLUMN IF NOT EXISTS pos_line TEXT NOT NULL DEFAULT '5.0';
ALTER TABLE sales_ledger ADD COLUMN IF NOT EXISTS pos_line TEXT NOT NULL DEFAULT '5.0';
ALTER TABLE expense_ledger ADD COLUMN IF NOT EXISTS pos_line TEXT NOT NULL DEFAULT '5.0';
ALTER TABLE fx_exchange_ledger ADD COLUMN IF NOT EXISTS pos_line TEXT NOT NULL DEFAULT '5.0';
ALTER TABLE settlement_obligation ADD COLUMN IF NOT EXISTS pos_line TEXT NOT NULL DEFAULT '5.0';
ALTER TABLE settlement_batch ADD COLUMN IF NOT EXISTS pos_line TEXT NOT NULL DEFAULT '5.0';
ALTER TABLE settlement_line ADD COLUMN IF NOT EXISTS pos_line TEXT NOT NULL DEFAULT '5.0';
ALTER TABLE merchant_billing ADD COLUMN IF NOT EXISTS pos_line TEXT NOT NULL DEFAULT '5.0';
ALTER TABLE recharge_log ADD COLUMN IF NOT EXISTS pos_line TEXT NOT NULL DEFAULT '5.0';
ALTER TABLE wa_targets ADD COLUMN IF NOT EXISTS pos_line TEXT NOT NULL DEFAULT '5.0';
ALTER TABLE error_events ADD COLUMN IF NOT EXISTS pos_line TEXT NOT NULL DEFAULT '5.0';

CREATE INDEX IF NOT EXISTS idx_users_pos_line ON users (pos_line);
CREATE INDEX IF NOT EXISTS idx_devices_pos_line ON devices (pos_line);
CREATE INDEX IF NOT EXISTS idx_sales_pos_line ON sales_ledger (pos_line, created_at);
CREATE INDEX IF NOT EXISTS idx_expense_pos_line ON expense_ledger (pos_line, business_date);
CREATE INDEX IF NOT EXISTS idx_fx_pos_line ON fx_exchange_ledger (pos_line);
CREATE INDEX IF NOT EXISTS idx_settlement_obl_pos_line ON settlement_obligation (pos_line);
CREATE INDEX IF NOT EXISTS idx_settlement_batch_pos_line ON settlement_batch (pos_line);
CREATE INDEX IF NOT EXISTS idx_merchant_billing_pos_line ON merchant_billing (pos_line);
CREATE INDEX IF NOT EXISTS idx_wa_targets_pos_line ON wa_targets (pos_line);
CREATE INDEX IF NOT EXISTS idx_error_events_pos_line ON error_events (pos_line);
