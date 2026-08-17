import { digitsOnly } from '../ops/resolveMerchantPhone';

export type MerchantTypeProfile = {
  posMode: 'retail' | 'restaurant';
  prefixes: string;
};

export type ParsedWaCreateMerchant = {
  displayName: string;
  phone: string;
  typeLabel: string;
  profile: MerchantTypeProfile;
  useTraditional: boolean;
};

/** 开户 / 開戶 keyword (简体、繁体、混写). */
export function normalizeOpenAccountKeyword(raw: string): string | null {
  const s = String(raw || '').trim().replace(/\s+/g, '');
  if (!s) return null;
  const compact = s.replace(/戶/g, '户').replace(/開/g, '开');
  if (compact === '开户') return '开户';
  return null;
}

const TYPE_ALIASES: Record<string, MerchantTypeProfile> = {
  零售: { posMode: 'retail', prefixes: '' },
  零售店: { posMode: 'retail', prefixes: '' },
  零售業: { posMode: 'retail', prefixes: '' },
  餐饮: { posMode: 'restaurant', prefixes: 'l+j' },
  餐飲: { posMode: 'restaurant', prefixes: 'l+j' },
  餐厅: { posMode: 'restaurant', prefixes: 'l+j' },
  餐廳: { posMode: 'restaurant', prefixes: 'l+j' },
  泰餐: { posMode: 'restaurant', prefixes: 'l+j' },
  泰菜: { posMode: 'restaurant', prefixes: 'l+j' },
  按摩: { posMode: 'retail', prefixes: 'p' },
  spa: { posMode: 'retail', prefixes: 'p' },
  旅游: { posMode: 'retail', prefixes: 'c' },
  旅遊: { posMode: 'retail', prefixes: 'c' },
  票务: { posMode: 'retail', prefixes: 'c' },
  票務: { posMode: 'retail', prefixes: 'c' },
  旅游票务: { posMode: 'retail', prefixes: 'c' },
  旅遊票務: { posMode: 'retail', prefixes: 'c' },
  全部: { posMode: 'retail', prefixes: 'ALL' },
  全菜单: { posMode: 'retail', prefixes: 'ALL' },
  全菜單: { posMode: 'retail', prefixes: 'ALL' },
  all: { posMode: 'retail', prefixes: 'ALL' },
  retail: { posMode: 'retail', prefixes: '' },
  restaurant: { posMode: 'restaurant', prefixes: 'l+j' },
  massage: { posMode: 'retail', prefixes: 'p' },
  tourism: { posMode: 'retail', prefixes: 'c' },
};

function normalizeTypeKey(raw: string): string {
  return String(raw || '')
    .trim()
    .replace(/\s+/g, '')
    .replace(/餐飲/g, '餐饮')
    .replace(/餐廳/g, '餐厅')
    .replace(/旅遊/g, '旅游')
    .replace(/票務/g, '票务')
    .replace(/全菜單/g, '全菜单')
    .toLowerCase();
}

export function resolveMerchantType(raw: string): MerchantTypeProfile | null {
  const key = normalizeTypeKey(raw);
  if (!key) return null;
  if (TYPE_ALIASES[key]) return TYPE_ALIASES[key];
  // 直接填菜单前缀：l+j、p、c、ALL …
  if (/^[a-z0-9+*]+$/i.test(key) && key.length <= 32) {
    const posMode = key.includes('l') || key.includes('j') ? 'restaurant' : 'retail';
    return { posMode, prefixes: raw.trim() };
  }
  return null;
}

/** 初始密码 = 手机号数字尾 6 位（不足 6 位则整段数字，仍须 ≥6 才合法）. */
export function passwordFromPhoneTail(phone: string): string | null {
  const d = digitsOnly(phone);
  if (d.length < 6) return null;
  return d.slice(-6);
}

function looksTraditional(raw: string): boolean {
  return /[開戶類碼單飲旅務廳]/.test(String(raw || ''));
}

/**
 * 格式：`开户&商户名称&电话&商户类型`（& 分隔，繁简关键字均可）
 * 例：`開戶&Luckie Tour&2094184265&旅遊`
 */
export function parseWaCreateMerchantText(raw: string): ParsedWaCreateMerchant | null {
  const line = String(raw || '')
    .trim()
    .split(/\r?\n/)[0]
    .trim();
  if (!line.includes('&')) return null;
  const parts = line.split('&').map((p) => p.trim());
  if (parts.length !== 4) return null;
  if (normalizeOpenAccountKeyword(parts[0]) !== '开户') return null;

  const displayName = parts[1];
  const phone = digitsOnly(parts[2]) || parts[2].trim();
  const typeLabel = parts[3];
  if (!displayName || !phone || phone.length < 8 || !typeLabel) return null;

  const profile = resolveMerchantType(typeLabel);
  if (!profile) return null;
  if (!passwordFromPhoneTail(phone)) return null;

  return {
    displayName,
    phone,
    typeLabel,
    profile,
    useTraditional: looksTraditional(parts[0]),
  };
}

export function scanWaCreateMerchant(input: {
  text?: string;
  caption?: string;
}): ParsedWaCreateMerchant | null {
  for (const raw of [input.text, input.caption]) {
    const parsed = parseWaCreateMerchantText(String(raw || ''));
    if (parsed) return parsed;
  }
  return null;
}

export function formatCreateSuccessReply(useTraditional: boolean): string {
  return useTraditional ? '開戶成功' : '开户成功';
}

export function formatCreateFailureReply(useTraditional: boolean, reason: string): string {
  const prefix = useTraditional ? '開戶失敗' : '开户失败';
  return `${prefix}：${reason}`;
}
