-- 业务员只有自己提供了 WA 登录才用自己的号；否则回落超管已登录会话。
ALTER TABLE admin_operators
  ADD COLUMN IF NOT EXISTS wa_linked BOOLEAN NOT NULL DEFAULT false;

-- 5.0 新店默认不发商户数据；日/月报种类跟全局细类。2.0/4.0 行不动。
UPDATE wa_targets
SET enabled = false, send_daily = true, send_monthly = true
WHERE COALESCE(pos_line, '5.0') = '5.0';
