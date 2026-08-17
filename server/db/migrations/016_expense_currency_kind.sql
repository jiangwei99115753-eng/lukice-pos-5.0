-- Merchant POS cashbook: multi-currency + income/expense kind.
ALTER TABLE expense_ledger ADD COLUMN IF NOT EXISTS currency TEXT NOT NULL DEFAULT 'LAK';
ALTER TABLE expense_ledger ADD COLUMN IF NOT EXISTS kind TEXT NOT NULL DEFAULT 'expense';

CREATE INDEX IF NOT EXISTS idx_expense_kind_currency ON expense_ledger (kind, currency);
