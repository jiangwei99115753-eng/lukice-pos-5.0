import { randomUUID } from 'node:crypto';
import { Router } from 'express';
import { z } from 'zod';
import { getPool } from '../db/pool';
import { HttpError } from '../core/httpError';
import { requirePermission } from '../middleware/auth';
import { auditFromRequest } from '../audit/audit';
import {
  ADMIN_SHOP_KEY,
  INVENTORY_CATEGORIES,
  allocateProductCode,
  bumpInventoryQty,
  cashbookCategoryForInventory,
  insertShopCashbook,
  resolveRetailQty,
  resolveRetailUnitCost,
  resolveRetailUnitPrice,
  roundMoney,
} from '../inventory/retail';

export const inventoryRouter = Router();

const optionalText = z.preprocess((v) => (v === '' || v == null ? undefined : v), z.string().optional());
const optionalNumber = z.preprocess(
  (v) => (v === '' || v == null ? undefined : v),
  z.coerce.number().finite().optional(),
);

const INV_SELECT = `id, sku, name, category, qty, unit_cost, unit_price, product_code, note, created_at, updated_at`;

export async function adjustInventoryQty(params: {
  inventoryId: string;
  delta: number;
  reason?: string;
  cashbookId?: string;
  actorId?: string;
}): Promise<{ id: string; qty: number }> {
  const client = await getPool().connect();
  try {
    await client.query('BEGIN');
    const out = await bumpInventoryQty(client, params);
    await client.query('COMMIT');
    return { id: out.id, qty: out.qty };
  } catch (err) {
    await client.query('ROLLBACK');
    throw err;
  } finally {
    client.release();
  }
}

inventoryRouter.get('/ops/inventory', requirePermission('cashbook'), async (_req, res, next) => {
  try {
    const result = await getPool().query(
      `SELECT ${INV_SELECT}
         FROM admin_inventory
        ORDER BY category, name`,
    );
    res.json({ ok: true, shopKey: ADMIN_SHOP_KEY, items: result.rows, categories: INVENTORY_CATEGORIES });
  } catch (err) {
    next(err);
  }
});

inventoryRouter.get('/ops/inventory/:id/log', requirePermission('cashbook'), async (req, res, next) => {
  try {
    const id = String(req.params.id || '').trim();
    const result = await getPool().query(
      `SELECT id, inventory_id, delta, qty_after, reason, cashbook_id, actor_id, created_at
         FROM admin_inventory_log
        WHERE inventory_id = $1
        ORDER BY created_at DESC
        LIMIT 200`,
      [id],
    );
    res.json({ ok: true, rows: result.rows });
  } catch (err) {
    next(err);
  }
});

inventoryRouter.post('/ops/inventory', requirePermission('cashbook'), async (req, res, next) => {
  try {
    if (!req.admin) throw HttpError.unauthorized();
    const parsed = z
      .object({
        name: z.string().min(1),
        sku: optionalText,
        productCode: optionalText,
        category: z.enum(INVENTORY_CATEGORIES).optional(),
        qty: optionalNumber,
        unitCost: optionalNumber,
        unitPrice: optionalNumber,
        note: optionalText,
      })
      .safeParse(req.body);
    if (!parsed.success) throw HttpError.badRequest('name required');
    const p = parsed.data;
    const category = p.category || 'other';
    const client = await getPool().connect();
    try {
      await client.query('BEGIN');
      const productCode = p.productCode?.trim() || (await allocateProductCode(client, category));
      const sku = p.sku?.trim() || productCode;
      const inserted = await client.query(
        `INSERT INTO admin_inventory (id, sku, name, category, qty, unit_cost, unit_price, product_code, note)
         VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9)
         RETURNING ${INV_SELECT}`,
        [
          randomUUID(),
          sku,
          p.name,
          category,
          p.qty ?? 0,
          p.unitCost ?? null,
          p.unitPrice ?? null,
          productCode,
          p.note || '',
        ],
      );
      await client.query('COMMIT');
      await auditFromRequest(req, 'ops.inventory.create', inserted.rows[0].id, p);
      res.json({ ok: true, item: inserted.rows[0] });
    } catch (err) {
      await client.query('ROLLBACK');
      throw err;
    } finally {
      client.release();
    }
  } catch (err) {
    next(err);
  }
});

