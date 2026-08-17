import { createApp } from './app';
import { config } from './core/config';
import { logger } from './core/logger';
import { runMigrations } from './db/migrate';
import { seedBootstrapSuper } from './auth/operators';
import { seedBuiltInMenu } from './menu/seed';
import { pushMenuToSheet, SYSTEM_MENU_PUSH_ACTOR } from './menu/pushToSheet';
import { ensureBillingConfig } from './billing/config';
import { startScheduler, stopScheduler } from './scheduler';
import { closePool } from './db/pool';
import { DEFAULT_50_DB_NAME, SHARED_40_DB_NAME, databaseNameFromUrl } from './core/legacyIsolation';

async function main(): Promise<void> {
  const dbName = databaseNameFromUrl(config.databaseUrl);
  const allowShared40Db = String(process.env.ALLOW_SHARED_40_DB || '').toLowerCase() === 'true';
  if (dbName === SHARED_40_DB_NAME && !allowShared40Db) {
    throw new Error(
      `DATABASE_URL uses ${SHARED_40_DB_NAME} (4.0 default). Use ${DEFAULT_50_DB_NAME} or set ALLOW_SHARED_40_DB=true`,
    );
  }
  if (dbName === SHARED_40_DB_NAME && allowShared40Db) {
    logger.warn(
      { database: dbName, prefer: DEFAULT_50_DB_NAME },
      'ALLOW_SHARED_40_DB=true: 5.0 is sharing lukice_pos. Filter pos_line on every query.',
    );
  }
  if (config.env === 'production') {
    const jwt = String(process.env.ADMIN_JWT_SECRET || '').trim();
    if (!jwt || jwt === 'dev-secret-change-me') {
      throw new Error('ADMIN_JWT_SECRET must be set in production');
    }
    const gasSecret = String(process.env.GAS_SERVER_SHARED_SECRET || '').trim();
    if (gasSecret.length < 16) {
      throw new Error('GAS_SERVER_SHARED_SECRET must be set (≥16 chars) in production');
    }
  }
  if (config.wa.wanted && !config.wa.enabled && config.wa.usesLive40Bridge) {
    logger.warn(
      { gateway: config.wa.gatewayUrl },
      'WA_ENABLED ignored: live 4.0 bridge. Set WA_SHARE_LIVE_BRIDGE=true only after numbers are isolated.',
    );
  }

  await runMigrations();
  await seedBootstrapSuper();
  const menuSeed = await seedBuiltInMenu({ onlyIfEmpty: true });
  if (!menuSeed.skipped && menuSeed.upserted > 0) {
    try {
      await pushMenuToSheet(SYSTEM_MENU_PUSH_ACTOR, {
        version: menuSeed.version,
        skipIfGasNotConfigured: true,
      });
    } catch (err) {
      logger.warn({ err, version: menuSeed.version }, 'boot menu seed: auto push to Sheet failed');
    }
  }
  await ensureBillingConfig();

  const app = createApp();
  const server = app.listen(config.port, () => {
    logger.info(
      { port: config.port, env: config.env, posLine: config.posLine, db: dbName || null },
      'lukice-pos-server listening',
    );
  });

  startScheduler();

  const shutdown = (signal: string) => {
    logger.info({ signal }, 'shutting down');
    stopScheduler();
    server.close(() => {
      void closePool().then(() => process.exit(0));
    });
    setTimeout(() => process.exit(1), 10_000).unref();
  };
  process.on('SIGTERM', () => shutdown('SIGTERM'));
  process.on('SIGINT', () => shutdown('SIGINT'));
}

main().catch((err) => {
  logger.error({ err }, 'fatal startup error');
  process.exit(1);
});
