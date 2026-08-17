import { google } from 'googleapis';

const SHEETS_SCOPE = 'https://www.googleapis.com/auth/spreadsheets.readonly';

function indexOf(headers, name) {
  return (headers || []).map((value) => String(value ?? '').trim()).indexOf(name);
}

function rowsForUser(rows, userId) {
  if (!userId || !rows.length) return rows;
  const userIndex = indexOf(rows[0], 'userId');
  // Missing userId column must not dump the whole ledger under one shop.
  if (userIndex < 0) return [rows[0]];
  return [
    rows[0],
    ...rows.slice(1).filter((row) => String(cell(row, userIndex) || '').trim() === userId),
  ];
}

export function scopeReportRows(rows, userId) {
  return rowsForUser(rows, userId);
}

function cell(row, index) {
  return index >= 0 ? row[index] : '';
}

function number(value) {
  if (typeof value === 'number' && Number.isFinite(value)) return value;
  const parsed = Number(
    String(value ?? '')
      .replace(/[₭$€£¥,\s]/g, '')
      .replace(/LAK|KIP/gi, ''),
  );
  return Number.isFinite(parsed) ? parsed : 0;
}

function formatDateInZone(value, timeZone) {
  if (value == null || value === '') return '';
  if (value instanceof Date && !Number.isNaN(value.getTime())) {
    const parts = new Intl.DateTimeFormat('en-CA', {
      timeZone,
      year: 'numeric',
      month: '2-digit',
      day: '2-digit',
    }).formatToParts(value);
    const get = (type) => parts.find((part) => part.type === type)?.value || '';
    return `${get('year')}-${get('month')}-${get('day')}`;
  }
  if (typeof value === 'number' && Number.isFinite(value) && value > 20000) {
    const date = new Date(Date.UTC(1899, 11, 30) + Math.floor(value) * 86400000);
    return date.toISOString().substring(0, 10);
  }
  const raw = String(value).trim();
  if (/^\d{4}-\d{2}-\d{2}$/.test(raw)) return raw;
  const normalized = raw.replace(/(\.\d{3})\d+/, '$1').replace(' ', 'T');
  const parsed = new Date(normalized);
  if (Number.isNaN(parsed.getTime())) {
    const match = raw.match(/^(\d{4}-\d{2}-\d{2})/);
    return match ? match[1] : '';
  }
  const parts = new Intl.DateTimeFormat('en-CA', {
    timeZone,
    year: 'numeric',
    month: '2-digit',
    day: '2-digit',
  }).formatToParts(parsed);
  const get = (type) => parts.find((part) => part.type === type)?.value || '';
  return `${get('year')}-${get('month')}-${get('day')}`;
}

function formatTimeInZone(value, timeZone) {
  if (typeof value === 'number' && Number.isFinite(value) && value > 20000) {
    const seconds = Math.round((value - Math.floor(value)) * 86400) % 86400;
    return `${String(Math.floor(seconds / 3600)).padStart(2, '0')}:${String(Math.floor((seconds % 3600) / 60)).padStart(2, '0')}`;
  }
  const raw = String(value ?? '').trim();
  const parsed = new Date(raw.replace(/(\.\d{3})\d+/, '$1').replace(' ', 'T'));
  if (!Number.isNaN(parsed.getTime())) {
    return new Intl.DateTimeFormat('en-GB', {
      timeZone,
      hour: '2-digit',
      minute: '2-digit',
      hour12: false,
    }).format(parsed);
  }
  const match = raw.match(/(?:T|\s)(\d{2}:\d{2})/);
  return match ? match[1] : raw.substring(0, 5);
}

function parseItems(value) {
  if (!value) return [];
  try {
    const parsed = typeof value === 'string' ? JSON.parse(value) : value;
    return Array.isArray(parsed) ? parsed : [];
  } catch {
    return [];
  }
}

