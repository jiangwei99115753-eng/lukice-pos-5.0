import { Router, type Request, type Response } from 'express';
import { z } from 'zod';
import { HttpError } from '../core/httpError';
import { config } from '../core/config';
import { requireAdmin, requirePermission, requireSuper } from '../middleware/auth';
import { auditFromRequest } from '../audit/audit';
import { getSheetHealth } from '../ops/sheetHealth';
import { getMismatchReport } from '../ops/mismatch';
import { enableDeviceLogin, gasLoginAction } from '../ops/loginFix';
import { classifyLoginRepairList, filterValidRepairs, type LoginRepairRow } from '../ops/loginRepair';
import { getAppUpdateLinks } from '../ops/appUpdates';
import { isWaSendEnabled } from '../wa/sendGate';
import { enqueueLocalizedShopWa } from '../wa/shopGate';
import { getPool } from '../db/pool';
import { readBillingConfig, resolveRechargePlanFromConfig } from '../billing/config';
import { normalizeRechargeDeviceIds } from '../billing/devices';
import { dedupeDevicesForAdmin } from '../ops/deviceList';
import { summarizeMerchantQuota, type QuotaStaffRow, type QuotaUserRow } from '../ops/quotaLookup';
import { resolveMerchantPhone } from '../ops/resolveMerchantPhone';
import { applyAccountBillingInPg, isNoBillingSeatError } from '../ops/merchantPg';
import {
  BILLING_DATE_SQL,
  DEVICE_SHOP_SELECT_SQL,
  deviceShopJoinSql,
  shopBillingLateral,
} from '../ops/shopBillingSql';
import { buildErrorExport } from '../ops/errorExport';

export const opsRouter = Router();

function readServerSecret(req: Request): string {
  const header = req.headers['x-lukice-server-secret'];
  if (typeof header === 'string' && header.trim()) {
    return header.trim();
  }
  return '';
}

/** Local Mac/Ubuntu pull: same secret as GAS write bridge. */
function requireServerSecret(req: Request): void {
  const expected = config.gas.sharedSecret.trim();
  if (!expected) {
    throw HttpError.internal('GAS_SERVER_SHARED_SECRET not configured');
  }
  if (readServerSecret(req) !== expected) {
    throw HttpError.unauthorized('invalid server secret');
  }
}

opsRouter.get('/ops/errors/export', async (req, res, next) => {
  try {
    requireServerSecret(req);
    const days = Number(req.query.days ?? 14) || 14;
    const limit = Number(req.query.limit ?? 200) || 200;
    const payload = await buildErrorExport({ days, limit });
    res.json({ ok: true, ...payload });
  } catch (err) {
    next(err);
  }
});

opsRouter.get('/ops/alerts', requireAdmin(), async (_req, res, next) => {
  try {
    const [sheet, mismatch, posErr] = await Promise.all([
      getSheetHealth(),
      getMismatchReport(),
      getPool().query<{ n: number }>(
        `SELECT COUNT(*)::int AS n FROM error_events
         WHERE source = 'gas' AND at >= now() - interval '24 hours'`,
      ),
    ]);
    const alerts: Array<{ severity: 'info' | 'warning' | 'error'; code: string; message: string }> = [];
    if (sheet.status === 'disconnected') {
      alerts.push({ severity: 'error', code: 'sheet_disconnected', message: sheet.message });
    } else if (sheet.status === 'error' || sheet.status === 'stale') {
      alerts.push({ severity: 'warning', code: `sheet_${sheet.status}`, message: sheet.message });
    } else if (sheet.status === 'slow') {
      alerts.push({ severity: 'warning', code: 'sheet_slow', message: sheet.message });
    }
    if (mismatch.totals.pendingDevices > 0) {
      alerts.push({
        severity: 'warning',
        code: 'devices_pending',
        message: `${mismatch.totals.pendingDevices} 台设备待批准（登录会卡住）`,
      });
    }
    if (mismatch.totals.lockedDevices > 0) {
      alerts.push({
        severity: 'warning',
        code: 'devices_locked',
        message: `${mismatch.totals.lockedDevices} 台设备已锁定`,
      });
    }
    const posErrN = Number(posErr.rows[0]?.n || 0);
    if (posErrN > 0) {
      alerts.push({
        severity: posErrN >= 20 ? 'error' : 'warning',
        code: 'pos_errors',
        message: `近24小时商户报错 ${posErrN} 条（Sheet _PosAudit → 审计/报错记录）`,
      });
    }
    res.json({
      ok: true,
      sheet,
      mismatch,
      alerts,
    });
  } catch (err) {
    next(err);
  }
});

