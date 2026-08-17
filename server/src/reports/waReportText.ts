import { getPool } from '../db/pool';
import { config } from '../core/config';
import { reportCopy, type WaCopyLang } from '../wa/waCopy';

const TZ = 'Asia/Vientiane';

export type ReportScope = 'company' | 'self' | 'machine' | '';

export type WaReportFilter = {
  userIds: string[];
  machineNo: string;
  scope: ReportScope | string;
};

function money(n: number): string {
  const x = Number(n) || 0;
  if (Math.abs(x - Math.round(x)) < 0.005) return String(Math.round(x));
  return x.toFixed(2);
}

function signedMoney(n: number): string {
  const x = Number(n) || 0;
  const body = money(Math.abs(x));
  if (x > 0) return '+' + body;
  if (x < 0) return '-' + body;
  return body;
}

function joinSections(sections: string[][]): string {
  return sections
    .filter((s) => s.length > 0)
    .map((s) => s.join('\n'))
    .join('\n\n');
}

export async function resolveWaReportFilter(target: {
  shop_key: string;
  report_scope?: string | null;
  machine_no?: string | null;
}): Promise<WaReportFilter> {
  const shopKey = String(target.shop_key || '').trim();
  let scope = String(target.report_scope || '').trim().toLowerCase();
  const machineNo = String(target.machine_no || '').trim();
  const hasMachine = !!machineNo && Number(machineNo) >= 1;
  if (hasMachine && !scope) scope = 'machine';
  if (scope === 'self' || scope === 'machine') {
    return { userIds: shopKey ? [shopKey] : [], machineNo: hasMachine ? machineNo : '', scope: scope || 'self' };
  }
  if (!shopKey) return { userIds: [], machineNo: hasMachine ? machineNo : '', scope: scope || 'self' };
  const user = await getPool().query<{ id: string; owner_user_id: string | null }>(
    `SELECT id, owner_user_id FROM users WHERE id = $1 AND COALESCE(pos_line, '5.0') = $2 LIMIT 1`,
    [shopKey, config.sheets.writeLine],
  );
  const row = user.rows[0];
  const isOwner = row && !String(row.owner_user_id || '').trim();
  if (scope === 'company' || (!scope && isOwner && shopKey !== 'super-admin')) {
    const members = await getPool().query<{ id: string }>(
      `SELECT id FROM users
       WHERE COALESCE(pos_line, '5.0') = $2
         AND (id = $1 OR COALESCE(owner_user_id, '') = $1)`,
      [shopKey, config.sheets.writeLine],
    );
    const ids = members.rows.map((r) => r.id).filter(Boolean);
    if (ids.length) {
      return { userIds: ids, machineNo: hasMachine ? machineNo : '', scope: scope || 'company' };
    }
  }
  return { userIds: [shopKey], machineNo: hasMachine ? machineNo : '', scope: scope || 'self' };
}

type SaleRow = {
  event_type: string | null;
  total: string | number | null;
  payment_method: string | null;
  created_by: string | null;
  created_at: Date | string | null;
  machine_no: string | null;
  order_no: string | null;
  items_json: unknown;
  user_id: string | null;
};

type ExpenseRow = {
  amount: string | number | null;
  payment_method: string | null;
  category: string | null;
  created_by: string | null;
  created_at: Date | string | null;
  business_date: Date | string | null;
  machine_no: string | null;
  note: string | null;
};

type FxRow = {
  from_currency: string | null;
  from_amount: string | number | null;
  to_currency: string | null;
  to_amount: string | number | null;
  created_at: Date | string | null;
  machine_no: string | null;
  created_by: string | null;
};

function num(v: unknown): number {
  const n = Number(v);
  return Number.isFinite(n) ? n : 0;
}

function dayKey(v: unknown): string {
  if (!v) return '';
  if (v instanceof Date) return v.toISOString().slice(0, 10);
  const s = String(v);
  return s.slice(0, 10);
}

function timeHm(v: unknown): string {
  if (!v) return '';
  const s = v instanceof Date ? v.toISOString() : String(v);
  const m = s.match(/T(\d{2}:\d{2})/) || s.match(/\s(\d{2}:\d{2})/);
  return m ? m[1] : '';
}

function itemCategory(it: Record<string, unknown>): string {
  const cat = String(it.category || it.group || it.service || it.productName || it.name || '').trim();
  return cat || 'Other';
}

