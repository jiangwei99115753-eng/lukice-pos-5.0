import { getPool } from '../db/pool';
import { logger } from '../core/logger';
import { POS_SYSTEM_MENU_SEED } from './posSystemMenuSeed';

export { POS_SYSTEM_MENU_SEED } from './posSystemMenuSeed';

function asBool(raw: string | undefined, fallback: boolean): boolean {
  if (raw == null || String(raw).trim() === '') return fallback;
  const v = String(raw).trim().toLowerCase();
  return v === 'true' || v === '1' || v === 'yes';
}

async function menuVersion(): Promise<number> {
  const res = await getPool().query<{ value: string }>(`SELECT value FROM menu_meta WHERE key = 'version' LIMIT 1`);
  return Number(res.rows[0]?.value || '1') || 1;
}

async function bumpMenuVersion(): Promise<number> {
  const next = (await menuVersion()) + 1;
  await getPool().query(
    `INSERT INTO menu_meta (key, value, updated_at) VALUES ('version', $1, now())
     ON CONFLICT (key) DO UPDATE SET value = $1, updated_at = now()`,
    [String(next)],
  );
  return next;
}

export async function seedBuiltInMenu(opts?: {
  replace?: boolean;
  onlyIfEmpty?: boolean;
}): Promise<{ upserted: number; skipped: boolean; version: number; total: number }> {
  const total = POS_SYSTEM_MENU_SEED.length;
  const countRes = await getPool().query<{ n: string }>('SELECT COUNT(*)::text AS n FROM menu_items');
  const existing = Number(countRes.rows[0]?.n || 0);
  if (opts?.onlyIfEmpty && existing > 0) {
    return { upserted: 0, skipped: true, version: await menuVersion(), total };
  }
  if (opts?.replace) {
    await getPool().query('TRUNCATE menu_items');
  }

  let upserted = 0;
  for (const r of POS_SYSTEM_MENU_SEED) {
    const code = String(r.code || '').trim();
    if (!code || !r.name) continue;
    const version = Number(r.version || '1') || 1;
    await getPool().query(
      `INSERT INTO menu_items (
         id, group_name, category_name, name, price, code, note, image_url, sort_order,
         active, deleted, group_code, category_code, version, updated_at, synced_at)
       VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13,$14, now(), now())
       ON CONFLICT (id) DO UPDATE SET
         group_name=$2, category_name=$3, name=$4, price=$5, code=$6, note=$7, image_url=$8,
         sort_order=$9, active=$10, deleted=$11, group_code=$12, category_code=$13, version=$14,
         updated_at=now(), synced_at=now()`,
      [
        code,
        r.group || null,
        r.category || null,
        r.name,
        Number(r.price) || 0,
        code,
        r.note || null,
        r.imageUrl || null,
        Number(r.sortOrder || 0) || 0,
        asBool(r.active, true),
        asBool(r.deleted, false),
        r.groupCode || null,
        r.categoryCode || null,
        version,
      ],
    );
    upserted += 1;
  }

  const version = await bumpMenuVersion();
  logger.info({ upserted, replace: Boolean(opts?.replace), version }, 'seeded built-in POS menu');
  return { upserted, skipped: false, version, total };
}
