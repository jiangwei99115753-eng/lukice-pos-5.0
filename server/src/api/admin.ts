import { Router } from 'express';
import { HttpError } from '../core/httpError';
import { requireAdmin, requireSuper } from '../middleware/auth';
import { auditFromRequest } from '../audit/audit';
import { runIngest } from '../sheets/ingest';
import { syncPosReportSheets } from '../ops/posReportSync';

export const adminRouter = Router();

/**
 * Generic Sheet writes from POS admin are forbidden.
 * Login/ops mutations use /api/v1/ops/login/* (Server → GAS, secret-gated).
 * Ingest remains Sheets API → PG.
 */
adminRouter.post('/admin/action', requireAdmin(), async (_req, res, next) => {
  try {
    throw HttpError.badRequest(
      'POS admin does not write Google Sheets. Use merchant POS / Sheet for merchant data.',
    );
  } catch (err) {
    next(err);
  }
});

/** Trigger a manual sheet ingest (super only). Read-only pull. */
adminRouter.post('/admin/sync', requireSuper(), async (req, res, next) => {
  try {
    const results = await runIngest();
    await syncPosReportSheets();
    await auditFromRequest(req, 'admin.sync', undefined, { results });
    res.json({ ok: true, results });
  } catch (err) {
    next(err);
  }
});