function digitsOnly(phone: string): string {
  return String(phone || '').replace(/\D/g, '');
}

/** Shop phone (snippet OK, server resolves unique match) and/or hardware deviceId. */
const phoneSchema = z
  .object({
    phone: z.string().optional(),
    deviceId: z.string().optional(),
  })
  .superRefine((val, ctx) => {
    const phone = String(val.phone || '').trim();
    const deviceId = String(val.deviceId || '').trim();
    if (!phone && !deviceId) {
      ctx.addIssue({ code: z.ZodIssueCode.custom, message: 'phone or deviceId required' });
      return;
    }
    if (phone && digitsOnly(phone).length < 4 && phone.replace(/[^a-z0-9]/gi, '').length < 5) {
      ctx.addIssue({
        code: z.ZodIssueCode.custom,
        message: 'phone too short — use full number or deviceId',
      });
    }
  });

async function runLoginOp(
  req: Request,
  res: Response,
  action: string,
  payload: Record<string, unknown>,
  waKind?: string,
) {
  if (!req.admin) throw HttpError.unauthorized();
  const data = await gasLoginAction(action, payload, req.admin);
  await auditFromRequest(req, `ops.${action}`, payload.phone ? String(payload.phone) : undefined, data);
  let shopQueued = false;
  if (waKind && payload.phone) {
    try {
      shopQueued = await enqueueLocalizedShopWa({
        toPhone: String(payload.phone),
        kind: waKind || 'confirm',
        vars: { phone: String(payload.phone), detail: waKind },
      });
    } catch {
      // non-blocking
    }
  }
  res.json({ ok: true, data, waQueued: Boolean((await isWaSendEnabled()) && shopQueued) });
}

opsRouter.post('/ops/login/unlock', requirePermission('devices'), async (req, res, next) => {
  try {
    const parsed = phoneSchema.safeParse(req.body);
    if (!parsed.success) throw HttpError.badRequest('full phone or deviceId required');
    const deviceId = String(parsed.data.deviceId || '').trim();
    if (!deviceId) throw HttpError.badRequest('deviceId required; unlocking all machines for a phone is disabled');
    await runLoginOp(
      req,
      res,
      'unlockDevice',
      { phone: String(parsed.data.phone || '').trim(), deviceId },
      'unlock',
    );
  } catch (err) {
    next(err);
  }
});

opsRouter.get('/ops/login/repair/preview', requireSuper(), async (req, res, next) => {
  try {
    const q = typeof req.query.phone === 'string' ? req.query.phone.trim() : '';
    const line = config.sheets.writeLine;
    const digits = digitsOnly(q);
    let phoneFilter = '';
    if (digits.length >= 4) {
      try {
        phoneFilter = (await resolveMerchantPhone(q)).phone;
      } catch {
        phoneFilter = q;
      }
    } else if (q) {
      phoneFilter = q;
    }
    const result = await getPool().query<LoginRepairRow>(
      `SELECT d.device_id, d.user_id, d.phone, d.device_status, d.lock_status, d.fail_count,
              d.model, d.machine_no, u.display_name
       FROM devices d
       LEFT JOIN users u ON u.id = d.user_id
       WHERE COALESCE(d.pos_line, '5.0') = $2
         AND ($1::text = '' OR COALESCE(d.phone,'') ILIKE '%' || $1 || '%'
              OR regexp_replace(COALESCE(d.phone,''), '\\D', '', 'g') LIKE '%' || regexp_replace($1, '\\D', '', 'g') || '%'
              OR COALESCE(u.display_name,'') ILIKE '%' || $1 || '%'
              OR COALESCE(d.device_id,'') ILIKE '%' || $1 || '%')
       ORDER BY d.phone, d.device_id`,
      [phoneFilter, line],
    );
    const items = classifyLoginRepairList(dedupeDevicesForAdmin(result.rows));
    res.json({
      ok: true,
      phone: phoneFilter,
      scanned: result.rows.length,
      items,
      note: '不会全网开锁。管理员锁机不在此列表，请用「解锁登录」。待批准默认不勾。',
    });
  } catch (err) {
    next(err);
  }
});

