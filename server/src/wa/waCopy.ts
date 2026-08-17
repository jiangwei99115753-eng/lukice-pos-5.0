import { config } from '../core/config';
import { getPool } from '../db/pool';

export type WaCopyLang = 'zh' | 'en' | 'lo';

/** Store any reported UI code; send only zh/en/lo (else English). */
export function resolveWaCopyLang(raw?: string | null): WaCopyLang {
  const c = String(raw || '')
    .trim()
    .toLowerCase()
    .replace(/_/g, '-');
  if (c === 'zh' || c.startsWith('zh') || c === 'cn') return 'zh';
  if (c === 'lo' || c === 'lao') return 'lo';
  return 'en';
}

export async function lookupUiLocale(opts: { userId?: string; phone?: string }): Promise<string> {
  const line = config.sheets.writeLine;
  const userId = String(opts.userId || '').trim();
  const phone = String(opts.phone || '').trim();
  if (!userId && !phone) return '';
  const row = await getPool().query<{ ui_locale: string | null; owner_user_id: string | null }>(
    `SELECT ui_locale, owner_user_id FROM users
     WHERE COALESCE(pos_line, '5.0') = $3
       AND (
         ($1 <> '' AND id = $1)
         OR ($2 <> '' AND phone = $2)
       )
     ORDER BY CASE WHEN COALESCE(owner_user_id, '') = '' THEN 0 ELSE 1 END
     LIMIT 1`,
    [userId, phone, line],
  );
  let locale = String(row.rows[0]?.ui_locale || '').trim();
  const ownerId = String(row.rows[0]?.owner_user_id || '').trim();
  if (!locale && ownerId) {
    const owner = await getPool().query<{ ui_locale: string | null }>(
      `SELECT ui_locale FROM users WHERE id = $1 LIMIT 1`,
      [ownerId],
    );
    locale = String(owner.rows[0]?.ui_locale || '').trim();
  }
  return locale;
}

export async function resolveRecipientWaLang(toPhone: string): Promise<WaCopyLang> {
  const phone = String(toPhone || '').trim();
  const fromUser = await lookupUiLocale({ phone });
  if (fromUser) return resolveWaCopyLang(fromUser);
  const shop = await getPool().query<{ ui_locale: string | null }>(
    `SELECT u.ui_locale
     FROM wa_targets w
     JOIN users u ON u.id = w.shop_key
     WHERE COALESCE(w.pos_line, '5.0') = $2
       AND (w.whatsapp_to = $1 OR w.shop_key = $1)
     LIMIT 1`,
    [phone, config.sheets.writeLine],
  );
  return resolveWaCopyLang(shop.rows[0]?.ui_locale);
}

export async function resolveShopWaLang(shopKey: string, toPhone?: string): Promise<WaCopyLang> {
  const fromShop = await lookupUiLocale({ userId: shopKey });
  if (fromShop) return resolveWaCopyLang(fromShop);
  if (toPhone) return resolveRecipientWaLang(toPhone);
  return 'en';
}

type NoticeKind =
  | 'merchant_create'
  | 'staff_create'
  | 'staff_replace'
  | 'menu_update'
  | 'unlock'
  | 'confirm'
  | 'recharge'
  | 'expiry'
  | string;

function pick(lang: WaCopyLang, zh: string, en: string, lo: string): string {
  if (lang === 'zh') return zh;
  if (lang === 'lo') return lo;
  return en;
}

function fill(template: string, vars: Record<string, string | number | undefined>): string {
  let out = template;
  for (const [k, v] of Object.entries(vars)) {
    out = out.replaceAll(`{${k}}`, v == null ? '' : String(v));
  }
  return out.replace(/\{[a-zA-Z0-9_]+\}/g, '');
}

