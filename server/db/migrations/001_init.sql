-- Lukice POS 5.0 — initial schema
-- Mirrors Apps Script sheet ledgers as the central read store, plus 5.0 additions
-- (is_test flag, admin sessions, audit, idempotency, error events, WA outbox).

CREATE TABLE IF NOT EXISTS schema_migrations (
  id           TEXT PRIMARY KEY,
  applied_at   TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- ---------------------------------------------------------------------------
-- Source-of-truth mirrors (ingested from Google Sheets; server treats as read)
-- ---------------------------------------------------------------------------

CREATE TABLE IF NOT EXISTS users (
  id                    TEXT PRIMARY KEY,
  phone                 TEXT,
  display_name          TEXT,
  role                  TEXT,
  user_status           TEXT,
  allowed_menu_prefixes TEXT,
  pos_mode              TEXT,
  max_extra_devices     INTEGER NOT NULL DEFAULT 0,
  max_extra_staff       INTEGER NOT NULL DEFAULT 0,
  owner_user_id         TEXT,
  job_title             TEXT,
  created_at            TIMESTAMPTZ,
  updated_at            TIMESTAMPTZ,
  synced_at             TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_users_owner ON users (owner_user_id);
CREATE INDEX IF NOT EXISTS idx_users_role ON users (role);

CREATE TABLE IF NOT EXISTS devices (
  id                 TEXT PRIMARY KEY,
  user_id            TEXT,
  phone              TEXT,
  device_id          TEXT,
  platform           TEXT,
  manufacturer       TEXT,
  model              TEXT,
  app_version        TEXT,
  p9_match           TEXT,
  device_status      TEXT,
  owner_user_id      TEXT,
  machine_no         TEXT,
  is_primary_device  BOOLEAN,
  last_validated_at  TIMESTAMPTZ,
  created_at         TIMESTAMPTZ,
  updated_at         TIMESTAMPTZ,
  synced_at          TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_devices_owner ON devices (owner_user_id);
CREATE INDEX IF NOT EXISTS idx_devices_user ON devices (user_id);

CREATE TABLE IF NOT EXISTS sales_ledger (
  id                TEXT PRIMARY KEY,
  event_type        TEXT,
  original_sale_id  TEXT,
  device_id         TEXT,
  user_id           TEXT,
  owner_user_id     TEXT,
  local_id          TEXT,
  order_no          TEXT,
  items_json        JSONB,
  quantity          NUMERIC,
  subtotal          NUMERIC,
  discount_type     TEXT,
  discount_value    NUMERIC,
  discount          NUMERIC,
  total             NUMERIC,
  payment_method    TEXT,
  received_amount   NUMERIC,
  change_amount     NUMERIC,
  vip_user_id       TEXT,
  vip_number        TEXT,
  note              TEXT,
  reason            TEXT,
  created_by        TEXT,
  created_at        TIMESTAMPTZ,
  uploaded_at       TIMESTAMPTZ,
  machine_no        TEXT,
  is_test           BOOLEAN NOT NULL DEFAULT false,
  synced_at         TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_sales_owner_created ON sales_ledger (owner_user_id, created_at);
CREATE INDEX IF NOT EXISTS idx_sales_is_test ON sales_ledger (is_test);
CREATE INDEX IF NOT EXISTS idx_sales_created ON sales_ledger (created_at);

CREATE TABLE IF NOT EXISTS expense_ledger (
  id              TEXT PRIMARY KEY,
  device_id       TEXT,
  user_id         TEXT,
  owner_user_id   TEXT,
  business_date   DATE,
  type            TEXT,
  category        TEXT,
  amount          NUMERIC,
  payment_method  TEXT,
  note            TEXT,
  source          TEXT,
  source_id       TEXT,
  supplier_name   TEXT,
  created_by      TEXT,
  created_at      TIMESTAMPTZ,
  uploaded_at     TIMESTAMPTZ,
  machine_no      TEXT,
  is_test         BOOLEAN NOT NULL DEFAULT false,
  synced_at       TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_expense_owner_date ON expense_ledger (owner_user_id, business_date);
CREATE INDEX IF NOT EXISTS idx_expense_is_test ON expense_ledger (is_test);

CREATE TABLE IF NOT EXISTS fx_exchange_ledger (
  id                    TEXT PRIMARY KEY,
  event_type            TEXT,
  original_exchange_id  TEXT,
  device_id             TEXT,
  user_id               TEXT,
  owner_user_id         TEXT,
  business_date         DATE,
  from_currency         TEXT,
  from_amount           NUMERIC,
  to_currency           TEXT,
  to_amount             NUMERIC,
  from_rate_to_lak      NUMERIC,
  to_rate_to_lak        NUMERIC,
  rate_source           TEXT,
  note                  TEXT,
  reason                TEXT,
  created_by            TEXT,
  created_at            TIMESTAMPTZ,
  uploaded_at           TIMESTAMPTZ,
  machine_no            TEXT,
  is_test               BOOLEAN NOT NULL DEFAULT false,
  synced_at             TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_fx_owner_date ON fx_exchange_ledger (owner_user_id, business_date);
CREATE INDEX IF NOT EXISTS idx_fx_is_test ON fx_exchange_ledger (is_test);

CREATE TABLE IF NOT EXISTS vip_users (
  id                TEXT PRIMARY KEY,
  code              TEXT,
  name              TEXT,
  discount_percent  NUMERIC,
  status            TEXT,
  created_at        TIMESTAMPTZ,
  updated_at        TIMESTAMPTZ,
  synced_at         TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- ---------------------------------------------------------------------------
-- Sync bookkeeping
-- ---------------------------------------------------------------------------

CREATE TABLE IF NOT EXISTS sync_state (
  source        TEXT PRIMARY KEY,      -- e.g. 'SalesLedger'
  last_run_at   TIMESTAMPTZ,
  last_ok_at    TIMESTAMPTZ,
  rows_seen     INTEGER NOT NULL DEFAULT 0,
  rows_upserted INTEGER NOT NULL DEFAULT 0,
  last_error    TEXT
);

-- ---------------------------------------------------------------------------
-- Management app auth
-- ---------------------------------------------------------------------------

CREATE TABLE IF NOT EXISTS admin_sessions (
  token_hash    TEXT PRIMARY KEY,
  user_id       TEXT NOT NULL,
  role          TEXT NOT NULL,
  is_super      BOOLEAN NOT NULL DEFAULT false,
  test_mode     BOOLEAN NOT NULL DEFAULT false,
  created_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
  expires_at    TIMESTAMPTZ NOT NULL,
  last_seen_at  TIMESTAMPTZ
);
CREATE INDEX IF NOT EXISTS idx_admin_sessions_expires ON admin_sessions (expires_at);

-- ---------------------------------------------------------------------------
-- Cross-cutting: audit, idempotency, error events, WA outbox
-- ---------------------------------------------------------------------------

CREATE TABLE IF NOT EXISTS audit_log (
  id           BIGSERIAL PRIMARY KEY,
  at           TIMESTAMPTZ NOT NULL DEFAULT now(),
  actor_id     TEXT,
  actor_role   TEXT,
  is_test      BOOLEAN NOT NULL DEFAULT false,
  action       TEXT NOT NULL,
  target       TEXT,
  ip           TEXT,
  detail       JSONB
);
CREATE INDEX IF NOT EXISTS idx_audit_at ON audit_log (at);
CREATE INDEX IF NOT EXISTS idx_audit_actor ON audit_log (actor_id);

CREATE TABLE IF NOT EXISTS idempotency_keys (
  key          TEXT PRIMARY KEY,
  scope        TEXT NOT NULL,
  status       INTEGER,
  response     JSONB,
  created_at   TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_idempotency_created ON idempotency_keys (created_at);

CREATE TABLE IF NOT EXISTS error_events (
  id           BIGSERIAL PRIMARY KEY,
  at           TIMESTAMPTZ NOT NULL DEFAULT now(),
  source       TEXT NOT NULL,          -- 'server' | 'client' | 'gas'
  level        TEXT NOT NULL DEFAULT 'error',
  owner_user_id TEXT,
  device_id    TEXT,
  app_version  TEXT,
  code         TEXT,
  message      TEXT,
  stack        TEXT,
  context      JSONB,
  alerted_at   TIMESTAMPTZ
);
CREATE INDEX IF NOT EXISTS idx_error_at ON error_events (at);
CREATE INDEX IF NOT EXISTS idx_error_level ON error_events (level);

CREATE TABLE IF NOT EXISTS wa_outbox (
  id           BIGSERIAL PRIMARY KEY,
  created_at   TIMESTAMPTZ NOT NULL DEFAULT now(),
  to_phone     TEXT NOT NULL,
  body         TEXT NOT NULL,
  kind         TEXT NOT NULL DEFAULT 'report',   -- report | alert | test
  status       TEXT NOT NULL DEFAULT 'pending',  -- pending | sent | failed
  attempts     INTEGER NOT NULL DEFAULT 0,
  last_error   TEXT,
  sent_at      TIMESTAMPTZ,
  is_test      BOOLEAN NOT NULL DEFAULT false
);
CREATE INDEX IF NOT EXISTS idx_wa_outbox_status ON wa_outbox (status);
