-- 独立分类表：可先建空大类，再批量加商品。编号仍按 category_code 生成。

CREATE TABLE IF NOT EXISTS menu_categories (
  category_code TEXT PRIMARY KEY,
  group_code    TEXT NOT NULL,
  group_name    TEXT NOT NULL,
  category_name TEXT NOT NULL,
  sort_order    INTEGER NOT NULL DEFAULT 0,
  updated_at    TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_menu_categories_group ON menu_categories (group_code);

INSERT INTO menu_categories (category_code, group_code, group_name, category_name, sort_order, updated_at)
SELECT DISTINCT
  COALESCE(NULLIF(category_code, ''), COALESCE(NULLIF(group_code, ''), 'x') || '1') AS category_code,
  COALESCE(NULLIF(group_code, ''), 'x') AS group_code,
  COALESCE(NULLIF(group_name, ''), '未命名') AS group_name,
  COALESCE(NULLIF(category_name, ''), COALESCE(NULLIF(group_name, ''), '未命名')) AS category_name,
  0,
  now()
FROM menu_items
WHERE deleted = false
  AND COALESCE(NULLIF(category_code, ''), NULLIF(group_code, ''), '') <> ''
ON CONFLICT (category_code) DO NOTHING;
