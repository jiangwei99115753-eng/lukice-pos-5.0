import { Router } from 'express';
import { z } from 'zod';
import { getPool } from '../db/pool';
import { config } from '../core/config';
import { requirePermission } from '../middleware/auth';
import { HttpError } from '../core/httpError';
import { readSheet } from '../sheets/client';
import { toNumber, toText } from '../sheets/mappers';
import { queryDailyMonthly, querySettlementExpenses } from '../reports/posSummaries';

export const reportsRouter = Router();

const rangeSchema = z.object({
  from: z.string().optional(),
  to: z.string().optional(),
  ownerUserId: z.string().optional(),
});

/** POS admin always reads real ingested rows. Test flags stay on merchant Sheet. */

reportsRouter.get('/reports/sales-summary', requirePermission('reports'), async (req, res, next) => {
  try {
    const parsed = rangeSchema.safeParse(req.query);
    if (!parsed.success) throw HttpError.badRequest('invalid range');
    const { from, to, ownerUserId } = parsed.data;
    const isTest = false;
    const scopeOwner = ownerUserId ?? null;

    const result = await getPool().query(
      `SELECT
         s.owner_user_id,
         u.display_name,
         u.phone,
         COUNT(*)::int AS orders,
         COALESCE(SUM(s.total), 0) AS total,
         COALESCE(SUM(s.discount), 0) AS discount
       FROM sales_ledger s
       LEFT JOIN users u ON u.id = s.owner_user_id
       WHERE s.is_test = $1
         AND ($2::text IS NULL OR s.owner_user_id = $2)
         AND ($3::timestamptz IS NULL OR s.created_at >= $3)
         AND ($4::timestamptz IS NULL OR s.created_at < $4)
         AND COALESCE(s.event_type, 'sale') <> 'void'
         AND COALESCE(s.pos_line, '5.0') = $5
       GROUP BY s.owner_user_id, u.display_name, u.phone
       ORDER BY total DESC`,
      [isTest, scopeOwner, from ?? null, to ?? null, config.sheets.writeLine],
    );
    res.json({ ok: true, testMode: isTest, rows: result.rows });
  } catch (err) {
    next(err);
  }
});

reportsRouter.get('/reports/expense-summary', requirePermission('reports'), async (req, res, next) => {
  try {
    const parsed = rangeSchema.safeParse(req.query);
    if (!parsed.success) throw HttpError.badRequest('invalid range');
    const { from, to, ownerUserId } = parsed.data;
    const isTest = false;
    const scopeOwner = ownerUserId ?? null;

    const result = await getPool().query(
      `SELECT s.owner_user_id, u.display_name, u.phone, s.category,
              COUNT(*)::int AS entries, COALESCE(SUM(s.amount), 0) AS amount
       FROM expense_ledger s
       LEFT JOIN users u ON u.id = s.owner_user_id
       WHERE s.is_test = $1
         AND ($2::text IS NULL OR s.owner_user_id = $2)
         AND ($3::date IS NULL OR s.business_date >= $3)
         AND ($4::date IS NULL OR s.business_date <= $4)
         AND COALESCE(s.pos_line, '5.0') = $5
       GROUP BY s.owner_user_id, u.display_name, u.phone, s.category
       ORDER BY amount DESC`,
      [isTest, scopeOwner, from ?? null, to ?? null, config.sheets.writeLine],
    );
    res.json({ ok: true, testMode: isTest, rows: result.rows });
  } catch (err) {
    next(err);
  }
});

reportsRouter.get('/reports/fx-summary', requirePermission('reports'), async (req, res, next) => {
  try {
    const parsed = rangeSchema.safeParse(req.query);
    if (!parsed.success) throw HttpError.badRequest('invalid range');
    const { from, to, ownerUserId } = parsed.data;
    const isTest = false;
    const scopeOwner = ownerUserId ?? null;

    const result = await getPool().query(
      `SELECT s.owner_user_id, u.display_name, u.phone, s.from_currency, s.to_currency,
              COUNT(*)::int AS count,
              COALESCE(SUM(s.from_amount), 0) AS from_amount,
              COALESCE(SUM(s.to_amount), 0) AS to_amount
       FROM fx_exchange_ledger s
       LEFT JOIN users u ON u.id = s.owner_user_id
       WHERE s.is_test = $1
         AND ($2::text IS NULL OR s.owner_user_id = $2)
         AND ($3::date IS NULL OR s.business_date >= $3)
         AND ($4::date IS NULL OR s.business_date <= $4)
         AND COALESCE(s.event_type, 'exchange') <> 'void'
         AND COALESCE(s.pos_line, '5.0') = $5
       GROUP BY s.owner_user_id, u.display_name, u.phone, s.from_currency, s.to_currency
       ORDER BY count DESC`,
      [isTest, scopeOwner, from ?? null, to ?? null, config.sheets.writeLine],
    );
    res.json({ ok: true, testMode: isTest, rows: result.rows });
  } catch (err) {
    next(err);
  }
});