inventoryRouter.post('/ops/inventory/:id/update', requirePermission('cashbook'), async (req, res, next) => {
  try {
    if (!req.admin) throw HttpError.unauthorized();
    const id = String(req.params.id || '').trim();
    const parsed = z
      .object({
        name: optionalText,
        sku: optionalText,
        productCode: optionalText,
        category: z.enum(INVENTORY_CATEGORIES).optional(),
        unitCost: optionalNumber,
        unitPrice: optionalNumber,
        note: optionalText,
      })
      .safeParse(req.body);
    if (!parsed.success) throw HttpError.badRequest('invalid payload');
    const p = parsed.data;
    const updated = await getPool().query(
      `UPDATE admin_inventory SET
         name = COALESCE($2, name),
         sku = COALESCE($3, sku),
         category = COALESCE($4, category),
         unit_cost = COALESCE($5, unit_cost),
         unit_price = COALESCE($6, unit_price),
         product_code = COALESCE($7, product_code),
         note = COALESCE($8, note),
         updated_at = now()
       WHERE id = $1
       RETURNING ${INV_SELECT}`,
      [id, p.name ?? null, p.sku ?? null, p.category ?? null, p.unitCost ?? null, p.unitPrice ?? null, p.productCode ?? null, p.note ?? null],
    );
    if (!updated.rows[0]) throw HttpError.notFound('inventory item not found');
    await auditFromRequest(req, 'ops.inventory.update', id, p);
    res.json({ ok: true, item: updated.rows[0] });
  } catch (err) {
    next(err);
  }
});

inventoryRouter.post('/ops/inventory/:id/delete', requirePermission('cashbook'), async (req, res, next) => {
  try {
    if (!req.admin) throw HttpError.unauthorized();
    const id = String(req.params.id || '').trim();
    const deleted = await getPool().query(`DELETE FROM admin_inventory WHERE id = $1 RETURNING id, name`, [id]);
    if (!deleted.rows[0]) throw HttpError.notFound('inventory item not found');
    await auditFromRequest(req, 'ops.inventory.delete', id, deleted.rows[0]);
    res.json({ ok: true, item: deleted.rows[0] });
  } catch (err) {
    next(err);
  }
});

inventoryRouter.post('/ops/inventory/:id/adjust', requirePermission('cashbook'), async (req, res, next) => {
  try {
    if (!req.admin) throw HttpError.unauthorized();
    const id = String(req.params.id || '').trim();
    const parsed = z.object({ delta: z.coerce.number().finite(), reason: optionalText }).safeParse(req.body);
    if (!parsed.success) throw HttpError.badRequest('delta required');
    const out = await adjustInventoryQty({
      inventoryId: id,
      delta: parsed.data.delta,
      reason: parsed.data.reason || 'count',
      actorId: req.admin.userId,
    });
    await auditFromRequest(req, 'ops.inventory.adjust', id, parsed.data);
    res.json({ ok: true, ...out });
  } catch (err) {
    next(err);
  }
});

const sellItemSchema = z.object({
  id: z.string().min(1),
  qty: optionalNumber,
  unitPrice: optionalNumber,
});

