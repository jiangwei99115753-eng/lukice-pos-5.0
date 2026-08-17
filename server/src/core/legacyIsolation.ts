/** 一套 5.0 Server：可只读 ingest 2.0/4.0，写桥/purge 默认只打 5.0。 */

export type PosLine = '2.0' | '4.0' | '5.0';

export const POS_LINE: PosLine = '5.0';

export const LINE_50_SHEET_ID = '1RG6kucN03ackBblT-rlyz3FF2S6AmoGh3VRYWFYXCGc';

export const LEGACY_IDS = {
  sheet40: '1WCWwDtUL2ml2wHSadTnTZocWWR3mJirs90eF5MgJCc0',
  sheet20: '1TZz4sPpfahE2Y84aw8OsTKWM4_YWS1u3EDLpTnf0KmY',
  updateFolder40: '1gWAQrQ3K_WQZQ0s_2Yh0KB9DwILk5jrU',
  gas40: 'AKfycbw5h55UMep7iccOVU3171uAnvG4sLsZsVV6m4v81X4JwCmljFAYGOJSuQP5aNRB0UJCYA',
  gas20Prefix: 'AKfycbxgrs97',
  waBridge40Host: '34.143.144.52',
} as const;

export const KNOWN_SHEET_BY_LINE: Record<PosLine, string> = {
  '5.0': LINE_50_SHEET_ID,
  '4.0': LEGACY_IDS.sheet40,
  '2.0': LEGACY_IDS.sheet20,
};

export const DEFAULT_50_DB_NAME = 'lukice_pos_50';
export const SHARED_40_DB_NAME = 'lukice_pos';

export interface SheetSource {
  line: PosLine;
  spreadsheetId: string;
  writable: boolean;
}

export function normalizeResourceId(raw: string): string {
  const s = String(raw || '').trim();
  if (!s) return '';
  const folder = s.match(/\/folders\/([a-zA-Z0-9_-]+)/);
  if (folder?.[1]) return folder[1];
  const sheetOrFile = s.match(/\/(?:spreadsheets|file)\/d\/([a-zA-Z0-9_-]+)/);
  if (sheetOrFile?.[1]) return sheetOrFile[1];
  const macros = s.match(/\/macros\/s\/([a-zA-Z0-9_-]+)/);
  if (macros?.[1]) return macros[1];
  const qid = s.match(/[?&]id=([a-zA-Z0-9_-]+)/);
  if (qid?.[1]) return qid[1];
  if (/^[a-zA-Z0-9_-]+$/.test(s)) return s;
  return s;
}

export function parsePosLine(raw: string): PosLine | null {
  const s = String(raw || '').trim();
  if (s === '2.0' || s === '2' || s === '20') return '2.0';
  if (s === '4.0' || s === '4' || s === '40') return '4.0';
  if (s === '5.0' || s === '5' || s === '50') return '5.0';
  return null;
}

export function isLiveProductionSpreadsheet(id: string): boolean {
  const n = normalizeResourceId(id);
  return n === LEGACY_IDS.sheet40 || n === LEGACY_IDS.sheet20;
}

/** @deprecated 现网表只禁止当写目标，只读 ingest 允许。 */
export function isForbiddenSpreadsheetId(id: string): boolean {
  return isLiveProductionSpreadsheet(id);
}

export function isForbiddenGasUrl(url: string): boolean {
  const s = String(url || '').trim();
  if (!s) return false;
  if (s.includes(LEGACY_IDS.gas40) || s.includes(LEGACY_IDS.gas20Prefix)) return true;
  const n = normalizeResourceId(s);
  return n === LEGACY_IDS.gas40 || n.startsWith(LEGACY_IDS.gas20Prefix);
}

export function isForbiddenUpdateFolder(idOrUrl: string): boolean {
  return normalizeResourceId(idOrUrl) === LEGACY_IDS.updateFolder40;
}

export function isLive40WaGateway(url: string): boolean {
  const s = String(url || '').trim();
  if (!s) return false;
  try {
    const u = new URL(s.includes('://') ? s : `http://${s}`);
    return u.hostname === LEGACY_IDS.waBridge40Host;
  } catch {
    return s.includes(LEGACY_IDS.waBridge40Host);
  }
}

