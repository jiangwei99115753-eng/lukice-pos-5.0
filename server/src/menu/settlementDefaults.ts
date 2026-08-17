/** Settlement defaults for menu categories / item cost suggestions. */

export const MENU_NO_SETTLEMENT_GROUP_CODES = new Set(['a', 'b', 'g', 'j', 'k', 'l']);

export function normalizeRequiresSettlement(value: unknown): 'TRUE' | 'FALSE' | null {
  const s = String(value ?? '')
    .trim()
    .toLowerCase();
  if (!s) return null;
  if (['true', 't', '1', 'yes', 'y', '是', '需要', '要'].includes(s)) return 'TRUE';
  if (['false', 'f', '0', 'no', 'n', '否', '不需要', '不要'].includes(s)) return 'FALSE';
  return null;
}

export function defaultRequiresByGroupCode(groupCode: string): 'TRUE' | 'FALSE' {
  const g = String(groupCode || '')
    .trim()
    .toLowerCase();
  if (!g) return 'FALSE';
  return MENU_NO_SETTLEMENT_GROUP_CODES.has(g) ? 'FALSE' : 'TRUE';
}

/** Multiple suppliers: keep as text; normalize common separators to " / ". */
export function normalizeSupplierNames(value: unknown): string {
  const raw = String(value ?? '').trim();
  if (!raw) return '';
  return raw
    .split(/[/|;,，、]+/)
    .map((p) => p.trim())
    .filter(Boolean)
    .join(' / ');
}
