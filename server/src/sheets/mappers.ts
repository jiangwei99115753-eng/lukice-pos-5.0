/** Helpers to coerce raw sheet string cells into typed DB values. */

export function toText(v: unknown): string | null {
  if (v === undefined || v === null) return null;
  const s = String(v).trim();
  return s === '' ? null : s;
}

export function toNumber(v: unknown): number | null {
  const s = toText(v);
  if (s === null) return null;
  const n = Number(s.replace(/,/g, ''));
  return Number.isFinite(n) ? n : null;
}

export function toInt(v: unknown, fallback = 0): number {
  const n = toNumber(v);
  return n === null ? fallback : Math.trunc(n);
}

export function toBool(v: unknown): boolean {
  const s = (toText(v) ?? '').toLowerCase();
  return s === 'true' || s === '1' || s === 'yes' || s === 'y' || s === 'on';
}

/** Sheet timestamps may be ISO or 'yyyy-MM-dd HH:mm:ss'. Return ISO or null. */
export function toTimestamp(v: unknown): string | null {
  const s = toText(v);
  if (s === null) return null;
  const d = new Date(s.includes('T') ? s : s.replace(' ', 'T'));
  return Number.isNaN(d.getTime()) ? null : d.toISOString();
}

export function toDate(v: unknown): string | null {
  const iso = toTimestamp(v);
  return iso ? iso.slice(0, 10) : null;
}

export function toJson(v: unknown): unknown {
  const s = toText(v);
  if (s === null) return null;
  try {
    return JSON.parse(s);
  } catch {
    return null;
  }
}

/** Detect a test-flagged row: explicit isTest column, or super-admin actor. */
export function deriveIsTest(row: Record<string, string>): boolean {
  if ('isTest' in row) return toBool(row.isTest);
  const createdBy = (toText(row.createdBy) ?? '').toLowerCase();
  const userId = (toText(row.userId) ?? '').toLowerCase();
  return createdBy.includes('super-admin') || userId.includes('super-admin');
}
