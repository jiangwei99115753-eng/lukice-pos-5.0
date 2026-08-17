import { config } from '../core/config';
import { HttpError } from '../core/httpError';
import { getPool } from '../db/pool';

export type ResolvedMerchant = {
  id: string;
  phone: string;
  displayName: string;
};

export function digitsOnly(phone: string): string {
  return String(phone || '').replace(/\D/g, '');
}

export function phoneDigitVariants(digits: string): string[] {
  const d = String(digits || '').replace(/\D/g, '');
  const out = new Set<string>();
  if (!d) return [];
  out.add(d);
  if (d.startsWith('856') && d.length >= 13) {
    out.add(d.slice(3));
    out.add(`0${d.slice(3)}`);
  }
  if (d.startsWith('0') && d.length >= 10) out.add(d.slice(1));
  if (d.startsWith('20') && d.length === 10) {
    out.add(`856${d}`);
    out.add(`0${d}`);
  }
  return [...out];
}

type UserRow = { id: string; phone: string; display_name: string | null; owner_user_id: string | null };

function toResolved(row: UserRow): ResolvedMerchant {
  return { id: row.id, phone: row.phone, displayName: row.display_name || row.phone };
}

function preferOwner(rows: UserRow[]): UserRow[] {
  const owners = rows.filter((r) => !String(r.owner_user_id || '').trim());
  return owners.length ? owners : rows;
}

function uniqPhones(rows: UserRow[]): UserRow[] {
  const seen = new Set<string>();
  const out: UserRow[] = [];
  for (const row of rows) {
    const key = digitsOnly(row.phone) || row.id;
    if (seen.has(key)) continue;
    seen.add(key);
    out.push(row);
  }
  return out;
}

/**
 * Admin typed "2339" / "02023392228" → canonical Sheet/PG phone.
 * Unique match OK; 2+ matches → ask for full number.
 */
export async function resolveMerchantPhone(raw: string): Promise<ResolvedMerchant> {
  const input = String(raw || '').trim();
  const digits = digitsOnly(input);
  if (digits.length < 3 && input.replace(/[^a-z0-9]/gi, '').length < 5) {
    throw HttpError.badRequest('请填写商户电话');
  }

  const line = config.sheets.writeLine;
  const variants = digits ? phoneDigitVariants(digits) : [input];

  const exact = await getPool().query<UserRow>(
    `SELECT id, phone, display_name, owner_user_id
     FROM users
     WHERE COALESCE(pos_line, '5.0') = $1
       AND (
         phone = ANY($2::text[])
         OR regexp_replace(COALESCE(phone, ''), '\\D', '', 'g') = ANY($2::text[])
       )
     ORDER BY CASE WHEN COALESCE(owner_user_id, '') = '' THEN 0 ELSE 1 END, phone
     LIMIT 12`,
    [line, variants],
  );
  const exactUniq = uniqPhones(preferOwner(exact.rows));
  if (exactUniq.length === 1) return toResolved(exactUniq[0]);
  if (exactUniq.length > 1) {
    throw HttpError.badRequest(
      `电话匹配到 ${exactUniq.length} 个商户：${exactUniq.map((r) => `${r.display_name || r.phone} ${r.phone}`).join('、')}。请输入完整号码。`,
    );
  }

  if (digits.length >= 4) {
    const loose = await getPool().query<UserRow>(
      `SELECT id, phone, display_name, owner_user_id
       FROM users
       WHERE COALESCE(pos_line, '5.0') = $1
         AND length(regexp_replace(COALESCE(phone, ''), '\\D', '', 'g')) >= 6
         AND (
           regexp_replace(COALESCE(phone, ''), '\\D', '', 'g') LIKE '%' || $2
           OR $2 LIKE '%' || regexp_replace(COALESCE(phone, ''), '\\D', '', 'g')
         )
       ORDER BY CASE WHEN COALESCE(owner_user_id, '') = '' THEN 0 ELSE 1 END, phone
       LIMIT 12`,
      [line, digits],
    );
    const uniq = uniqPhones(preferOwner(loose.rows));
    if (uniq.length === 1) return toResolved(uniq[0]);
    if (uniq.length > 1) {
      throw HttpError.badRequest(
        `电话不完整，匹配到 ${uniq.length} 个商户：${uniq.map((r) => `${r.display_name || r.phone} ${r.phone}`).join('、')}。请输入完整号码。`,
      );
    }
  }

  throw HttpError.notFound(`找不到商户：${input}`);
}

export async function assertMerchantHasPosDevice(userId: string, deviceId?: string): Promise<void> {
  const line = config.sheets.writeLine;
  const did = String(deviceId || '').trim();
  const row = did
    ? await getPool().query(
        `SELECT 1
         FROM devices
         WHERE user_id = $1
           AND device_id = $2
           AND COALESCE(pos_line, '5.0') = $3
           AND COALESCE(device_id, '') <> ''
         LIMIT 1`,
        [userId, did, line],
      )
    : await getPool().query(
        `SELECT 1
         FROM devices
         WHERE user_id = $1
           AND COALESCE(pos_line, '5.0') = $2
           AND COALESCE(device_id, '') <> ''
           AND LOWER(COALESCE(device_status, '')) NOT IN ('revoked')
         LIMIT 1`,
        [userId, line],
      );
  if (!row.rows[0]) {
    throw HttpError.badRequest('该商户没有 5.0 设备，无法充值/纠错。请先批准一台机。');
  }
}

const SKIP_RESOLVE = new Set([
  'createMerchant',
  'setAdminConfig',
  'getAdminConfig',
  'repair50Login',
  'import50Releases',
  'sendWaReport',
]);

export async function resolvePhonesInGasPayload(
  action: string,
  payload: Record<string, unknown>,
): Promise<Record<string, unknown>> {
  if (SKIP_RESOLVE.has(action)) return payload;
  const out = { ...payload };
  const apply = async (key: string) => {
    const v = String(out[key] || '').trim();
    if (!v) return;
    out[key] = (await resolveMerchantPhone(v)).phone;
  };
  if (action === 'addStaff') {
    await apply('ownerPhone');
    return out;
  }
  if (action === 'replaceStaff') {
    await apply('oldPhone');
    return out;
  }
  await apply('phone');
  await apply('ownerPhone');
  return out;
}
