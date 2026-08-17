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

const CURRENCY_ORDER = ['LAK', 'THB', 'CNY', 'HKD', 'USD', 'USDT'];

export function ledgerKind(raw: unknown): 'income' | 'expense' {
  return String(raw || 'expense').trim().toLowerCase() === 'income' ? 'income' : 'expense';
}

export function ledgerCurrency(raw: unknown): string {
  const c = String(raw == null || raw === '' ? 'LAK' : raw).trim().toUpperCase() || 'LAK';
  return CURRENCY_ORDER.includes(c) ? c : 'LAK';
}

function bumpCurrencyMap(map: Record<string, number>, currency: string, amount: number): void {
  const c = currency || 'LAK';
  map[c] = (map[c] || 0) + amount;
}

function bumpPayCurrencyMap(
  map: Record<string, Record<string, number>>,
  method: string,
  currency: string,
  amount: number,
): void {
  const m = String(method || '').trim() || '(blank)';
  if (!map[m]) map[m] = {};
  bumpCurrencyMap(map[m], currency, amount);
}

function currencySort(a: string, b: string): number {
  const ia = CURRENCY_ORDER.indexOf(a);
  const ib = CURRENCY_ORDER.indexOf(b);
  if (ia < 0 && ib < 0) return a < b ? -1 : a > b ? 1 : 0;
  if (ia < 0) return 1;
  if (ib < 0) return -1;
  return ia - ib;
}

/** Non-zero amounts: "LAK 90000 · USD 50". */
export function currencyAmountText(map: Record<string, number> | undefined, signed = false): string {
  return Object.keys(map || {})
    .sort(currencySort)
    .map((c) => {
      const n = Number(map?.[c]) || 0;
      if (!n) return '';
      return `${c} ${signed ? signedMoney(n) : money(n)}`;
    })
    .filter(Boolean)
    .join(' · ');
}

export function netByCurrency(
  salesNet: number,
  expenseByCurrency: Record<string, number> | undefined,
  incomeByCurrency: Record<string, number> | undefined,
): Record<string, number> {
  const netMap: Record<string, number> = {};
  const exp = expenseByCurrency || {};
  const inc = incomeByCurrency || {};
  if (Number(salesNet) || 0) netMap.LAK = Number(salesNet) || 0;
  for (const c of [...Object.keys(exp), ...Object.keys(inc)]) {
    if (netMap[c] == null) netMap[c] = 0;
  }
  for (const [c, n] of Object.entries(exp)) netMap[c] = (netMap[c] || 0) - (Number(n) || 0);
  for (const [c, n] of Object.entries(inc)) netMap[c] = (netMap[c] || 0) + (Number(n) || 0);
  return netMap;
}