function menuIndex(rows) {
  if (!rows.length) return {};
  const headers = rows[0];
  const code = indexOf(headers, 'code');
  const group = indexOf(headers, 'group');
  const category = indexOf(headers, 'category');
  const name = indexOf(headers, 'name');
  const output = {};
  for (const row of rows.slice(1)) {
    const key = String(cell(row, code) || '').trim();
    if (!key) continue;
    output[key] = {
      group: String(cell(row, group) || '(Uncategorized)'),
      category: String(cell(row, category) || '(Uncategorized)'),
      name: String(cell(row, name) || key),
    };
  }
  return output;
}

function itemMeta(index, item) {
  const productId = String(item?.productId || item?.code || '').trim();
  const found = index[productId];
  return {
    name: found?.name || String(item?.service || item?.name || productId || '(unknown)'),
    group: found?.group || '(Uncategorized)',
    category: found?.category || '(Uncategorized)',
    quantity: Number(item?.quantity) || 0,
    total: Number(item?.total) || 0,
  };
}

function bump(map, key, amount) {
  map[key] = (map[key] || 0) + amount;
}

function bumpCategory(map, meta, sign) {
  const key = `${meta.group} > ${meta.category}`;
  map[key] ||= { group: meta.group, category: meta.category, qty: 0, amount: 0 };
  map[key].qty += sign * meta.quantity;
  map[key].amount += sign * meta.total;
}

function aggregateDaily(sales, expenses, menu, dateKey, timeZone) {
  const products = menuIndex(menu);
  const result = {
    dateKey,
    salesGross: 0,
    refunds: 0,
    expenseTotal: 0,
    saleCount: 0,
    refundCount: 0,
    salesPay: {},
    expensePay: {},
    categories: {},
    expenseCats: {},
    saleBlocks: [],
    expenseBlocks: [],
  };

  if (sales.length) {
    const headers = sales[0];
    const event = indexOf(headers, 'eventType');
    const total = indexOf(headers, 'total');
    const payment = indexOf(headers, 'paymentMethod');
    const createdBy = indexOf(headers, 'createdBy');
    const createdAt = indexOf(headers, 'createdAt');
    const itemsJson = indexOf(headers, 'itemsJson');
    const orderNo = indexOf(headers, 'orderNo');
    for (const row of sales.slice(1)) {
      if (formatDateInZone(cell(row, createdAt), timeZone) !== dateKey) continue;
      const type = String(cell(row, event) || '').toLowerCase();
      if (type !== 'sale' && type !== 'refund') continue;
      const amount = number(cell(row, total));
      const sign = type === 'refund' ? -1 : 1;
      if (type === 'refund') {
        result.refunds += amount;
        result.refundCount += 1;
      } else {
        result.salesGross += amount;
        result.saleCount += 1;
      }
      bump(result.salesPay, String(cell(row, payment) || '').trim() || '(blank)', sign * amount);
      const items = parseItems(cell(row, itemsJson)).map((item) => itemMeta(products, item));
      items.forEach((item) => bumpCategory(result.categories, item, sign));
      result.saleBlocks.push({
        time: formatTimeInZone(cell(row, createdAt), timeZone),
        type: type.toUpperCase(),
        orderNo: cell(row, orderNo),
        total: amount,
        payment: cell(row, payment),
        staff: cell(row, createdBy),
        items,
      });
    }
  }

  if (expenses.length) {
    const headers = expenses[0];
    const amountIndex = indexOf(headers, 'amount');
    const payment = indexOf(headers, 'paymentMethod');
    const createdBy = indexOf(headers, 'createdBy');
    const createdAt = indexOf(headers, 'createdAt');
    const date = indexOf(headers, 'date');
    const type = indexOf(headers, 'type');
    const category = indexOf(headers, 'category');
    const note = indexOf(headers, 'note');
    for (const row of expenses.slice(1)) {
      const expenseDate =
        formatDateInZone(cell(row, createdAt), timeZone) ||
        formatDateInZone(cell(row, date), timeZone);
      if (expenseDate !== dateKey) continue;
      const amount = number(cell(row, amountIndex));
      const typeName = String(cell(row, type) || '').trim() || '(blank)';
      const categoryName = String(cell(row, category) || '').trim() || '(blank)';
      const key = `${typeName} > ${categoryName}`;
      result.expenseTotal += amount;
      bump(result.expensePay, String(cell(row, payment) || '').trim() || '(blank)', amount);
      result.expenseCats[key] ||= { type: typeName, category: categoryName, amount: 0 };
      result.expenseCats[key].amount += amount;
      result.expenseBlocks.push({
        time: formatTimeInZone(cell(row, createdAt) || cell(row, date), timeZone),
        type: typeName,
        category: categoryName,
        amount,
        payment: cell(row, payment),
        staff: cell(row, createdBy),
        note: cell(row, note),
      });
    }
  }

  result.salesNet = result.salesGross - result.refunds;
  result.net = result.salesNet - result.expenseTotal;
  return result;
}

