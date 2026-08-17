import { getPool } from '../db/pool';
import { config } from '../core/config';

const TZ = 'Asia/Vientiane';

export type DailyMonthlyRow = {
  period: 'daily' | 'monthly';
  dateKey: string;
  ownerUserId: string;
  phone: string;
  displayName: string;
  salesCount: number;
  salesTotal: number;
  refundCount: number;
  refundTotal: number;
  expenseCount: number;
  expenseTotal: number;
  net: number;
  cash: number;
  transfer: number;
};

export type SettlementExpenseRow = {
  kind: 'open_obligation' | 'settled_batch' | 'expense';
  dateKey: string;
  ownerUserId: string;
  phone: string;
  displayName: string;
  supplierName: string;
  category: string;
  type: string;
  amount: number;
  status: string;
  refId: string;
  note: string;
};

function n(v: unknown): number {
  const x = Number(v);
  return Number.isFinite(x) ? x : 0;
}

export async function queryDailyMonthly(opts?: {
  from?: string;
  to?: string;
  ownerUserId?: string;
  dailyDays?: number;
  monthlyMonths?: number;
}): Promise<DailyMonthlyRow[]> {
  const owner = opts?.ownerUserId || null;
  const dailyDays = Math.max(1, Math.min(90, opts?.dailyDays ?? 14));
  const monthlyMonths = Math.max(1, Math.min(24, opts?.monthlyMonths ?? 3));

  const daily = await getPool().query(
    `WITH sales AS (
       SELECT
         COALESCE(s.owner_user_id, s.user_id, '') AS owner_user_id,
         (s.created_at AT TIME ZONE $1)::date AS day,
         COUNT(*) FILTER (WHERE COALESCE(s.event_type, 'sale') = 'sale')::int AS sales_count,
         COALESCE(SUM(s.total) FILTER (WHERE COALESCE(s.event_type, 'sale') = 'sale'), 0) AS sales_total,
         COUNT(*) FILTER (WHERE s.event_type = 'refund')::int AS refund_count,
         COALESCE(SUM(s.total) FILTER (WHERE s.event_type = 'refund'), 0) AS refund_total,
         COALESCE(SUM(s.total) FILTER (
           WHERE COALESCE(s.event_type, 'sale') = 'sale'
             AND (s.payment_method ILIKE '%cash%' OR s.payment_method ILIKE '%现金%' OR s.payment_method ILIKE '%ເງິນສົດ%')
         ), 0) AS cash,
         COALESCE(SUM(s.total) FILTER (
           WHERE COALESCE(s.event_type, 'sale') = 'sale'
             AND (s.payment_method ILIKE '%transfer%' OR s.payment_method ILIKE '%转%' OR s.payment_method ILIKE '%โอน%')
         ), 0) AS transfer
       FROM sales_ledger s
       WHERE COALESCE(s.event_type, 'sale') <> 'void'
         AND s.is_test = false
         AND COALESCE(s.pos_line, '5.0') = $6
         AND ($2::text IS NULL OR s.owner_user_id = $2 OR s.user_id = $2)
         AND ($3::date IS NULL OR (s.created_at AT TIME ZONE $1)::date >= $3::date)
         AND ($4::date IS NULL OR (s.created_at AT TIME ZONE $1)::date <= $4::date)
         AND ($3::date IS NOT NULL OR $4::date IS NOT NULL
              OR (s.created_at AT TIME ZONE $1)::date >= (CURRENT_TIMESTAMP AT TIME ZONE $1)::date - ($5::int - 1))
       GROUP BY 1, 2
     ),
     expenses AS (
       SELECT
         COALESCE(e.owner_user_id, e.user_id, '') AS owner_user_id,
         COALESCE(e.business_date, (e.created_at AT TIME ZONE $1)::date) AS day,
         COUNT(*)::int AS expense_count,
         COALESCE(SUM(e.amount), 0) AS expense_total
       FROM expense_ledger e
       WHERE e.is_test = false
         AND COALESCE(e.pos_line, '5.0') = $6
         AND ($2::text IS NULL OR e.owner_user_id = $2 OR e.user_id = $2)
         AND ($3::date IS NULL OR COALESCE(e.business_date, (e.created_at AT TIME ZONE $1)::date) >= $3::date)
         AND ($4::date IS NULL OR COALESCE(e.business_date, (e.created_at AT TIME ZONE $1)::date) <= $4::date)
         AND ($3::date IS NOT NULL OR $4::date IS NOT NULL
              OR COALESCE(e.business_date, (e.created_at AT TIME ZONE $1)::date)
                 >= (CURRENT_TIMESTAMP AT TIME ZONE $1)::date - ($5::int - 1))
       GROUP BY 1, 2
     ),
     days AS (
       SELECT owner_user_id, day FROM sales
       UNION
       SELECT owner_user_id, day FROM expenses
     )
     SELECT d.owner_user_id, d.day::text AS date_key,
            COALESCE(u.phone, '') AS phone,
            COALESCE(u.display_name, '') AS display_name,
            COALESCE(s.sales_count, 0) AS sales_count,
            COALESCE(s.sales_total, 0) AS sales_total,
            COALESCE(s.refund_count, 0) AS refund_count,
            COALESCE(s.refund_total, 0) AS refund_total,
            COALESCE(x.expense_count, 0) AS expense_count,
            COALESCE(x.expense_total, 0) AS expense_total,
            COALESCE(s.cash, 0) AS cash,
            COALESCE(s.transfer, 0) AS transfer
     FROM days d
     LEFT JOIN sales s ON s.owner_user_id = d.owner_user_id AND s.day = d.day
     LEFT JOIN expenses x ON x.owner_user_id = d.owner_user_id AND x.day = d.day
     LEFT JOIN users u ON u.id = d.owner_user_id
     WHERE d.owner_user_id <> ''
     ORDER BY d.day DESC, u.display_name, d.owner_user_id`,
    [TZ, owner, opts?.from || null, opts?.to || null, dailyDays, config.sheets.writeLine],
  );

  const monthly = await getPool().query(
    `WITH sales AS (
       SELECT
         COALESCE(s.owner_user_id, s.user_id, '') AS owner_user_id,
         to_char(date_trunc('month', s.created_at AT TIME ZONE $1), 'YYYY-MM') AS month_key,
         COUNT(*) FILTER (WHERE COALESCE(s.event_type, 'sale') = 'sale')::int AS sales_count,
         COALESCE(SUM(s.total) FILTER (WHERE COALESCE(s.event_type, 'sale') = 'sale'), 0) AS sales_total,
         COUNT(*) FILTER (WHERE s.event_type = 'refund')::int AS refund_count,
         COALESCE(SUM(s.total) FILTER (WHERE s.event_type = 'refund'), 0) AS refund_total,
         COALESCE(SUM(s.total) FILTER (
           WHERE COALESCE(s.event_type, 'sale') = 'sale'
             AND (s.payment_method ILIKE '%cash%' OR s.payment_method ILIKE '%现金%' OR s.payment_method ILIKE '%ເງິນສົດ%')
         ), 0) AS cash,
         COALESCE(SUM(s.total) FILTER (
           WHERE COALESCE(s.event_type, 'sale') = 'sale'
             AND (s.payment_method ILIKE '%transfer%' OR s.payment_method ILIKE '%转%' OR s.payment_method ILIKE '%โอน%')
         ), 0) AS transfer
       FROM sales_ledger s
       WHERE COALESCE(s.event_type, 'sale') <> 'void'
         AND s.is_test = false
         AND COALESCE(s.pos_line, '5.0') = $4
         AND ($2::text IS NULL OR s.owner_user_id = $2 OR s.user_id = $2)
         AND (s.created_at AT TIME ZONE $1) >= date_trunc('month', (CURRENT_TIMESTAMP AT TIME ZONE $1)) - make_interval(months => ($3::int - 1))
       GROUP BY 1, 2
     ),
     expenses AS (
       SELECT
         COALESCE(e.owner_user_id, e.user_id, '') AS owner_user_id,
         to_char(date_trunc('month', COALESCE(e.business_date, (e.created_at AT TIME ZONE $1)::date)::timestamp), 'YYYY-MM') AS month_key,
         COUNT(*)::int AS expense_count,
         COALESCE(SUM(e.amount), 0) AS expense_total
       FROM expense_ledger e
       WHERE e.is_test = false
         AND COALESCE(e.pos_line, '5.0') = $4
         AND ($2::text IS NULL OR e.owner_user_id = $2 OR e.user_id = $2)
         AND COALESCE(e.business_date, (e.created_at AT TIME ZONE $1)::date)
             >= (date_trunc('month', CURRENT_TIMESTAMP AT TIME ZONE $1) - make_interval(months => ($3::int - 1)))::date
       GROUP BY 1, 2
     ),
     months AS (
       SELECT owner_user_id, month_key FROM sales
       UNION
       SELECT owner_user_id, month_key FROM expenses
     )
     SELECT m.owner_user_id, m.month_key AS date_key,
            COALESCE(u.phone, '') AS phone,
            COALESCE(u.display_name, '') AS display_name,
            COALESCE(s.sales_count, 0) AS sales_count,
            COALESCE(s.sales_total, 0) AS sales_total,
            COALESCE(s.refund_count, 0) AS refund_count,
            COALESCE(s.refund_total, 0) AS refund_total,
            COALESCE(x.expense_count, 0) AS expense_count,
            COALESCE(x.expense_total, 0) AS expense_total,
            COALESCE(s.cash, 0) AS cash,
            COALESCE(s.transfer, 0) AS transfer
     FROM months m
     LEFT JOIN sales s ON s.owner_user_id = m.owner_user_id AND s.month_key = m.month_key
     LEFT JOIN expenses x ON x.owner_user_id = m.owner_user_id AND x.month_key = m.month_key
     LEFT JOIN users u ON u.id = m.owner_user_id
     WHERE m.owner_user_id <> ''
     ORDER BY m.month_key DESC, u.display_name, m.owner_user_id`,
    [TZ, owner, monthlyMonths, config.sheets.writeLine],
  );

  const mapRow = (r: Record<string, unknown>, period: 'daily' | 'monthly'): DailyMonthlyRow => {
    const salesTotal = n(r.sales_total);
    const refundTotal = n(r.refund_total);
    const expenseTotal = n(r.expense_total);
    return {
      period,
      dateKey: String(r.date_key || ''),
      ownerUserId: String(r.owner_user_id || ''),
      phone: String(r.phone || ''),
      displayName: String(r.display_name || ''),
      salesCount: n(r.sales_count),
      salesTotal,
      refundCount: n(r.refund_count),
      refundTotal,
      expenseCount: n(r.expense_count),
      expenseTotal,
      net: salesTotal - refundTotal - expenseTotal,
      cash: n(r.cash),
      transfer: n(r.transfer),
    };
  };

  return [
    ...daily.rows.map((r) => mapRow(r as Record<string, unknown>, 'daily')),
    ...monthly.rows.map((r) => mapRow(r as Record<string, unknown>, 'monthly')),
  ];
}

