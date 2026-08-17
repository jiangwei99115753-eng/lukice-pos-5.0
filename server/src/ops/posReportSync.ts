import { logger } from '../core/logger';
import { getPool } from '../db/pool';
import { config } from '../core/config';
import { callGasAdmin } from '../gas/adminClient';
import { sheetLedgerCutoffDateKey } from '../reports/sheetRetention';

export async function pushPosSummarySheets(): Promise<{ reports: number; settlement: number }> {
  return { reports: 0, settlement: 0 };
}

export async function purgeOldLedgerRows(): Promise<{ sales: number; expenses: number; fx: number; settlement: number }> {
  const cutoff = sheetLedgerCutoffDateKey();
  const cutoffTs = `${cutoff}T00:00:00+07:00`;
  const writeLine = config.sheets.writeLine;
  const sales = await getPool().query<{ id: string }>(
    `SELECT id FROM sales_ledger s
     WHERE COALESCE(s.pos_line, '5.0') = $2
       AND COALESCE(s.uploaded_at, s.created_at) < $1::timestamptz
       AND NOT EXISTS (
         SELECT 1 FROM settlement_obligation o
         WHERE o.sale_id = s.id
           AND COALESCE(o.status, 'open') <> 'settled'
           AND GREATEST(0, COALESCE(o.qty,0) - COALESCE(o.settled_qty,0)) > 0
       )
     LIMIT 4000`,
    [cutoffTs, writeLine],
  );
  const expenses = await getPool().query<{ id: string }>(
    `SELECT id FROM expense_ledger
     WHERE COALESCE(pos_line, '5.0') = $2
       AND COALESCE(business_date, (uploaded_at AT TIME ZONE 'Asia/Vientiane')::date, (created_at AT TIME ZONE 'Asia/Vientiane')::date) < $1::date
     LIMIT 4000`,
    [cutoff, writeLine],
  );
  const settlement = await getPool().query<{ id: string }>(
    `SELECT id FROM (
        SELECT id FROM settlement_batch WHERE COALESCE(pos_line, '5.0') = $2 AND settle_date < $1::date
        UNION
        SELECT id FROM settlement_line
         WHERE COALESCE(pos_line, '5.0') = $2
           AND COALESCE((uploaded_at AT TIME ZONE 'Asia/Vientiane')::date, (created_at AT TIME ZONE 'Asia/Vientiane')::date) < $1::date
        UNION
        SELECT id FROM settlement_obligation
         WHERE COALESCE(pos_line, '5.0') = $2
           AND COALESCE(status, 'open') = 'settled'
           AND COALESCE((updated_at AT TIME ZONE 'Asia/Vientiane')::date, (created_at AT TIME ZONE 'Asia/Vientiane')::date) < $1::date
      ) s
     LIMIT 4000`,
    [cutoff, writeLine],
  );
  const fx = await getPool().query<{ id: string }>(
    `SELECT id FROM fx_exchange_ledger
     WHERE COALESCE(pos_line, '5.0') = $2
       AND COALESCE(business_date, (uploaded_at AT TIME ZONE 'Asia/Vientiane')::date, (created_at AT TIME ZONE 'Asia/Vientiane')::date) < $1::date
     LIMIT 4000`,
    [cutoff, writeLine],
  );
  if (!sales.rows.length && !expenses.rows.length && !fx.rows.length && !settlement.rows.length) {
    return { sales: 0, expenses: 0, fx: 0, settlement: 0 };
  }
  await callGasAdmin({
    action: 'purgeLedgerRows',
    actorId: 'server',
    actorRole: 'super_admin',
    payload: {
      ledgerIds: [
        ...sales.rows.map((r) => r.id),
        ...expenses.rows.map((r) => r.id),
        ...settlement.rows.map((r) => r.id),
        ...fx.rows.map((r) => r.id),
      ],
      cutoff,
    },
  });
  logger.info(
    {
      sales: sales.rows.length,
      expenses: expenses.rows.length,
      settlement: settlement.rows.length,
      fx: fx.rows.length,
      cutoff,
    },
    'purged old sheet ledger rows (keep current month until next month day 2; PG kept)',
  );
  return {
    sales: sales.rows.length,
    expenses: expenses.rows.length,
    fx: fx.rows.length,
    settlement: settlement.rows.length,
  };
}

/** After a full ingest: refresh the two view sheets and drop old 流水 from Sheet. */
export async function syncPosReportSheets(): Promise<void> {
  try {
    await pushPosSummarySheets();
  } catch (err) {
    logger.error({ err }, 'push pos summary sheets failed');
  }
  try {
    await purgeOldLedgerRows();
  } catch (err) {
    logger.error({ err }, 'purge old ledger rows failed');
  }
}
