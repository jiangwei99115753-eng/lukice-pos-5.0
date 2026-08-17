-- Admin independent shop: product catalog + retail sale/purchase books.
-- Cashbook stays off merchant Sheet; shop_key = admin_shop.

ALTER TABLE admin_inventory ADD COLUMN IF NOT EXISTS product_code TEXT;
ALTER TABLE admin_inventory ADD COLUMN IF NOT EXISTS unit_price NUMERIC;

UPDATE admin_inventory
   SET product_code = COALESCE(NULLIF(BTRIM(product_code), ''), NULLIF(BTRIM(sku), ''), 'X-' || UPPER(SUBSTRING(id, 1, 8)))
 WHERE product_code IS NULL OR BTRIM(product_code) = '';

CREATE UNIQUE INDEX IF NOT EXISTS idx_admin_inventory_product_code
  ON admin_inventory (product_code)
  WHERE product_code IS NOT NULL AND product_code <> '';

ALTER TABLE admin_cashbook ADD COLUMN IF NOT EXISTS shop_key TEXT NOT NULL DEFAULT 'admin_shop';
ALTER TABLE admin_cashbook ADD COLUMN IF NOT EXISTS line_type TEXT NOT NULL DEFAULT 'manual';
ALTER TABLE admin_cashbook ADD COLUMN IF NOT EXISTS sale_id TEXT;
ALTER TABLE admin_cashbook ADD COLUMN IF NOT EXISTS inventory_id TEXT;
ALTER TABLE admin_cashbook ADD COLUMN IF NOT EXISTS product_code TEXT;
ALTER TABLE admin_cashbook ADD COLUMN IF NOT EXISTS unit_cost NUMERIC;

CREATE INDEX IF NOT EXISTS idx_admin_cashbook_shop ON admin_cashbook (shop_key, business_date DESC, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_admin_cashbook_sale ON admin_cashbook (sale_id);
CREATE INDEX IF NOT EXISTS idx_admin_cashbook_inventory ON admin_cashbook (inventory_id);
