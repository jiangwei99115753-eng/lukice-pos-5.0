-- 4.0-aligned WA report scope (company / self / machine) + 分机号.
ALTER TABLE wa_targets ADD COLUMN IF NOT EXISTS report_scope TEXT NOT NULL DEFAULT '';
ALTER TABLE wa_targets ADD COLUMN IF NOT EXISTS machine_no TEXT NOT NULL DEFAULT '';