/** Operational WA body for a shop, in zh / en / lo (else en). */
export function formatWaNotice(
  lang: WaCopyLang,
  kind: NoticeKind,
  vars: Record<string, string | number | undefined> = {},
): string {
  const t = (zh: string, en: string, lo: string) => fill(pick(lang, zh, en, lo), vars);
  switch (kind) {
    case 'merchant_create':
      return t(
        'Lukice POS：已开户 {name}，电话 {phone}，初始密码 {password}。',
        'Lukice POS: Account opened for {name}, phone {phone}, initial password {password}.',
        'Lukice POS: ເປີດບັນຊີ {name} ແລ້ວ, ເບີ {phone}, ລະຫັດເລີ່ມຕົ້ນ {password}.',
      );
    case 'staff_create':
      return t(
        'Lukice POS：已添加员工 {name}（{phone}），店主 {ownerPhone}，密码 {password}。',
        'Lukice POS: Staff {name} ({phone}) added, owner {ownerPhone}, password {password}.',
        'Lukice POS: ເພີ່ມພະນັກງານ {name} ({phone}) ແລ້ວ, ເຈົ້າຂອງຮ້ານ {ownerPhone}, ລະຫັດ {password}.',
      );
    case 'staff_replace':
      return t(
        'Lukice POS：员工账号已替换为 {newPhone}{namePart}。',
        'Lukice POS: Staff account replaced with {newPhone}{namePart}.',
        'Lukice POS: ປ່ຽນບັນຊີພະນັກງານເປັນ {newPhone}{namePart}.',
      );
    case 'menu_update':
      return t(
        'Lukice POS：账号 {phone} 菜单权限已更新为 {label}。',
        'Lukice POS: Menu access for {phone} updated to {label}.',
        'Lukice POS: ບັນຊີ {phone} ອະນຸຍາດເມນູອັບເດດເປັນ {label}.',
      );
    case 'unlock':
      return t(
        'Lukice POS：账号 {phone} 已解锁，请在商户 App 检查后再登录。',
        'Lukice POS: Account {phone} unlocked. Check unlock status in the merchant app, then sign in.',
        'Lukice POS: ບັນຊີ {phone} ປົດລັອກແລ້ວ. ກວດໃນແອັບກ່ອນເຂົ້າສູ່ລະບົບ.',
      );
    case 'recharge':
      return t(
        'Lukice POS：管理员已充值 {count} 台。账号 {phone}。',
        'Lukice POS: Admin recharged {count} device(s). Account {phone}.',
        'Lukice POS: ຜູ້ບໍລິຫານເຕີມເງິນ {count} ເຄື່ອງ. ບັນຊີ {phone}.',
      );
    case 'expiry':
      return t(
        'Lukice POS：{name}（{phone}）订阅将于 {expiresAt} 到期，剩余 {daysLeft} 天。请及时充值。',
        'Lukice POS: {name} ({phone}) subscription expires on {expiresAt}, {daysLeft} day(s) left. Please recharge.',
        'Lukice POS: {name} ({phone}) ຈະໝົດອາຍຸວັນທີ {expiresAt}, ເຫຼືອ {daysLeft} ມື້. ກະລຸນາເຕີມເງິນ.',
      );
    case 'confirm':
    default:
      return t(
        'Lukice POS：管理员已处理「{detail}」。账号 {phone}。',
        'Lukice POS: Admin completed “{detail}”. Account {phone}.',
        'Lukice POS: ຜູ້ບໍລິຫານດຳເນີນ “{detail}” ແລ້ວ. ບັນຊີ {phone}.',
      );
  }
}

export type ReportCopy = {
  daily: string;
  monthly: string;
  company: string;
  machine: (n: string) => string;
  machineNo: (n: number) => string;
  staff: string;
  sales: string;
  expense: string;
  income: string;
  net: string;
  refund: string;
  salesNet: string;
  order: string;
  orders: string;
  fx: string;
  payments: string;
  salesCats: string;
  expenseCats: string;
  incomeCats: string;
  expensesTitle: string;
  incomeTitle: string;
  byDay: string;
  inn: string;
  out: string;
};

export function reportCopy(lang: WaCopyLang): ReportCopy {
  if (lang === 'zh') {
    return {
      daily: '日报',
      monthly: '月报',
      company: ' · 全店',
      machine: (n) => ` · ${n}号机`,
      machineNo: (n) => `${n}号机`,
      staff: '员工',
      sales: '销售',
      expense: '支出',
      income: '收入',
      net: '净额',
      refund: '退款',
      salesNet: '销售净额',
      order: '单',
      orders: '单',
      fx: '换汇',
      payments: '支付',
      salesCats: '销售分类',
      expenseCats: '支出分类',
      incomeCats: '收入分类',
      expensesTitle: '支出',
      incomeTitle: '收入',
      byDay: '按日（销售 · 记账 = 净额 · 单数）',
      inn: '入',
      out: '出',
    };
  }
  if (lang === 'lo') {
    return {
      daily: 'ລາຍງານວັນ',
      monthly: 'ລາຍງານເດືອນ',
      company: ' · ທັງຮ້ານ',
      machine: (n) => ` · ເຄື່ອງ ${n}`,
      machineNo: (n) => `ເຄື່ອງ ${n}`,
      staff: 'ພະນັກງານ',
      sales: 'ຍອດຂາຍ',
      expense: 'ລາຍຈ່າຍ',
      income: 'ລາຍຮັບ',
      net: 'ສຸດທິ',
      refund: 'ຄືນເງິນ',
      salesNet: 'ຍອດຂາຍສຸດທິ',
      order: 'ບິນ',
      orders: 'ບິນ',
      fx: 'ແລກປ່ຽນ',
      payments: 'ການຊຳລະ',
      salesCats: 'ໝວດຂາຍ',
      expenseCats: 'ໝວດຈ່າຍ',
      incomeCats: 'ໝວດຮັບ',
      expensesTitle: 'ລາຍຈ່າຍ',
      incomeTitle: 'ລາຍຮັບ',
      byDay: 'ຕາມວັນ (ຂາຍ · ບັນຊີ = ສຸດທິ · ບິນ)',
      inn: 'ເຂົ້າ',
      out: 'ອອກ',
    };
  }
  return {
    daily: 'Daily',
    monthly: 'Monthly',
    company: ' · whole shop',
    machine: (n) => ` · machine ${n}`,
    machineNo: (n) => `M${n}`,
    staff: 'Staff',
    sales: 'Sales',
    expense: 'Expense',
    income: 'Income',
    net: 'Net',
    refund: 'Refund',
    salesNet: 'Sales net',
    order: 'order',
    orders: 'orders',
    fx: 'FX exchanges',
    payments: 'Payments',
    salesCats: 'Sales categories',
    expenseCats: 'Expense categories',
    incomeCats: 'Income categories',
    expensesTitle: 'Expenses',
    incomeTitle: 'Income',
    byDay: 'By day (sales · cashbook = net · orders)',
    inn: 'in',
    out: 'out',
  };
}
