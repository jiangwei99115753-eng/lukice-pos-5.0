import { getPool } from '../db/pool';
import { logger } from '../core/logger';
import { config } from '../core/config';
import { enqueueWa } from './outbox';
import { isWaSendEnabled } from './sendGate';
import { buildTargetReportText } from '../reports/waReportText';
import { resolveShopWaLang } from './waCopy';

export type ShopReportKind = 'daily' | 'monthly';

export type QueueShopReportResult = {
  shop: string;
  to?: string;
  queued?: boolean;
  skipped?: boolean;
  reason?: string;
  error?: string;
  text?: string;
  note?: string;
};

export type QueueShopReportsOutcome = {
  kind: ShopReportKind;
  dateKey: string;
  results: QueueShopReportResult[];
};

export type ZonedNowParts = {
  dateKey: string;
  monthKey: string;
  hour: number;
  day: number;
  lastDayOfMonth: boolean;
};

/** Calendar parts in a named IANA zone (Asia/Vientiane has no DST). */
export function zonedNowParts(timeZone: string, now = new Date()): ZonedNowParts {
  const stamp = now.toLocaleString('sv-SE', { timeZone });
  const dateKey = stamp.slice(0, 10);
  const monthKey = stamp.slice(0, 7);
  const hour = Number(stamp.slice(11, 13));
  const day = Number(stamp.slice(8, 10));
  const y = Number(dateKey.slice(0, 4));
  const m = Number(dateKey.slice(5, 7));
  const lastDay = new Date(Date.UTC(y, m, 0)).getUTCDate();
  return { dateKey, monthKey, hour, day, lastDayOfMonth: day === lastDay };
}

export async function queueShopReports(opts: {
  kind: ShopReportKind;
  dateKey: string;
  shopKey?: string | null;
}): Promise<QueueShopReportsOutcome> {
  const kind = opts.kind;
  const dateKey = opts.dateKey;
  const shopKey = opts.shopKey?.trim() || null;
  const targets = await getPool().query<{
    shop_key: string;
    display_name: string | null;
    whatsapp_to: string | null;
    send_daily: boolean | null;
    send_monthly: boolean | null;
    report_scope: string | null;
    machine_no: string | null;
  }>(
    `SELECT shop_key, display_name, whatsapp_to, send_daily, send_monthly,
            COALESCE(report_scope, '') AS report_scope, COALESCE(machine_no, '') AS machine_no
     FROM wa_targets
     WHERE COALESCE(pos_line, '5.0') = $2
       AND ($1::text IS NULL OR shop_key = $1)`,
    [shopKey, config.sheets.writeLine],
  );
  const results: QueueShopReportResult[] = [];
  for (const t of targets.rows) {
    if (kind === 'monthly' ? t.send_monthly !== true : t.send_daily !== true) {
      results.push({
        shop: t.shop_key,
        skipped: true,
        reason: kind === 'monthly' ? 'sendMonthly is FALSE' : 'sendDaily is FALSE',
      });
      continue;
    }
    const to = String(t.whatsapp_to || '').trim();
    if (!to) {
      results.push({ shop: t.shop_key, skipped: true, reason: 'blank whatsappTo' });
      continue;
    }
    try {
      const lang = await resolveShopWaLang(t.shop_key, to);
      const text = await buildTargetReportText({
        kind,
        dateKey,
        shopKey: t.shop_key,
        displayName: t.display_name,
        reportScope: t.report_scope,
        machineNo: t.machine_no,
        lang,
      });
      await enqueueWa({ toPhone: to, body: text, kind: kind === 'monthly' ? 'monthly' : 'daily' });
      results.push({ shop: t.shop_key, to, queued: true });
    } catch (e) {
      results.push({ shop: t.shop_key, error: String(e) });
    }
  }
  if (!targets.rows.length && shopKey) {
    const text = await buildTargetReportText({ kind, dateKey, shopKey });
    results.push({ shop: shopKey, text, note: 'no wa_target; text only' });
  }
  return { kind, dateKey, results };
}

async function claimReportRun(
  kind: ShopReportKind,
  dateKey: string,
  hour: number,
  timeZone: string,
): Promise<boolean> {
  const claimed = await getPool().query<{ id: number }>(
    `INSERT INTO wa_report_runs (kind, date_key, hour, time_zone, status)
     VALUES ($1, $2, $3, $4, 'running')
     ON CONFLICT (kind, date_key) DO NOTHING
     RETURNING id`,
    [kind, dateKey, hour, timeZone],
  );
  return Boolean(claimed.rows[0]);
}

async function finishReportRun(
  kind: ShopReportKind,
  dateKey: string,
  status: 'ok' | 'error',
  result: unknown,
): Promise<void> {
  await getPool().query(
    `UPDATE wa_report_runs
     SET status = $3, finished_at = now(), result_json = $4::jsonb
     WHERE kind = $1 AND date_key = $2`,
    [kind, dateKey, status, JSON.stringify(result ?? null)],
  );
}

/**
 * Tick from the process scheduler. Sends daily (and month-end monthly) from PG
 * according to wa_report_settings. Does not call CE / GAS 拼文.
 */
export async function tickScheduledReports(now = new Date()): Promise<{
  skipped?: string;
  ran?: string[];
}> {
  if (!(await isWaSendEnabled())) {
    return { skipped: 'admin-send-off' };
  }
  const row = await getPool().query<{ enabled: boolean; hour: number; time_zone: string }>(
    `SELECT enabled, hour, time_zone FROM wa_report_settings WHERE id = 'default' LIMIT 1`,
  );
  const settings = row.rows[0] || { enabled: true, hour: 23, time_zone: 'Asia/Vientiane' };
  if (!settings.enabled) {
    return { skipped: 'disabled' };
  }
  const timeZone = String(settings.time_zone || 'Asia/Vientiane');
  const hour = Number(settings.hour ?? 23);
  const parts = zonedNowParts(timeZone, now);
  if (parts.hour !== hour) {
    return { skipped: 'not-hour' };
  }

  const ran: string[] = [];
  if (await claimReportRun('daily', parts.dateKey, hour, timeZone)) {
    try {
      const outcome = await queueShopReports({ kind: 'daily', dateKey: parts.dateKey });
      await finishReportRun('daily', parts.dateKey, 'ok', outcome);
      ran.push('daily');
      logger.info({ dateKey: parts.dateKey, queued: outcome.results.length }, 'scheduled daily WA reports queued');
    } catch (err) {
      await finishReportRun('daily', parts.dateKey, 'error', { error: String(err) });
      logger.error({ err, dateKey: parts.dateKey }, 'scheduled daily WA reports failed');
    }
  }

  if (parts.lastDayOfMonth && (await claimReportRun('monthly', parts.monthKey, hour, timeZone))) {
    try {
      const outcome = await queueShopReports({ kind: 'monthly', dateKey: parts.monthKey });
      await finishReportRun('monthly', parts.monthKey, 'ok', outcome);
      ran.push('monthly');
      logger.info({ monthKey: parts.monthKey, queued: outcome.results.length }, 'scheduled monthly WA reports queued');
    } catch (err) {
      await finishReportRun('monthly', parts.monthKey, 'error', { error: String(err) });
      logger.error({ err, monthKey: parts.monthKey }, 'scheduled monthly WA reports failed');
    }
  }

  return ran.length ? { ran } : { skipped: 'already-ran' };
}
