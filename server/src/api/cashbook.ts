import { randomUUID } from 'node:crypto';
import { Router } from 'express';
import { z } from 'zod';
import { getPool } from '../db/pool';
import { HttpError } from '../core/httpError';
import { requirePermission, requireSuper } from '../middleware/auth';
import { auditFromRequest } from '../audit/audit';
import { ADMIN_SHOP_KEY, bumpInventoryQty, insertShopCashbook, roundMoney } from '../inventory/retail';

export const cashbookRouter = Router();

export const CASHBOOK_INCOME_CATEGORIES = [
  'device_sale',
  'printer_sale',
  'paper_sale',
  'accessory_sale',
  'repair',
  'other_income',
] as const;

export const CASHBOOK_EXPENSE_CATEGORIES = [
  'device_buy',
  'printer_buy',
  'paper_buy',
  'accessory_buy',
  'repair_parts',
  'shipping',
  'other_expense',
] as const;

const ALL_CATEGORIES = [...CASHBOOK_INCOME_CATEGORIES, ...CASHBOOK_EXPENSE_CATEGORIES] as const;

const optionalText = z.preprocess((v) => (v === '' || v == null ? undefined : v), z.string().optional());
const optionalNumber = z.preprocess(
  (v) => (v === '' || v == null ? undefined : v),
  z.coerce.number().finite().optional(),
);

const entrySchema = z.object({
  kind: z.enum(['income', 'expense']),
  category: z.enum(ALL_CATEGORIES),
  itemName: optionalText,
  qty: optionalNumber,
  unitPrice: optionalNumber,
  amount: optionalNumber,
  currency: optionalText,
  paymentMethod: z.enum(['Cash', 'Card', 'Transfer']).optional(),
  businessDate: optionalText,
  merchantPhone: optionalText,
  merchantName: optionalText,
  note: optionalText,
  inventoryId: optionalText,
});

const CASHBOOK_SELECT = `id, kind, category, item_name, qty, unit_price, amount, currency, payment_method,
              business_date, merchant_phone, merchant_name, note, actor_id, actor_role,
              shop_key, line_type, sale_id, inventory_id, product_code, unit_cost,
              voided_at, created_at, updated_at`;

function resolveAmount(qty?: number, unitPrice?: number, amount?: number): number {
  if (amount != null && Number.isFinite(amount) && amount > 0) return roundMoney(amount);
  if (qty != null && unitPrice != null && qty > 0 && unitPrice >= 0) {
    const computed = roundMoney(qty * unitPrice);
    if (computed > 0) return computed;
  }
  throw HttpError.badRequest('amount > 0 required (or qty × unitPrice)');
}

function assertCategoryKind(kind: 'income' | 'expense', category: string) {
  const ok =
    kind === 'income'
      ? (CASHBOOK_INCOME_CATEGORIES as readonly string[]).includes(category)
      : (CASHBOOK_EXPENSE_CATEGORIES as readonly string[]).includes(category);
  if (!ok) throw HttpError.badRequest(`category ${category} does not match kind ${kind}`);
}

cashbookRouter.get('/ops/cashbook/categories', requirePermission('cashbook'), (_req, res) => {
  res.json({
    ok: true,
    shopKey: ADMIN_SHOP_KEY,
    income: CASHBOOK_INCOME_CATEGORIES,
    expense: CASHBOOK_EXPENSE_CATEGORIES,
  });
});

cashbookRouter.get('/ops/cashbook/summary', requireSuper(), async (req, res, next) => {
  try {
    const from = typeof req.query.from === 'string' ? req.query.from.trim() : '';
    const to = typeof req.query.to === 'string' ? req.query.to.trim() : '';
    const totals = await getPool().query(
      `SELECT
         COALESCE(SUM(CASE WHEN kind = 'income' THEN amount ELSE 0 END), 0)::float AS income,
         COALESCE(SUM(CASE WHEN kind = 'expense' THEN amount ELSE 0 END), 0)::float AS expense,
         COALESCE(SUM(CASE WHEN kind = 'income' THEN amount ELSE -amount END), 0)::float AS net,
         COUNT(*) FILTER (WHERE kind = 'income')::int AS income_count,
         COUNT(*) FILTER (WHERE kind = 'expense')::int AS expense_count,
         COALESCE(SUM(CASE WHEN kind = 'income' AND line_type = 'sale' THEN COALESCE(unit_cost,0) * COALESCE(qty,0) ELSE 0 END), 0)::float AS cogs,
         COALESCE(SUM(CASE WHEN kind = 'income' AND line_type = 'sale' THEN amount - COALESCE(unit_cost,0) * COALESCE(qty,0) ELSE 0 END), 0)::float AS gross_profit
       FROM admin_cashbook
       WHERE voided_at IS NULL
         AND shop_key = $3
         AND ($1::text = '' OR business_date >= $1::date)
         AND ($2::text = '' OR business_date <= $2::date)`,
      [from, to, ADMIN_SHOP_KEY],
    );
    const byCategory = await getPool().query(
      `SELECT kind, category, line_type, COUNT(*)::int AS count, COALESCE(SUM(amount), 0)::float AS amount
       FROM admin_cashbook
       WHERE voided_at IS NULL
         AND shop_key = $3
         AND ($1::text = '' OR business_date >= $1::date)
         AND ($2::text = '' OR business_date <= $2::date)
       GROUP BY kind, category, line_type
       ORDER BY kind, amount DESC`,
      [from, to, ADMIN_SHOP_KEY],
    );
    res.json({
      ok: true,
      shopKey: ADMIN_SHOP_KEY,
      shopName: 'Admin 独立店',
      from: from || null,
      to: to || null,
      totals: totals.rows[0],
      byCategory: byCategory.rows,
    });
  } catch (err) {
    next(err);
  }
});