inventoryRouter.post('/ops/inventory/sell', requirePermission('cashbook'), async (req, res, next) => {
  try {
    if (!req.admin) throw HttpError.unauthorized();
    const parsed = z
      .object({
        items: z.array(sellItemSchema).min(1),
        paymentMethod: z.enum(['Cash', 'Card', 'Transfer']).optional(),
        businessDate: optionalText,
        merchantPhone: optionalText,
        merchantName: optionalText,
        note: optionalText,
      })
      .safeParse(req.body);
    if (!parsed.success) throw HttpError.badRequest('items required');
    const p = parsed.data;
    const saleId = randomUUID();
    const client = await getPool().connect();
    const lines: Array<Record<string, unknown>> = [];
    try {
      await client.query('BEGIN');
      for (const item of p.items) {
        const qty = resolveRetailQty(item.qty);
        const inv = await client.query<{
          id: string;
          name: string;
          category: string;
          product_code: string | null;
          unit_cost: string | null;
          unit_price: string | null;
          qty: string;
        }>(
          `SELECT id, name, category, product_code, unit_cost::text, unit_price::text, qty::text
             FROM admin_inventory WHERE id = $1 FOR UPDATE`,
          [item.id],
        );
        if (!inv.rows[0]) throw HttpError.notFound(`inventory item not found: ${item.id}`);
        const row = inv.rows[0];
        const unitPrice = resolveRetailUnitPrice(item.unitPrice, row.unit_price != null ? Number(row.unit_price) : null);
        const unitCost = row.unit_cost != null ? Number(row.unit_cost) : null;
        const amount = roundMoney(qty * unitPrice);
        const cashbookId = randomUUID();
        await bumpInventoryQty(client, {
          inventoryId: row.id,
          delta: -qty,
          reason: `sale:${saleId}`,
          cashbookId,
          actorId: req.admin.userId,
        });
        await insertShopCashbook(client, {
          id: cashbookId,
          kind: 'income',
          category: cashbookCategoryForInventory(row.category, 'income'),
          itemName: row.name,
          qty,
          unitPrice,
          amount,
          paymentMethod: p.paymentMethod,
          businessDate: p.businessDate,
          merchantPhone: p.merchantPhone,
          merchantName: p.merchantName,
          note: p.note || '',
          actorId: req.admin.userId,
          actorRole: req.admin.role,
          lineType: 'sale',
          saleId,
          inventoryId: row.id,
          productCode: row.product_code,
          unitCost,
        });
        lines.push({
          cashbookId,
          inventoryId: row.id,
          productCode: row.product_code,
          name: row.name,
          qty,
          unitPrice,
          unitCost,
          amount,
        });
      }
      await client.query('COMMIT');
    } catch (err) {
      await client.query('ROLLBACK');
      throw err;
    } finally {
      client.release();
    }
    const total = roundMoney(lines.reduce((sum, line) => sum + Number(line.amount || 0), 0));
    await auditFromRequest(req, 'ops.inventory.sell', saleId, { total, count: lines.length });
    res.json({ ok: true, shopKey: ADMIN_SHOP_KEY, saleId, total, lines });
  } catch (err) {
    next(err);
  }
});

const purchaseItemSchema = z.object({
  id: optionalText,
  name: optionalText,
  sku: optionalText,
  productCode: optionalText,
  category: z.enum(INVENTORY_CATEGORIES).optional(),
  qty: optionalNumber,
  unitCost: optionalNumber,
  unitPrice: optionalNumber,
  note: optionalText,
});

