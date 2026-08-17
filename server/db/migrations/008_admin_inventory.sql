-- Hardware stock for admin company: POS terminals, printers, paper, accessories.

CREATE TABLE IF NOT EXISTS admin_inventory (
  id          TEXT PRIMARY KEY,
  sku         TEXT UNIQUE,
  name        TEXT NOT NULL,
  category    TEXT NOT NULL DEFAULT 'other',
  qty         NUMERIC NOT NULL DEFAULT 0,
  unit_cost   NUMERIC,
  note        TEXT NOT NULL DEFAULT '',
  created_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_admin_inventory_category ON admin_inventory (category);

CREATE TABLE IF NOT EXISTS admin_inventory_log (
  id             TEXT PRIMARY KEY,
  inventory_id   TEXT NOT NULL REFERENCES admin_inventory(id) ON DELETE CASCADE,
  delta          NUMERIC NOT NULL,
  qty_after      NUMERIC NOT NULL,
  reason         TEXT NOT NULL DEFAULT '',
  cashbook_id    TEXT,
  actor_id       TEXT,
  created_at     TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_admin_inventory_log_item ON admin_inventory_log (inventory_id, created_at DESC);