function aggregateMonthly(sales, expenses, menu, monthKey, timeZone) {
  const products = menuIndex(menu);
  const totals = {
    salesGross: 0,
    refunds: 0,
    expense: 0,
    saleCount: 0,
    refundCount: 0,
  };
  const result = {
    yearMonth: monthKey,
    totals,
    salesPay: {},
    expensePay: {},
    categories: {},
    expenseCats: {},
    perDay: {},
  };
  const day = (key) =>
    (result.perDay[key] ||= {
      salesGross: 0,
      refunds: 0,
      expense: 0,
      saleCount: 0,
      refundCount: 0,
    });

  if (sales.length) {
    const headers = sales[0];
    const event = indexOf(headers, 'eventType');
    const total = indexOf(headers, 'total');
    const payment = indexOf(headers, 'paymentMethod');
    const createdAt = indexOf(headers, 'createdAt');
    const itemsJson = indexOf(headers, 'itemsJson');
    for (const row of sales.slice(1)) {
      const dateKey = formatDateInZone(cell(row, createdAt), timeZone);
      if (!dateKey.startsWith(monthKey)) continue;
      const type = String(cell(row, event) || '').toLowerCase();
      if (type !== 'sale' && type !== 'refund') continue;
      const amount = number(cell(row, total));
      const sign = type === 'refund' ? -1 : 1;
      if (type === 'refund') {
        totals.refunds += amount;
        totals.refundCount += 1;
        day(dateKey).refunds += amount;
        day(dateKey).refundCount += 1;
      } else {
        totals.salesGross += amount;
        totals.saleCount += 1;
        day(dateKey).salesGross += amount;
        day(dateKey).saleCount += 1;
      }
      bump(result.salesPay, String(cell(row, payment) || '').trim() || '(blank)', sign * amount);
      parseItems(cell(row, itemsJson))
        .map((item) => itemMeta(products, item))
        .forEach((item) => bumpCategory(result.categories, item, sign));
    }
  }

  if (expenses.length) {
    const headers = expenses[0];
    const amountIndex = indexOf(headers, 'amount');
    const payment = indexOf(headers, 'paymentMethod');
    const createdAt = indexOf(headers, 'createdAt');
    const date = indexOf(headers, 'date');
    const type = indexOf(headers, 'type');
    const category = indexOf(headers, 'category');
    for (const row of expenses.slice(1)) {
      const dateKey =
        formatDateInZone(cell(row, createdAt), timeZone) ||
        formatDateInZone(cell(row, date), timeZone);
      if (!dateKey.startsWith(monthKey)) continue;
      const amount = number(cell(row, amountIndex));
      const typeName = String(cell(row, type) || '').trim() || '(blank)';
      const categoryName = String(cell(row, category) || '').trim() || '(blank)';
      const key = `${typeName} > ${categoryName}`;
      totals.expense += amount;
      day(dateKey).expense += amount;
      bump(result.expensePay, String(cell(row, payment) || '').trim() || '(blank)', amount);
      result.expenseCats[key] ||= { type: typeName, category: categoryName, amount: 0 };
      result.expenseCats[key].amount += amount;
    }
  }

  totals.salesNet = totals.salesGross - totals.refunds;
  totals.net = totals.salesNet - totals.expense;
  return result;
}

