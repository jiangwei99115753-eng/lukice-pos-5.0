-- POS Admin operators live on the server only.
-- Isolated from Sheet `users` (merchant POS). Passwords never cross systems.

CREATE TABLE IF NOT EXISTS admin_operators (
  id             TEXT PRIMARY KEY,
  phone          TEXT NOT NULL UNIQUE,
  password_hash  TEXT NOT NULL,
  display_name   TEXT NOT NULL DEFAULT '',
  role           TEXT NOT NULL DEFAULT 'admin',   -- super | admin
  status         TEXT NOT NULL DEFAULT 'active',  -- active | suspended
  permissions    JSONB NOT NULL DEFAULT '[]'::jsonb,
  created_by     TEXT,
  created_at     TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at     TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_admin_operators_status ON admin_operators (status);
CREATE INDEX IF NOT EXISTS idx_admin_operators_role ON admin_operators (role);
