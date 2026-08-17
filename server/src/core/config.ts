import { existsSync } from 'node:fs';
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';
import {
  POS_LINE,
  assertLineIsolation,
  buildSheetSources,
  isLive40WaGateway,
  parsePosLine,
} from './legacyIsolation';

/** Minimal .env loader (no dependency). Only sets keys not already in process.env. */
function loadDotEnv(): void {
  const path = resolve(process.cwd(), '.env');
  if (!existsSync(path)) return;
  const text = readFileSync(path, 'utf8');
  for (const rawLine of text.split('\n')) {
    const line = rawLine.trim();
    if (!line || line.startsWith('#')) continue;
    const eq = line.indexOf('=');
    if (eq <= 0) continue;
    const key = line.slice(0, eq).trim();
    if (process.env[key] !== undefined) continue;
    let value = line.slice(eq + 1).trim();
    if (
      (value.startsWith('"') && value.endsWith('"')) ||
      (value.startsWith("'") && value.endsWith("'"))
    ) {
      value = value.slice(1, -1);
    }
    process.env[key] = value;
  }
}

loadDotEnv();

function str(key: string, fallback = ''): string {
  return process.env[key] ?? fallback;
}
function int(key: string, fallback: number): number {
  const v = process.env[key];
  if (v === undefined || v.trim() === '') return fallback;
  const n = Number(v);
  return Number.isFinite(n) ? n : fallback;
}
function bool(key: string, fallback = false): boolean {
  const v = (process.env[key] ?? '').trim().toLowerCase();
  if (v === '') return fallback;
  return v === '1' || v === 'true' || v === 'yes' || v === 'on';
}

const featureList = str('FEATURES')
  .split(',')
  .map((s) => s.trim())
  .filter(Boolean);

const waGatewayUrl = str('WA_GATEWAY_URL');
const waWanted = bool('WA_ENABLED', false);
const waShareLiveBridge = bool('WA_SHARE_LIVE_BRIDGE', false);
const waUsesLive40Bridge = isLive40WaGateway(waGatewayUrl);
/** 现网 4.0 桥默认不可发；必须显式 WA_SHARE_LIVE_BRIDGE=true 才允许。 */
const waEnabled = waWanted && !(waUsesLive40Bridge && !waShareLiveBridge);

export const config = {
  env: str('NODE_ENV', 'development'),
  port: int('PORT', 8090),
  /** 本进程身份 = 5.0。上传后只跑这一套 Server。 */
  posLine: POS_LINE,

  databaseUrl: str('DATABASE_URL'),

  sheets: {
    credentialsPath: str('GOOGLE_APPLICATION_CREDENTIALS'),
    spreadsheetId: str('SHEETS_SPREADSHEET_ID'),
    financeSpreadsheetId: str('SHEETS_FINANCE_SPREADSHEET_ID'),
    writeLine: parsePosLine(str('SHEETS_WRITE_LINE', '5.0')) || '5.0',
    allowLiveWrite: bool('SHEETS_ALLOW_LIVE_WRITE', false),
    sources: buildSheetSources({
      writeSpreadsheetId: str('SHEETS_SPREADSHEET_ID'),
      writeLine: str('SHEETS_WRITE_LINE', '5.0'),
      readSourcesRaw: str('SHEETS_READ_SOURCES'),
    }),
  },

  gas: {
    webAppUrl: str('GAS_WEB_APP_URL'),
    sharedSecret: str('GAS_SERVER_SHARED_SECRET'),
  },

  wa: {
    enabled: waEnabled,
    wanted: waWanted,
    shareLiveBridge: waShareLiveBridge,
    usesLive40Bridge: waUsesLive40Bridge,
    gatewayUrl: waGatewayUrl,
    bridgeToken: str('WA_BRIDGE_TOKEN'),
    superAdminPhone: str('WA_SUPER_ADMIN_PHONE'),
    /** Bridge → Server inbound QR approve. Empty = endpoint disabled. */
    inboundSecret: str('WA_INBOUND_SECRET') || str('WA_BRIDGE_TOKEN'),
  },

  admin: {
    jwtSecret: str('ADMIN_JWT_SECRET', 'dev-secret-change-me'),
    sessionTtlHours: int('ADMIN_SESSION_TTL_HOURS', 72),
    /** Server-native bootstrap super (POS admin console). Independent from Sheet. */
    bootstrapPhone: str('ADMIN_BOOTSTRAP_PHONE', '99115753'),
    bootstrapPassword: str('ADMIN_BOOTSTRAP_PASSWORD', 'admin23'),
  },

  /** Public origin for menu image URLs (merchant App / Sheet). e.g. http://136.85.91.142:8090 */
  publicBaseUrl: str('PUBLIC_BASE_URL'),
  uploadsDir: str('UPLOADS_DIR', resolve(process.cwd(), 'uploads')),

  /** Admin 升级包 Drive 地址（不读 GS）。商户 getAppUpdate 仍只打 GAS。 */
  updates: {
    folderName: str('UPDATE_DRIVE_FOLDER_NAME', 'LukicePOS-Releases-5.0'),
    folderId: str('UPDATE_DRIVE_FOLDER_ID'),
    folderUrl: str('UPDATE_DRIVE_FOLDER_URL'),
    /** 手机 64 位 APK */
    androidFileId: str('UPDATE_DRIVE_ANDROID_FILE_ID'),
    /** P9 / 32 位 APK */
    p9FileId: str('UPDATE_DRIVE_P9_FILE_ID'),
    linuxFileId: str('UPDATE_DRIVE_LINUX_FILE_ID'),
    winFileId: str('UPDATE_DRIVE_WIN_FILE_ID'),
  },

  sync: {
    intervalSeconds: int('SYNC_INTERVAL_SECONDS', 300),
    ingestIncludeTest: bool('INGEST_INCLUDE_TEST', true),
    /** Sheet 流水保留天数；更早且已 ingest 的行可删，不影响 PG。 */
    ledgerRetentionDays: int('LEDGER_SHEET_RETENTION_DAYS', 14),
  },

  features: {
    all: featureList,
    has(name: string): boolean {
      return featureList.includes(name);
    },
  },
} as const;

assertLineIsolation({
  spreadsheetId: config.sheets.spreadsheetId,
  financeSpreadsheetId: config.sheets.financeSpreadsheetId,
  gasWebAppUrl: config.gas.webAppUrl,
  updateFolderId: config.updates.folderId,
  updateFolderUrl: config.updates.folderUrl,
  allowLiveWrite: config.sheets.allowLiveWrite,
});

export type AppConfig = typeof config;
