import { Router } from 'express';
import { z } from 'zod';
import { HttpError } from '../core/httpError';
import { authenticateOperator, toIdentity, updateOperator } from '../auth/operators';
import { createSession, revokeSession } from '../auth/session';
import { requireAdmin } from '../middleware/auth';
import { writeAudit } from '../audit/audit';

export const authRouter = Router();

const loginSchema = z.object({
  phone: z.string().min(1),
  password: z.string().min(1),
});

authRouter.post('/login', async (req, res, next) => {
  try {
    const parsed = loginSchema.safeParse(req.body);
    if (!parsed.success) throw HttpError.badRequest('phone and password are required');
    const { phone, password } = parsed.data;

    const operator = await authenticateOperator(phone, password);
    const identity = toIdentity(operator);
    const token = await createSession(identity);
    await writeAudit({
      actorId: identity.userId,
      actorRole: identity.role,
      isTest: false,
      action: 'admin.login',
      ip: req.ip,
      detail: { phone: identity.phone, displayName: identity.displayName },
    });
    res.json({ ok: true, token, identity });
  } catch (err) {
    next(err);
  }
});

authRouter.post('/logout', requireAdmin(), async (req, res, next) => {
  try {
    const header = req.header('authorization') ?? '';
    const token = header.toLowerCase().startsWith('bearer ') ? header.slice(7).trim() : '';
    if (token) await revokeSession(token);
    res.json({ ok: true });
  } catch (err) {
    next(err);
  }
});

authRouter.get('/me', requireAdmin(), (req, res) => {
  res.json({ ok: true, identity: req.admin });
});

authRouter.post('/me/password', requireAdmin(), async (req, res, next) => {
  try {
    if (!req.admin) throw HttpError.unauthorized();
    const parsed = z
      .object({ password: z.string().min(6), oldPassword: z.string().min(1) })
      .safeParse(req.body);
    if (!parsed.success) throw HttpError.badRequest('oldPassword and password (>=6) required');
    await updateOperator(
      req.admin.userId,
      { password: parsed.data.password, oldPassword: parsed.data.oldPassword },
      req.admin.userId,
    );
    await writeAudit({
      actorId: req.admin.userId,
      actorRole: req.admin.role,
      action: 'admin.me.password',
      ip: req.ip,
    });
    res.json({ ok: true });
  } catch (err) {
    next(err);
  }
});