function money(value) {
  return Math.round(Number(value) || 0).toLocaleString('en-US');
}

function signedMoney(value) {
  const rounded = Math.round(Number(value) || 0);
  return `${rounded > 0 ? '+' : ''}${money(rounded)}`;
}

function resolveMenuLocaleText(raw, lang = 'en') {
  const text = String(raw ?? '').trim();
  if (!text) return '';
  let prefer = String(lang || 'en').trim().toLowerCase() || 'en';
  if (prefer === 'cn') prefer = 'zh';
  if (prefer === 'lao') prefer = 'lo';
  if (!text.includes('|') && !/^[a-zA-Z]{2}\s*:/.test(text)) {
    return text;
  }
  const map = {};
  for (const part of text.split('|')) {
    const m = String(part || '')
      .trim()
      .match(/^([a-zA-Z]{2,8})\s*:\s*(.*)$/);
    if (!m) continue;
    let code = String(m[1] || '').toLowerCase();
    if (code === 'cn') code = 'zh';
    if (code === 'lao') code = 'lo';
    const val = String(m[2] || '').trim();
    if (val) map[code] = val;
  }
  const keys = Object.keys(map);
  if (!keys.length) return text;
  for (const code of [prefer, 'en', 'zh', 'lo', 'th']) {
    if (map[code]) return map[code];
  }
  return map[keys[0]];
}

function categoryLabel(group, category, lang = 'en') {
  const first = resolveMenuLocaleText(group, lang);
  const second = resolveMenuLocaleText(category, lang);
  if (!first) return second || '-';
  return !second || first === second ? first : `${first} > ${second}`;
}

function summaryLines(summary) {
  const lines = [
    `Sales ${money(summary.salesGross)} · ${summary.saleCount} ${summary.saleCount === 1 ? 'order' : 'orders'}`,
  ];
  if (summary.refunds || summary.refundCount) {
    lines.push(`Refund ${money(summary.refunds)} · ${summary.refundCount}`);
    lines.push(`Sales net ${money(summary.salesNet)}`);
  }
  lines.push(`Expense ${money(summary.expense)}`);
  lines.push(`*Net ${signedMoney(summary.net)}*`);
  return lines;
}

function paymentLines(sales, expenses) {
  const keys = [...new Set([...Object.keys(sales), ...Object.keys(expenses)])].sort();
  const lines = keys
    .map((key) => {
      const parts = [];
      if (sales[key]) parts.push(`in ${money(sales[key])}`);
      if (expenses[key]) parts.push(`out ${money(expenses[key])}`);
      return parts.length ? `${key} ${parts.join(' / ')}` : '';
    })
    .filter(Boolean);
  return lines.length ? ['*Payments*', ...lines] : [];
}

function categoryLines(title, categories, sales, lang = 'en') {
  const lines = Object.keys(categories)
    .sort()
    .map((key) => {
      const item = categories[key];
      const label = categoryLabel(item.group || item.type, item.category, lang);
      return sales
        ? `${label} ×${item.qty}  ${money(item.amount)}`
        : `${label}  ${money(item.amount)}`;
    });
  return lines.length ? [`*${title}*`, ...lines] : [];
}

function uniform(blocks, field) {
  const values = new Set(blocks.map((block) => String(block[field] || '').trim()));
  return values.size === 1 ? [...values][0] : '';
}

function shortOrder(value) {
  const raw = String(value ?? '').trim();
  return raw.match(/-(\d+)$/)?.[1] || raw;
}

function sections(parts) {
  return parts.filter((part) => part?.length).map((part) => part.join('\n')).join('\n\n');
}