opsRouter.post('/ops/login/repair', requireSuper(), async (req, res, next) => {
  try {
    const parsed = z
      .object({
        repairs: z
          .array(
            z.object({
              deviceId: z.string().min(1),
              phone: z.string().optional(),
              action: z.enum(['unlock', 'revoke', 'approve']),
            }),
          )
          .min(1)
          .max(50),
      })
      .safeParse(req.body);
    if (!parsed.success) throw HttpError.badRequest('select devices first; network-wide repair is disabled');
    const line = config.sheets.writeLine;
    const ids = [...new Set(parsed.data.repairs.map((r) => r.deviceId))];
    const current = await getPool().query<LoginRepairRow>(
      `SELECT d.device_id, d.user_id, d.phone, d.device_status, d.lock_status, d.fail_count,
              d.model, d.machine_no, u.display_name
       FROM devices d
       LEFT JOIN users u ON u.id = d.user_id
       WHERE COALESCE(d.pos_line, '5.0') = $2
         AND d.device_id = ANY($1::text[])`,
      [ids, line],
    );
    const { repairs, skipped } = filterValidRepairs(
      parsed.data.repairs,
      classifyLoginRepairList(dedupeDevicesForAdmin(current.rows)),
    );
    if (!repairs.length) {
      throw HttpError.badRequest(skipped[0]?.reason || 'no valid devices to repair');
    }
    const data = await gasLoginAction(
      'repair50Login',
      { repairs },
      req.admin,
    );
    await auditFromRequest(req, 'ops.repair50Login', repairs.map((r) => r.phone).filter(Boolean)[0], {
      count: repairs.length,
      repairs,
      skipped,
      data,
    });
    res.json({ ok: true, data, skipped, count: repairs.length });
  } catch (err) {
    next(err);
  }
});

opsRouter.post('/ops/login/approve', requirePermission('devices'), async (req, res, next) => {
  try {
    const parsed = phoneSchema.safeParse(req.body);
    if (!parsed.success) throw HttpError.badRequest('full phone or deviceId required');
    const deviceId = String(parsed.data.deviceId || '').trim();
    if (!deviceId) throw HttpError.badRequest('deviceId required; approving all pending for a phone is disabled');
    await runLoginOp(
      req,
      res,
      'approveDevice',
      { phone: String(parsed.data.phone || '').trim(), deviceId },
      'confirm',
    );
  } catch (err) {
    next(err);
  }
});

opsRouter.post('/ops/login/revoke', requirePermission('devices'), async (req, res, next) => {
  try {
    const parsed = phoneSchema.safeParse(req.body);
    if (!parsed.success) throw HttpError.badRequest('full phone or deviceId required');
    const deviceId = String(parsed.data.deviceId || '').trim();
    if (!deviceId) throw HttpError.badRequest('deviceId required; revoking all machines for a phone is disabled');
    await runLoginOp(req, res, 'revokeDevice', {
      phone: String(parsed.data.phone || '').trim(),
      deviceId,
    });
  } catch (err) {
    next(err);
  }
});

opsRouter.post('/ops/login/enable', requirePermission('devices'), async (req, res, next) => {
  try {
    const parsed = z
      .object({ phone: z.string().min(6), deviceId: z.string().min(1) })
      .safeParse(req.body);
    if (!parsed.success) throw HttpError.badRequest('phone + deviceId required');
    if (!req.admin) throw HttpError.unauthorized();
    const data = await enableDeviceLogin(parsed.data.phone, parsed.data.deviceId, req.admin);
    await auditFromRequest(req, 'ops.enableDevice', parsed.data.phone, data);
    let shopQueued = false;
    try {
      shopQueued = await enqueueLocalizedShopWa({
        toPhone: parsed.data.phone,
        kind: 'confirm',
        vars: { phone: parsed.data.phone, detail: 'enable' },
      });
    } catch {
      // non-blocking
    }
    res.json({ ok: true, data, waQueued: Boolean((await isWaSendEnabled()) && shopQueued) });
  } catch (err) {
    next(err);
  }
});

