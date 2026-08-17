import { getPool } from '../db/pool';
import { config } from '../core/config';
import { enqueueWa } from './outbox';

/**
 * Scan recent unalerted fatal/error events and, if error alerts are enabled,
 * enqueue a single rollup WA message to the super admin. Rate-limited by only
 * considering events not yet alerted.
 */
export async function scanAndAlertErrors(): Promise<number> {
  if (!config.features.has('errorAlerts')) return 0;
  const phone = config.wa.superAdminPhone;
  if (!phone) return 0;

  const res = await getPool().query<{
    id: number;
    source: string;
    level: string;
    code: string | null;
    message: string | null;
  }>(
    `SELECT id, source, level, code, message
     FROM error_events
     WHERE alerted_at IS NULL AND level IN ('error', 'fatal')
     ORDER BY at DESC LIMIT 20`,
  );
  if (res.rows.length === 0) return 0;

  const lines = res.rows.map(
    (e) => `- [${e.level}] ${e.source}${e.code ? ` ${e.code}` : ''}: ${(e.message ?? '').slice(0, 120)}`,
  );
  const body = `POS 5.0 报错告警（${res.rows.length} 条）\n${lines.join('\n')}`;
  await enqueueWa({ toPhone: phone, body, kind: 'alert' });

  const ids = res.rows.map((e) => e.id);
  await getPool().query(`UPDATE error_events SET alerted_at = now() WHERE id = ANY($1)`, [ids]);
  return res.rows.length;
}
