-- Menu source of truth lives on the server. Sheet Menu is a relay overwritten by push.

CREATE TABLE IF NOT EXISTS menu_items (
  id                  TEXT PRIMARY KEY,
  group_name          TEXT,
  category_name       TEXT,
  name                TEXT NOT NULL,
  price               NUMERIC,
  code                TEXT,
  note                TEXT,
  image_url           TEXT,
  sort_order          INTEGER NOT NULL DEFAULT 0,
  active              BOOLEAN NOT NULL DEFAULT true,
  deleted             BOOLEAN NOT NULL DEFAULT false,
  group_code          TEXT,
  category_code       TEXT,
  version             INTEGER,
  updated_at          TIMESTAMPTZ,
  requires_settlement TEXT,
  supplier_name       TEXT,
  supplier_cost       NUMERIC,
  synced_at           TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE UNIQUE INDEX IF NOT EXISTS idx_menu_items_code
  ON menu_items (code) WHERE code IS NOT NULL AND code <> '';
CREATE INDEX IF NOT EXISTS idx_menu_items_group ON menu_items (group_code);
CREATE INDEX IF NOT EXISTS idx_menu_items_category ON menu_items (category_code);

CREATE TABLE IF NOT EXISTS menu_meta (
  key         TEXT PRIMARY KEY,
  value       TEXT NOT NULL,
  updated_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);
INSERT INTO menu_meta (key, value) VALUES ('version', '1')
ON CONFLICT (key) DO NOTHING;