function bump(map: Record<string, { count: number; amount: number }>, key: string, amount: number, count = 1) {
  const k = key || 'other';
  if (!map[k]) map[k] = { count: 0, amount: 0 };
  map[k].count += count;
  map[k].amount += amount;
}

function ledgerWhere(filter: WaReportFilter, userCol: string, machineCol: string): { sql: string; params: unknown[] } {
  const params: unknown[] = [config.sheets.writeLine];
  const parts: string[] = [`COALESCE(pos_line, '5.0') = $1`];
  if (filter.userIds.length) {
    params.push(filter.userIds);
    parts.push(`(${userCol} = ANY($${params.length}::text[]))`);
  }
  if (filter.machineNo) {
    params.push(filter.machineNo);
    parts.push(`(COALESCE(${machineCol}, '') = $${params.length})`);
  }
  return { sql: parts.join(' AND '), params };
}

export async function buildTargetReportText(opts: {
  kind: 'daily' | 'monthly';
  dateKey: string;
  shopKey: string;
  displayName?: string | null;
  reportScope?: string | null;
  machineNo?: string | null;
  lang?: WaCopyLang;
}): Promise<string> {
  const filter = await resolveWaReportFilter({
    shop_key: opts.shopKey,
    report_scope: opts.reportScope,
    machine_no: opts.machineNo,
  });
  const shop = String(opts.displayName || '').trim() || opts.shopKey;
  const lang = opts.lang || 'en';
  if (opts.kind === 'monthly') {
    return buildMonthlyText(opts.dateKey.slice(0, 7), filter, shop, lang);
  }
  return buildDailyText(opts.dateKey.slice(0, 10), filter, shop, lang);
}

async function loadSales(filter: WaReportFilter, fromIso: string, toExclusiveIso: string): Promise<SaleRow[]> {
  const w = ledgerWhere(filter, 'COALESCE(user_id, owner_user_id, \'\')', 'machine_no');
  // Date bounds must follow ledgerWhere params ($1=pos_line, $2=userIds…); never reuse $1/$2.
  const fromIdx = w.params.length + 1;
  const toIdx = w.params.length + 2;
  const res = await getPool().query<SaleRow>(
    `SELECT event_type, total, payment_method, created_by, created_at, machine_no, order_no, items_json, user_id
     FROM sales_ledger
     WHERE ${w.sql}
       AND created_at >= $${fromIdx}::timestamptz AND created_at < $${toIdx}::timestamptz
     ORDER BY created_at`,
    [...w.params, fromIso, toExclusiveIso],
  );
  return res.rows;
}

async function loadExpenses(filter: WaReportFilter, fromDay: string, toExclusiveDay: string): Promise<ExpenseRow[]> {
  const w = ledgerWhere(filter, 'COALESCE(user_id, owner_user_id, \'\')', 'machine_no');
  const fromIdx = w.params.length + 1;
  const toIdx = w.params.length + 2;
  const res = await getPool().query<ExpenseRow>(
    `SELECT amount, payment_method, category, created_by, created_at, business_date, machine_no, note
     FROM expense_ledger
     WHERE ${w.sql}
       AND COALESCE(business_date, (created_at AT TIME ZONE '${TZ}')::date) >= $${fromIdx}::date
       AND COALESCE(business_date, (created_at AT TIME ZONE '${TZ}')::date) < $${toIdx}::date
     ORDER BY created_at`,
    [...w.params, fromDay, toExclusiveDay],
  );
  return res.rows;
}

async function loadFx(filter: WaReportFilter, fromDay: string, toExclusiveDay: string): Promise<FxRow[]> {
  const w = ledgerWhere(filter, 'COALESCE(user_id, owner_user_id, \'\')', 'machine_no');
  const fromIdx = w.params.length + 1;
  const toIdx = w.params.length + 2;
  const res = await getPool().query<FxRow>(
    `SELECT from_currency, from_amount, to_currency, to_amount, created_at, machine_no, created_by
     FROM fx_exchange_ledger
     WHERE ${w.sql}
       AND COALESCE(business_date, (created_at AT TIME ZONE '${TZ}')::date) >= $${fromIdx}::date
       AND COALESCE(business_date, (created_at AT TIME ZONE '${TZ}')::date) < $${toIdx}::date
     ORDER BY created_at`,
    [...w.params, fromDay, toExclusiveDay],
  );
  return res.rows;
}

