export type MenuBulkLine = {
  name: string;
  price?: number;
  code?: string;
  note?: string;
  group?: string;
  category?: string;
  groupCode?: string;
  categoryCode?: string;
};

const HEADER_ALIASES: Record<string, keyof MenuBulkLine> = {
  name: 'name',
  名称: 'name',
  品名: 'name',
  商品: 'name',
  price: 'price',
  价格: 'price',
  售价: 'price',
  code: 'code',
  编号: 'code',
  note: 'note',
  备注: 'note',
  group: 'group',
  大类: 'group',
  category: 'category',
  分类: 'category',
  groupcode: 'groupCode',
  categorycode: 'categoryCode',
};

function splitDelimited(line: string, delim: string): string[] {
  if (delim !== ',') return line.split(delim).map((s) => s.trim());
  const out: string[] = [];
  let cur = '';
  let inQuotes = false;
  for (let i = 0; i < line.length; i += 1) {
    const ch = line[i]!;
    if (ch === '"') {
      inQuotes = !inQuotes;
      continue;
    }
    if (ch === ',' && !inQuotes) {
      out.push(cur.trim());
      cur = '';
      continue;
    }
    cur += ch;
  }
  out.push(cur.trim());
  return out;
}

function detectDelim(line: string): string | null {
  if (line.includes('\t')) return '\t';
  if (line.includes(';') && line.split(';').length >= 2) return ';';
  if (line.includes(',') && line.split(',').length >= 2) return ',';
  return null;
}

function parsePrice(raw: string | undefined): number | undefined {
  if (raw == null) return undefined;
  const s = String(raw).trim().replace(/,/g, '');
  if (!s) return undefined;
  const n = Number(s);
  return Number.isFinite(n) ? n : undefined;
}

function looksLikeHeader(cells: string[]): boolean {
  return cells.some((c) => HEADER_ALIASES[c.trim().toLowerCase()] || HEADER_ALIASES[c.trim()]);
}

function mapHeader(cell: string): keyof MenuBulkLine | null {
  const key = cell.trim().toLowerCase();
  return HEADER_ALIASES[key] || HEADER_ALIASES[cell.trim()] || null;
}

function parseHeaderRow(header: string[], data: string[][]): MenuBulkLine[] {
  const idx = header.map((h) => mapHeader(h));
  const lines: MenuBulkLine[] = [];
  for (const cells of data) {
    const row: MenuBulkLine = { name: '' };
    idx.forEach((field, i) => {
      if (!field) return;
      const v = (cells[i] || '').trim();
      if (!v) return;
      if (field === 'price') row.price = parsePrice(v);
      else if (field === 'name') row.name = v;
      else if (field === 'code') row.code = v;
      else if (field === 'note') row.note = v;
      else if (field === 'group') row.group = v;
      else if (field === 'category') row.category = v;
      else if (field === 'groupCode') row.groupCode = v;
      else if (field === 'categoryCode') row.categoryCode = v;
    });
    if (row.name) lines.push(row);
  }
  return lines;
}

/** 无表头：最后一段像数字 → 价格，其余为名称。 */
function parseLooseLine(line: string): MenuBulkLine | null {
  const delim = detectDelim(line);
  if (delim) {
    const cells = splitDelimited(line, delim).filter((c) => c.length > 0);
    if (cells.length === 0) return null;
    if (cells.length === 1) return { name: cells[0]! };
    const last = cells[cells.length - 1]!;
    const price = parsePrice(last);
    if (price != null && /^-?[\d.,]+$/.test(last.trim())) {
      return { name: cells.slice(0, -1).join(delim === '\t' ? ' ' : ' ').trim(), price };
    }
    return { name: cells[0]!, price: parsePrice(cells[1]), code: cells[2] || undefined };
  }
  const parts = line.trim().split(/\s+/);
  if (!parts.length) return null;
  if (parts.length === 1) return { name: parts[0]! };
  const last = parts[parts.length - 1]!;
  const price = parsePrice(last);
  if (price != null && /^-?[\d.,]+$/.test(last)) {
    return { name: parts.slice(0, -1).join(' '), price };
  }
  return { name: line.trim() };
}

/** 粘贴文本 / CSV / TSV：每行「名称 价格」或带表头。 */
export function parseMenuBulkText(raw: string): MenuBulkLine[] {
  const text = String(raw || '').replace(/^\uFEFF/, '');
  const lines = text
    .split(/\r?\n/)
    .map((l) => l.trim())
    .filter((l) => l && !l.startsWith('#'));
  if (!lines.length) return [];

  const firstDelim = detectDelim(lines[0]!);
  if (firstDelim) {
    const rows = lines.map((l) => splitDelimited(l, firstDelim));
    if (looksLikeHeader(rows[0]!)) {
      return parseHeaderRow(rows[0]!, rows.slice(1));
    }
  }

  const out: MenuBulkLine[] = [];
  for (const line of lines) {
    const parsed = parseLooseLine(line);
    if (parsed?.name) out.push(parsed);
  }
  return out;
}