cashbookRouter.get('/ops/cashbook', requireSuper(), async (req, res, next) => {
  try {
    const kind = typeof req.query.kind === 'string' ? req.query.kind.trim() : '';
    const category = typeof req.query.category === 'string' ? req.query.category.trim() : '';
    const from = typeof req.query.from === 'string' ? req.query.from.trim() : '';
    const to = typeof req.query.to === 'string' ? req.query.to.trim() : '';
    const q = typeof req.query.q === 'string' ? req.query.q.trim() : '';
    const includeVoided = req.query.includeVoided === '1' || req.query.includeVoided === 'true';
    const limit = Math.min(500, Math.max(1, Number(req.query.limit) || 150));
    const result = await getPool().query(
      `SELECT ${CASHBOOK_SELECT}
       FROM admin_cashbook
       WHERE shop_key = $8
         AND ($1::text = '' OR kind = $1)
         AND ($2::text = '' OR category = $2)
         AND ($3::text = '' OR business_date >= $3::date)
         AND ($4::text = '' OR business_date <= $4::date)
         AND ($5::boolean OR voided_at IS NULL)
         AND ($6::text = '' OR COALESCE(item_name,'') ILIKE '%' || $6 || '%'
              OR COALESCE(merchant_phone,'') ILIKE '%' || $6 || '%'
              OR COALESCE(merchant_name,'') ILIKE '%' || $6 || '%'
              OR COALESCE(note,'') ILIKE '%' || $6 || '%'
              OR COALESCE(product_code,'') ILIKE '%' || $6 || '%'
              OR COALESCE(sale_id,'') ILIKE '%' || $6 || '%')
       ORDER BY business_date DESC, created_at DESC
       LIMIT $7`,
      [kind, category, from, to, includeVoided, q, limit, ADMIN_SHOP_KEY],
    );
    res.json({ ok: true, shopKey: ADMIN_SHOP_KEY, rows: result.rows });
  } catch (err) {
    next(err);
  }
});

cashbookRouter.post('/ops/cashbook', requirePermission('cashbook'), async (req, res, next) => {
  try {
    if (!req.admin) throw HttpError.unauthorized();
    const parsed = entrySchema.safeParse(req.body);
    if (!parsed.success) throw HttpError.badRequest('kind + category required');
    const p = parsed.data;
    assertCategoryKind(p.kind, p.category);
    const amount = resolveAmount(p.qty, p.unitPrice, p.amount);
    const qty = p.qty != null && p.qty > 0 ? p.qty : p.inventoryId ? 1 : null;
    const id = randomUUID();
    const client = await getPool().connect();
    try {
      await client.query('BEGIN');
      let productCode: string | null = null;
      let unitCost: number | null = null;
      if (p.inventoryId) {
        const inv = await client.query<{ product_code: string | null; unit_cost: string | null; name: string }>(
          `SELECT product_code, unit_cost::text, name FROM admin_inventory WHERE id = $1`,
          [p.inventoryId],
        );
        if (!inv.rows[0]) throw HttpError.notFound('inventory item not found');
        productCode = inv.rows[0].product_code;
        unitCost = inv.rows[0].unit_cost != null ? Number(inv.rows[0].unit_cost) : null;
      }
      await insertShopCashbook(client, {
        id,
        kind: p.kind,
        category: p.category,
        itemName: p.itemName || '',
        qty: qty ?? 0,
        unitPrice: p.unitPrice ?? amount,
        amount,
        currency: p.currency,
        paymentMethod: p.paymentMethod,
        businessDate: p.businessDate,
        merchantPhone: p.merchantPhone,
        merchantName: p.merchantName,
        note: p.note || '',
        actorId: req.admin.userId,
        actorRole: req.admin.role,
        lineType: 'manual',
        inventoryId: p.inventoryId || null,
        productCode,
        unitCost,
      });
      if (p.inventoryId && qty) {
        await bumpInventoryQty(client, {
          inventoryId: p.inventoryId,
          delta: p.kind === 'expense' ? Math.abs(qty) : -Math.abs(qty),
          reason: `cashbook:${p.kind}:${p.category}`,
          cashbookId: id,
          actorId: req.admin.userId,
        });
      }
      await client.query('COMMIT');
    } catch (err) {
      await client.query('ROLLBACK');
      throw err;
    } finally {
      client.release();
    }
    const inserted = await getPool().query(`SELECT ${CASHBOOK_SELECT} FROM admin_cashbook WHERE id = $1`, [id]);
    await auditFromRequest(req, 'ops.cashbook.create', id, { kind: p.kind, category: p.category, amount });
    res.json({ ok: true, shopKey: ADMIN_SHOP_KEY, row: inserted.rows[0] });
  } catch (err) {
    next(err);
  }
});