opsRouter.post('/ops/login/lock', requirePermission('devices'), async (req, res, next) => {
  try {
    const parsed = phoneSchema.safeParse(req.body);
    if (!parsed.success) throw HttpError.badRequest('full phone or deviceId required');
    const deviceId = String(parsed.data.deviceId || '').trim();
    if (!deviceId) throw HttpError.badRequest('deviceId required; locking all machines for a phone is disabled');
    await runLoginOp(
      req,
      res,
      'lockDevice',
      { phone: String(parsed.data.phone || '').trim(), deviceId },
      'device_lock',
    );
  } catch (err) {
    next(err);
  }
});

opsRouter.get('/ops/quota', requirePermission('devices'), async (req, res, next) => {
  try {
    const phone = typeof req.query.phone === 'string' ? req.query.phone.trim() : '';
    if (digitsOnly(phone).length < 4) throw HttpError.badRequest('full phone required');
    const merchant = await resolveMerchantPhone(phone);
    const line = config.sheets.writeLine;
    const users = await getPool().query<QuotaUserRow>(
      `SELECT id, phone, display_name, role, user_status, owner_user_id,
              COALESCE(max_extra_devices, 0)::int AS max_extra_devices,
              COALESCE(max_extra_staff, 0)::int AS max_extra_staff
       FROM users
       WHERE COALESCE(pos_line, '5.0') = $2
         AND (
           phone = $1
           OR id = $3
           OR regexp_replace(COALESCE(phone, ''), '\\D', '', 'g') = regexp_replace($1, '\\D', '', 'g')
         )
       ORDER BY
         CASE
           WHEN phone = $1 THEN 0
           WHEN id = $3 THEN 1
           ELSE 2
         END,
         owner_user_id NULLS FIRST
       LIMIT 8`,
      [merchant.phone, line, merchant.id],
    );
    const user = users.rows[0];
    if (!user) throw HttpError.notFound('user not found');
    const ownerId = String(user.owner_user_id || '').trim() || user.id;
    let owner: QuotaUserRow = user;
    if (ownerId !== user.id) {
      const owners = await getPool().query<QuotaUserRow>(
        `SELECT id, phone, display_name, role, user_status, owner_user_id,
                COALESCE(max_extra_devices, 0)::int AS max_extra_devices,
                COALESCE(max_extra_staff, 0)::int AS max_extra_staff
         FROM users WHERE id = $1 LIMIT 1`,
        [ownerId],
      );
      if (owners.rows[0]) owner = owners.rows[0];
    }
    const [devices, staff] = await Promise.all([
      getPool().query(
        `SELECT id, user_id, phone, device_id, machine_no, model, platform,
                app_version, device_status, is_primary_device, last_validated_at
         FROM devices
         WHERE COALESCE(pos_line, '5.0') = $2
           AND (
             user_id = $1
             OR owner_user_id = $1
             OR phone = $3
             OR user_id IN (SELECT id FROM users WHERE owner_user_id = $1 AND COALESCE(pos_line, '5.0') = $2)
           )`,
        [user.id, line, user.phone || phone],
      ),
      getPool().query<QuotaStaffRow>(
        `SELECT id, phone, display_name, role, job_title, user_status
         FROM users
         WHERE owner_user_id = $1
           AND COALESCE(pos_line, '5.0') = $2`,
        [ownerId, line],
      ),
    ]);
    res.json({ ok: true, ...summarizeMerchantQuota(user, devices.rows, staff.rows, owner) });
  } catch (err) {
    next(err);
  }
});

opsRouter.post('/ops/login/quota', requirePermission('devices'), async (req, res, next) => {
  try {
    const parsed = z
      .object({
        phone: z.string().min(4),
        maxExtraDevices: z.coerce.number().int().min(0).optional(),
        maxExtraStaff: z.coerce.number().int().min(0).optional(),
      })
      .safeParse(req.body);
    if (!parsed.success) throw HttpError.badRequest('phone + quota required');
    await runLoginOp(req, res, 'setQuota', parsed.data, 'confirm');
  } catch (err) {
    next(err);
  }
});

