-- Company billing rates. Admin SoT is PG (not Sheet AdminConfig).
-- Recharge UI: month package (default 6 months) or year (12 months).

CREATE TABLE IF NOT EXISTS billing_config (
  key        TEXT PRIMARY KEY,
  value      TEXT NOT NULL DEFAULT '',
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

INSERT INTO billing_config (key, value) VALUES
  ('BILLING_UNIT_AMOUNT', '100000'),
  ('BILLING_UNIT_DAYS', '30'),
  ('BILLING_MONTH_MONTHS', '6'),
  ('BILLING_MONTH_AMOUNT', '600000'),
  ('BILLING_YEAR_MONTHS', '12'),
  ('BILLING_YEAR_AMOUNT', '1000000'),
  ('BILLING_GRACE_DAYS', '3'),
  ('BILLING_TRIAL_DAYS', '30'),
  ('BILLING_LEGACY_GRANT_DAYS', '365'),
  ('BILLING_EXEMPT_PHONES', ''),
  ('BILLING_OPERATOR_PHONES', '')
ON CONFLICT (key) DO NOTHING;
