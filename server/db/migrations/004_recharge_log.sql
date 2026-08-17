-- RechargeLog ingested from 5.0 Sheet (append-only history).

CREATE TABLE IF NOT EXISTS recharge_log (
  id                 TEXT PRIMARY KEY,
  user_id            TEXT,
  phone              TEXT,
  display_name       TEXT,
  amount             NUMERIC,
  days_added         NUMERIC,
  expires_at_before  TIMESTAMPTZ,
  expires_at_after   TIMESTAMPTZ,
  operator_phone     TEXT,
  operator_user_id   TEXT,
  note               TEXT,
  created_at         TIMESTAMPTZ,
  device_id          TEXT,
  machine_no         TEXT,
  ops_fee_amount     NUMERIC,
  op_type            TEXT,
  synced_at          TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_recharge_log_created ON recharge_log (created_at DESC);
CREATE INDEX IF NOT EXISTS idx_recharge_log_phone ON recharge_log (phone);
