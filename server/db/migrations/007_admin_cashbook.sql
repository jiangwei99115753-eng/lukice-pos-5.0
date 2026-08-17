-- Admin company cashbook: device/printer/paper sales, repairs, and other income/expense.
-- Independent from merchant POS expense_ledger (Sheet ingest).

CREATE TABLE IF NOT EXISTS admin_cashbook (
  id               TEXT PRIMARY KEY,
  kind             TEXT NOT NULL CHECK (kind IN ('income', 'expense')),
  category         TEXT NOT NULL,
  item_name        TEXT NOT NULL DEFAULT '',
  qty              NUMERIC,
  unit_price       NUMERIC,
  amount           NUMERIC NOT NULL,
  currency         TEXT NOT NULL DEFAULT 'LAK',
  payment_method   TEXT NOT NULL DEFAULT 'Cash',
  business_date    DATE NOT NULL DEFAULT CURRENT_DATE,
  merchant_phone   TEXT,
  merchant_name    TEXT,
  note             TEXT NOT NULL DEFAULT '',
  actor_id         TEXT,
  actor_role       TEXT,
  voided_at        TIMESTAMPTZ,
  created_at       TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at       TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_admin_cashbook_date ON admin_cashbook (business_date DESC, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_admin_cashbook_kind ON admin_cashbook (kind, category);
CREATE INDEX IF NOT EXISTS idx_admin_cashbook_phone ON admin_cashbook (merchant_phone);
CREATE INDEX IF NOT EXISTS idx_admin_cashbook_voided ON admin_cashbook (voided_at);
