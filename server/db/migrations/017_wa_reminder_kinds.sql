-- 提醒细类：日报 / 月报。总开关 send_enabled 之下，仅超管控制是否发送该类。
ALTER TABLE wa_report_settings
  ADD COLUMN IF NOT EXISTS send_daily BOOLEAN NOT NULL DEFAULT false;
ALTER TABLE wa_report_settings
  ADD COLUMN IF NOT EXISTS send_monthly BOOLEAN NOT NULL DEFAULT false;

-- 按店只控制「这家店发不发」；日/月报种类跟全局细类。新店打开后即可跟总闸。
UPDATE wa_targets
SET send_daily = true, send_monthly = true
WHERE COALESCE(pos_line, '5.0') = '5.0';