function nextDay(dateKey: string): string {
  const d = new Date(`${dateKey}T00:00:00Z`);
  d.setUTCDate(d.getUTCDate() + 1);
  return d.toISOString().slice(0, 10);
}

function nextMonth(ym: string): string {
  const y = Number(ym.slice(0, 4));
  const m = Number(ym.slice(5, 7));
  if (m === 12) return `${y + 1}-01`;
  return `${y}-${String(m + 1).padStart(2, '0')}`;
}

async function buildDailyText(
  dateKey: string,
  filter: WaReportFilter,
  shop: string,
  lang: WaCopyLang,
): Promise<string> {
  const to = nextDay(dateKey);
  const fromIso = `${dateKey}T00:00:00+07:00`;
  const toIso = `${to}T00:00:00+07:00`;
  const [sales, expenses, fx] = await Promise.all([
    loadSales(filter, fromIso, toIso),
    loadExpenses(filter, dateKey, to),
    loadFx(filter, dateKey, to),
  ]);
  return formatDaily(dateKey, shop, filter, sales, expenses, fx, lang);
}

async function buildMonthlyText(
  yearMonth: string,
  filter: WaReportFilter,
  shop: string,
  lang: WaCopyLang,
): Promise<string> {
  const start = `${yearMonth}-01`;
  const end = `${nextMonth(yearMonth)}-01`;
  const fromIso = `${start}T00:00:00+07:00`;
  const toIso = `${end}T00:00:00+07:00`;
  const [sales, expenses, fx] = await Promise.all([
    loadSales(filter, fromIso, toIso),
    loadExpenses(filter, start, end),
    loadFx(filter, start, end),
  ]);
  return formatMonthly(yearMonth, shop, filter, sales, expenses, fx, lang);
}

function formatDaily(
  dateKey: string,
  shop: string,
  filter: WaReportFilter,
  sales: SaleRow[],
  expenses: ExpenseRow[],
  fx: FxRow[],
  lang: WaCopyLang,
): string {
  const copy = reportCopy(lang);
  const agg = aggregate(sales, expenses, fx);
  const scopeHint =
    filter.scope === 'machine' && filter.machineNo
      ? copy.machine(filter.machineNo)
      : filter.scope === 'company'
        ? copy.company
        : '';
  return joinSections([
    [`*${copy.daily}* ${dateKey}${scopeHint}`, shop, ...summaryLines(agg, copy)],
    paymentLines(agg.salesPay, agg.expensePay, copy),
    categoryLines(copy.salesCats, agg.saleCats),
    categoryLines(copy.expenseCats, agg.expenseCats),
    saleDetailLines(agg.saleBlocks, copy),
    expenseDetailLines(agg.expenseBlocks, copy),
    fxDetailLines(agg.fxBlocks, copy),
    shop ? [`${copy.staff}: ${shop}`] : [],
  ]);
}

function formatMonthly(
  yearMonth: string,
  shop: string,
  filter: WaReportFilter,
  sales: SaleRow[],
  expenses: ExpenseRow[],
  fx: FxRow[],
  lang: WaCopyLang,
): string {
  const agg = aggregate(sales, expenses, fx);
  const byDay: Record<string, { sales: number; expense: number; orders: number }> = {};
  for (const s of sales) {
    const k = dayKey(s.created_at);
    if (!k) continue;
    if (!byDay[k]) byDay[k] = { sales: 0, expense: 0, orders: 0 };
    const et = String(s.event_type || 'sale').toLowerCase();
    const total = num(s.total);
    if (et === 'refund') byDay[k].sales -= total;
    else {
      byDay[k].sales += total;
      byDay[k].orders += 1;
    }
  }
  for (const e of expenses) {
    const k = dayKey(e.business_date || e.created_at);
    if (!k) continue;
    if (!byDay[k]) byDay[k] = { sales: 0, expense: 0, orders: 0 };
    byDay[k].expense += num(e.amount);
  }
  const dayLines = Object.keys(byDay)
    .sort()
    .map((k) => {
      const r = byDay[k];
      const dd = k.slice(8);
      return `${dd}  ${money(r.sales)} - ${money(r.expense)} = ${signedMoney(r.sales - r.expense)}  · ${r.orders}`;
    });
  const copy = reportCopy(lang);
  const scopeHint =
    filter.scope === 'machine' && filter.machineNo
      ? copy.machine(filter.machineNo)
      : filter.scope === 'company'
        ? copy.company
        : '';
  return joinSections([
    [`*${copy.monthly}* ${yearMonth}${scopeHint}`, shop, ...summaryLines(agg, copy)],
    paymentLines(agg.salesPay, agg.expensePay, copy),
    categoryLines(copy.salesCats, agg.saleCats),
    categoryLines(copy.expenseCats, agg.expenseCats),
    dayLines.length ? [`*${copy.byDay}*`, ...dayLines] : [],
    shop ? [`${copy.staff}: ${shop}`] : [],
  ]);
}