export function databaseNameFromUrl(url: string): string {
  const s = String(url || '').trim();
  if (!s) return '';
  try {
    const u = new URL(s);
    return decodeURIComponent(u.pathname.replace(/^\//, '').split('/')[0] || '');
  } catch {
    const m = s.match(/\/([^/?#]+)(?:[?#]|$)/);
    return m?.[1] ? decodeURIComponent(m[1]) : '';
  }
}

/** 非写线行加 `2.0:` / `4.0:` 前缀，避免与 5.0 PK 撞车。写线保持原 id（purge/写桥仍对得上 Sheet）。 */
export function lineScopedId(line: string, id: string, writeLine: string): string {
  const raw = String(id || '').trim();
  if (!raw) return '';
  if (line === writeLine) return raw;
  const prefix = `${line}:`;
  return raw.startsWith(prefix) ? raw : `${prefix}${raw}`;
}

export function parseSheetReadSources(raw: string): Array<{ line: PosLine; spreadsheetId: string }> {
  const out: Array<{ line: PosLine; spreadsheetId: string }> = [];
  for (const part of String(raw || '').split(/[,;\n]+/)) {
    const token = part.trim();
    if (!token) continue;
    const colon = token.indexOf(':');
    if (colon > 0 && parsePosLine(token.slice(0, colon))) {
      const line = parsePosLine(token.slice(0, colon))!;
      const id = normalizeResourceId(token.slice(colon + 1)) || KNOWN_SHEET_BY_LINE[line];
      if (id) out.push({ line, spreadsheetId: id });
      continue;
    }
    const asLine = parsePosLine(token);
    if (asLine) {
      out.push({ line: asLine, spreadsheetId: KNOWN_SHEET_BY_LINE[asLine] });
      continue;
    }
    const id = normalizeResourceId(token);
    if (!id) continue;
    if (id === LEGACY_IDS.sheet40) out.push({ line: '4.0', spreadsheetId: id });
    else if (id === LEGACY_IDS.sheet20) out.push({ line: '2.0', spreadsheetId: id });
    else out.push({ line: '5.0', spreadsheetId: id });
  }
  return out;
}

export function buildSheetSources(input: {
  writeSpreadsheetId: string;
  writeLine?: string;
  readSourcesRaw?: string;
}): SheetSource[] {
  const writeLine = parsePosLine(input.writeLine || '') || '5.0';
  const writeId = normalizeResourceId(input.writeSpreadsheetId);
  const sources: SheetSource[] = [];
  const seen = new Set<string>();
  if (writeId) {
    sources.push({ line: writeLine, spreadsheetId: writeId, writable: true });
    seen.add(writeId);
  }
  for (const r of parseSheetReadSources(input.readSourcesRaw || '')) {
    if (!r.spreadsheetId || seen.has(r.spreadsheetId)) continue;
    seen.add(r.spreadsheetId);
    sources.push({ line: r.line, spreadsheetId: r.spreadsheetId, writable: false });
  }
  return sources;
}

export function assertWriteSpreadsheet(id: string, allowLiveWrite: boolean, label = 'SHEETS_SPREADSHEET_ID'): void {
  const n = normalizeResourceId(id);
  if (!n) return;
  if (isLiveProductionSpreadsheet(n) && !allowLiveWrite) {
    throw new Error(
      `${label} 是 2.0/4.0 现网表 ${n}。5.0 写桥/purge 默认禁止。只读请用 SHEETS_READ_SOURCES；切流后写现网须 SHEETS_ALLOW_LIVE_WRITE=true。`,
    );
  }
}

/** 只读 ingest 可以读任何表，包括 2.0/4.0 现网。 */
export function assertReadableSpreadsheetId(id: string): void {
  if (!normalizeResourceId(id)) {
    throw new Error('spreadsheet id required');
  }
}

/** @deprecated 写目标请用 assertWriteSpreadsheet；读请用 assertReadableSpreadsheetId。 */
export function assertAllowedSpreadsheetId(id: string, label = 'SHEETS_SPREADSHEET_ID'): void {
  assertWriteSpreadsheet(id, false, label);
}

export function assertAllowedGasWebAppUrl(url: string): void {
  if (!String(url || '').trim()) return;
  if (isForbiddenGasUrl(url)) {
    throw new Error('GAS_WEB_APP_URL 指向 2.0/4.0 Web App。5.0 Server 必须用自己的 standalone 写桥。');
  }
}

export function assertAllowedUpdateFolder(id: string, url = ''): void {
  if (isForbiddenUpdateFolder(id) || isForbiddenUpdateFolder(url)) {
    throw new Error(
      `UPDATE_DRIVE_FOLDER_* 是 4.0 现网升级夹 ${LEGACY_IDS.updateFolder40}。请改用 LukicePOS-Releases-5.0。`,
    );
  }
}

export function assertLineIsolation(input: {
  spreadsheetId: string;
  financeSpreadsheetId?: string;
  gasWebAppUrl: string;
  updateFolderId: string;
  updateFolderUrl?: string;
  allowLiveWrite?: boolean;
}): void {
  assertWriteSpreadsheet(input.spreadsheetId, input.allowLiveWrite === true);
  assertAllowedGasWebAppUrl(input.gasWebAppUrl);
  assertAllowedUpdateFolder(input.updateFolderId, input.updateFolderUrl || '');
}
