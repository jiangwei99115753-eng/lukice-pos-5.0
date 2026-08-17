import { config } from './core/config';
import { logger } from './core/logger';
import { runIngest } from './sheets/ingest';
import { drainWaOutbox } from './wa/outbox';
import { scanAndAlertErrors } from './wa/alerts';
import { purgeExpiredSessions } from './auth/session';
import { syncPosReportSheets } from './ops/posReportSync';
import { tickScheduledReports } from './wa/reportQueue';
import { tickExpiryNotices } from './wa/expiryQueue';

const timers: NodeJS.Timeout[] = [];

function every(ms: number, name: string, fn: () => Promise<unknown>): void {
  const run = () => {
    fn().catch((err) => logger.error({ err, job: name }, 'scheduled job failed'));
  };
  timers.push(setInterval(run, ms));
}

export function startScheduler(): void {
  const syncMs = Math.max(30, config.sync.intervalSeconds) * 1000;

  // Kick an ingest shortly after boot, then on the configured interval.
  setTimeout(() => {
    runIngest()
      .then(() => syncPosReportSheets())
      .catch((err) => logger.error({ err }, 'initial ingest failed'));
  }, 5_000);
  every(syncMs, 'ingest', async () => {
    await runIngest();
    await syncPosReportSheets();
  });

  // WA outbox + alert scans on a tighter cadence.
  every(30_000, 'wa-outbox', () => drainWaOutbox());
  every(60_000, 'error-alerts', () => scanAndAlertErrors());
  // Daily/monthly reports from PG (wa_report_settings, default 23:00 Asia/Vientiane).
  // Replaces CE reading Sheet. Does not patch the live 4.0 WA bridge scheduler.
  every(60_000, 'wa-reports', () => tickScheduledReports());
  every(60_000, 'wa-expiry', () => tickExpiryNotices());

  // Housekeeping.
  every(3_600_000, 'purge-sessions', async () => {
    const n = await purgeExpiredSessions();
    if (n > 0) logger.info({ purged: n }, 'expired sessions purged');
  });

  logger.info({ syncSeconds: config.sync.intervalSeconds }, 'scheduler started');
}

export function stopScheduler(): void {
  for (const t of timers) clearInterval(t);
  timers.length = 0;
}
