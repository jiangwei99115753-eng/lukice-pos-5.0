/** 换汇独立菜单 x，不拿来当普通大类字母。 */
const RESERVED = new Set(['x']);

export function nextGroupLetter(used: string[]): string {
  const taken = new Set(
    used.map((s) => String(s || '').trim().toLowerCase()).filter(Boolean),
  );
  for (let i = 0; i < 26; i += 1) {
    const letter = String.fromCharCode(97 + i);
    if (RESERVED.has(letter) || taken.has(letter)) continue;
    return letter;
  }
  throw new Error('no free group letter a–z (x reserved for FX)');
}

export function nextCategoryCode(groupCode: string, existing: string[]): string {
  const g = String(groupCode || '').trim().toLowerCase() || 'x';
  const escaped = g.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
  const re = new RegExp(`^${escaped}(\\d+)$`, 'i');
  let max = 0;
  for (const code of existing) {
    const m = String(code || '').trim().toLowerCase().match(re);
    if (m) max = Math.max(max, Number(m[1]) || 0);
  }
  return `${g}${max + 1}`;
}
