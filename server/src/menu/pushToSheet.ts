import { getPool } from '../db/pool';
import { HttpError } from '../core/httpError';
import { config } from '../core/config';
import { logger } from '../core/logger';
import { callGasAdmin } from '../gas/adminClient';

type MenuRow = {
  id: string;
  group_name: string | null;
  category_name: string | null;
  name: string;
  price: string | number | null;
  code: string | null;
  note: string | null;
  image_url: string | null;
  sort_order: number;
  active: boolean;
  deleted: boolean;
  group_code: string | null;
  category_code: string | null;
  version: number | null;
  updated_at: Date | string | null;
  requires_settlement: string | null;
  supplier_name: string | null;
  supplier_cost: string | number | null;
};

export type MenuPushActor = { actorId: string; actorRole: string };

export const SYSTEM_MENU_PUSH_ACTOR: MenuPushActor = {
  actorId: 'system',
  actorRole: 'super_admin',
};

export type MenuPushResult =
  | { ok: true; pushed: number; version: number; sheet: unknown }
  | { ok: true; skipped: true; reason: string };

function toSheetRow(row: MenuRow, version: number) {
  return {
    group: row.group_name || '',
    category: row.category_name || '',
    name: row.name,
    price: row.price ?? '',
    code: row.code || '',
    note: row.note || '',
    imageUrl: row.image_url || '',
    sortOrder: row.sort_order ?? 0,
    active: row.active !== false,
    deleted: row.deleted === true,
    groupCode: row.group_code || '',
    categoryCode: row.category_code || '',
    version,
    updatedAt: row.updated_at ? new Date(row.updated_at).toISOString() : new Date().toISOString(),
    requiresSettlement: row.requires_settlement || '',
    supplierName: row.supplier_name || '',
    supplierCost: row.supplier_cost ?? '',
  };
}

async function readMenuVersion(): Promise<number> {
  const res = await getPool().query<{ value: string }>(`SELECT value FROM menu_meta WHERE key = 'version' LIMIT 1`);
  return Number(res.rows[0]?.value || '1') || 1;
}

async function bumpMenuVersion(): Promise<number> {
  const next = (await readMenuVersion()) + 1;
  await getPool().query(
    `INSERT INTO menu_meta (key, value, updated_at) VALUES ('version', $1, now())
     ON CONFLICT (key) DO UPDATE SET value = $1, updated_at = now()`,
    [String(next)],
  );
  return next;
}

export function menuPushActorFromAdmin(admin: {
  isSuper?: boolean;
  userId: string;
  role: string;
}): MenuPushActor {
  return {
    actorId: admin.isSuper ? 'super-admin' : admin.userId,
    actorRole: admin.isSuper ? 'super_admin' : admin.role,
  };
}

/**
 * PG menu_items → GAS replaceMenu (Sheet **叠加** merge by code) → merchant getMenu relay.
 */
export async function pushMenuToSheet(
  actor: MenuPushActor,
  opts?: {
    /** Use after PG write that already bumped version; default read current. */
    version?: number;
    /** Manual /ops/menu/push only — bump before writing Sheet. */
    bumpVersion?: boolean;
    skipIfEmpty?: boolean;
    /** Boot / dev when GAS_WEB_APP_URL unset — skip without error. */
    skipIfGasNotConfigured?: boolean;
  },
): Promise<MenuPushResult> {
  if (opts?.skipIfGasNotConfigured && !config.gas.webAppUrl) {
    logger.warn('menu push skipped: GAS_WEB_APP_URL not set');
    return { ok: true, skipped: true, reason: 'GAS_WEB_APP_URL not configured' };
  }

  const items = await getPool().query<MenuRow>(
    `SELECT id, group_name, category_name, name, price, code, note, image_url, sort_order,
            active, deleted, group_code, category_code, version, updated_at,
            requires_settlement, supplier_name, supplier_cost
     FROM menu_items
     ORDER BY group_code NULLS LAST, category_code NULLS LAST, sort_order, code`,
  );

  if (!items.rows.length) {
    if (opts?.skipIfEmpty) {
      return { ok: true, skipped: true, reason: 'PG menu empty' };
    }
    throw HttpError.badRequest('PG menu empty — POST /ops/menu/seed first');
  }

  const version = opts?.bumpVersion ? await bumpMenuVersion() : (opts?.version ?? (await readMenuVersion()));
  const rows = items.rows.map((row) => toSheetRow(row, version));
  const gas = await callGasAdmin(
    {
      action: 'replaceMenu',
      actorId: actor.actorId,
      actorRole: actor.actorRole,
      payload: { rows },
    },
    { timeoutMs: 120_000 },
  );

  return { ok: true, pushed: rows.length, version, sheet: gas.data };
}
