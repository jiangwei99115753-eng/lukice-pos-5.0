/** Shop POS job titles. 会计 unlocks company report / cross-account menu. */
export const SHOP_JOB_TITLES = ['会计', '销售', '员工'] as const;
export type ShopJobTitle = (typeof SHOP_JOB_TITLES)[number];

const PROTECTED_ROLES = new Set(['super_admin', 'pos_admin', 'admin']);

export function normalizeJobTitle(raw: string | undefined | null): ShopJobTitle {
  const s = String(raw || '').trim();
  if (!s) return '员工';
  if ((SHOP_JOB_TITLES as readonly string[]).includes(s)) return s as ShopJobTitle;
  const lower = s.toLowerCase();
  if (lower === 'accountant' || s.includes('会计')) return '会计';
  if (
    lower === 'sales' ||
    lower === 'sale' ||
    lower === 'cashier' ||
    s.includes('销售') ||
    s.includes('收银')
  ) {
    return '销售';
  }
  if (lower === 'staff' || lower === 'employee' || s.includes('员工')) return '员工';
  return '员工';
}

/** Do not demote shop owner / POS admin. Staff 会计 → role accountant. */
export function roleForJobTitle(currentRole: string | undefined | null, jobTitle: string): string {
  const role = String(currentRole || '').trim();
  const lower = role.toLowerCase();
  if (PROTECTED_ROLES.has(lower) || lower === 'superadmin' || lower === 'posadmin') return role || 'staff';
  return normalizeJobTitle(jobTitle) === '会计' ? 'accountant' : 'staff';
}
