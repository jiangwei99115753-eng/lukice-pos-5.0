/**
 * Menu SoT is PostgreSQL. Merchant App still reads Sheet getMenu.
 * Write path: Server CRUD → auto GAS replaceMenu (Sheet **叠加** by code) → Sheet.
 * Default ingest does NOT pull Menu back into PG (would fight SoT).
 * Built-in catalog: POST /ops/menu/seed (super; same 4.0 MenuSeed). Empty PG auto-seeds on boot.
 * Optional Sheet import: POST /ops/menu/seed-from-sheet (super).
 */
import { randomUUID } from 'node:crypto';
import { mkdirSync, writeFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { Router, type Request } from 'express';
import { z } from 'zod';
import { getPool } from '../db/pool';
import { HttpError } from '../core/httpError';
import { requirePermission, requireSuper } from '../middleware/auth';
import { auditFromRequest } from '../audit/audit';
import { readSheet } from '../sheets/client';
import { toBool, toNumber, toText } from '../sheets/mappers';
import { nextMenuCode } from '../menu/codes';
import { parseMenuBulkText } from '../menu/bulkParse';
import { nextCategoryCode, nextGroupLetter } from '../menu/groupCodes';
import { seedBuiltInMenu } from '../menu/seed';
import { menuPushActorFromAdmin, pushMenuToSheet } from '../menu/pushToSheet';
import { config } from '../core/config';

export const menuRouter = Router();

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

const itemSchema = z.object({
  group: z.string().optional(),
  category: z.string().optional(),
  name: z.string().min(1),
  price: z.coerce.number().optional(),
  code: z.string().optional(),
  note: z.string().optional(),
  imageUrl: z.string().optional(),
  sortOrder: z.coerce.number().int().optional(),
  active: z.boolean().optional(),
  deleted: z.boolean().optional(),
  groupCode: z.string().optional(),
  categoryCode: z.string().optional(),
  requiresSettlement: z.string().optional(),
  supplierName: z.string().optional(),
  supplierCost: z.coerce.number().optional(),
});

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

type CategoryRow = {
  group: string;
  category: string;
  groupCode: string;
  categoryCode: string;
  itemCount: number;
};

async function listMenuCategories(): Promise<CategoryRow[]> {
  const [fromTable, fromItems] = await Promise.all([
    getPool()
      .query<{
        group_code: string;
        category_code: string;
        group_name: string;
        category_name: string;
      }>(
        `SELECT group_code, category_code, group_name, category_name
         FROM menu_categories
         ORDER BY group_code, category_code`,
      )
      .catch(() => ({ rows: [] as { group_code: string; category_code: string; group_name: string; category_name: string }[] })),
    getPool().query<{
      group_code: string | null;
      category_code: string | null;
      group_name: string | null;
      category_name: string | null;
      n: string | number;
    }>(
      `SELECT group_code, category_code, group_name, category_name, COUNT(*)::int AS n
       FROM menu_items
       WHERE deleted = false
       GROUP BY group_code, category_code, group_name, category_name`,
    ),
  ]);
  const map = new Map<string, CategoryRow>();
  for (const row of fromTable.rows) {
    const categoryCode = String(row.category_code || '').trim();
    if (!categoryCode) continue;
    map.set(categoryCode, {
      group: row.group_name || '',
      category: row.category_name || '',
      groupCode: row.group_code || '',
      categoryCode,
      itemCount: 0,
    });
  }
  for (const row of fromItems.rows) {
    const categoryCode = String(row.category_code || row.group_code || '').trim();
    if (!categoryCode) continue;
    const cur = map.get(categoryCode);
    const count = Number(row.n) || 0;
    if (cur) {
      cur.itemCount += count;
      if (!cur.group && row.group_name) cur.group = row.group_name;
      if (!cur.category && row.category_name) cur.category = row.category_name;
    } else {
      map.set(categoryCode, {
        group: row.group_name || '',
        category: row.category_name || '',
        groupCode: row.group_code || '',
        categoryCode,
        itemCount: count,
      });
    }
  }
  return [...map.values()].sort((a, b) => {
    const g = a.groupCode.localeCompare(b.groupCode);
    if (g !== 0) return g;
    return a.categoryCode.localeCompare(b.categoryCode);
  });
}

async function upsertMenuCategory(row: {
  groupCode: string;
  categoryCode: string;
  group: string;
  category: string;
}): Promise<void> {
  await getPool().query(
    `INSERT INTO menu_categories (category_code, group_code, group_name, category_name, updated_at)
     VALUES ($1,$2,$3,$4, now())
     ON CONFLICT (category_code) DO UPDATE SET
       group_code = EXCLUDED.group_code,
       group_name = EXCLUDED.group_name,
       category_name = EXCLUDED.category_name,
       updated_at = now()`,
    [row.categoryCode, row.groupCode, row.group, row.category],
  );
}

async function pushMenuAfterPgChange(req: Request, version: number) {
  if (!req.admin) throw HttpError.unauthorized();
  return pushMenuToSheet(menuPushActorFromAdmin(req.admin), { version });
}

/** What merchant POS currently sees (Sheet relay). Admin viewer only. */
menuRouter.get('/ops/menu/catalog', requirePermission('menu'), async (_req, res, next) => {
  try {
    const { rows } = await readSheet('Menu');
    const items = rows
      .filter((r) => toText(r.name))
      .map((r) => ({
        group: toText(r.group) || '',
        category: toText(r.category) || '',
        name: toText(r.name) || '',
        price: toNumber(r.price),
        code: toText(r.code) || '',
        note: toText(r.note) || '',
        imageUrl: toText(r.imageUrl) || '',
        sortOrder: toNumber(r.sortOrder) || 0,
        active: r.active == null || String(r.active).trim() === '' ? true : toBool(r.active),
        deleted: toBool(r.deleted),
        groupCode: toText(r.groupCode) || '',
        categoryCode: toText(r.categoryCode) || '',
        requiresSettlement: toText(r.requiresSettlement) || '',
        supplierName: toText(r.supplierName) || '',
      }));
    const categories = new Map<string, { group: string; category: string; groupCode: string; categoryCode: string; count: number }>();
    for (const row of items) {
      if (row.deleted) continue;
      const key = `${row.groupCode}|${row.categoryCode}|${row.group}|${row.category}`;
      const cur = categories.get(key) || {
        group: row.group,
        category: row.category,
        groupCode: row.groupCode,
        categoryCode: row.categoryCode,
        count: 0,
      };
      cur.count += 1;
      categories.set(key, cur);
    }
    const missingImages = items.filter((r) => !r.deleted && r.active && !r.imageUrl).length;
    res.json({
      ok: true,
      source: 'sheet',
      items,
      categories: [...categories.values()],
      totals: { items: items.length, categories: categories.size, missingImages },
    });
  } catch (err) {
    next(err);
  }
});

menuRouter.get('/ops/menu', requirePermission('menu'), async (_req, res, next) => {
  try {
    const [items, version] = await Promise.all([
      getPool().query<MenuRow>(
        `SELECT id, group_name, category_name, name, price, code, note, image_url, sort_order,
                active, deleted, group_code, category_code, version, updated_at,
                requires_settlement, supplier_name, supplier_cost
         FROM menu_items
         ORDER BY group_code NULLS LAST, category_code NULLS LAST, sort_order, code`,
      ),
      menuVersion(),
    ]);
    const categories = await listMenuCategories();
    res.json({ ok: true, version, items: items.rows, categories });
  } catch (err) {
    next(err);
  }
});

menuRouter.post('/ops/menu/seed', requireSuper(), async (req, res, next) => {
  try {
    const replace = req.body?.replace === true || req.query.replace === '1';
    const out = await seedBuiltInMenu({ replace, onlyIfEmpty: !replace });
    let sheet;
    if (!out.skipped && out.upserted > 0) {
      sheet = await pushMenuAfterPgChange(req, out.version);
    }
    await auditFromRequest(req, 'ops.menu.seed', undefined, { ...out, sheet });
    res.json({ ok: true, ...out, sheet });
  } catch (err) {
    next(err);
  }
});

menuRouter.post('/ops/menu/seed-from-sheet', requireSuper(), async (req, res, next) => {
  try {
    const replace = req.body?.replace === true || req.query.replace === '1';
    const { rows } = await readSheet('Menu');
    if (replace) {
      await getPool().query('TRUNCATE menu_items');
    }
    let upserted = 0;
    for (const r of rows) {
      const name = toText(r.name);
      if (!name) continue;
      const code = toText(r.code);
      const id = code || randomUUID();
      await getPool().query(
        `INSERT INTO menu_items (
           id, group_name, category_name, name, price, code, note, image_url, sort_order,
           active, deleted, group_code, category_code, version, updated_at,
           requires_settlement, supplier_name, supplier_cost, synced_at)
         VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13,$14,$15,$16,$17,$18, now())
         ON CONFLICT (id) DO UPDATE SET
           group_name=$2, category_name=$3, name=$4, price=$5, code=$6, note=$7, image_url=$8,
           sort_order=$9, active=$10, deleted=$11, group_code=$12, category_code=$13, version=$14,
           updated_at=$15, requires_settlement=$16, supplier_name=$17, supplier_cost=$18, synced_at=now()`,
        [
          id,
          toText(r.group),
          toText(r.category),
          name,
          toNumber(r.price),
          code,
          toText(r.note),
          toText(r.imageUrl),
          Number(r.sortOrder || 0) || 0,
          r.active == null || String(r.active).trim() === '' ? true : toBool(r.active),
          toBool(r.deleted),
          toText(r.groupCode),
          toText(r.categoryCode),
          toNumber(r.version),
          r.updatedAt ? new Date(String(r.updatedAt)).toISOString() : new Date().toISOString(),
          toText(r.requiresSettlement),
          toText(r.supplierName),
          toNumber(r.supplierCost),
        ],
      );
      upserted += 1;
    }
    const version = await bumpMenuVersion();
    await auditFromRequest(req, 'ops.menu.seedFromSheet', undefined, { upserted, replace, version });
    const sheet = await pushMenuAfterPgChange(req, version);
    res.json({ ok: true, upserted, replace, version, sheet });
  } catch (err) {
    next(err);
  }
});

menuRouter.post('/ops/menu/items', requirePermission('menu'), async (req, res, next) => {
  try {
    const parsed = itemSchema.safeParse(req.body);
    if (!parsed.success) throw HttpError.badRequest('name required');
    const p = parsed.data;
    let code = String(p.code || '').trim();
    if (!code) {
      const cat = String(p.categoryCode || p.groupCode || 'x').trim().toLowerCase();
      const existing = await getPool().query<{ code: string }>(
        `SELECT code FROM menu_items WHERE code IS NOT NULL AND code <> ''`,
      );
      code = nextMenuCode(cat, existing.rows.map((r) => r.code));
    }
    const version = await bumpMenuVersion();
    const id = code;
    await getPool().query(
      `INSERT INTO menu_items (
         id, group_name, category_name, name, price, code, note, image_url, sort_order,
         active, deleted, group_code, category_code, version, updated_at,
         requires_settlement, supplier_name, supplier_cost, synced_at)
       VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13,$14, now(),$15,$16,$17, now())
       ON CONFLICT (id) DO UPDATE SET
         group_name=$2, category_name=$3, name=$4, price=$5, code=$6, note=$7, image_url=$8,
         sort_order=$9, active=$10, deleted=$11, group_code=$12, category_code=$13, version=$14,
         updated_at=now(), requires_settlement=$15, supplier_name=$16, supplier_cost=$17, synced_at=now()`,
      [
        id,
        p.group ?? null,
        p.category ?? null,
        p.name,
        p.price ?? null,
        code,
        p.note ?? null,
        p.imageUrl ?? null,
        p.sortOrder ?? 0,
        p.active !== false,
        p.deleted === true,
        p.groupCode ?? null,
        p.categoryCode ?? null,
        version,
        p.requiresSettlement ?? null,
        p.supplierName ?? null,
        p.supplierCost ?? null,
      ],
    );
    if (p.groupCode || p.categoryCode || p.group) {
      const groupCode = String(p.groupCode || '').trim().toLowerCase();
      const categoryCode = String(p.categoryCode || groupCode || code).trim().toLowerCase();
      if (categoryCode) {
        await upsertMenuCategory({
          groupCode: groupCode || categoryCode.replace(/\d+$/, '') || 'x',
          categoryCode,
          group: p.group || groupCode || categoryCode,
          category: p.category || p.group || categoryCode,
        });
      }
    }
    await auditFromRequest(req, 'ops.menu.upsert', code, { code, name: p.name, version });
    const sheet = await pushMenuAfterPgChange(req, version);
    res.json({ ok: true, code, version, sheet });
  } catch (err) {
    next(err);
  }
});

menuRouter.post('/ops/menu/items/update', requirePermission('menu'), async (req, res, next) => {
  try {
    const parsed = itemSchema.extend({ code: z.string().min(1) }).safeParse(req.body);
    if (!parsed.success) throw HttpError.badRequest('code + name required');
    const p = parsed.data;
    const found = await getPool().query(`SELECT id FROM menu_items WHERE code = $1 OR id = $1 LIMIT 1`, [p.code]);
    if (!found.rows[0]) throw HttpError.notFound('Menu item not found');
    const version = await bumpMenuVersion();
    await getPool().query(
      `UPDATE menu_items SET
         group_name = COALESCE($2, group_name),
         category_name = COALESCE($3, category_name),
         name = $4,
         price = COALESCE($5, price),
         note = COALESCE($6, note),
         image_url = COALESCE($7, image_url),
         sort_order = COALESCE($8, sort_order),
         active = COALESCE($9, active),
         deleted = COALESCE($10, deleted),
         group_code = COALESCE($11, group_code),
         category_code = COALESCE($12, category_code),
         requires_settlement = COALESCE($13, requires_settlement),
         supplier_name = COALESCE($14, supplier_name),
         supplier_cost = COALESCE($15, supplier_cost),
         version = $16,
         updated_at = now(),
         synced_at = now()
       WHERE id = $1`,
      [
        found.rows[0].id,
        p.group ?? null,
        p.category ?? null,
        p.name,
        p.price ?? null,
        p.note ?? null,
        p.imageUrl ?? null,
        p.sortOrder ?? null,
        p.active,
        p.deleted,
        p.groupCode ?? null,
        p.categoryCode ?? null,
        p.requiresSettlement ?? null,
        p.supplierName ?? null,
        p.supplierCost ?? null,
        version,
      ],
    );
    await auditFromRequest(req, 'ops.menu.update', p.code, { version });
    const sheet = await pushMenuAfterPgChange(req, version);
    res.json({ ok: true, code: p.code, version, sheet });
  } catch (err) {
    next(err);
  }
});

menuRouter.post('/ops/menu/categories/create', requirePermission('menu'), async (req, res, next) => {
  try {
    const parsed = z
      .object({
        group: z.string().min(1),
        category: z.string().optional(),
        groupCode: z.string().optional(),
        categoryCode: z.string().optional(),
      })
      .safeParse(req.body);
    if (!parsed.success) throw HttpError.badRequest('group name required');
    const group = parsed.data.group.trim();
    const category = (parsed.data.category || group).trim() || group;
    const existingGroups = await getPool().query<{ group_code: string | null }>(
      `SELECT DISTINCT group_code FROM menu_items WHERE COALESCE(group_code,'') <> ''
       UNION
       SELECT DISTINCT group_code FROM menu_categories WHERE COALESCE(group_code,'') <> ''`,
    ).catch(async () =>
      getPool().query<{ group_code: string | null }>(
        `SELECT DISTINCT group_code FROM menu_items WHERE COALESCE(group_code,'') <> ''`,
      ),
    );
    const usedLetters = existingGroups.rows.map((r) => String(r.group_code || ''));
    let groupCode = String(parsed.data.groupCode || '').trim().toLowerCase();
    if (!groupCode) {
      try {
        groupCode = nextGroupLetter(usedLetters);
      } catch (e) {
        throw HttpError.badRequest(String(e));
      }
    }
    const existingCats = await getPool().query<{ category_code: string | null }>(
      `SELECT DISTINCT category_code FROM menu_items WHERE COALESCE(category_code,'') <> ''
       UNION
       SELECT DISTINCT category_code FROM menu_categories WHERE COALESCE(category_code,'') <> ''`,
    ).catch(async () =>
      getPool().query<{ category_code: string | null }>(
        `SELECT DISTINCT category_code FROM menu_items WHERE COALESCE(category_code,'') <> ''`,
      ),
    );
    let categoryCode = String(parsed.data.categoryCode || '').trim().toLowerCase();
    if (!categoryCode) {
      categoryCode = nextCategoryCode(
        groupCode,
        existingCats.rows.map((r) => String(r.category_code || '')),
      );
    }
    await upsertMenuCategory({ groupCode, categoryCode, group, category });
    const version = await bumpMenuVersion();
    await auditFromRequest(req, 'ops.menu.categoryCreate', categoryCode, {
      group,
      category,
      groupCode,
      categoryCode,
      version,
    });
    const sheet = await pushMenuAfterPgChange(req, version);
    res.json({ ok: true, group, category, groupCode, categoryCode, version, sheet });
  } catch (err) {
    next(err);
  }
});

menuRouter.post('/ops/menu/items/bulk', requirePermission('menu'), async (req, res, next) => {
  try {
    const parsed = z
      .object({
        group: z.string().optional(),
        category: z.string().optional(),
        groupCode: z.string().optional(),
        categoryCode: z.string().optional(),
        text: z.string().optional(),
        csv: z.string().optional(),
        rows: z
          .array(
            z.object({
              name: z.string().min(1),
              price: z.coerce.number().optional(),
              code: z.string().optional(),
              note: z.string().optional(),
              group: z.string().optional(),
              category: z.string().optional(),
              groupCode: z.string().optional(),
              categoryCode: z.string().optional(),
            }),
          )
          .optional(),
      })
      .safeParse(req.body);
    if (!parsed.success) throw HttpError.badRequest('invalid payload');
    const p = parsed.data;
    const fromText = parseMenuBulkText(p.text || p.csv || '');
    const rows = [...(p.rows || []), ...fromText];
    if (!rows.length) throw HttpError.badRequest('no items — paste 名称 价格 or upload csv');

    let defaultGroupCode = String(p.groupCode || '').trim().toLowerCase();
    let defaultCategoryCode = String(p.categoryCode || '').trim().toLowerCase();
    let defaultGroup = String(p.group || '').trim();
    let defaultCategory = String(p.category || '').trim();
    if (defaultCategoryCode && (!defaultGroup || !defaultGroupCode || !defaultCategory)) {
      const cats = await listMenuCategories();
      const hit = cats.find((c) => c.categoryCode === defaultCategoryCode);
      if (hit) {
        defaultGroup = defaultGroup || hit.group;
        defaultCategory = defaultCategory || hit.category;
        defaultGroupCode = defaultGroupCode || hit.groupCode;
      }
    }
    if (!defaultCategoryCode) {
      defaultCategoryCode = (defaultGroupCode || 'x').toLowerCase();
      if (!/^\d/.test(defaultCategoryCode.slice(-1)) && defaultCategoryCode !== 'x') {
        defaultCategoryCode = `${defaultCategoryCode}1`;
      }
    }
    if (!defaultGroupCode) defaultGroupCode = defaultCategoryCode.replace(/\d+$/, '') || 'x';
    if (!defaultGroup) defaultGroup = defaultCategory || defaultGroupCode;
    if (!defaultCategory) defaultCategory = defaultGroup;

    const existing = await getPool().query<{ code: string }>(
      `SELECT code FROM menu_items WHERE code IS NOT NULL AND code <> ''`,
    );
    const codes = existing.rows.map((r) => r.code);
    const created: { name: string; code: string; price?: number }[] = [];
    const skipped: { name: string; reason: string }[] = [];
    let version = await menuVersion();

    for (const row of rows) {
      const name = String(row.name || '').trim();
      if (!name) {
        skipped.push({ name: '', reason: 'empty name' });
        continue;
      }
      const categoryCode = String(row.categoryCode || defaultCategoryCode).trim().toLowerCase();
      const groupCode = String(row.groupCode || defaultGroupCode).trim().toLowerCase();
      const group = String(row.group || defaultGroup).trim();
      const category = String(row.category || defaultCategory).trim();
      let code = String(row.code || '').trim().toLowerCase();
      if (!code) {
        code = nextMenuCode(categoryCode, codes);
      } else if (codes.includes(code)) {
        skipped.push({ name, reason: `code ${code} exists` });
        continue;
      }
      codes.push(code);
      version = await bumpMenuVersion();
      await getPool().query(
        `INSERT INTO menu_items (
           id, group_name, category_name, name, price, code, note, image_url, sort_order,
           active, deleted, group_code, category_code, version, updated_at,
           requires_settlement, supplier_name, supplier_cost, synced_at)
         VALUES ($1,$2,$3,$4,$5,$6,$7,NULL,0,true,false,$8,$9,$10, now(),NULL,NULL,NULL, now())
         ON CONFLICT (id) DO UPDATE SET
           group_name=$2, category_name=$3, name=$4, price=$5, code=$6, note=$7,
           group_code=$8, category_code=$9, version=$10, updated_at=now(), synced_at=now()`,
        [code, group, category, name, row.price ?? null, code, row.note ?? null, groupCode, categoryCode, version],
      );
      created.push({ name, code, price: row.price });
    }

    await upsertMenuCategory({
      groupCode: defaultGroupCode,
      categoryCode: defaultCategoryCode,
      group: defaultGroup,
      category: defaultCategory,
    });
    await auditFromRequest(req, 'ops.menu.bulk', defaultCategoryCode, {
      created: created.length,
      skipped: skipped.length,
      version,
    });
    const sheet = await pushMenuAfterPgChange(req, version);
    res.json({ ok: true, created, skipped, version, sheet });
  } catch (err) {
    next(err);
  }
});

menuRouter.post('/ops/menu/categories', requirePermission('menu'), async (req, res, next) => {
  try {
    const parsed = z
      .object({
        fromGroupCode: z.string().optional(),
        fromCategoryCode: z.string().optional(),
        fromGroup: z.string().optional(),
        fromCategory: z.string().optional(),
        group: z.string().optional(),
        category: z.string().optional(),
        groupCode: z.string().optional(),
        categoryCode: z.string().optional(),
      })
      .safeParse(req.body);
    if (!parsed.success) throw HttpError.badRequest('invalid payload');
    const p = parsed.data;
    if (!p.fromGroupCode && !p.fromCategoryCode && !p.fromGroup && !p.fromCategory) {
      throw HttpError.badRequest('from group/category required');
    }
    const version = await bumpMenuVersion();
    const updated = await getPool().query(
      `UPDATE menu_items SET
         group_name = COALESCE($5, group_name),
         category_name = COALESCE($6, category_name),
         group_code = COALESCE($7, group_code),
         category_code = COALESCE($8, category_code),
         version = $9,
         updated_at = now()
       WHERE deleted = false
         AND ($1::text = '' OR COALESCE(group_code,'') = $1)
         AND ($2::text = '' OR COALESCE(category_code,'') = $2)
         AND ($3::text = '' OR COALESCE(group_name,'') = $3)
         AND ($4::text = '' OR COALESCE(category_name,'') = $4)
       RETURNING id`,
      [
        p.fromGroupCode || '',
        p.fromCategoryCode || '',
        p.fromGroup || '',
        p.fromCategory || '',
        p.group ?? null,
        p.category ?? null,
        p.groupCode ?? null,
        p.categoryCode ?? null,
        version,
      ],
    );
    if (p.fromCategoryCode || p.categoryCode) {
      const fromCode = (p.fromCategoryCode || p.categoryCode || '').trim();
      const nextCode = (p.categoryCode || p.fromCategoryCode || '').trim();
      if (fromCode && nextCode && fromCode !== nextCode) {
        await getPool()
          .query(`DELETE FROM menu_categories WHERE category_code = $1`, [fromCode])
          .catch(() => undefined);
      }
      const catCode = nextCode || fromCode;
      if (catCode) {
        await upsertMenuCategory({
          groupCode: (p.groupCode || p.fromGroupCode || '').trim().toLowerCase() || catCode.replace(/\d+$/, ''),
          categoryCode: catCode.toLowerCase(),
          group: p.group || p.fromGroup || catCode,
          category: p.category || p.fromCategory || p.group || catCode,
        });
      }
    }
    await auditFromRequest(req, 'ops.menu.category', `${p.fromGroupCode || ''}/${p.fromCategoryCode || ''}`, {
      count: updated.rowCount,
      version,
    });
    const sheet = await pushMenuAfterPgChange(req, version);
    res.json({ ok: true, updated: updated.rowCount || 0, version, sheet });
  } catch (err) {
    next(err);
  }
});

menuRouter.post('/ops/menu/items/delete', requirePermission('menu'), async (req, res, next) => {
  try {
    const parsed = z.object({ code: z.string().min(1), hard: z.boolean().optional() }).safeParse(req.body);
    if (!parsed.success) throw HttpError.badRequest('code required');
    if (parsed.data.hard) {
      await getPool().query(`DELETE FROM menu_items WHERE code = $1 OR id = $1`, [parsed.data.code]);
    } else {
      await getPool().query(
        `UPDATE menu_items SET deleted = true, active = false, updated_at = now() WHERE code = $1 OR id = $1`,
        [parsed.data.code],
      );
    }
    const version = await bumpMenuVersion();
    await auditFromRequest(req, 'ops.menu.delete', parsed.data.code, { hard: !!parsed.data.hard, version });
    const sheet = await pushMenuAfterPgChange(req, version);
    res.json({ ok: true, version, sheet });
  } catch (err) {
    next(err);
  }
});

menuRouter.post('/ops/menu/push', requirePermission('menu'), async (req, res, next) => {
  try {
    if (!req.admin) throw HttpError.unauthorized();
    const sheet = await pushMenuToSheet(menuPushActorFromAdmin(req.admin), { bumpVersion: true });
    await auditFromRequest(req, 'ops.menu.push', undefined, sheet);
    res.json(sheet);
  } catch (err) {
    next(err);
  }
});

menuRouter.post('/ops/menu/items/image', requirePermission('menu'), async (req, res, next) => {
  try {
    if (!req.admin) throw HttpError.unauthorized();
    const parsed = z
      .object({
        code: z.string().min(1),
        mime: z.string().optional(),
        dataBase64: z.string().min(16),
        maxBytes: z.coerce.number().int().positive().optional(),
      })
      .safeParse(req.body);
    if (!parsed.success) throw HttpError.badRequest('code + dataBase64 required');
    const raw = parsed.data.dataBase64.replace(/^data:[^;]+;base64,/, '');
    let buf: Buffer;
    try {
      buf = Buffer.from(raw, 'base64');
    } catch {
      throw HttpError.badRequest('invalid base64');
    }
    if (!buf.length) throw HttpError.badRequest('empty image');
    const maxBytes = parsed.data.maxBytes || 6 * 1024 * 1024;
    if (buf.length > maxBytes) {
      throw HttpError.badRequest(`image too large (max ${Math.round(maxBytes / 1024)}KB)`);
    }
    const mime = (parsed.data.mime || 'image/jpeg').toLowerCase();
    const ext = mime.includes('png') ? 'png' : mime.includes('webp') ? 'webp' : mime.includes('gif') ? 'gif' : 'jpg';
    const safeCode = parsed.data.code.replace(/[^a-zA-Z0-9._-]/g, '_');
    const dir = resolve(config.uploadsDir, 'menu');
    mkdirSync(dir, { recursive: true });
    const filename = `${safeCode}.${ext}`;
    writeFileSync(resolve(dir, filename), buf);
    const publicBase = config.publicBaseUrl.replace(/\/$/, '');
    if (!publicBase) throw HttpError.badRequest('PUBLIC_BASE_URL is not set');
    const imageUrl = `${publicBase}/media/menu/${filename}`;
    const existing = await getPool().query<{ name: string }>(
      `SELECT name FROM menu_items WHERE (code = $1 OR id = $1) AND deleted = false LIMIT 1`,
      [parsed.data.code],
    );
    if (!existing.rowCount) throw HttpError.notFound('menu item not found');
    const version = await bumpMenuVersion();
    await getPool().query(
      `UPDATE menu_items SET image_url = $2, version = $3, updated_at = now() WHERE code = $1 OR id = $1`,
      [parsed.data.code, imageUrl, version],
    );
    await auditFromRequest(req, 'ops.menu.image', parsed.data.code, { imageUrl, bytes: buf.length, version });
    const sheet = await pushMenuAfterPgChange(req, version);
    res.json({ ok: true, imageUrl, version, sheet });
  } catch (err) {
    next(err);
  }
});

menuRouter.post('/ops/menu/sync-images', requirePermission('menu'), async (req, res, next) => {
  try {
    if (!req.admin) throw HttpError.unauthorized();
    throw new HttpError(
      410,
      '01006',
      '菜图不再扫 Drive。上传后会自动推送到 Sheet。',
    );
  } catch (err) {
    next(err);
  }
});
