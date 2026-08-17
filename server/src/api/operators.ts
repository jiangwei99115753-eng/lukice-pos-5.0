import { Router } from 'express';
import { z } from 'zod';
import { HttpError } from '../core/httpError';
import { requireSuper } from '../middleware/auth';
import { auditFromRequest } from '../audit/audit';
import {
  createOperator,
  deleteOperator,
  listOperators,
  setOperatorStatus,
  updateOperator,
} from '../auth/operators';

export const operatorsRouter = Router();

const createSchema = z.object({
  phone: z.string().min(1),
  password: z.string().min(6),
  displayName: z.string().optional(),
  permissions: z.array(z.string()).optional(),
});

const updateSchema = z.object({
  displayName: z.string().optional(),
  permissions: z.array(z.string()).optional(),
  password: z.string().min(6).optional(),
});

operatorsRouter.get('/operators', requireSuper(), async (_req, res, next) => {
  try {
    const operators = await listOperators();
    res.json({ ok: true, operators });
  } catch (err) {
    next(err);
  }
});

operatorsRouter.post('/operators', requireSuper(), async (req, res, next) => {
  try {
    const parsed = createSchema.safeParse(req.body);
    if (!parsed.success) throw HttpError.badRequest('phone, password (>=6) required');
    const created = await createOperator({
      phone: parsed.data.phone,
      password: parsed.data.password,
      displayName: parsed.data.displayName ?? '',
      permissions: parsed.data.permissions,
      createdBy: req.admin!.userId,
    });
    await auditFromRequest(req, 'admin.operator.create', created.id, {
      phone: created.phone,
      permissions: created.permissions,
    });
    res.json({ ok: true, operator: created });
  } catch (err) {
    next(err);
  }
});

operatorsRouter.patch('/operators/:id', requireSuper(), async (req, res, next) => {
  try {
    const parsed = updateSchema.safeParse(req.body);
    if (!parsed.success) throw HttpError.badRequest('invalid update');
    const updated = await updateOperator(req.params.id, parsed.data, req.admin!.userId);
    await auditFromRequest(req, 'admin.operator.update', updated.id, parsed.data);
    res.json({ ok: true, operator: updated });
  } catch (err) {
    next(err);
  }
});

operatorsRouter.post('/operators/:id/suspend', requireSuper(), async (req, res, next) => {
  try {
    const updated = await setOperatorStatus(req.params.id, 'suspended', req.admin!.userId);
    await auditFromRequest(req, 'admin.operator.suspend', updated.id);
    res.json({ ok: true, operator: updated });
  } catch (err) {
    next(err);
  }
});

operatorsRouter.post('/operators/:id/resume', requireSuper(), async (req, res, next) => {
  try {
    const updated = await setOperatorStatus(req.params.id, 'active', req.admin!.userId);
    await auditFromRequest(req, 'admin.operator.resume', updated.id);
    res.json({ ok: true, operator: updated });
  } catch (err) {
    next(err);
  }
});

operatorsRouter.delete('/operators/:id', requireSuper(), async (req, res, next) => {
  try {
    await deleteOperator(req.params.id, req.admin!.userId);
    await auditFromRequest(req, 'admin.operator.delete', req.params.id);
    res.json({ ok: true });
  } catch (err) {
    next(err);
  }
});
