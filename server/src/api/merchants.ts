import { Router, type Request } from 'express';
import { z } from 'zod';
import { getPool } from '../db/pool';
import { config } from '../core/config';
import { HttpError } from '../core/httpError';
import { requirePermission } from '../middleware/auth';
import { auditFromRequest } from '../audit/audit';
import { gasLoginAction } from '../ops/loginFix';
import { isWaSendEnabled } from '../wa/sendGate';
import { enqueueLocalizedShopWa } from '../wa/shopGate';
import { resolveMerchantPhone } from '../ops/resolveMerchantPhone';
import { normalizeJobTitle } from '../ops/jobTitle';

export const merchantsRouter = Router();

const optionalText = z.preprocess((v) => (v === '' || v == null ? undefined : v), z.string().optional());
const optionalDays = z.preprocess((v) => (v === '' || v == null ? undefined : v), z.coerce.number().int().positive().optional());

async function afterWrite(
  req: Request,
  action: string,
  payload: Record<string, unknown>,
  wa?: { kind: string; to: string; vars?: Record<string, string | number | undefined> },
) {
  if (!req.admin) throw HttpError.unauthorized();
  const data = await gasLoginAction(action, payload, req.admin);
  await auditFromRequest(req, `ops.${action}`, wa?.to || String(payload.phone || ''), data);
  let shopQueued = false;
  if (wa?.to) {
    try {
      shopQueued = await enqueueLocalizedShopWa({ toPhone: wa.to, kind: wa.kind, vars: wa.vars });
    } catch {
      // non-blocking
    }
  }
  return { ok: true, data, waQueued: Boolean((await isWaSendEnabled()) && shopQueued) };
}

merchantsRouter.get('/ops/merchant/staff', requirePermission('merchants'), async (req, res, next) => {
  try {
    const ownerPhone = String(req.query.ownerPhone || req.query.phone || '').trim();
    if (!ownerPhone) throw HttpError.badRequest('ownerPhone required');
    const merchant = await resolveMerchantPhone(ownerPhone);
    const found = await getPool().query<{
      id: string;
      phone: string;
      display_name: string | null;
      owner_user_id: string | null;
    }>(
      `SELECT id, phone, display_name, owner_user_id FROM users
       WHERE (phone = $1 OR id = $1 OR id = $3) AND COALESCE(pos_line, '5.0') = $2
       ORDER BY CASE WHEN owner_user_id IS NULL OR owner_user_id = '' THEN 0 ELSE 1 END
       LIMIT 1`,
      [merchant.phone, config.sheets.writeLine, merchant.id],
    );
    const row = found.rows[0];
    if (!row) throw HttpError.notFound('Owner not found');
    const companyId = row.owner_user_id && row.owner_user_id !== '' ? row.owner_user_id : row.id;
    let company = { id: row.id, phone: row.phone, display_name: row.display_name };
    if (companyId !== row.id) {
      const ownerRow = await getPool().query<{ id: string; phone: string; display_name: string | null }>(
        `SELECT id, phone, display_name FROM users WHERE id = $1 LIMIT 1`,
        [companyId],
      );
      if (ownerRow.rows[0]) company = ownerRow.rows[0];
    }
    const staff = await getPool().query(
      `SELECT id, phone, display_name, role, job_title, user_status, owner_user_id, allowed_menu_prefixes
       FROM users
       WHERE owner_user_id = $1 AND COALESCE(pos_line, '5.0') = $2
       ORDER BY display_name, phone`,
      [companyId, config.sheets.writeLine],
    );
    res.json({
      ok: true,
      owner: { id: company.id, phone: company.phone, displayName: company.display_name },
      staff: staff.rows,
    });
  } catch (err) {
    next(err);
  }
});

merchantsRouter.post('/ops/merchant/create', requirePermission('merchants'), async (req, res, next) => {
  try {
    const parsed = z
      .object({
        phone: z.string().min(3),
        password: z.string().min(6),
        displayName: z.string().min(1),
        posMode: z.enum(['retail', 'restaurant']).optional(),
        trialDays: optionalDays,
        prefixes: optionalText,
        whatsappTo: optionalText,
      })
      .safeParse(req.body);
    if (!parsed.success) throw HttpError.badRequest('phone, password, displayName required');
    const p = parsed.data;
    const waTo = (p.whatsappTo || p.phone).trim();
    res.json(
      await afterWrite(req, 'createMerchant', p, {
        kind: 'merchant_create',
        to: waTo,
        vars: { name: p.displayName, phone: p.phone, password: p.password },
      }),
    );
  } catch (err) {
    next(err);
  }
});

merchantsRouter.post('/ops/merchant/staff', requirePermission('merchants'), async (req, res, next) => {
  try {
    const parsed = z
      .object({
        ownerPhone: z.string().min(3),
        phone: z.string().min(3),
        password: optionalText,
        displayName: z.string().min(1),
        jobTitle: optionalText,
      })
      .safeParse(req.body);
    if (!parsed.success) throw HttpError.badRequest('ownerPhone, phone, displayName required');
    const p = { ...parsed.data, jobTitle: normalizeJobTitle(parsed.data.jobTitle || '销售') };
    res.json(
      await afterWrite(req, 'addStaff', p, {
        kind: 'staff_create',
        to: p.phone,
        vars: {
          name: p.displayName,
          phone: p.phone,
          ownerPhone: p.ownerPhone,
          password: p.password || 'Aa123456',
        },
      }),
    );
  } catch (err) {
    next(err);
  }
});

