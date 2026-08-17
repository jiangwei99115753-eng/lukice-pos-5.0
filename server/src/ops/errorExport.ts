import { getPool } from '../db/pool';

export type ErrorExportSummaryRow = {
  code: string;
  msg: string;
  n: number;
};

export type ErrorExportRecentRow = {
  id: number;
  at: string;
  source: string;
  level: string;
  owner_user_id: string | null;
  device_id: string | null;
  app_version: string | null;
  code: string | null;
  message: string;
};

export type ErrorExportPayload = {
  generatedAt: string;
  windowDays: number;
  recentLimit: number;
  summary: ErrorExportSummaryRow[];
  recent: ErrorExportRecentRow[];
  sync: Array<{ source: string; last_ok_at: string | null; last_error: string | null }>;
  gasErrors24h: number;
};

/** PG error_events snapshot for local Mac/Ubuntu pull (ops export API). */
export async function buildErrorExport(options: { days: number; limit: number }): Promise<ErrorExportPayload> {
  const days = Math.min(Math.max(Math.trunc(options.days) || 14, 1), 90);
  const limit = Math.min(Math.max(Math.trunc(options.limit) || 200, 1), 2000);
  const pool = getPool();

  const [summary, recent, sync, gas24] = await Promise.all([
    pool.query<{ code: string; msg: string; n: number }>(
      `SELECT COALESCE(code, '?') AS code,
              LEFT(COALESCE(message, ''), 120) AS msg,
              COUNT(*)::int AS n
       FROM error_events
       WHERE at > NOW() - ($1::int || ' days')::interval
       GROUP BY 1, 2
       ORDER BY n DESC
       LIMIT 40`,
      [days],
    ),
    pool.query<ErrorExportRecentRow>(
      `SELECT id, at, source, level, owner_user_id, device_id, app_version, code, message
       FROM error_events
       WHERE at > NOW() - ($1::int || ' days')::interval
       ORDER BY at DESC
       LIMIT $2`,
      [days, limit],
    ),
    pool.query<{ source: string; last_ok_at: string | null; last_error: string | null }>(
      'SELECT source, last_ok_at, last_error FROM sync_state ORDER BY source',
    ),
    pool.query<{ n: number }>(
      `SELECT COUNT(*)::int AS n FROM error_events
       WHERE source = 'gas' AND at >= now() - interval '24 hours'`,
    ),
  ]);

  return {
    generatedAt: new Date().toISOString(),
    windowDays: days,
    recentLimit: limit,
    summary: summary.rows,
    recent: recent.rows,
    sync: sync.rows,
    gasErrors24h: Number(gas24.rows[0]?.n ?? 0),
  };
}
