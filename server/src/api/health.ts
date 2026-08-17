import { Router } from 'express';
import { getPool } from '../db/pool';
import { config } from '../core/config';

export const healthRouter = Router();

healthRouter.get('/healthz', (_req, res) => {
  res.json({
    ok: true,
    service: 'lukice-pos-server',
    version: '5.0.0',
    posLine: config.posLine,
    writeLine: config.sheets.writeLine,
    sources: config.sheets.sources.map((s) => ({ line: s.line, writable: s.writable })),
    apisOptional: true,
    merchantPath: 'sheet',
  });
});

healthRouter.get('/readyz', async (_req, res) => {
  try {
    await getPool().query('SELECT 1');
    const sync = await getPool().query<{ source: string; last_ok_at: string | null; last_error: string | null }>(
      'SELECT source, last_ok_at, last_error FROM sync_state ORDER BY source',
    );
    res.json({
      ok: true,
      db: 'up',
      posLine: config.posLine,
      writeLine: config.sheets.writeLine,
      sources: config.sheets.sources.map((s) => ({ line: s.line, writable: s.writable })),
      apisOptional: true,
      merchantPath: 'sheet',
      features: config.features.all,
      wa: config.wa.enabled ? 'on' : 'off',
      waLive40Bridge: config.wa.usesLive40Bridge,
      sync: sync.rows,
    });
  } catch (err) {
    res.status(503).json({ ok: false, db: 'down', error: err instanceof Error ? err.message : String(err) });
  }
});
