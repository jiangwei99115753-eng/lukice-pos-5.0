/** categoryCode a1 + seq 1 → a1000001；j1 → j1000001。 */
export function nextMenuCode(categoryCode: string, existingCodes: string[]): string {
  const prefix = String(categoryCode || 'x').trim().toLowerCase() || 'x';
  const escaped = prefix.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
  const re = new RegExp(`^${escaped}(\\d+)$`, 'i');
  let max = 0;
  for (const code of existingCodes) {
    const m = String(code || '').trim().toLowerCase().match(re);
    if (m) max = Math.max(max, Number(m[1]) || 0);
  }
  return `${prefix}${String(max + 1).padStart(6, '0')}`;
}
