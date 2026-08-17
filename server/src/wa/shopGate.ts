import { config } from '../core/config';
import { getPool } from '../db/pool';
import { enqueueWa } from './outbox';
import { formatWaNotice, resolveRecipientWaLang } from './waCopy';

export type WaShopCategory = 'expiry' | 'recharge' | 'security' | 'onboard' | 'daily' | 'monthly';

export const WA_CATEGORY_LABELS: Record<WaShopCategory, string> = {
  expiry: '到期提醒',
  recharge: '充值通知',
  security: '安全（解锁/锁机/确认）',
  onboard: '开户/员工/菜单',
  daily: '日报',
  monthly: '月报',
};

const SECURITY_KINDS = new Set(['unlock', 'device_lock', 'account_lock', 'confirm', 'lock']);
const ONBOARD_KINDS = new Set(['merchant_create', 'staff_create', 'staff_replace', 'menu_update']);

/** daily/monthly/expiry/recharge 一对一；其余映射到安全或开户。试发自由正文 → null。 */
export function waKindCategory(kind: string): WaShopCategory | null {
  const k = String(kind || '')
    .trim()
    .toLowerCase();
  if (!k || k === 'test' || k === 'free') return null;
  if (k === 'daily') return 'daily';
  if (k === 'monthly') return 'monthly';
  if (k === 'expiry') return 'expiry';
  if (k === 'recharge') return 'recharge';
  if (SECURITY_KINDS.has(k)) return 'security';
  if (ONBOARD_KINDS.has(k)) return 'onboard';
  return null;
}

export type ShopWaFlags = {
  shop_key?: string;
  send_expiry: boolean | null;
  send_recharge: boolean | null;
  send_security: boolean | null;
  send_onboard: boolean | null;
  send_daily: boolean | null;
  send_monthly: boolean | null;
};

export function waEnabledFromSubs(row: Partial<ShopWaFlags> | undefined): boolean {
  if (!row) return false;
  return Boolean(
    row.send_expiry ||
      row.send_recharge ||
      row.send_security ||
      row.send_onboard ||
      row.send_daily ||
      row.send_monthly,
  );
}

export function shopSubscribes(row: ShopWaFlags | undefined, kind: string): boolean {
  if (!row) return false;
  const cat = waKindCategory(kind);
  if (!cat) return false;
  if (cat === 'expiry') return row.send_expiry === true;
  if (cat === 'recharge') return row.send_recharge === true;
  if (cat === 'security') return row.send_security === true;
  if (cat === 'onboard') return row.send_onboard === true;
  if (cat === 'daily') return row.send_daily === true;
  return row.send_monthly === true;
}

export async function lookupShopFlags(toPhone: string): Promise<ShopWaFlags | undefined> {
  const phone = String(toPhone || '').trim();
  if (!phone) return undefined;
  const line = config.sheets.writeLine;
  const res = await getPool().query<ShopWaFlags>(
    `SELECT w.shop_key, w.send_expiry, w.send_recharge, w.send_security, w.send_onboard,
            w.send_daily, w.send_monthly
     FROM wa_targets w
     WHERE COALESCE(w.pos_line, '5.0') = $2
       AND (
         w.whatsapp_to = $1
         OR w.shop_key = $1
         OR w.shop_key IN (
           SELECT u.id FROM users u
           WHERE COALESCE(u.pos_line, '5.0') = $2
             AND (u.phone = $1 OR u.id = $1)
         )
         OR w.shop_key IN (
           SELECT COALESCE(NULLIF(u.owner_user_id, ''), u.id)
           FROM users u
           WHERE COALESCE(u.pos_line, '5.0') = $2 AND u.phone = $1
         )
       )
     ORDER BY CASE
       WHEN w.whatsapp_to = $1 THEN 0
       WHEN w.shop_key = $1 THEN 1
       ELSE 2
     END
     LIMIT 1`,
    [phone, line],
  );
  return res.rows[0];
}

/** 这家店有没有订这一类。无行或未勾 = 不发。 */
export async function isShopWaKindAllowed(toPhone: string, kind: string): Promise<boolean> {
  return shopSubscribes(await lookupShopFlags(toPhone), kind);
}

/** @deprecated 用 isShopWaKindAllowed(phone, kind)。 */
export async function isShopWaEnabled(toPhone: string): Promise<boolean> {
  return isShopWaKindAllowed(toPhone, 'expiry');
}

export async function enqueueShopWa(params: {
  toPhone: string;
  body: string;
  kind: string;
}): Promise<boolean> {
  if (!(await isShopWaKindAllowed(params.toPhone, params.kind))) return false;
  const id = await enqueueWa(params);
  return id > 0;
}

export async function enqueueLocalizedShopWa(params: {
  toPhone: string;
  kind: string;
  vars?: Record<string, string | number | undefined>;
}): Promise<boolean> {
  const lang = await resolveRecipientWaLang(params.toPhone);
  const body = formatWaNotice(lang, params.kind, { phone: params.toPhone, ...params.vars });
  return enqueueShopWa({ toPhone: params.toPhone, body, kind: params.kind });
}
