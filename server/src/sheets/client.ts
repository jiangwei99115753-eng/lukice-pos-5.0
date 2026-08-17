import { google, type sheets_v4 } from 'googleapis';
import { config } from '../core/config';
import { HttpError } from '../core/httpError';
import { assertReadableSpreadsheetId } from '../core/legacyIsolation';

let cached: sheets_v4.Sheets | null = null;

async function getSheets(): Promise<sheets_v4.Sheets> {
  if (cached) return cached;
  if (!config.sheets.credentialsPath) {
    throw new HttpError(500, 'config_error', 'GOOGLE_APPLICATION_CREDENTIALS not set');
  }
  const auth = new google.auth.GoogleAuth({
    keyFile: config.sheets.credentialsPath,
    scopes: ['https://www.googleapis.com/auth/spreadsheets.readonly'],
  });
  const client = await auth.getClient();
  cached = google.sheets({ version: 'v4', auth: client as never });
  return cached;
}

export interface SheetTable {
  headers: string[];
  rows: Record<string, string>[];
}

/** Cheap connectivity probe: metadata only, no full tab download. */
export async function pingSpreadsheet(
  spreadsheetId = config.sheets.spreadsheetId,
): Promise<number> {
  if (!spreadsheetId) {
    throw new HttpError(500, 'config_error', 'SHEETS_SPREADSHEET_ID not set');
  }
  assertReadableSpreadsheetId(spreadsheetId);
  const sheets = await getSheets();
  const started = Date.now();
  await sheets.spreadsheets.get({ spreadsheetId, fields: 'spreadsheetId' });
  return Date.now() - started;
}

/** Read a full sheet tab as objects keyed by header row. */
export async function readSheet(
  tab: string,
  spreadsheetId = config.sheets.spreadsheetId,
): Promise<SheetTable> {
  if (!spreadsheetId) {
    throw new HttpError(500, 'config_error', 'SHEETS_SPREADSHEET_ID not set');
  }
  assertReadableSpreadsheetId(spreadsheetId);
  const sheets = await getSheets();
  const safeTab = `'${String(tab).replace(/'/g, "''")}'`;
  const res = await sheets.spreadsheets.values.get({
    spreadsheetId,
    range: safeTab,
    valueRenderOption: 'UNFORMATTED_VALUE',
    dateTimeRenderOption: 'FORMATTED_STRING',
  });
  const values = (res.data.values ?? []) as unknown[][];
  if (values.length === 0) return { headers: [], rows: [] };
  const headers = (values[0] ?? []).map((h) => String(h ?? '').trim());
  const rows: Record<string, string>[] = [];
  for (let i = 1; i < values.length; i += 1) {
    const raw = values[i] ?? [];
    const obj: Record<string, string> = {};
    let hasAny = false;
    headers.forEach((h, idx) => {
      const cell = raw[idx];
      const v = cell === undefined || cell === null ? '' : String(cell);
      obj[h] = v;
      if (v !== '') hasAny = true;
    });
    if (hasAny) rows.push(obj);
  }
  return { headers, rows };
}
