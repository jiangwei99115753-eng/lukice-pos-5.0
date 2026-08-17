-- Category-level default for settlement; items inherit on create/bulk.
-- Align existing 5.0 menu to the same group rules as 2.0 (a/b/g/j/k/l = no settle).

ALTER TABLE menu_categories
  ADD COLUMN IF NOT EXISTS requires_settlement TEXT;

-- Backfill category defaults from group letter.
UPDATE menu_categories
SET requires_settlement = CASE
  WHEN lower(COALESCE(group_code, '')) IN ('a', 'b', 'g', 'j', 'k', 'l') THEN 'FALSE'
  WHEN COALESCE(group_code, '') <> '' THEN 'TRUE'
  ELSE COALESCE(requires_settlement, 'FALSE')
END
WHERE requires_settlement IS NULL OR TRIM(requires_settlement) = '';

-- Align existing items (only where empty/null so manual item overrides keep if already set? 
-- User asked one-shot align by group rule → overwrite by group.)
UPDATE menu_items
SET requires_settlement = CASE
  WHEN lower(COALESCE(group_code, '')) IN ('a', 'b', 'g', 'j', 'k', 'l') THEN 'FALSE'
  WHEN COALESCE(group_code, '') <> '' THEN 'TRUE'
  ELSE COALESCE(requires_settlement, 'FALSE')
END,
updated_at = now()
WHERE deleted = false;

CREATE INDEX IF NOT EXISTS idx_settlement_line_product_id
  ON settlement_line (product_id);