type Agg = ReturnType<typeof aggregate>;

function aggregate(sales: SaleRow[], expenses: ExpenseRow[], fx: FxRow[]) {
  let salesGross = 0;
  let refunds = 0;
  let saleCount = 0;
  let refundCount = 0;
  const salesPay: Record<string, { count: number; amount: number }> = {};
  const expensePay: Record<string, { count: number; amount: number }> = {};
  const saleCats: Record<string, { count: number; amount: number }> = {};
  const expenseCats: Record<string, { count: number; amount: number }> = {};
  const saleBlocks: Array<{
    time: string;
    type: string;
    orderNo: string;
    total: number;
    payment: string;
    staff: string;
    items: Array<{ name: string; qty: number; total: number }>;
  }> = [];
  const expenseBlocks: Array<{ time: string; category: string; amount: number; payment: string; staff: string; note: string }> =
    [];
  const fxBlocks: Array<{ time: string; line: string }> = [];

  for (const s of sales) {
    const et = String(s.event_type || 'sale').toLowerCase();
    const total = num(s.total);
    const pay = String(s.payment_method || 'cash').toLowerCase();
    const sign = et === 'refund' ? -1 : 1;
    if (et === 'refund') {
      refunds += total;
      refundCount += 1;
    } else {
      salesGross += total;
      saleCount += 1;
    }
    bump(salesPay, pay, sign * total, 1);
    let items: Array<{ name: string; qty: number; total: number }> = [];
    try {
      const raw = s.items_json;
      const arr = Array.isArray(raw) ? raw : typeof raw === 'string' ? JSON.parse(raw) : [];
      if (Array.isArray(arr)) {
        items = arr.map((it) => {
          const rec = (it && typeof it === 'object' ? it : {}) as Record<string, unknown>;
          const name = itemCategory(rec);
          const qty = num(rec.quantity ?? rec.qty ?? 1) || 1;
          const lineTotal = num(rec.total ?? rec.price) || 0;
          bump(saleCats, name, sign * lineTotal, qty);
          return { name, qty, total: lineTotal };
        });
      }
    } catch {
      bump(saleCats, 'Other', sign * total, 1);
    }
    if (!items.length) bump(saleCats, 'Other', sign * total, 1);
    const staff = [String(s.created_by || '').trim(), machineLabel(s.machine_no)].filter(Boolean).join(' · ');
    saleBlocks.push({
      time: timeHm(s.created_at),
      type: et === 'refund' ? 'REFUND' : 'SALE',
      orderNo: String(s.order_no || ''),
      total,
      payment: pay,
      staff,
      items,
    });
  }

  for (const e of expenses) {
    const amount = num(e.amount);
    const pay = String(e.payment_method || 'cash').toLowerCase();
    const cat = String(e.category || 'Other').trim() || 'Other';
    bump(expensePay, pay, amount, 1);
    bump(expenseCats, cat, amount, 1);
    expenseBlocks.push({
      time: timeHm(e.created_at),
      category: cat,
      amount,
      payment: pay,
      staff: [String(e.created_by || '').trim(), machineLabel(e.machine_no)].filter(Boolean).join(' · '),
      note: String(e.note || ''),
    });
  }

  for (const f of fx) {
    fxBlocks.push({
      time: timeHm(f.created_at),
      line: `${money(num(f.from_amount))} ${f.from_currency || ''} → ${money(num(f.to_amount))} ${f.to_currency || ''}`,
    });
  }

  return {
    salesGross,
    refunds,
    salesNet: salesGross - refunds,
    expense: expenses.reduce((s, e) => s + num(e.amount), 0),
    net: salesGross - refunds - expenses.reduce((s, e) => s + num(e.amount), 0),
    saleCount,
    refundCount,
    fxCount: fx.length,
    salesPay,
    expensePay,
    saleCats,
    expenseCats,
    saleBlocks,
    expenseBlocks,
    fxBlocks,
  };
}