function dailyText(data, { shopDisplayName = '', locale = 'en' } = {}) {
  const lang = String(locale || 'en').trim().toLowerCase() || 'en';
  const all = [...data.saleBlocks, ...data.expenseBlocks];
  const shopStaff = String(shopDisplayName || '').trim();
  const oneStaff = shopStaff || uniform(all, 'staff');
  const onePayment = uniform(all, 'payment');
  const showStaffInLines = shopStaff ? false : !oneStaff;
  const sales = data.saleBlocks.length
    ? [
        '*Sales*',
        ...data.saleBlocks.flatMap((block) => {
          const head = `${block.time} #${shortOrder(block.orderNo)}${block.type !== 'SALE' ? ` ${block.type}` : ''}`;
          const tail = [
            !onePayment && block.payment ? String(block.payment).trim() : '',
            showStaffInLines && block.staff ? String(block.staff).trim() : '',
          ].filter(Boolean);
          const suffix = tail.length ? `  ${tail.join(' · ')}` : '';
          if (block.items.length === 1) {
            const item = block.items[0];
            const name = resolveMenuLocaleText(item.name, lang);
            return [`${head}  ${name} ×${item.quantity}  ${money(block.total)}${suffix}`];
          }
          return [
            `${head}  ${money(block.total)}${suffix}`,
            ...block.items.map(
              (item) =>
                `· ${resolveMenuLocaleText(item.name, lang)} ×${item.quantity}  ${money(item.total)}`,
            ),
          ];
        }),
      ]
    : [];
  const expenses = data.expenseBlocks.length
    ? [
        '*Expenses*',
        ...data.expenseBlocks.map((block) => {
          const tail = [
            !onePayment && block.payment ? String(block.payment).trim() : '',
            showStaffInLines && block.staff ? String(block.staff).trim() : '',
            block.note ? String(block.note).trim() : '',
          ].filter(Boolean);
          return `${block.time}  ${categoryLabel(block.type, block.category, lang)}  ${money(block.amount)}${tail.length ? `  ${tail.join(' · ')}` : ''}`;
        }),
      ]
    : [];
  return sections([
    [
      `*Daily* ${data.dateKey}`,
      ...summaryLines({
        ...data,
        expense: data.expenseTotal,
      }),
    ],
    paymentLines(data.salesPay, data.expensePay),
    categoryLines('Sales categories', data.categories, true, lang),
    categoryLines('Expense categories', data.expenseCats, false, lang),
    sales,
    expenses,
    oneStaff ? [`Staff: ${oneStaff}`] : [],
  ]);
}

function monthlyText(data, { shopDisplayName = '', locale = 'en' } = {}) {
  const lang = String(locale || 'en').trim().toLowerCase() || 'en';
  const byDay = Object.keys(data.perDay)
    .sort()
    .map((key) => {
      const value = data.perDay[key];
      const salesNet = value.salesGross - value.refunds;
      return `${key.substring(8)}  ${money(salesNet)} - ${money(value.expense)} = ${signedMoney(salesNet - value.expense)}  · ${value.saleCount}`;
    });
  const footer = [];
  const shopStaff = String(shopDisplayName || '').trim();
  if (shopStaff) footer.push(`Staff: ${shopStaff}`);
  return sections([
    [`*Monthly* ${data.yearMonth}`, ...summaryLines(data.totals)],
    paymentLines(data.salesPay, data.expensePay),
    categoryLines('Sales categories', data.categories, true, lang),
    categoryLines('Expense categories', data.expenseCats, false, lang),
    byDay.length ? ['*By day* (sales - expense = net · orders)', ...byDay] : [],
    footer,
  ]);
}

export function buildDailyReportText(rows, dateKey, timeZone = 'Asia/Vientiane', options = {}) {
  return dailyText(
    aggregateDaily(rows.sales || [], rows.expenses || [], rows.menu || [], dateKey, timeZone),
    options,
  );
}

export function buildMonthlyReportText(rows, monthKey, timeZone = 'Asia/Vientiane', options = {}) {
  return monthlyText(
    aggregateMonthly(rows.sales || [], rows.expenses || [], rows.menu || [], monthKey, timeZone),
    options,
  );
}

