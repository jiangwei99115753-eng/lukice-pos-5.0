import { config } from '../core/config';

/** Laos calendar date + remaining whole days for admin billing UI. */
export const BILLING_DATE_SQL = `(b.expires_at AT TIME ZONE 'Asia/Vientiane')::date::text AS expires_on,
              CASE
                WHEN b.expires_at IS NULL THEN NULL
                ELSE ((b.expires_at AT TIME ZONE 'Asia/Vientiane')::date
                      - (now() AT TIME ZONE 'Asia/Vientiane')::date)
              END AS days_left`;

const PLACEHOLDER_DEVICE_SQL = `device_id ~* '^(diag|test|fake|placeholder)([-_]|\$)'`;

function sqlLit(v: string): string {
  return String(v || '').replace(/'/g, "''");
}

/**
 * One shop expiry for merchant list AND device list (same line).
 * 5.0 pos_line only; 账号席位 first; ignore diag/test/fake.
 */
export function shopBillingLateral(opts: {
  userIdSql: string;
  phoneSql?: string;
  ownerIdSql?: string;
  ownerPhoneSql?: string;
  posLine?: string;
}): string {
  const ids = [opts.userIdSql];
  if (opts.ownerIdSql) ids.push(opts.ownerIdSql);
  const phones: string[] = [];
  if (opts.phoneSql) phones.push(opts.phoneSql);
  if (opts.ownerPhoneSql) phones.push(opts.ownerPhoneSql);
  const idClause = `user_id IN (${ids.join(', ')})`;
  const phoneClause = phones.length ? ` OR phone IN (${phones.join(', ')})` : '';
  const line = sqlLit(opts.posLine || config.sheets.writeLine || '5.0');
  return `LEFT JOIN LATERAL (
         SELECT expires_at, plan_status, last_recharge_at, last_recharge_amount, total_paid,
                device_id, machine_no, synced_at
         FROM merchant_billing
         WHERE (${idClause}${phoneClause})
           AND COALESCE(pos_line, '5.0') = '${line}'
           AND expires_at IS NOT NULL
           AND (COALESCE(device_id, '') = '' OR NOT (${PLACEHOLDER_DEVICE_SQL}))
         ORDER BY
           CASE WHEN COALESCE(device_id, '') = '' THEN 0 ELSE 1 END,
           last_recharge_at DESC NULLS LAST,
           expires_at DESC NULLS LAST,
           synced_at DESC NULLS LAST
         LIMIT 1
       ) b ON true`;
}

/** Device rows: same shop owner + billing as 商户列表. */
export function deviceShopJoinSql(posLineParam: string): string {
  return `LEFT JOIN users u ON u.id = d.user_id AND COALESCE(u.pos_line, '5.0') = ${posLineParam}
       LEFT JOIN users o ON o.id = COALESCE(NULLIF(u.owner_user_id, ''), u.id)
         AND COALESCE(o.pos_line, '5.0') = ${posLineParam}`;
}

export const DEVICE_SHOP_SELECT_SQL = `COALESCE(o.display_name, u.display_name, d.phone) AS shop_display_name,
              COALESCE(o.phone, u.phone, d.phone) AS shop_phone,
              COALESCE(NULLIF(u.owner_user_id, ''), u.id) AS shop_owner_id,
              o.phone AS shop_owner_phone,
              o.display_name AS shop_owner_name,
              u.display_name, u.user_status, u.role, u.job_title, u.pos_mode`;

export { PLACEHOLDER_DEVICE_SQL };
