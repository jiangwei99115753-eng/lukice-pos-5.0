import { getPool } from '../db/pool';
import { logger } from '../core/logger';
import { config } from '../core/config';
import { sendWhatsApp } from './gateway';
import { isWaSendEnabled } from './sendGate';

export async function enqueueWa(params: {
  toPhone: string;
  body: string;
  kind?: string;
  isTest?: boolean;
}): Promise<number> {
  if (!(await isWaSendEnabled())) {
    logger.info({ toPhone: params.toPhone, kind: params.kind }, 'WA enqueue skipped (gate off)');
    return 0;
  }
  const res = await getPool().query<{ id: number }>(
    `INSERT INTO wa_outbox (to_phone, body, kind, is_test, pos_line) VALUES ($1,$2,$3,$4,$5) RETURNING id`,
    [params.toPhone, params.body, params.kind ?? 'report', params.isTest ?? false, config.sheets.writeLine],
  );
  return res.rows[0]!.id;
}

const MAX_ATTEMPTS = 5;

/** Drain a batch of pending WA messages. Returns count sent. */
export async function drainWaOutbox(batchSize = 20): Promise<number> {
  if (!(await isWaSendEnabled())) return 0;
  const pending = await getPool().query<{ id: number; to_phone: string; body: string }>(
    `SELECT id, to_phone, body FROM wa_outbox
     WHERE status = 'pending' AND attempts < $1
       AND COALESCE(pos_line, '5.0') = $3
     ORDER BY id ASC LIMIT $2`,
    [MAX_ATTEMPTS, batchSize, config.sheets.writeLine],
  );
  let sent = 0;
  for (const row of pending.rows) {
    const result = await sendWhatsApp(row.to_phone, row.body);
    if (result.ok) {
      await getPool().query(
        `UPDATE wa_outbox SET status='sent', sent_at=now(), attempts=attempts+1 WHERE id=$1`,
        [row.id],
      );
      sent += 1;
    } else {
      await getPool().query(
        `UPDATE wa_outbox
         SET attempts=attempts+1,
             last_error=$2,
             status = CASE WHEN attempts + 1 >= $3 THEN 'failed' ELSE 'pending' END
         WHERE id=$1`,
        [row.id, result.error ?? 'unknown', MAX_ATTEMPTS],
      );
      logger.warn({ id: row.id, error: result.error }, 'WA send failed');
    }
  }
  return sent;
}