function machineLabel(n: unknown): string {
  const x = Number(n);
  if (!Number.isFinite(x) || x < 1) return '';
  return `#${x}`;
}

function summaryLines(a: Agg, copy: ReturnType<typeof reportCopy>): string[] {
  const unit = a.saleCount === 1 ? copy.order : copy.orders;
  const lines = [`${copy.sales} ${money(a.salesGross)} · ${a.saleCount} ${unit}`];
  if (a.refunds || a.refundCount) {
    lines.push(`${copy.refund} ${money(a.refunds)} · ${a.refundCount}`);
    lines.push(`${copy.salesNet} ${money(a.salesNet)}`);
  }
  lines.push(`${copy.expense} ${money(a.expense)}`);
  lines.push(`*${copy.net} ${signedMoney(a.net)}*`);
  if (a.fxCount) lines.push(`${copy.fx}: ${a.fxCount}`);
  return lines;
}

function paymentLines(
  salesPay: Record<string, { count: number; amount: number }>,
  expensePay: Record<string, { count: number; amount: number }>,
  copy: ReturnType<typeof reportCopy>,
): string[] {
  const keys = [...new Set([...Object.keys(salesPay), ...Object.keys(expensePay)])].sort();
  if (!keys.length) return [];
  const lines = [`*${copy.payments}*`];
  for (const k of keys) {
    const inn = salesPay[k]?.amount || 0;
    const out = expensePay[k]?.amount || 0;
    lines.push(`${k}  ${copy.inn} ${money(inn)} · ${copy.out} ${money(out)}`);
  }
  return lines;
}

function categoryLines(title: string, cats: Record<string, { count: number; amount: number }>): string[] {
  const keys = Object.keys(cats).sort();
  if (!keys.length) return [];
  const lines = [`*${title}*`];
  for (const k of keys) {
    const c = cats[k];
    lines.push(`${k}  ${money(c.amount)} · ${c.count}`);
  }
  return lines;
}

function saleDetailLines(blocks: Agg['saleBlocks'], copy: ReturnType<typeof reportCopy>): string[] {
  if (!blocks.length) return [];
  const lines = [`*${copy.sales}*`];
  for (const b of blocks) {
    const head = `${b.time || '--:--'} #${String(b.orderNo || '').slice(-6)}${b.type !== 'SALE' ? ` ${b.type}` : ''}`;
    const tail = [b.payment, b.staff].filter(Boolean).join(' · ');
    if (b.items.length === 1) {
      const only = b.items[0];
      lines.push(`${head}  ${only.name} x${only.qty}  ${money(b.total)}${tail ? `  ${tail}` : ''}`);
    } else if (b.items.length > 1) {
      lines.push(`${head}  ${money(b.total)}${tail ? `  ${tail}` : ''}`);
      for (const it of b.items) lines.push(`  - ${it.name} x${it.qty}  ${money(it.total)}`);
    } else {
      lines.push(`${head}  ${money(b.total)}${tail ? `  ${tail}` : ''}`);
    }
  }
  return lines;
}

function expenseDetailLines(blocks: Agg['expenseBlocks'], copy: ReturnType<typeof reportCopy>): string[] {
  if (!blocks.length) return [];
  const lines = [`*${copy.expense}*`];
  for (const b of blocks) {
    const tail = [b.payment, b.staff, b.note].filter(Boolean).join(' · ');
    lines.push(`${b.time || '--:--'}  ${b.category}  ${money(b.amount)}${tail ? `  ${tail}` : ''}`);
  }
  return lines;
}

function fxDetailLines(blocks: Agg['fxBlocks'], copy: ReturnType<typeof reportCopy>): string[] {
  if (!blocks.length) return [];
  const lines = [`*${copy.fx}*`];
  for (const b of blocks) lines.push(`${b.time || '--:--'}  ${b.line}`);
  return lines;
}