async function readRange(sheets, spreadsheetId, range) {
  try {
    const response = await sheets.spreadsheets.values.get({
      spreadsheetId,
      range,
      valueRenderOption: 'UNFORMATTED_VALUE',
      dateTimeRenderOption: 'SERIAL_NUMBER',
    });
    return response.data.values || [];
  } catch (error) {
    if (error?.code === 400) return [];
    throw error;
  }
}

export class ReportService {
  constructor({ defaultSpreadsheetId, timeZone = 'Asia/Vientiane' }) {
    this.defaultSpreadsheetId = defaultSpreadsheetId;
    this.timeZone = timeZone;
    this.auth = new google.auth.GoogleAuth({ scopes: [SHEETS_SCOPE] });
  }

  async sheets() {
    return google.sheets({ version: 'v4', auth: await this.auth.getClient() });
  }

  async targets() {
    const sheets = await this.sheets();
    const rows = await readRange(
      sheets,
      this.defaultSpreadsheetId,
      "'_WhatsAppTargets'!A:G",
    );
    return rows.slice(1).flatMap((row) => {
      const shopKey = String(row[0] || '').trim();
      const to = String(row[3] || '').trim();
      const enabled = /^(true|1|yes|on)$/i.test(String(row[4] || ''));
      if (!shopKey || !to || !enabled) return [];
      return [{
        shopKey,
        displayName: String(row[1] || shopKey).trim(),
        spreadsheetId: String(row[2] || this.defaultSpreadsheetId).trim(),
        to,
        sendDaily: /^(true|1|yes|on)$/i.test(String(row[5] || '')),
        sendMonthly: /^(true|1|yes|on)$/i.test(String(row[6] || '')),
      }];
    });
  }

  async readWaReportLocale_(spreadsheetId) {
    const env = String(process.env.WA_REPORT_LOCALE || '').trim().toLowerCase();
    if (env) return env === 'cn' ? 'zh' : env === 'lao' ? 'lo' : env;
    try {
      const sheets = await this.sheets();
      const rows = await readRange(sheets, spreadsheetId, "'AdminConfig'!A:B");
      for (const row of rows.slice(1)) {
        if (String(row[0] || '').trim() === 'WA_REPORT_LOCALE') {
          let lang = String(row[1] || '').trim().toLowerCase();
          if (lang === 'cn') lang = 'zh';
          if (lang === 'lao') lang = 'lo';
          return lang || 'en';
        }
      }
    } catch {
      // ignore — fall back to English
    }
    return 'en';
  }

  async report(spreadsheetId, kind, key, userId = '', options = {}) {
    const sheets = await this.sheets();
    const [sales, expenses, menu] = await Promise.all([
      readRange(sheets, spreadsheetId, "'SalesLedger'!A:ZZ"),
      readRange(sheets, spreadsheetId, "'ExpenseLedger'!A:ZZ"),
      readRange(sheets, spreadsheetId, "'Menu'!A:ZZ"),
    ]);
    if (!sales.length) throw new Error(`SalesLedger missing or empty in ${spreadsheetId}`);
    const scopedSales = rowsForUser(sales, userId);
    const scopedExpenses = rowsForUser(expenses, userId);
    const locale =
      String(options.locale || '').trim() || (await this.readWaReportLocale_(spreadsheetId));
    const textOptions = {
      shopDisplayName: String(options.shopDisplayName || '').trim(),
      locale: locale || 'en',
    };
    return kind === 'monthly'
      ? buildMonthlyReportText(
          { sales: scopedSales, expenses: scopedExpenses, menu },
          key,
          this.timeZone,
          textOptions,
        )
      : buildDailyReportText(
          { sales: scopedSales, expenses: scopedExpenses, menu },
          key,
          this.timeZone,
          textOptions,
        );
  }
}

export function dateKeyAtOffset(timeZone, dayOffset = 0, now = new Date()) {
  return formatDateInZone(new Date(now.getTime() + dayOffset * 86400000), timeZone);
}
