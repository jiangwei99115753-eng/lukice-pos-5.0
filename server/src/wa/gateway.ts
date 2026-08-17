import { config } from '../core/config';
import { logger } from '../core/logger';
import { isWaSendEnabled } from './sendGate';

export interface WaSendResult {
  ok: boolean;
  error?: string;
}

export interface WaBridgeHealth {
  ok: boolean;
  waReady: boolean;
  hasQr: boolean;
  lastError: string | null;
  reportScheduler?: boolean;
  reportTimeZone?: string;
  reportSpreadsheetConfigured?: boolean;
  reportRunInProgress?: boolean;
  raw?: Record<string, unknown>;
}

export interface WaQrPayload {
  alreadyLinked: boolean;
  mime?: string;
  dataUrl?: string;
}

function gatewayBase(): string {
  return String(config.wa.gatewayUrl || '').replace(/\/$/, '');
}

function bridgeHeaders(json = false): Record<string, string> {
  const token = config.wa.bridgeToken || '';
  return {
    ...(json ? { 'Content-Type': 'application/json' } : {}),
    ...(token
      ? {
          'X-Bridge-Token': token,
          Authorization: `Bearer ${token}`,
        }
      : {}),
  };
}

export function parseWaQrResponse(contentType: string, body: Buffer): WaQrPayload {
  const ct = (contentType || '').toLowerCase();
  if (ct.includes('image/')) {
    const mime = ct.split(';')[0]!.trim() || 'image/png';
    return { alreadyLinked: false, mime, dataUrl: `data:${mime};base64,${body.toString('base64')}` };
  }
  const html = body.toString('utf8');
  if (/already linked/i.test(html) || /session is ready/i.test(html)) {
    return { alreadyLinked: true };
  }
  const img = html.match(/src=["'](data:image\/[^"']+)["']/i);
  if (img?.[1]) {
    const dataUrl = img[1];
    const mime = dataUrl.slice(5, dataUrl.indexOf(';')) || 'image/png';
    return { alreadyLinked: false, mime, dataUrl };
  }
  return { alreadyLinked: false };
}

function asBool(v: unknown): boolean {
  return v === true || v === 'true' || v === 1 || v === '1';
}

export function parseWaHealthJson(json: unknown): WaBridgeHealth {
  const obj = json && typeof json === 'object' ? (json as Record<string, unknown>) : {};
  return {
    ok: obj.ok !== false,
    waReady: asBool(obj.waReady),
    hasQr: asBool(obj.hasQr),
    lastError: obj.lastError == null ? null : String(obj.lastError),
    reportScheduler: obj.reportScheduler === undefined ? undefined : asBool(obj.reportScheduler),
    reportTimeZone: obj.reportTimeZone == null ? undefined : String(obj.reportTimeZone),
    reportSpreadsheetConfigured:
      obj.reportSpreadsheetConfigured === undefined ? undefined : asBool(obj.reportSpreadsheetConfigured),
    reportRunInProgress: obj.reportRunInProgress === undefined ? undefined : asBool(obj.reportRunInProgress),
    raw: obj,
  };
}

async function fetchBridge(path: string, init?: RequestInit): Promise<Response> {
  const base = gatewayBase();
  if (!base) {
    throw new Error('WA_GATEWAY_URL not set');
  }
  const token = config.wa.bridgeToken || '';
  const url = new URL(base + path);
  if (token && !url.searchParams.has('token')) {
    url.searchParams.set('token', token);
  }
  const controller = new AbortController();
  const timeout = setTimeout(() => controller.abort(), 20_000);
  try {
    return await fetch(url, { ...init, signal: controller.signal });
  } finally {
    clearTimeout(timeout);
  }
}

/** Probe CE `/health` (fallback `/status`). Token stays on the server. */
export async function getWaHealth(): Promise<WaBridgeHealth> {
  let lastErr = 'WA gateway unreachable';
  for (const path of ['/health', '/status']) {
    try {
      const res = await fetchBridge(path, { headers: bridgeHeaders() });
      const text = await res.text();
      if (!res.ok) {
        lastErr = `WA gateway ${res.status}: ${text.slice(0, 200)}`;
        continue;
      }
      try {
        return parseWaHealthJson(JSON.parse(text));
      } catch {
        lastErr = `WA gateway ${path} returned non-JSON`;
      }
    } catch (err) {
      lastErr = err instanceof Error ? err.message : String(err);
    }
  }
  return {
    ok: false,
    waReady: false,
    hasQr: false,
    lastError: lastErr,
  };
}

/** Proxy CE `/qr`. PNG/JPEG → data URL; HTML "Already linked" when session is ready. */
export async function getWaQr(): Promise<WaQrPayload> {
  const res = await fetchBridge('/qr', { headers: bridgeHeaders() });
  const buf = Buffer.from(await res.arrayBuffer());
  if (!res.ok) {
    throw new Error(`WA gateway /qr ${res.status}: ${buf.toString('utf8').slice(0, 200)}`);
  }
  return parseWaQrResponse(res.headers.get('content-type') || '', buf);
}

/**
 * Send via CE `/send`.
 * Matches GAS WhatsAppSend.gs (`text` + X-Bridge-Token) and also sends `message` + Bearer.
 */
export async function sendWhatsApp(toPhone: string, body: string, kind = 'admin'): Promise<WaSendResult> {
  if (!(await isWaSendEnabled())) {
    logger.info({ toPhone, dryRun: true, kind }, '5.0 WA send off (admin) — skip');
    return { ok: false, error: '提醒发送已关（请先在 WhatsApp → 登录状态打开「提醒发送」）' };
  }
  if (!gatewayBase()) {
    return { ok: false, error: 'WA_GATEWAY_URL not set' };
  }

  try {
    const res = await fetchBridge('/send', {
      method: 'POST',
      headers: bridgeHeaders(true),
      body: JSON.stringify({ to: toPhone, text: body, message: body, kind }),
    });
    if (!res.ok) {
      const text = await res.text();
      return { ok: false, error: `WA gateway ${res.status}: ${text.slice(0, 200)}` };
    }
    return { ok: true };
  } catch (err) {
    const message = err instanceof Error ? err.message : String(err);
    return { ok: false, error: message };
  }
}

/** 5.0 永不 PATCH 现网桥 scheduler：桥已无日报调度，只保留 /send。 */
export async function patchWaReportScheduler(_input: {
  enabled?: boolean;
  hour?: number;
  timeZone?: string;
}): Promise<{ ok: boolean; error?: string; tried: string[]; skipped?: boolean }> {
  return {
    ok: true,
    skipped: true,
    error: '5.0 does not PATCH the live 4.0 WA bridge scheduler',
    tried: [],
  };
}
