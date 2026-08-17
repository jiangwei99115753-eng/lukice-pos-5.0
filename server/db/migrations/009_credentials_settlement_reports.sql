-- C: merchant credentials live in PG (SoT) and are pushed to Sheet for POS login.
ALTER TABLE users ADD COLUMN IF NOT EXISTS password_salt TEXT;
ALTER TABLE users ADD COLUMN IF NOT EXISTS password_hash TEXT;
ALTER TABLE users ADD COLUMN IF NOT EXISTS password_updated_at TIMESTAMPTZ;

-- D: supplier settlement ingest (POS 代结, not Z-close).
CREATE TABLE IF NOT EXISTS settlement_obligation (
  id              TEXT PRIMARY KEY,
  sale_id         TEXT,
  sale_item_id    TEXT,
  order_no        TEXT,
  product_id      TEXT,
  product_name    TEXT,
  qty             NUMERIC,
  sold_at         TIMESTAMPTZ,
  supplier_name   TEXT,
  default_cost    NUMERIC,
  settled_qty     NUMERIC,
  status          TEXT,
  user_id         TEXT,
  owner_user_id   TEXT,
  device_id       TEXT,
  created_at      TIMESTAMPTZ,
  updated_at      TIMESTAMPTZ,
  synced_at       TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_settlement_obl_owner ON settlement_obligation (owner_user_id, status);
CREATE INDEX IF NOT EXISTS idx_settlement_obl_supplier ON settlement_obligation (supplier_name);

CREATE TABLE IF NOT EXISTS settlement_batch (
  id              TEXT PRIMARY KEY,
  user_id         TEXT,
  owner_user_id   TEXT,
  device_id       TEXT,
  supplier_name   TEXT,
  settle_date     DATE,
  payment_method  TEXT,
  status          TEXT,
  total_amount    NUMERIC,
  expense_id      TEXT,
  note            TEXT,
  created_by      TEXT,
  created_at      TIMESTAMPTZ,
  uploaded_at     TIMESTAMPTZ,
  synced_at       TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_settlement_batch_owner ON settlement_batch (owner_user_id, settle_date);

CREATE TABLE IF NOT EXISTS settlement_line (
  id                 TEXT PRIMARY KEY,
  batch_id           TEXT,
  obligation_id      TEXT,
  sale_id            TEXT,
  sale_item_id       TEXT,
  product_id         TEXT,
  product_name       TEXT,
  settle_qty         NUMERIC,
  settle_unit_price  NUMERIC,
  settle_amount      NUMERIC,
  supplier_name      TEXT,
  user_id            TEXT,
  owner_user_id      TEXT,
  status             TEXT,
  created_at         TIMESTAMPTZ,
  uploaded_at        TIMESTAMPTZ,
  synced_at          TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_settlement_line_batch ON settlement_line (batch_id);
