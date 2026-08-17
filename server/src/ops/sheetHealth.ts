import { config } from '../core/config';
import { getPool } from '../db/pool';
import { pingSpreadsheet } from '../sheets/client';
import { callGasAdmin } from '../gas/adminClient';

export type SheetLinkStatus = 'ok' | 'slow' | 'stale' | 'error' | 'disconnected';

export interface SheetHealth {
  status: SheetLinkStatus;
  latencyMs: number | null;
  lastOkAt: string | null;
  lastError: string | null;
  staleSeconds: number | null;
  gasPing: boolean | null;
  sources: Array<{ source: string; lastOkAt: string | null; lastError: string | null }>;
  message: string;
}

function worst(a: SheetLinkStatus, b: SheetLinkStatus): SheetLinkStatus {
  const rank: Record<SheetLinkStatus, number> = {
    ok: 0,
    slow: 1,
    stale: 2,
    error: 3,
    disconnected: 4,
  };
  return rank[a] >= rank[b] ? a : b;
}

export async function getSheetHealth(): Promise<SheetHealth> {
  const sync = await getPool().query<{ source: string; last_ok_at: string | null; last_error: string | null }>(
    'SELECT source, last_ok_at, last_error FROM sync_state ORDER BY source',
  );
  const sources = sync.rows.map((r) => ({
    source: r.source,
    lastOkAt: r.last_ok_at,
    lastError: r.last_error,
  }));

  const okTimes = sources
    .map((s) => (s.lastOkAt ? new Date(s.lastOkAt).getTime() : 0))
    .filter((n) => Number.isFinite(n) && n > 0);
  const latestOk = okTimes.length ? Math.max(...okTimes) : 0;
  const lastOkAt = latestOk ? new Date(latestOk).toISOString() : null;
  const staleSeconds = latestOk ? Math.max(0, Math.round((Date.now() - latestOk) / 1000)) : null;
  const lastError = sources.map((s) => s.lastError).find((e) => e && String(e).trim()) ?? null;

  const interval = Math.max(30, config.sync.intervalSeconds);
  let status: SheetLinkStatus = 'ok';
  if (lastError) status = worst(status, 'error');
  if (staleSeconds == null) status = worst(status, 'disconnected');
  else if (staleSeconds > Math.max(900, interval * 6)) status = worst(status, 'disconnected');
  else if (staleSeconds > interval * 2) status = worst(status, 'stale');

  let latencyMs: number | null = null;
  try {
    latencyMs = await pingSpreadsheet();
    if (latencyMs > 8000) status = worst(status, 'slow');
  } catch (err) {
    latencyMs = null;
    status = worst(status, 'disconnected');
    const msg = err instanceof Error ? err.message : String(err);
    return {
      status,
      latencyMs,
      lastOkAt,
      lastError: lastError || msg,
      staleSeconds,
      gasPing: null,
      sources,
      message: `无法连接 Sheet：${msg}`,
    };
  }

  let gasPing: boolean | null = null;
  if (config.gas.webAppUrl && config.gas.sharedSecret) {
    try {
      await callGasAdmin(
        { action: 'ping', actorId: 'super-admin', actorRole: 'super_admin' },
        { timeoutMs: 8000 },
      );
      gasPing = true;
    } catch {
      gasPing = false;
      status = worst(status, 'error');
    }
  }

  const message =
    status === 'ok'
      ? `Sheet 连接正常${latencyMs != null ? `（${latencyMs}ms）` : ''}`
      : status === 'slow'
        ? `Sheet 读取偏慢（${latencyMs}ms）`
        : status === 'stale'
          ? `Sheet 同步过期 ${staleSeconds}s，请检查 ingest`
          : status === 'error'
            ? gasPing === false
              ? 'GAS 无响应，登录修复不可用'
              : `Sheet/GAS 异常${lastError ? `：${lastError}` : ''}`
            : 'Sheet 未连接或长时间无同步';

  return { status, latencyMs, lastOkAt, lastError, staleSeconds, gasPing, sources, message };
}
