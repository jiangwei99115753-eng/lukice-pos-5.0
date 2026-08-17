-- 商户 App 上报的界面语言，供 WA 按店套模板（zh/en/lo，其余回退 en）。
ALTER TABLE users ADD COLUMN IF NOT EXISTS ui_locale TEXT NOT NULL DEFAULT '';