cashbookRouter.post('/ops/cashbook/:id/update', requireSuper(), async (req, res, next) => {
  try {
    if (!req.admin) throw HttpError.unauthorized();
    const id = String(req.params.id || '').trim();
    if (!id) throw HttpError.badRequest('id required');
    const parsed = entrySchema.partial().extend({ kind: z.enum(['income', 'expense']).optional() }).safeParse(req.body);
    if (!parsed.success) throw HttpError.badRequest('invalid payload');
    const existing = await getPool().query<{
      kind: string;
      category: string;
      qty: string | null;
      unit_price: string | null;
      amount: string;
      voided_at: string | null;
    }>(
      `SELECT kind, category, qty::text, unit_price::text, amount::text, voided_at FROM admin_cashbook WHERE id = $1`,
      [id],
    );
    if (!existing.rows[0]) throw HttpError.notFound('cashbook entry not found');
    if (existing.rows[0].voided_at) throw HttpError.badRequest('already voided');
    const p = parsed.data;
    const kind = (p.kind || existing.rows[0].kind) as 'income' | 'expense';
    const category = p.category || existing.rows[0].category;
    assertCategoryKind(kind, category);
    const qty = p.qty !== undefined ? p.qty : existing.rows[0].qty != null ? Number(existing.rows[0].qty) : undefined;
    const unitPrice =
      p.unitPrice !== undefined ? p.unitPrice : existing.rows[0].unit_price != null ? Number(existing.rows[0].unit_price) : undefined;
    const amount =
      p.amount !== undefined || p.qty !== undefined || p.unitPrice !== undefined
        ? resolveAmount(qty, unitPrice, p.amount ?? Number(existing.rows[0].amount))
        : Number(existing.rows[0].amount);
    const updated = await getPool().query(
      `UPDATE admin_cashbook SET
         kind = $2,
         category = $3,
         item_name = COALESCE($4, item_name),
         qty = COALESCE($5, qty),
         unit_price = COALESCE($6, unit_price),
         amount = $7,
         currency = COALESCE($8, currency),
         payment_method = COALESCE($9, payment_method),
         business_date = COALESCE($10::date, business_date),
         merchant_phone = COALESCE($11, merchant_phone),
         merchant_name = COALESCE($12, merchant_name),
         note = COALESCE($13, note),
         updated_at = now()
       WHERE id = $1
       RETURNING ${CASHBOOK_SELECT}`,
      [
        id,
        kind,
        category,
        p.itemName ?? null,
        p.qty ?? null,
        p.unitPrice ?? null,
        amount,
        p.currency ?? null,
        p.paymentMethod ?? null,
        p.businessDate ?? null,
        p.merchantPhone ?? null,
        p.merchantName ?? null,
        p.note ?? null,
      ],
    );
    await auditFromRequest(req, 'ops.cashbook.update', id, { kind, category, amount });
    res.json({ ok: true, row: updated.rows[0] });
  } catch (err) {
    next(err);
  }
});

cashbookRouter.post('/ops/cashbook/:id/void', requireSuper(), async (req, res, next) => {
  try {
    if (!req.admin) throw HttpError.unauthorized();
    const id = String(req.params.id || '').trim();
    if (!id) throw HttpError.badRequest('id required');
    const client = await getPool().connect();
    try {
      await client.query('BEGIN');
      const found = await client.query<{
        id: string;
        kind: string;
        line_type: string;
        qty: string | null;
        inventory_id: string | null;
        voided_at: string | null;
      }>(
        `SELECT id, kind, line_type, qty::text, inventory_id, voided_at FROM admin_cashbook WHERE id = $1 FOR UPDATE`,
        [id],
      );
      if (!found.rows[0]) throw HttpError.notFound('entry not found');
      if (found.rows[0].voided_at) throw HttpError.badRequest('already voided');
      const invId = found.rows[0].inventory_id;
      const qty = found.rows[0].qty != null ? Number(found.rows[0].qty) : 0;
      if (invId && qty > 0) {
        const delta = found.rows[0].kind === 'expense' ? -qty : qty;
        await bumpInventoryQty(client, {
          inventoryId: invId,
          delta,
          reason: `void:${id}`,
          cashbookId: id,
          actorId: req.admin.userId,
        });
      }
      const updated = await client.query(
        `UPDATE admin_cashbook SET voided_at = now(), updated_at = now()
         WHERE id = $1 AND voided_at IS NULL
         RETURNING id, voided_at`,
        [id],
      );
      await client.query('COMMIT');
      await auditFromRequest(req, 'ops.cashbook.void', id, {});
      res.json({ ok: true, row: updated.rows[0] });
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