opsRouter.post('/ops/login/user-status', requirePermission('merchants'), async (req, res, next) => {
  try {
    const parsed = z
      .object({ phone: z.string().min(3), status: z.enum(['active', 'disabled']) })
      .safeParse(req.body);
    if (!parsed.success) throw HttpError.badRequest('phone + status required');
    await runLoginOp(
      req,
      res,
      'setUserStatus',
      parsed.data,
      parsed.data.status === 'disabled' ? 'account_lock' : 'confirm',
    );
  } catch (err) {
    next(err);
  }
});

opsRouter.post('/ops/device/set-primary', requirePermission('devices'), async (req, res, next) => {
  try {
    const parsed = z
      .object({ phone: z.string().min(3), deviceId: z.string().min(1) })
      .safeParse(req.body);
    if (!parsed.success) throw HttpError.badRequest('phone + deviceId required');
    await runLoginOp(req, res, 'setPrimaryDevice', parsed.data, 'confirm');
  } catch (err) {
    next(err);
  }
});

opsRouter.post('/ops/device/unbind', requirePermission('devices'), async (req, res, next) => {
  try {
    const parsed = z
      .object({ phone: z.string().min(3), deviceId: z.string().min(1) })
      .safeParse(req.body);
    if (!parsed.success) throw HttpError.badRequest('phone + deviceId required');
    await runLoginOp(req, res, 'unbindDevice', parsed.data);
  } catch (err) {
    next(err);
  }
});

opsRouter.post('/ops/login/recharge', requirePermission('billing'), async (req, res, next) => {
  try {
    if (!req.admin) throw HttpError.unauthorized();
    const parsed = z
      .object({
        phone: z.string().min(3),
        plan: z.enum(['month', 'year', 'custom']).optional(),
        months: z.coerce.number().optional(),
        amount: z.coerce.number().optional(),
        days: z.coerce.number().optional(),
        deviceId: z.string().optional(),
        deviceIds: z.union([z.array(z.string()), z.string()]).optional(),
      })
      .safeParse(req.body);
    if (!parsed.success) throw HttpError.badRequest('phone required');
    const resolved = resolveRechargePlanFromConfig(await readBillingConfig(), {
      plan: parsed.data.plan === 'year' ? 'year' : 'month',
      months: parsed.data.months,
      amount: parsed.data.amount,
      days: parsed.data.days,
    });
    const merchant = await resolveMerchantPhone(parsed.data.phone);
    const deviceIds = normalizeRechargeDeviceIds({
      deviceId: parsed.data.deviceId,
      deviceIds: parsed.data.deviceIds,
    });
    const results: unknown[] = [];
    for (const did of deviceIds) {
      let phone = merchant.phone;
      if (did) {
        const row = await getPool().query<{ phone: string | null }>(
          `SELECT COALESCE(NULLIF(d.phone, ''), u.phone) AS phone
           FROM devices d
           LEFT JOIN users u ON u.id = d.user_id
           WHERE d.device_id = $1
             AND COALESCE(d.pos_line, '5.0') = $2
             AND (
               $3::text = '' OR COALESCE(NULLIF(d.phone, ''), u.phone) = $3
               OR u.phone = $3 OR u.id = $3
             )
           LIMIT 1`,
          [did, config.sheets.writeLine, merchant.phone],
        );
        if (row.rows[0]?.phone) phone = String(row.rows[0].phone);
      }
      try {
        results.push(
          await gasLoginAction(
            'rechargeMerchant',
            {
              phone,
              deviceId: did || undefined,
              months: resolved.months,
              amount: resolved.amount,
              days: resolved.daysAdded,
              daysAdded: resolved.daysAdded,
            },
            req.admin,
          ),
        );
      } catch (err) {
        if (did || !isNoBillingSeatError(err)) throw err;
        results.push(
          await applyAccountBillingInPg({
            userId: merchant.id,
            phone: merchant.phone,
            displayName: merchant.displayName,
            daysAdded: resolved.daysAdded,
            amount: resolved.amount,
            note: 'admin-recharge',
            opType: 'recharge',
          }),
        );
      }
    }
    await auditFromRequest(req, 'ops.rechargeMerchant', merchant.phone, {
      count: results.length,
      deviceIds,
      months: resolved.months,
      amount: resolved.amount,
    });
    let shopQueued = false;
    try {
      shopQueued = await enqueueLocalizedShopWa({
        toPhone: merchant.phone,
        kind: 'recharge',
        vars: { phone: merchant.phone, count: results.length },
      });
    } catch {
      // non-blocking
    }
    res.json({
      ok: true,
      count: results.length,
      results,
      data: results[0] ?? null,
      waQueued: Boolean((await isWaSendEnabled()) && results.length && shopQueued),
    });
  } catch (err) {
    next(err);
  }
});

