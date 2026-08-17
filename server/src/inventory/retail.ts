import { randomUUID } from 'node:crypto';
import type { PoolClient } from 'pg';
import { HttpError } from '../core/httpError';

export const ADMIN_SHOP_KEY = 'admin_shop';

export const INVENTORY_CATEGORIES = ['device', 'printer', 'paper', 'accessory', 'other'] as const;
export type InventoryCategory = (typeof INVENTORY_CATEGORIES)[number];

export function productCodePrefix(category: string): string {
  switch (category) {
    case 'device':
      return 'D';
    case 'printer':
      return 'P';
    case 'paper':
      return 'R';
    case 'accessory':
      return 'A';
    default:
      return 'X';
  }
}

export function nextProductCode(last: string | null | undefined, prefix: string): string {
  let n = 0;
  if (last) {
    const m = String(last).match(/(\d+)\s*$/);
    if (m) n = Number(m[1]) || 0;
  }
  return `${prefix}-${String(n + 1).padStart(4, '0')}`;
}

export function cashbookCategoryForInventory(invCategory: string, kind: 'income' | 'expense'): string {
  if (kind === 'income') {
    if (invCategory === 'device') return 'device_sale';
    if (invCategory === 'printer') return 'printer_sale';
    if (invCategory === 'paper') return 'paper_sale';
    if (invCategory === 'accessory') return 'accessory_sale';
    return 'other_income';
  }
  if (invCategory === 'device') return 'device_buy';
  if (invCategory === 'printer') return 'printer_buy';
  if (invCategory === 'paper') return 'paper_buy';
  if (invCategory === 'accessory') return 'accessory_buy';
  return 'other_expense';
}

export function resolveRetailQty(qty?: number): number {
  const n = qty == null ? 1 : qty;
  if (!Number.isFinite(n) || n <= 0) throw HttpError.badRequest('数量须大于 0');
  return n;
}

export function resolveRetailUnitPrice(override: number | undefined, catalog: number | null | undefined): number {
  if (override != null && Number.isFinite(override) && override >= 0) return Math.round(override * 100) / 100;
  if (catalog != null && Number.isFinite(Number(catalog)) && Number(catalog) >= 0) {
    return Math.round(Number(catalog) * 100) / 100;
  }
  throw HttpError.badRequest('售价未设置，请填写价格');
}

export function resolveRetailUnitCost(override: number | undefined, catalog: number | null | undefined): number {
  if (override != null && Number.isFinite(override) && override >= 0) return Math.round(override * 100) / 100;
  if (catalog != null && Number.isFinite(Number(catalog)) && Number(catalog) >= 0) {
    return Math.round(Number(catalog) * 100) / 100;
  }
  throw HttpError.badRequest('成本未设置，请填写成本');
}

export function roundMoney(n: number): number {
  return Math.round(n * 100) / 100;
}

export async function allocateProductCode(client: PoolClient, category: string): Promise<string> {
  const prefix = productCodePrefix(category);
  const found = await client.query<{ product_code: string }>(
    `SELECT product_code FROM admin_inventory
      WHERE product_code ~ ('^' || $1 || '-[0-9]+$')
      ORDER BY product_code DESC
      LIMIT 1`,
    [prefix],
  );
  return nextProductCode(found.rows[0]?.product_code, prefix);
}

export type ShopCashbookInsert = {
  id?: string;
  kind: 'income' | 'expense';
  category: string;
  itemName: string;
  qty: number;
  unitPrice: number;
  amount: number;
  currency?: string;
  paymentMethod?: string;
  businessDate?: string | null;
  merchantPhone?: string | null;
  merchantName?: string | null;
  note?: string;
  actorId?: string | null;
  actorRole?: string | null;
  lineType: string;
  saleId?: string | null;
  inventoryId?: string | null;
  productCode?: string | null;
  unitCost?: number | null;
};

export async function insertShopCashbook(client: PoolClient, row: ShopCashbookInsert): Promise<string> {
  const id = row.id || randomUUID();
  await client.query(
    `INSERT INTO admin_cashbook (
       id, kind, category, item_name, qty, unit_price, amount, currency, payment_method,
       business_date, merchant_phone, merchant_name, note, actor_id, actor_role,
       shop_key, line_type, sale_id, inventory_id, product_code, unit_cost
     ) VALUES (
       $1,$2,$3,$4,$5,$6,$7,$8,$9,
       COALESCE($10::date, CURRENT_DATE), $11,$12,$13,$14,$15,
       $16,$17,$18,$19,$20,$21
     )`,
    [
      id,
      row.kind,
      row.category,
      row.itemName || '',
      row.qty,
      row.unitPrice,
      roundMoney(row.amount),
      row.currency || 'LAK',
      row.paymentMethod || 'Cash',
      row.businessDate || null,
      row.merchantPhone || null,
      row.merchantName || null,
      row.note || '',
      row.actorId || null,
      row.actorRole || null,
      ADMIN_SHOP_KEY,
      row.lineType,
      row.saleId || null,
      row.inventoryId || null,
      row.productCode || null,
      row.unitCost ?? null,
    ],
  );
  return id;
}

export async function bumpInventoryQty(
  client: PoolClient,
  params: {
    inventoryId: string;
    delta: number;
    reason?: string;
    cashbookId?: string | null;
    actorId?: string | null;
  },
): Promise<{ id: string; qty: number; name: string; product_code: string | null; unit_cost: number | null; unit_price: number | null; category: string }> {
  if (!Number.isFinite(params.delta) || params.delta === 0) {
    throw HttpError.badRequest('delta must be non-zero');
  }
  const found = await client.query<{
    id: string;
    qty: string;
    name: string;
    product_code: string | null;
    unit_cost: string | null;
    unit_price: string | null;
    category: string;
  }>(
    `SELECT id, qty::text, name, product_code, unit_cost::text, unit_price::text, category
       FROM admin_inventory WHERE id = $1 FOR UPDATE`,
    [params.inventoryId],
  );
  if (!found.rows[0]) throw HttpError.notFound('inventory item not found');
  const next = Number(found.rows[0].qty) + params.delta;
  if (next < 0) throw HttpError.badRequest('库存不足');
  await client.query(`UPDATE admin_inventory SET qty = $2, updated_at = now() WHERE id = $1`, [
    params.inventoryId,
    next,
  ]);
  await client.query(
    `INSERT INTO admin_inventory_log (id, inventory_id, delta, qty_after, reason, cashbook_id, actor_id)
     VALUES ($1,$2,$3,$4,$5,$6,$7)`,
    [
      randomUUID(),
      params.inventoryId,
      params.delta,
      next,
      params.reason || '',
      params.cashbookId || null,
      params.actorId || null,
    ],
  );
  const row = found.rows[0];
  return {
    id: row.id,
    qty: next,
    name: row.name,
    product_code: row.product_code,
    unit_cost: row.unit_cost != null ? Number(row.unit_cost) : null,
    unit_price: row.unit_price != null ? Number(row.unit_price) : null,
    category: row.category,
  };
}