reportsRouter.get('/reports/sales', requirePermission('reports'), async (req, res, next) => {
  try {
    const parsed = rangeSchema.safeParse(req.query);
    if (!parsed.success) throw HttpError.badRequest('invalid range');
    const { from, to, ownerUserId } = parsed.data;
    const limit = Math.min(500, Math.max(1, Number(req.query.limit) || 200));
    const result = await getPool().query(
      `SELECT s.id, s.owner_user_id, u.display_name, u.phone, s.user_id, s.order_no, s.total, s.discount,
              s.payment_method, s.quantity, s.note, s.created_at, s.machine_no, s.event_type, s.vip_number,
              s.items_json
       FROM sales_ledger s
       LEFT JOIN users u ON u.id = s.owner_user_id
       WHERE s.is_test = false
         AND COALESCE(s.event_type, 'sale') <> 'void'
         AND COALESCE(s.pos_line, '5.0') = $5
         AND ($1::text IS NULL OR s.owner_user_id = $1)
         AND ($2::timestamptz IS NULL OR s.created_at >= $2)
         AND ($3::timestamptz IS NULL OR s.created_at < $3)
       ORDER BY s.created_at DESC
       LIMIT $4`,
      [ownerUserId ?? null, from ?? null, to ?? null, limit, config.sheets.writeLine],
    );
    res.json({ ok: true, rows: result.rows });
  } catch (err) {
    next(err);
  }
});

reportsRouter.get('/reports/expenses', requirePermission('reports'), async (req, res, next) => {
  try {
    const parsed = rangeSchema.safeParse(req.query);
    if (!parsed.success) throw HttpError.badRequest('invalid range');
    const { from, to, ownerUserId } = parsed.data;
    const limit = Math.min(500, Math.max(1, Number(req.query.limit) || 200));
    const result = await getPool().query(
      `SELECT s.id, s.owner_user_id, u.display_name, u.phone, s.user_id, s.business_date, s.type, s.category,
              s.amount, s.payment_method, s.note, s.supplier_name, s.created_at, s.machine_no
       FROM expense_ledger s
       LEFT JOIN users u ON u.id = s.owner_user_id
       WHERE s.is_test = false
         AND COALESCE(s.pos_line, '5.0') = $5
         AND ($1::text IS NULL OR s.owner_user_id = $1)
         AND ($2::date IS NULL OR s.business_date >= $2)
         AND ($3::date IS NULL OR s.business_date <= $3)
       ORDER BY s.business_date DESC, s.created_at DESC
       LIMIT $4`,
      [ownerUserId ?? null, from ?? null, to ?? null, limit, config.sheets.writeLine],
    );
    res.json({ ok: true, rows: result.rows });
  } catch (err) {
    next(err);
  }
});

reportsRouter.get('/reports/fx', requirePermission('reports'), async (req, res, next) => {
  try {
    const parsed = rangeSchema.safeParse(req.query);
    if (!parsed.success) throw HttpError.badRequest('invalid range');
    const { from, to, ownerUserId } = parsed.data;
    const limit = Math.min(500, Math.max(1, Number(req.query.limit) || 200));
    const result = await getPool().query(
      `SELECT s.id, s.owner_user_id, u.display_name, u.phone, s.user_id, s.business_date, s.from_currency,
              s.to_currency, s.from_amount, s.to_amount, s.from_rate_to_lak, s.to_rate_to_lak, s.note,
              s.created_at, s.machine_no, s.event_type
       FROM fx_exchange_ledger s
       LEFT JOIN users u ON u.id = s.owner_user_id
       WHERE s.is_test = false
         AND COALESCE(s.event_type, 'exchange') <> 'void'
         AND COALESCE(s.pos_line, '5.0') = $5
         AND ($1::text IS NULL OR s.owner_user_id = $1)
         AND ($2::date IS NULL OR s.business_date >= $2)
         AND ($3::date IS NULL OR s.business_date <= $3)
       ORDER BY s.business_date DESC, s.created_at DESC
       LIMIT $4`,
      [ownerUserId ?? null, from ?? null, to ?? null, limit, config.sheets.writeLine],
    );
    res.json({ ok: true, rows: result.rows });
  } catch (err) {
    next(err);
  }
});

/** All-shop daily + monthly from PG (same numbers as Sheet PosReports). */
reportsRouter.get('/reports/daily-monthly', requirePermission('reports'), async (req, res, next) => {
  try {
    const parsed = rangeSchema.safeParse(req.query);
    if (!parsed.success) throw HttpError.badRequest('invalid range');
    const { from, to, ownerUserId } = parsed.data;
    const rows = await queryDailyMonthly({ from, to, ownerUserId });
    res.json({ ok: true, rows });
  } catch (err) {
    next(err);
  }
});

/** All-shop settlement + expenses from PG (same numbers as Sheet PosSettlementExpenses). */
reportsRouter.get('/reports/settlement-expenses', requirePermission('reports'), async (req, res, next) => {
  try {
    const parsed = rangeSchema.safeParse(req.query);
    if (!parsed.success) throw HttpError.badRequest('invalid range');
    const { from, to, ownerUserId } = parsed.data;
    const rows = await querySettlementExpenses({ from, to, ownerUserId });
    res.json({ ok: true, rows });
  } catch (err) {
    next(err);
  }
});

/** Read-only Sheet `_FxRates` (Google Finance). Merchant device overrides stay on POS. */
reportsRouter.get('/ops/fx/rates', requirePermission('reports'), async (_req, res, next) => {
  try {
    const { rows } = await readSheet('_FxRates');
    const rates = rows
      .map((r) => ({
        code: toText(r.code) || '',
        pair: toText(r.pair) || '',
        rateToLak: toNumber(r.rateToLak),
        updatedAt: toText(r.updatedAt) || '',
        note: toText(r.note) || '',
      }))
      .filter((r) => r.code);
    res.json({ ok: true, rates });
  } catch (err) {
    next(err);
  }
});