opsRouter.post('/ops/device/disable', requirePermission('devices'), async (req, res, next) => {
  try {
    const parsed = z.object({ phone: z.string().min(3), deviceId: z.string().min(1) }).safeParse(req.body);
    if (!parsed.success) throw HttpError.badRequest('phone + deviceId required');
    await runLoginOp(req, res, 'disableDeviceSoft', parsed.data, 'device_lock');
  } catch (err) {
    next(err);
  }
});

opsRouter.get('/ops/devices', requirePermission('devices'), async (req, res, next) => {
  try {
    const status = typeof req.query.status === 'string' ? req.query.status.trim().toLowerCase() : '';
    const q = typeof req.query.q === 'string' ? req.query.q.trim() : '';
    const result = await getPool().query(
      `SELECT d.id, d.user_id, d.phone, d.device_id, d.machine_no, d.model, d.platform,
              d.app_version, d.device_status, d.lock_status, d.fail_count,
              d.is_primary_device, d.last_validated_at,
              ${DEVICE_SHOP_SELECT_SQL},
              b.expires_at, b.plan_status,
              ${BILLING_DATE_SQL}
       FROM devices d
       ${deviceShopJoinSql('$3')}
       ${shopBillingLateral({
         userIdSql: 'd.user_id',
         phoneSql: `COALESCE(NULLIF(d.phone, ''), u.phone)`,
         ownerIdSql: `COALESCE(NULLIF(u.owner_user_id, ''), u.id)`,
         ownerPhoneSql: 'o.phone',
       })}
       WHERE COALESCE(d.pos_line, '5.0') = $3
         AND ($1::text = '' OR LOWER(COALESCE(d.device_status,'')) = $1)
         AND ($2::text = '' OR COALESCE(d.phone,'') ILIKE '%' || $2 || '%'
              OR COALESCE(u.display_name,'') ILIKE '%' || $2 || '%'
              OR COALESCE(o.display_name,'') ILIKE '%' || $2 || '%'
              OR COALESCE(o.phone,'') ILIKE '%' || $2 || '%'
              OR COALESCE(d.device_id,'') ILIKE '%' || $2 || '%'
              OR COALESCE(d.model,'') ILIKE '%' || $2 || '%')
       ORDER BY
         CASE LOWER(COALESCE(d.device_status,''))
           WHEN 'pending' THEN 0 WHEN 'locked' THEN 1 WHEN 'disabled' THEN 2 ELSE 3
         END,
         d.is_primary_device DESC NULLS LAST,
         o.display_name, u.display_name, d.machine_no`,
      [status, q, config.sheets.writeLine],
    );
    res.json({ ok: true, devices: dedupeDevicesForAdmin(result.rows) });
  } catch (err) {
    next(err);
  }
});

opsRouter.post('/ops/device/enable-soft', requirePermission('devices'), async (req, res, next) => {
  try {
    const parsed = z.object({ phone: z.string().min(3), deviceId: z.string().min(1) }).safeParse(req.body);
    if (!parsed.success) throw HttpError.badRequest('phone + deviceId required');
    await runLoginOp(req, res, 'enableDeviceSoft', parsed.data, 'confirm');
  } catch (err) {
    next(err);
  }
});

opsRouter.get('/ops/updates', requirePermission('system'), async (req, res, next) => {
  try {
    if (!req.admin) throw HttpError.unauthorized();
    res.json({ ok: true, ...getAppUpdateLinks() });
  } catch (err) {
    next(err);
  }
});
