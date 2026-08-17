/** Sheet 流水保留：当月数据留到下月 2 号（含）；3 号起可删上月。PG 永久保留。 */

export function sheetLedgerCutoffDateKey(now = new Date(), timeZone = 'Asia/Vientiane'): string {
  const stamp = now.toLocaleString('sv-SE', { timeZone });
  const y = Number(stamp.slice(0, 4));
  const m = Number(stamp.slice(5, 7));
  const d = Number(stamp.slice(8, 10));
  if (d <= 2) {
    if (m === 1) return `${y - 1}-12-01`;
    return `${y}-${String(m - 1).padStart(2, '0')}-01`;
  }
  return `${y}-${String(m).padStart(2, '0')}-01`;
}
