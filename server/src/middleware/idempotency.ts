import type { NextFunction, Request, Response } from 'express';
import { getPool } from '../db/pool';

/**
 * Idempotency for mutating admin actions. The client sends `Idempotency-Key`.
 * First request runs and its response is cached; retries replay the stored
 * response instead of re-executing the side effect.
 */
export function idempotency(scope: string) {
  return async (req: Request, res: Response, next: NextFunction): Promise<void> => {
    const key = (req.header('idempotency-key') ?? '').trim();
    if (!key) {
      next();
      return;
    }
    const compositeKey = `${scope}:${key}`;
    try {
      const existing = await getPool().query<{ status: number; response: unknown }>(
        'SELECT status, response FROM idempotency_keys WHERE key = $1',
        [compositeKey],
      );
      if (existing.rows[0]?.status != null) {
        res.status(existing.rows[0].status).json(existing.rows[0].response);
        return;
      }
      // Reserve the key so concurrent duplicates don't double-run.
      await getPool().query(
        `INSERT INTO idempotency_keys (key, scope) VALUES ($1, $2)
         ON CONFLICT (key) DO NOTHING`,
        [compositeKey, scope],
      );

      const originalJson = res.json.bind(res);
      res.json = (body: unknown) => {
        void getPool().query(
          'UPDATE idempotency_keys SET status = $2, response = $3 WHERE key = $1',
          [compositeKey, res.statusCode, JSON.stringify(body)],
        );
        return originalJson(body);
      };
      next();
    } catch (err) {
      next(err);
    }
  };
}
