import type { NextFunction, Request, Response } from 'express';
import { HttpError } from '../core/httpError';
import { logger } from '../core/logger';
import { getPool } from '../db/pool';

export function notFoundHandler(_req: Request, res: Response): void {
  res.status(404).json({ ok: false, error: 'Not found', code: 'not_found' });
}

// eslint-disable-next-line @typescript-eslint/no-unused-vars
export function errorHandler(err: unknown, req: Request, res: Response, _next: NextFunction): void {
  if (err instanceof HttpError) {
    if (err.status >= 500) {
      logger.error({ err, code: err.code }, 'request failed');
      void recordServerError(err, req);
    }
    res.status(err.status).json({ ok: false, error: err.message, code: err.code, detail: err.detail });
    return;
  }
  const message = err instanceof Error ? err.message : String(err);
  logger.error({ err }, 'unhandled error');
  void recordServerError(err, req);
  res.status(500).json({ ok: false, error: message, code: 'internal_error' });
}

async function recordServerError(err: unknown, req: Request): Promise<void> {
  try {
    const message = err instanceof Error ? err.message : String(err);
    const stack = err instanceof Error ? err.stack ?? null : null;
    await getPool().query(
      `INSERT INTO error_events (source, level, owner_user_id, code, message, stack, context)
       VALUES ('server', 'error', $1, $2, $3, $4, $5)`,
      [
        req.admin?.userId ?? null,
        err instanceof HttpError ? err.code : 'internal_error',
        message,
        stack,
        JSON.stringify({ path: req.path, method: req.method }),
      ],
    );
  } catch {
    // best-effort; never throw from the error handler
  }
}
