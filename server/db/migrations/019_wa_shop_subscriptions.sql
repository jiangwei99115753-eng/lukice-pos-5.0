-- 按店六类订阅。全网只留 wa_report_settings.send_enabled 总闸。
-- 日报/月报仅超管可改；业务员只能改到期/充值/安全/开户。
-- 017 曾误开全网日报+月报；本迁移全部清掉，新店默认全关。

ALTER TABLE wa_targets
  ADD COLUMN IF NOT EXISTS send_expiry BOOLEAN NOT NULL DEFAULT false,
  ADD COLUMN IF NOT EXISTS send_recharge BOOLEAN NOT NULL DEFAULT false,
  ADD COLUMN IF NOT EXISTS send_security BOOLEAN NOT NULL DEFAULT false,
  ADD COLUMN IF NOT EXISTS send_onboard BOOLEAN NOT NULL DEFAULT false;

-- 旧三分类 send_alerts 不再使用
ALTER TABLE wa_targets DROP COLUMN IF EXISTS send_alerts;

UPDATE wa_targets
SET
  send_expiry = false,
  send_recharge = false,
  send_security = false,
  send_onboard = false,
  send_daily = false,
  send_monthly = false,
  enabled = false;

-- 全网日报/月报闸不再参与真发；列保留以免旧代码读失败，值清掉。
UPDATE wa_report_settings
SET send_daily = false, send_monthly = false, updated_at = now()
WHERE id = 'default';

-- 新店 INSERT 不写列时也不要默认开
ALTER TABLE wa_targets ALTER COLUMN send_daily SET DEFAULT false;
ALTER TABLE wa_targets ALTER COLUMN send_monthly SET DEFAULT false;
ALTER TABLE wa_targets ALTER COLUMN enabled SET DEFAULT false;
