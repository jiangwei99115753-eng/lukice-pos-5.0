import { HttpError } from '../core/httpError';

/**
 * Apps Script `new Date('YYYY-MM-DD')` is often Invalid Date.
 * Send a real ISO instant (Laos end of that calendar day).
 */
export function parseExpiresAtForGas(raw: string | undefined | null): string | undefined {
  const s = String(raw || '').trim();
  if (!s) return undefined;
  const ymd = /^(\d{4})-(\d{2})-(\d{2})$/.exec(s);
  if (ymd) {
    const d = new Date(`${ymd[1]}-${ymd[2]}-${ymd[3]}T23:59:59+07:00`);
    if (Number.isNaN(d.getTime())) throw HttpError.badRequest('到期日无效');
    return d.toISOString();
  }
  const d = new Date(s);
  if (Number.isNaN(d.getTime())) {
    throw HttpError.badRequest('到期日格式无效，请用 YYYY-MM-DD');
  }
  return d.toISOString();
}