export async function querySettlementExpenses(opts?: {
  from?: string;
  to?: string;
  ownerUserId?: string;
}): Promise<SettlementExpenseRow[]> {
  const owner = opts?.ownerUserId || null;
  const from = opts?.from || null;
  const to = opts?.to || null;

  const open = await getPool().query(
    `SELECT o.id, o.owner_user_id, o.user_id, o.sold_at, o.supplier_name, o.status,
            GREATEST(0, COALESCE(o.qty,0) - COALESCE(o.settled_qty,0)) * COALESCE(o.default_cost,0) AS amount,
            COALESCE(u.phone,'') AS phone, COALESCE(u.display_name,'') AS display_name,
            o.product_name, o.order_no
     FROM settlement_obligation o
     LEFT JOIN users u ON u.id = COALESCE(o.owner_user_id, o.user_id)
     WHERE COALESCE(o.status, 'open') <> 'settled'
       AND GREATEST(0, COALESCE(o.qty,0) - COALESCE(o.settled_qty,0)) > 0
       AND COALESCE(o.pos_line, '5.0') = $2
       AND ($1::text IS NULL OR o.owner_user_id = $1 OR o.user_id = $1)
     ORDER BY o.sold_at DESC NULLS LAST`,
    [owner, config.sheets.writeLine],
  );

  const batches = await getPool().query(
    `SELECT b.id, b.owner_user_id, b.user_id, b.settle_date, b.uploaded_at, b.created_at,
            b.supplier_name, b.status, b.total_amount, b.note, b.payment_method,
            COALESCE(u.phone,'') AS phone, COALESCE(u.display_name,'') AS display_name
     FROM settlement_batch b
     LEFT JOIN users u ON u.id = COALESCE(b.owner_user_id, b.user_id)
     WHERE COALESCE(b.pos_line, '5.0') = $5
       AND ($1::text IS NULL OR b.owner_user_id = $1 OR b.user_id = $1)
       AND ($2::date IS NULL OR COALESCE(b.settle_date, (b.uploaded_at AT TIME ZONE $4)::date) >= $2::date)
       AND ($3::date IS NULL OR COALESCE(b.settle_date, (b.uploaded_at AT TIME ZONE $4)::date) <= $3::date)
     ORDER BY COALESCE(b.settle_date, (b.uploaded_at AT TIME ZONE $4)::date) DESC NULLS LAST`,
    [owner, from, to, TZ, config.sheets.writeLine],
  );

  const expenses = await getPool().query(
    `SELECT e.id, e.owner_user_id, e.user_id, e.business_date, e.created_at, e.category, e.type,
            e.amount, e.source, e.supplier_name, e.note,
            COALESCE(u.phone,'') AS phone, COALESCE(u.display_name,'') AS display_name
     FROM expense_ledger e
     LEFT JOIN users u ON u.id = COALESCE(e.owner_user_id, e.user_id)
     WHERE e.is_test = false
       AND COALESCE(e.pos_line, '5.0') = $5
       AND ($1::text IS NULL OR e.owner_user_id = $1 OR e.user_id = $1)
       AND ($2::date IS NULL OR COALESCE(e.business_date, (e.created_at AT TIME ZONE $4)::date) >= $2::date)
       AND ($3::date IS NULL OR COALESCE(e.business_date, (e.created_at AT TIME ZONE $4)::date) <= $3::date)
     ORDER BY COALESCE(e.business_date, (e.created_at AT TIME ZONE $4)::date) DESC NULLS LAST`,
    [owner, from, to, TZ, config.sheets.writeLine],
  );

  const rows: SettlementExpenseRow[] = [];
  for (const r of open.rows) {
    rows.push({
      kind: 'open_obligation',
      dateKey: String(r.sold_at || '').slice(0, 10),
      ownerUserId: String(r.owner_user_id || r.user_id || ''),
      phone: String(r.phone || ''),
      displayName: String(r.display_name || ''),
      supplierName: String(r.supplier_name || ''),
      category: String(r.product_name || ''),
      type: 'obligation',
      amount: n(r.amount),
      status: String(r.status || 'open'),
      refId: String(r.id || ''),
      note: String(r.order_no || ''),
    });
  }
  for (const r of batches.rows) {
    rows.push({
      kind: 'settled_batch',
      dateKey: String(r.settle_date || r.uploaded_at || r.created_at || '').slice(0, 10),
      ownerUserId: String(r.owner_user_id || r.user_id || ''),
      phone: String(r.phone || ''),
      displayName: String(r.display_name || ''),
      supplierName: String(r.supplier_name || ''),
      category: String(r.payment_method || ''),
      type: 'settlement',
      amount: n(r.total_amount),
      status: String(r.status || ''),
      refId: String(r.id || ''),
      note: String(r.note || ''),
    });
  }
  for (const r of expenses.rows) {
    rows.push({
      kind: 'expense',
      dateKey: String(r.business_date || r.created_at || '').slice(0, 10),
      ownerUserId: String(r.owner_user_id || r.user_id || ''),
      phone: String(r.phone || ''),
      displayName: String(r.display_name || ''),
      supplierName: String(r.supplier_name || ''),
      category: String(r.category || ''),
      type: String(r.type || r.source || ''),
      amount: n(r.amount),
      status: 'posted',
      refId: String(r.id || ''),
      note: String(r.note || ''),
    });
  }
  return rows;
}

export function dailyMonthlySheetRows(rows: DailyMonthlyRow[]): Array<Record<string, string | number>> {
  return rows.map((r) => ({
    period: r.period,
    dateKey: r.dateKey,
    ownerUserId: r.ownerUserId,
    phone: r.phone,
    displayName: r.displayName,
    salesCount: r.salesCount,
    salesTotal: r.salesTotal,
    refundCount: r.refundCount,
    refundTotal: r.refundTotal,
    expenseCount: r.expenseCount,
    expenseTotal: r.expenseTotal,
    net: r.net,
    cash: r.cash,
    transfer: r.transfer,
  }));
}

export function settlementExpenseSheetRows(
  rows: SettlementExpenseRow[],
): Array<Record<string, string | number>> {
  return rows.map((r) => ({
    kind: r.kind,
    dateKey: r.dateKey,
    ownerUserId: r.ownerUserId,
    phone: r.phone,
    displayName: r.displayName,
    supplierName: r.supplierName,
    category: r.category,
    type: r.type,
    amount: r.amount,
    status: r.status,
    refId: r.refId,
    note: r.note,
  }));
}

export { buildTargetReportText as buildPgShopReportText } from './waReportText';
