import { Router } from 'express';
import { z } from 'zod';
import { getPool } from '../db/pool';
import { config } from '../core/config';
import { HttpError } from '../core/httpError';
import { requirePermission } from '../middleware/auth';
import { auditFromRequest } from '../audit/audit';
import { gasLoginAction } from '../ops/loginFix';
import { runIngest } from '../sheets/ingest';

export const settlementRouter = Router();

async function userLabelMap(): Promise<Map<string, { phone: string; displayName: string }>> {
  try {
    const res = await getPool().query<{ id: string; phone: string | null; display_name: string | null }>(
      `SELECT id, phone, display_name FROM users WHERE COALESCE(pos_line, '5.0') = $1`,
      [config.sheets.writeLine],
    );
    const map = new Map<string, { phone: string; displayName: string }>();
    for (const r of res.rows) {
      map.set(r.id, { phone: r.phone || '', displayName: r.display_name || '' });
    }
    return map;
  } catch {
    return new Map();
  }
}

settlementRouter.get('/ops/settlement/open', requirePermission('settlement'), async (req, res, next) => {
  try {
    const supplier = String(req.query.supplier || '').trim().toLowerCase();
    const q = String(req.query.q || '').trim().toLowerCase();
    const labels = await userLabelMap();
    const result = await getPool().query(
      `SELECT id, sale_id, order_no, product_id, product_name, qty, settled_qty, default_cost,
              sold_at, supplier_name, status, user_id, device_id
       FROM settlement_obligation
       WHERE COALESCE(pos_line, '5.0') = $1
         AND COALESCE(status, 'open') <> 'settled'
         AND GREATEST(0, COALESCE(qty,0) - COALESCE(settled_qty,0)) > 0
       ORDER BY sold_at ASC NULLS LAST`,
      [config.sheets.writeLine],
    );
    const items = result.rows
      .map((r) => {
        const qty = Number(r.qty) || 0;
        const settled = Number(r.settled_qty) || 0;
        const remain = Math.max(0, qty - settled);
        const unit = Number(r.default_cost) || 0;
        const status = String(r.status || 'open').toLowerCase();
        const userId = String(r.user_id || '');
        const label = labels.get(userId);
        return {
          id: String(r.id || ''),
          saleId: String(r.sale_id || ''),
          orderNo: String(r.order_no || ''),
          productId: String(r.product_id || ''),
          productName: String(r.product_name || ''),
          qty,
          settledQty: settled,
          remainQty: remain,
          remainAmount: remain * unit,
          defaultCost: unit,
          soldAt: r.sold_at ? String(r.sold_at) : '',
          supplierName: String(r.supplier_name || ''),
          status,
          userId,
          phone: label?.phone || '',
          displayName: label?.displayName || '',
          deviceId: String(r.device_id || ''),
        };
      })
      .filter((r) => !supplier || r.supplierName.toLowerCase().includes(supplier))
      .filter((r) => {
        if (!q) return true;
        const blob = `${r.displayName} ${r.phone} ${r.userId} ${r.productName} ${r.orderNo} ${r.supplierName}`.toLowerCase();
        return blob.includes(q);
      });
    res.json({ ok: true, items });
  } catch (err) {
    next(err);
  }
});

