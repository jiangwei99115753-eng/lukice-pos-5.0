-- 5.0 是否真发由管理端决定。默认关，避免误发；2.0/4.0 桥调度不动。
ALTER TABLE wa_report_settings
  ADD COLUMN IF NOT EXISTS send_enabled BOOLEAN NOT NULL DEFAULT false;
