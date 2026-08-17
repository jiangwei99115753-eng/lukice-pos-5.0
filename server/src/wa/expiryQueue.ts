import { getPool } from '../db/pool';
import { config } from '../core/config';
import { logger } from '../core/logger';
import { BILLING_DATE_SQL, shopBillingLateral } from '../ops/shopBillingSql';
import { enqueueWa } from './outbox';
import { isWaSendEnabled } from './sendGate';
import { formatWaNotice, resolveShopWaLang } from './waCopy';

let lastTickKey = '';

/** Daily expiry notices for shops that subscribed send_expiry. Once per calendar day. */
export async function tickExpiryNotices(now = new Date()): Promise<{ queued: number; skipped: number } | null> {
  if (!(await isWaSendEnabled())) return null;
  const tz = 'Asia/Vientiane';
  const dateKey = now.toLocaleString('sv-SE', { timeZone: tz }).slice(0, 10);
  if (lastTickKey === dateKey) return null;
  const hour = Number(now.toLocaleString('sv-SE', { timeZone: tz }).slice(11, 13));
  if (hour < 9) return null;

  const due = await getPool().query<{
    user_id: string;
    phone: string | null;
    display_name: string | null;
    expires_at: Date | null;
    expires_on: string | null;
    days_left: number | null;
    whatsapp_to: string | null;
  }>(
    `SELECT u.id AS user_id, u.phone, u.display_name, b.expires_at,
            ${BILLING_DATE_SQL},
            COALESCE(NULLIF(w.whatsapp_to, ''), u.phone) AS whatsapp_to
     FROM users u
     ${shopBillingLateral({ userIdSql: 'u.id', phoneSql: 'u.phone' })}
     INNER JOIN wa_targets w ON w.shop_key IN (u.id, COALESCE(u.phone, '')) AND w.send_expiry IS TRUE
       AND COALESCE(w.pos_line, '5.0') = $1
     WHERE COALESCE(u.pos_line, '5.0') = $1
       AND COALESCE(u.owner_user_id, '') = ''
       AND b.expires_at IS NOT NULL
       AND b.expires_at <= now() + interval '7 days'`,
    [config.sheets.writeLine],
  );
  let queued = 0;
  let skipped = 0;
  for (const row of due.rows) {
    const to = String(row.whatsapp_to || row.phone || '').trim();
    if (!to) {
      skipped += 1;
      continue;
    }
    const already = await getPool().query(
      `SELECT 1 FROM wa_outbox
       WHERE kind = 'expiry' AND to_phone = $1 AND created_at::date = CURRENT_DATE
       LIMIT 1`,
      [to],
    );
    if (already.rows[0]) {
      skipped += 1;
      continue;
    }
    const expiresAt = row.expires_on || (row.expires_at ? new Date(row.expires_at).toISOString().slice(0, 10) : '-');
    const lang = await resolveShopWaLang(row.user_id, to);
    const body = formatWaNotice(lang, 'expiry', {
      name: row.display_name || row.phone || '',
      phone: row.phone || '',
      expiresAt,
      daysLeft: row.days_left ?? '',
    });
    await enqueueWa({ toPhone: to, body, kind: 'expiry' });
    queued += 1;
  }
  lastTickKey = dateKey;
  if (queued || skipped) logger.info({ queued, skipped, dateKey }, 'expiry notices ticked');
  return { queued, skipped };
}