merchantsRouter.post('/ops/merchant/staff/replace', requirePermission('merchants'), async (req, res, next) => {
  try {
    const parsed = z
      .object({
        oldPhone: z.string().min(3),
        newPhone: z.string().min(3),
        displayName: optionalText,
        password: optionalText,
        jobTitle: optionalText,
      })
      .safeParse(req.body);
    if (!parsed.success) throw HttpError.badRequest('oldPhone + newPhone required');
    const p = {
      ...parsed.data,
      jobTitle: parsed.data.jobTitle != null ? normalizeJobTitle(parsed.data.jobTitle) : undefined,
    };
    res.json(
      await afterWrite(req, 'replaceStaff', p, {
        kind: 'staff_replace',
        to: p.newPhone,
        vars: {
          newPhone: p.newPhone,
          namePart: p.displayName ? `（${p.displayName}）` : '',
        },
      }),
    );
  } catch (err) {
    next(err);
  }
});

merchantsRouter.post('/ops/merchant/prefixes', requirePermission('merchants'), async (req, res, next) => {
  try {
    const parsed = z
      .object({ phone: z.string().min(3), prefixes: z.string().optional() })
      .safeParse(req.body);
    if (!parsed.success) throw HttpError.badRequest('phone required');
    const p = parsed.data;
    const raw = String(p.prefixes || '').trim();
    const label =
      raw === '*' || raw.toUpperCase() === 'ALL' || raw === '__all__' ? '全部' : raw || '（默认 d）';
    res.json(
      await afterWrite(req, 'setMenuPrefixes', p, {
        kind: 'menu_update',
        to: p.phone,
        vars: { phone: p.phone, label },
      }),
    );
  } catch (err) {
    next(err);
  }
});

merchantsRouter.post('/ops/merchant/update', requirePermission('merchants'), async (req, res, next) => {
  try {
    const parsed = z
      .object({
        phone: z.string().min(3),
        displayName: optionalText,
        posMode: z.enum(['retail', 'restaurant']).optional(),
        jobTitle: optionalText,
      })
      .safeParse(req.body);
    if (!parsed.success) throw HttpError.badRequest('phone required');
    const p = parsed.data;
    res.json(
      await afterWrite(req, 'updateMerchant', {
        ...p,
        jobTitle: p.jobTitle != null ? normalizeJobTitle(p.jobTitle) : undefined,
      }),
    );
  } catch (err) {
    next(err);
  }
});

merchantsRouter.get('/ops/merchant/staff-all', requirePermission('merchants'), async (req, res, next) => {
  try {
    const q = typeof req.query.q === 'string' ? req.query.q.trim() : '';
    const staff = await getPool().query(
      `SELECT s.id, s.phone, s.display_name, s.role, s.job_title, s.user_status, s.owner_user_id,
              s.allowed_menu_prefixes, o.phone AS owner_phone, o.display_name AS owner_name
       FROM users s
       LEFT JOIN users o ON o.id = s.owner_user_id
       WHERE s.owner_user_id IS NOT NULL AND s.owner_user_id <> ''
         AND COALESCE(s.pos_line, '5.0') = $2
         AND ($1::text = '' OR COALESCE(s.phone,'') ILIKE '%' || $1 || '%'
              OR COALESCE(s.display_name,'') ILIKE '%' || $1 || '%'
              OR COALESCE(o.phone,'') ILIKE '%' || $1 || '%'
              OR COALESCE(o.display_name,'') ILIKE '%' || $1 || '%')
       ORDER BY o.display_name, s.display_name, s.phone`,
      [q, config.sheets.writeLine],
    );
    res.json({ ok: true, staff: staff.rows });
  } catch (err) {
    next(err);
  }
});

merchantsRouter.post('/ops/merchant/password', requirePermission('merchants'), async (req, res, next) => {
  try {
    const parsed = z.object({ phone: z.string().min(3), password: z.string().min(6) }).safeParse(req.body);
    if (!parsed.success) throw HttpError.badRequest('phone + password(>=6) required');
    res.json(await afterWrite(req, 'setPassword', parsed.data));
  } catch (err) {
    next(err);
  }
});

merchantsRouter.post('/ops/merchant/whatsapp-to', requirePermission('merchants'), async (req, res, next) => {
  try {
    const parsed = z
      .object({ phone: z.string().min(3), whatsappTo: optionalText })
      .safeParse(req.body);
    if (!parsed.success) throw HttpError.badRequest('phone required');
    res.json(await afterWrite(req, 'setWhatsappTo', parsed.data));
  } catch (err) {
    next(err);
  }
});

merchantsRouter.post('/ops/merchant/delete', requirePermission('merchants'), async (req, res, next) => {
  try {
    const parsed = z.object({ phone: z.string().min(3) }).safeParse(req.body);
    if (!parsed.success) throw HttpError.badRequest('phone required');
    res.json(await afterWrite(req, 'deleteMerchant', parsed.data));
  } catch (err) {
    next(err);
  }
});
