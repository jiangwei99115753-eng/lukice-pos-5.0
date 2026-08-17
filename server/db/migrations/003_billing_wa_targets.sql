-- Merchant billing + WhatsApp targets ingested from 5.0 Sheet.
-- wa_templates drive admin notification copy.

CREATE TABLE IF NOT EXISTS merchant_billing (
  user_id               TEXT PRIMARY KEY,
  phone                 TEXT,
  display_name          TEXT,
  plan_status           TEXT,
  expires_at            TIMESTAMPTZ,
  last_recharge_at      TIMESTAMPTZ,
  last_recharge_amount  NUMERIC,
  total_paid            NUMERIC,
  device_id             TEXT,
  machine_no            TEXT,
  synced_at             TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_merchant_billing_expires ON merchant_billing (expires_at);
CREATE INDEX IF NOT EXISTS idx_merchant_billing_phone ON merchant_billing (phone);

CREATE TABLE IF NOT EXISTS wa_targets (
  shop_key      TEXT PRIMARY KEY,
  display_name  TEXT,
  whatsapp_to   TEXT,
  enabled       BOOLEAN NOT NULL DEFAULT true,
  synced_at     TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS wa_templates (
  kind        TEXT PRIMARY KEY,
  title       TEXT NOT NULL,
  body        TEXT NOT NULL,
  updated_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);

INSERT INTO wa_templates (kind, title, body) VALUES
  ('expiry', '快到期', 'Lukice POS：{name}（{phone}）订阅将于 {expiresAt} 到期，剩余 {daysLeft} 天。请及时充值。'),
  ('recharge', '充值', 'Lukice POS：{name}（{phone}）已充值 {amount}，新到期日 {expiresAt}。'),
  ('unlock', '解锁登录', 'Lukice POS：账号 {phone} 已解锁，请在商户 App 点「检查解锁状态」后再登录。'),
  ('device_lock', '设备锁定', 'Lukice POS：账号 {phone} 设备 {device} 已锁定。'),
  ('account_lock', '帐户锁定', 'Lukice POS：账号 {phone} 已停用。'),
  ('merchant_create', '添加商户', 'Lukice POS：已为您开户 {name}，电话 {phone}。请用初始密码登录。'),
  ('staff_create', '添加员工', 'Lukice POS：已添加员工 {name}（{phone}）。'),
  ('confirm', '确认', 'Lukice POS：管理员已处理账号 {phone}。{detail}')
ON CONFLICT (kind) DO NOTHING;