inventoryRouter.post('/ops/inventory/purchase', requirePermission('cashbook'), async (req, res, next) => {
  try {
    if (!req.admin) throw HttpError.unauthorized();
    const parsed = z
      .object({
        items: z.array(purchaseItemSchema).min(1),
        paymentMethod: z.enum(['Cash', 'Card', 'Transfer']).optional(),
        businessDate: optionalText,
        merchantPhone: optionalText,
        merchantName: optionalText,
        note: optionalText,
      })
      .safeParse(req.body);
    if (!parsed.success) throw HttpError.badRequest('items required');
    const p = parsed.data;
    const batchId = randomUUID();
    const client = await getPool().connect();
    const lines: Array<Record<string, unknown>> = [];
    try {
      await client.query('BEGIN');
      for (const item of p.items) {
        const qty = resolveRetailQty(item.qty);
        let invId = item.id?.trim() || '';
        let name = item.name?.trim() || '';
        let category: string = item.category || 'other';
        let productCode = item.productCode?.trim() || '';
        let catalogCost: number | null = null;
        let catalogPrice: number | null = null;

        if (invId) {
          const existing = await client.query<{
            id: string;
            name: string;
            category: string;
            product_code: string | null;
            unit_cost: string | null;
            unit_price: string | null;
          }>(
            `SELECT id, name, category, product_code, unit_cost::text, unit_price::text
               FROM admin_inventory WHERE id = $1 FOR UPDATE`,
            [invId],
          );
          if (!existing.rows[0]) throw HttpError.notFound(`inventory item not found: ${invId}`);
          const row = existing.rows[0];
          name = name || row.name;
          category = item.category || row.category;
          productCode = productCode || row.product_code || '';
          catalogCost = row.unit_cost != null ? Number(row.unit_cost) : null;
          catalogPrice = row.unit_price != null ? Number(row.unit_price) : null;
        } else {
          if (!name) throw HttpError.badRequest('新品须填写名称');
          if (!productCode) productCode = await allocateProductCode(client, category);
          invId = randomUUID();
          await client.query(
            `INSERT INTO admin_inventory (id, sku, name, category, qty, unit_cost, unit_price, product_code, note)
             VALUES ($1,$2,$3,$4,0,$5,$6,$7,$8)`,
            [
              invId,
              item.sku?.trim() || productCode,
              name,
              category,
              item.unitCost ?? null,
              item.unitPrice ?? null,
              productCode,
              item.note || '',
            ],
          );
        }

        const unitCost = resolveRetailUnitCost(item.unitCost, catalogCost);
        const unitPrice = item.unitPrice != null ? resolveRetailUnitPrice(item.unitPrice, catalogPrice) : catalogPrice;
        await client.query(
          `UPDATE admin_inventory SET
             unit_cost = $2,
             unit_price = COALESCE($3, unit_price),
             name = COALESCE(NULLIF($4, ''), name),
             updated_at = now()
           WHERE id = $1`,
          [invId, unitCost, unitPrice, name],
        );

        const amount = roundMoney(qty * unitCost);
        const cashbookId = amount > 0 ? randomUUID() : null;
        await bumpInventoryQty(client, {
          inventoryId: invId,
          delta: qty,
          reason: `purchase:${batchId}`,
          cashbookId,
          actorId: req.admin.userId,
        });
        if (cashbookId) {
          await insertShopCashbook(client, {
            id: cashbookId,
            kind: 'expense',
            category: cashbookCategoryForInventory(category, 'expense'),
            itemName: name,
            qty,
            unitPrice: unitCost,
            amount,
            paymentMethod: p.paymentMethod,
            businessDate: p.businessDate,
            merchantPhone: p.merchantPhone,
            merchantName: p.merchantName,
            note: p.note || item.note || '',
            actorId: req.admin.userId,
            actorRole: req.admin.role,
            lineType: 'purchase',
            saleId: batchId,
            inventoryId: invId,
            productCode,
            unitCost,
          });
        }
        lines.push({
          cashbookId,
          inventoryId: invId,
          productCode,
          name,
          qty,
          unitCost,
          unitPrice,
          amount,
        });
      }
      await client.query('COMMIT');
    } catch (err) {
      await client.query('ROLLBACK');
      throw err;
    } finally {
      client.release();
    }
    const total = roundMoney(lines.reduce((sum, line) => sum + Number(line.amount || 0), 0));
    await auditFromRequest(req, 'ops.inventory.purchase', batchId, { total, count: lines.length });
    res.json({ ok: true, shopKey: ADMIN_SHOP_KEY, purchaseId: batchId, total, lines });
  } catch (err) {
    next(err);
  }
});