function shortCategoryLabel(type: string, category: string): string {
  const g = String(type || '').trim();
  const c = String(category || '').trim();
  if (!g) return c || '-';
  if (!c || g === c) return g;
  return `${g} > ${c}`;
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
  type: string | null;
  kind: string | null;
  currency: string | null;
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

/** Date/time binds must continue after ledgerWhere params ($1 is pos_line, $2 may already be userIds). */
function withRange(
  w: { sql: string; params: unknown[] },
  columnSql: string,
  from: string,
  to: string,
  cast: 'timestamptz' | 'date',
): { sql: string; params: unknown[] } {
  const fromIdx = w.params.length + 1;
  const toIdx = w.params.length + 2;
  return {
    sql: `${w.sql} AND ${columnSql} >= $${fromIdx}::${cast} AND ${columnSql} < $${toIdx}::${cast}`,
    params: [...w.params, from, to],
  };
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
  const w = withRange(
    ledgerWhere(filter, 'COALESCE(user_id, owner_user_id, \'\')', 'machine_no'),
    'created_at',
    fromIso,
    toExclusiveIso,
    'timestamptz',
  );
  const res = await getPool().query<SaleRow>(
    `SELECT event_type, total, payment_method, created_by, created_at, machine_no, order_no, items_json, user_id
     FROM sales_ledger
     WHERE ${w.sql}
     ORDER BY created_at`,
    w.params,
  );
  return res.rows;
}

async function loadExpenses(filter: WaReportFilter, fromDay: string, toExclusiveDay: string): Promise<ExpenseRow[]> {
  const w = withRange(
    ledgerWhere(filter, 'COALESCE(user_id, owner_user_id, \'\')', 'machine_no'),
    `COALESCE(business_date, (created_at AT TIME ZONE '${TZ}')::date)`,
    fromDay,
    toExclusiveDay,
    'date',
  );
  const res = await getPool().query<ExpenseRow>(
    `SELECT amount, payment_method, category, type, kind, currency, created_by, created_at, business_date, machine_no, note
     FROM expense_ledger
     WHERE ${w.sql}
     ORDER BY created_at`,
    w.params,
  );
  return res.rows;
}

async function loadFx(filter: WaReportFilter, fromDay: string, toExclusiveDay: string): Promise<FxRow[]> {
  const w = withRange(
    ledgerWhere(filter, 'COALESCE(user_id, owner_user_id, \'\')', 'machine_no'),
    `COALESCE(business_date, (created_at AT TIME ZONE '${TZ}')::date)`,
    fromDay,
    toExclusiveDay,
    'date',
  );
  const res = await getPool().query<FxRow>(
    `SELECT from_currency, from_amount, to_currency, to_amount, created_at, machine_no, created_by
     FROM fx_exchange_ledger
     WHERE ${w.sql}
     ORDER BY created_at`,
    w.params,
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
    paymentLines(agg, copy),
    categoryLines(copy.salesCats, agg.saleCats, 'sales'),
    categoryLines(copy.expenseCats, agg.expenseCats, 'cash'),
    categoryLines(copy.incomeCats, agg.incomeCats, 'cash'),
    saleDetailLines(agg.saleBlocks, copy),
    expenseDetailLines(agg.expenseBlocks, copy.expensesTitle),
    expenseDetailLines(agg.incomeBlocks, copy.incomeTitle),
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
  const byDay: Record<
    string,
    {
      sales: number;
      expense: number;
      income: number;
      orders: number;
      expenseByCurrency: Record<string, number>;
      incomeByCurrency: Record<string, number>;
    }
  > = {};
  function dayBucket(k: string) {
    if (!byDay[k]) {
      byDay[k] = {
        sales: 0,
        expense: 0,
        income: 0,
        orders: 0,
        expenseByCurrency: {},
        incomeByCurrency: {},
      };
    }
    return byDay[k];
  }
  for (const s of sales) {
    const k = dayKey(s.created_at);
    if (!k) continue;
    const b = dayBucket(k);
    const et = String(s.event_type || 'sale').toLowerCase();
    const total = num(s.total);
    if (et === 'refund') b.sales -= total;
    else {
      b.sales += total;
      b.orders += 1;
    }
  }
  for (const e of expenses) {
    const k = dayKey(e.business_date || e.created_at);
    if (!k) continue;
    const b = dayBucket(k);
    const amount = num(e.amount);
    const currency = ledgerCurrency(e.currency);
    if (ledgerKind(e.kind) === 'income') {
      b.income += amount;
      bumpCurrencyMap(b.incomeByCurrency, currency, amount);
    } else {
      b.expense += amount;
      bumpCurrencyMap(b.expenseByCurrency, currency, amount);
    }
  }
  const dayLines = Object.keys(byDay)
    .sort()
    .map((k) => {
      const r = byDay[k];
      const dd = k.slice(8);
      const exp = currencyAmountText(r.expenseByCurrency);
      const inc = currencyAmountText(r.incomeByCurrency);
      const cash: string[] = [];
      if (exp) cash.push(`- ${exp}`);
      if (inc) cash.push(`+ ${inc}`);
      const net = r.sales - r.expense + r.income;
      if (cash.length) {
        return `${dd}  ${money(r.sales)}  ${cash.join(' ')} = ${signedMoney(net)}  · ${r.orders}`;
      }
      return `${dd}  ${money(r.sales)} - ${money(r.expense)} = ${signedMoney(net)}  · ${r.orders}`;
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
    paymentLines(agg, copy),
    categoryLines(copy.salesCats, agg.saleCats, 'sales'),
    categoryLines(copy.expenseCats, agg.expenseCats, 'cash'),
    categoryLines(copy.incomeCats, agg.incomeCats, 'cash'),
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
  const expenseCats: Record<string, { type: string; category: string; amount: number; currency: string; count: number }> = {};
  const incomeCats: Record<string, { type: string; category: string; amount: number; currency: string; count: number }> = {};
  const expenseByCurrency: Record<string, number> = {};
  const incomeByCurrency: Record<string, number> = {};
  const expensePayByCurrency: Record<string, Record<string, number>> = {};
  const incomePayByCurrency: Record<string, Record<string, number>> = {};
  const saleBlocks: Array<{
    time: string;
    type: string;
    orderNo: string;
    total: number;
    payment: string;
    staff: string;
    items: Array<{ name: string; qty: number; total: number }>;
  }> = [];
  type CashBlock = {
    time: string;
    type: string;
    category: string;
    amount: number;
    payment: string;
    staff: string;
    note: string;
    kind: 'income' | 'expense';
    currency: string;
  };
  const expenseBlocks: CashBlock[] = [];
  const incomeBlocks: CashBlock[] = [];
  const fxBlocks: Array<{ time: string; line: string }> = [];
  let expenseTotal = 0;
  let incomeTotal = 0;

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
    const type = String(e.type || '').trim();
    const kind = ledgerKind(e.kind);
    const currency = ledgerCurrency(e.currency);
    const eKey = `${currency}|${type} > ${cat}`;
    const block: CashBlock = {
      time: timeHm(e.created_at),
      type,
      category: cat,
      amount,
      payment: pay,
      staff: [String(e.created_by || '').trim(), machineLabel(e.machine_no)].filter(Boolean).join(' · '),
      note: String(e.note || ''),
      kind,
      currency,
    };
    if (kind === 'income') {
      incomeTotal += amount;
      bumpCurrencyMap(incomeByCurrency, currency, amount);
      bumpPayCurrencyMap(incomePayByCurrency, pay, currency, amount);
      if (!incomeCats[eKey]) incomeCats[eKey] = { type, category: cat, amount: 0, currency, count: 0 };
      incomeCats[eKey].amount += amount;
      incomeCats[eKey].count += 1;
      incomeBlocks.push(block);
    } else {
      expenseTotal += amount;
      bump(expensePay, pay, amount, 1);
      bumpCurrencyMap(expenseByCurrency, currency, amount);
      bumpPayCurrencyMap(expensePayByCurrency, pay, currency, amount);
      if (!expenseCats[eKey]) expenseCats[eKey] = { type, category: cat, amount: 0, currency, count: 0 };
      expenseCats[eKey].amount += amount;
      expenseCats[eKey].count += 1;
      expenseBlocks.push(block);
    }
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
    expense: expenseTotal,
    income: incomeTotal,
    net: salesGross - refunds - expenseTotal + incomeTotal,
    saleCount,
    refundCount,
    fxCount: fx.length,
    salesPay,
    expensePay,
    expensePayByCurrency,
    incomePayByCurrency,
    expenseByCurrency,
    incomeByCurrency,
    saleCats,
    expenseCats,
    incomeCats,
    saleBlocks,
    expenseBlocks,
    incomeBlocks,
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
  const expText = currencyAmountText(a.expenseByCurrency);
  if (expText) lines.push(`${copy.expense} ${expText}`);
  else if (a.expense) lines.push(`${copy.expense} ${money(a.expense)}`);
  const incText = currencyAmountText(a.incomeByCurrency);
  if (incText) lines.push(`${copy.income} ${incText}`);
  const netText = currencyAmountText(netByCurrency(a.salesNet, a.expenseByCurrency, a.incomeByCurrency), true);
  if (netText) lines.push(`*${copy.net} ${netText}*`);
  else lines.push(`*${copy.net} ${signedMoney(a.net)}*`);
  if (a.fxCount) lines.push(`${copy.fx}: ${a.fxCount}`);
  return lines;
}

function paymentLines(a: Agg, copy: ReturnType<typeof reportCopy>): string[] {
  const keys = [
    ...new Set([
      ...Object.keys(a.salesPay),
      ...Object.keys(a.expensePayByCurrency),
      ...Object.keys(a.incomePayByCurrency),
      ...Object.keys(a.expensePay),
    ]),
  ].sort();
  if (!keys.length) return [];
  const lines = [`*${copy.payments}*`];
  for (const k of keys) {
    const parts: string[] = [];
    const salesAmt = a.salesPay[k]?.amount || 0;
    if (salesAmt) parts.push(`${copy.sales} ${money(salesAmt)}`);
    const expCur = currencyAmountText(a.expensePayByCurrency[k] || {});
    if (expCur) parts.push(`${copy.expense} ${expCur}`);
    else {
      const outAmt = a.expensePay[k]?.amount || 0;
      if (outAmt) parts.push(`${copy.expense} ${money(outAmt)}`);
    }
    const incCur = currencyAmountText(a.incomePayByCurrency[k] || {});
    if (incCur) parts.push(`${copy.income} ${incCur}`);
    if (parts.length) lines.push(`${k}  ${parts.join(' / ')}`);
  }
  return lines.length > 1 ? lines : [];
}

function categoryLines(
  title: string,
  cats: Record<string, { count?: number; amount: number; type?: string; category?: string; currency?: string }>,
  kind: 'sales' | 'cash',
): string[] {
  const keys = Object.keys(cats).sort();
  if (!keys.length) return [];
  const lines = [`*${title}*`];
  for (const k of keys) {
    const c = cats[k];
    if (kind === 'sales') {
      lines.push(`${k}  ${money(c.amount)} · ${c.count ?? 0}`);
    } else {
      const label = shortCategoryLabel(c.type || '', c.category || k);
      const cur = c.currency ? `${c.currency} ` : '';
      lines.push(`${label}  ${cur}${money(c.amount)}`);
    }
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

function expenseDetailLines(
  blocks: Agg['expenseBlocks'] | Agg['incomeBlocks'],
  title: string,
): string[] {
  if (!blocks.length) return [];
  const lines = [`*${title}*`];
  for (const b of blocks) {
    const tail = [b.payment, b.staff, b.note].filter(Boolean).join(' · ');
    const moneyText = `${b.currency ? `${b.currency} ` : ''}${money(b.amount)}`;
    lines.push(
      `${b.time || '--:--'}  ${shortCategoryLabel(b.type, b.category)}  ${moneyText}${tail ? `  ${tail}` : ''}`,
    );
  }
  return lines;
}

function fxDetailLines(blocks: Agg['fxBlocks'], copy: ReturnType<typeof reportCopy>): string[] {
  if (!blocks.length) return [];
  const lines = [`*${copy.fx}*`];
  for (const b of blocks) lines.push(`${b.time || '--:--'}  ${b.line}`);
  return lines;
}