settlementRouter.get('/ops/settlement/closed', requirePermission('settlement'), async (req, res, next) => {
  try {
    const supplier = String(req.query.supplier || '').trim().toLowerCase();
    const q = String(req.query.q || '').trim().toLowerCase();
    const from = String(req.query.from || '').trim();
    const to = String(req.query.to || '').trim();
    const labels = await userLabelMap();
    const result = await getPool().query(
      `SELECT id, user_id, device_id, supplier_name, settle_date, payment_method, status,
              total_amount, expense_id, note, created_by, created_at, uploaded_at
       FROM settlement_batch
       WHERE COALESCE(pos_line, '5.0') = $1`,
      [config.sheets.writeLine],
    );
    const items = result.rows
      .map((r) => {
        const userId = String(r.user_id || '');
        const label = labels.get(userId);
        return {
          id: String(r.id || ''),
          userId,
          phone: label?.phone || '',
          displayName: label?.displayName || '',
          deviceId: String(r.device_id || ''),
          supplierName: String(r.supplier_name || ''),
          settleDate: r.settle_date ? String(r.settle_date).slice(0, 10) : '',
          paymentMethod: String(r.payment_method || ''),
          status: String(r.status || '').toLowerCase(),
          totalAmount: Number(r.total_amount) || 0,
          expenseId: String(r.expense_id || ''),
          note: String(r.note || ''),
          createdBy: String(r.created_by || ''),
          createdAt: r.created_at ? String(r.created_at) : '',
          uploadedAt: r.uploaded_at ? String(r.uploaded_at) : '',
        };
      })
      .filter((r) => r.status === 'posted' || r.status === 'settled' || r.status === 'closed')
      .filter((r) => !supplier || r.supplierName.toLowerCase().includes(supplier))
      .filter((r) => {
        if (!q) return true;
        const blob = `${r.displayName} ${r.phone} ${r.userId} ${r.supplierName} ${r.note}`.toLowerCase();
        return blob.includes(q);
      })
      .filter((r) => {
        const d = String(r.settleDate || r.uploadedAt || '').slice(0, 10);
        if (from && d && d < from) return false;
        if (to && d && d > to) return false;
        return true;
      })
      .sort((a, b) => String(b.settleDate || b.uploadedAt || '').localeCompare(String(a.settleDate || a.uploadedAt || '')));
    res.json({ ok: true, items });
  } catch (err) {
    next(err);
  }
});

settlementRouter.get('/ops/settlement/closed/:id', requirePermission('settlement'), async (req, res, next) => {
  try {
    const id = String(req.params.id || '').trim();
    if (!id) throw HttpError.badRequest('id required');
    const labels = await userLabelMap();
    const lines = await getPool().query(
      `SELECT id, batch_id, obligation_id, sale_id, product_id, product_name,
              settle_qty, settle_unit_price, settle_amount, supplier_name, user_id, status, created_at
       FROM settlement_line WHERE batch_id = $1`,
      [id],
    );
    const items = lines.rows.map((r) => {
      const userId = String(r.user_id || '');
      const label = labels.get(userId);
      return {
        id: String(r.id || ''),
        batchId: String(r.batch_id || ''),
        obligationId: String(r.obligation_id || ''),
        saleId: String(r.sale_id || ''),
        productId: String(r.product_id || ''),
        productName: String(r.product_name || ''),
        settleQty: Number(r.settle_qty) || 0,
        settleUnitPrice: Number(r.settle_unit_price) || 0,
        settleAmount: Number(r.settle_amount) || 0,
        supplierName: String(r.supplier_name || ''),
        userId,
        phone: label?.phone || '',
        displayName: label?.displayName || '',
        status: String(r.status || ''),
        createdAt: r.created_at ? String(r.created_at) : '',
      };
    });
    res.json({ ok: true, id, items });
  } catch (err) {
    next(err);
  }
});

settlementRouter.post('/ops/settlement/settle', requirePermission('settlement'), async (req, res, next) => {
  try {
    if (!req.admin) throw HttpError.unauthorized();
    const parsed = z
      .object({
        obligationId: z.string().optional(),
        obligationIds: z.array(z.string().min(1)).optional(),
        paymentMethod: z.enum(['Cash', 'Card', 'Transfer']).optional(),
        settleDate: z.string().optional(),
        note: z.string().optional(),
        settleQty: z.coerce.number().positive().optional(),
        settleUnitPrice: z.coerce.number().nonnegative().optional(),
        supplierName: z.string().optional(),
      })
      .safeParse(req.body);
    if (!parsed.success) throw HttpError.badRequest('obligationId required');
    const p = parsed.data;
    const ids = [...(p.obligationIds || []), ...(p.obligationId ? [p.obligationId] : [])];
    if (!ids.length) throw HttpError.badRequest('obligationId required');
    const data = await gasLoginAction(
      'adminSettle',
      {
        obligationIds: ids,
        paymentMethod: p.paymentMethod || 'Cash',
        settleDate: p.settleDate || '',
        note: p.note || 'admin-settle',
        settleQty: p.settleQty,
        settleUnitPrice: p.settleUnitPrice,
        supplierName: p.supplierName || '',
      },
      req.admin,
    );
    await auditFromRequest(req, 'ops.adminSettle', ids[0], { count: ids.length, data });
    try {
      await runIngest(['Ledger']);
    } catch {
      // next scheduled ingest still picks up Sheet
    }
    res.json({ ok: true, data });
  } catch (err) {
    next(err);
  }
});
