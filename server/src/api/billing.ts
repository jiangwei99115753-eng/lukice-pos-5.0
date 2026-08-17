import { Router } from 'express';
import { z } from 'zod';
import { getPool } from '../db/pool';
import { config } from '../core/config';
import { HttpError } from '../core/httpError';
import { requirePermission } from '../middleware/auth';
import { auditFromRequest } from '../audit/audit';
import { enqueueWa } from '../wa/outbox';
import { isWaSendEnabled } from '../wa/sendGate';
import { formatWaNotice, resolveShopWaLang } from '../wa/waCopy';
import { gasLoginAction } from '../ops/loginFix';
import { dedupeDevicesForAdmin } from '../ops/deviceList';
import { parseExpiresAtForGas } from '../ops/parseExpiresAt';
import { resolveMerchantPhone } from '../ops/resolveMerchantPhone';
import { applyAccountBillingInPg, isNoBillingSeatError } from '../ops/merchantPg';
import {
  BILLING_DATE_SQL,
  DEVICE_SHOP_SELECT_SQL,
  deviceShopJoinSql,
  shopBillingLateral,
} from '../ops/shopBillingSql';
import {
  BILLING_CONFIG_KEYS,
  ensureBillingConfig,
  planPreview,
  readBillingConfig,
  writeBillingConfig,
} from '../billing/config';

export const billingRouter = Router();

billingRouter.get('/ops/billing/seats', requirePermission('billing'), async (_req, res, next) => {
  try {
    const result = await getPool().query(
      `SELECT u.id AS user_id, u.phone, u.display_name,
              b.plan_status, b.expires_at, b.last_recharge_at, b.last_recharge_amount,
              b.total_paid, b.device_id, b.machine_no,
              ${BILLING_DATE_SQL},
              (
                SELECT COUNT(*)::int
                FROM devices d
                JOIN users x ON x.id = d.user_id
                WHERE COALESCE(d.pos_line, '5.0') = $1
                  AND COALESCE(NULLIF(x.owner_user_id, ''), x.id) = u.id
                  AND LOWER(COALESCE(d.device_status, '')) = 'approved'
                  AND COALESCE(d.device_id, '') <> ''
                  AND d.device_id !~* '^(diag|test|fake|placeholder)([-_]|$)'
              ) AS device_count
       FROM users u
       ${shopBillingLateral({ userIdSql: 'u.id', phoneSql: 'u.phone' })}
       WHERE COALESCE(u.pos_line, '5.0') = $1
         AND COALESCE(u.owner_user_id, '') = ''
         AND b.expires_at IS NOT NULL
       ORDER BY b.expires_at NULLS LAST, u.display_name, u.phone`,
      [config.sheets.writeLine],
    );
    res.json({ ok: true, seats: result.rows });
  } catch (err) {
    next(err);
  }
});

billingRouter.get('/ops/billing/expiry', requirePermission('billing'), async (req, res, next) => {
  try {
    const days = Math.min(30, Math.max(1, Number(req.query.days) || 7));
    const result = await getPool().query(
      `SELECT u.id AS user_id, u.phone, u.display_name, b.plan_status, b.expires_at, b.device_id,
              ${BILLING_DATE_SQL},
              COALESCE(NULLIF(w.whatsapp_to, ''), u.phone) AS whatsapp_to
       FROM users u
       ${shopBillingLateral({ userIdSql: 'u.id', phoneSql: 'u.phone' })}
       LEFT JOIN wa_targets w ON w.shop_key IN (u.id, COALESCE(u.phone, ''))
         AND w.enabled IS DISTINCT FROM false
       WHERE COALESCE(u.pos_line, '5.0') = $2
         AND COALESCE(u.owner_user_id, '') = ''
         AND b.expires_at IS NOT NULL
         AND b.expires_at <= now() + ($1 || ' days')::interval
       ORDER BY b.expires_at ASC`,
      [String(days), config.sheets.writeLine],
    );
    res.json({ ok: true, days, rows: result.rows });
  } catch (err) {
    next(err);
  }
});

billingRouter.get('/ops/billing/log', requirePermission('billing'), async (req, res, next) => {
  try {
    const limit = Math.min(300, Math.max(1, Number(req.query.limit) || 80));
    const phone = typeof req.query.phone === 'string' ? req.query.phone.trim() : '';
    const opType = typeof req.query.opType === 'string' ? req.query.opType.trim() : '';
    const result = await getPool().query(
      `SELECT id, user_id, phone, display_name, amount, days_added,
              expires_at_before, expires_at_after, operator_phone, note, created_at,
              device_id, machine_no, op_type
       FROM recharge_log
       WHERE COALESCE(pos_line, '5.0') = $4
         AND ($1::text = '' OR phone = $1)
         AND ($3::text = '' OR COALESCE(op_type,'') = $3)
       ORDER BY COALESCE(created_at, synced_at) DESC
       LIMIT $2`,
      [phone, limit, opType, config.sheets.writeLine],
    );
    res.json({ ok: true, rows: result.rows });
  } catch (err) {
    next(err);
  }
});

billingRouter.post('/ops/billing/expiry/notify', requirePermission('billing'), async (req, res, next) => {
  try {
    if (!req.admin) throw HttpError.unauthorized();
    const parsed = z.object({ phone: z.string().optional(), days: z.coerce.number().int().min(1).max(30).optional() }).safeParse(req.body ?? {});
    if (!parsed.success) throw HttpError.badRequest('invalid payload');
    const days = parsed.data.days ?? 7;
    const onlyPhone = String(parsed.data.phone || '').trim();
    const due = await getPool().query<{
      user_id: string;
      phone: string | null;
      display_name: string | null;
      expires_at: Date | null;
      expires_on: string | null;
      days_left: number | null;
      whatsapp_to: string | null;
    }>(
      `SELECT u.id AS user_id, u.phone, u.display_name, b.expires_at,
              ${BILLING_DATE_SQL},
              COALESCE(NULLIF(w.whatsapp_to, ''), u.phone) AS whatsapp_to
       FROM users u
       ${shopBillingLateral({ userIdSql: 'u.id', phoneSql: 'u.phone' })}
       INNER JOIN wa_targets w ON w.shop_key IN (u.id, COALESCE(u.phone, '')) AND w.send_expiry IS TRUE
         AND COALESCE(w.pos_line, '5.0') = $3
       WHERE COALESCE(u.pos_line, '5.0') = $3
         AND COALESCE(u.owner_user_id, '') = ''
         AND b.expires_at IS NOT NULL
         AND b.expires_at <= now() + ($1 || ' days')::interval
         AND ($2::text = '' OR u.phone = $2)`,
      [String(days), onlyPhone, config.sheets.writeLine],
    );
    let queued = 0;
    let skipped = 0;
    for (const row of due.rows) {
      const to = String(row.whatsapp_to || row.phone || '').trim();
      if (!to) {
        skipped += 1;
        continue;
      }
      const already = await getPool().query(
        `SELECT 1 FROM wa_outbox
         WHERE kind = 'expiry' AND to_phone = $1 AND created_at::date = CURRENT_DATE
         LIMIT 1`,
        [to],
      );
      if (already.rows[0]) {
        skipped += 1;
        continue;
      }
      const expiresAt = row.expires_on || (row.expires_at ? new Date(row.expires_at).toISOString().slice(0, 10) : '-');
      const lang = await resolveShopWaLang(row.user_id, to);
      const body = formatWaNotice(lang, 'expiry', {
        name: row.display_name || row.phone || '',
        phone: row.phone || '',
        expiresAt,
        daysLeft: row.days_left ?? '',
      });
      await enqueueWa({ toPhone: to, body, kind: 'expiry' });
      queued += 1;
    }
    await auditFromRequest(req, 'ops.expiryNotify', onlyPhone || 'all', { queued, skipped, days });
    res.json({ ok: true, queued, skipped, waQueued: Boolean((await isWaSendEnabled()) && queued) });
  } catch (err) {
    next(err);
  }
});

/** Devices for a merchant phone: owner + staff accounts, all machines. */
billingRouter.get('/ops/billing/devices', requirePermission('billing'), async (req, res, next) => {
  try {
    const phone = typeof req.query.phone === 'string' ? req.query.phone.trim() : '';
    if (phone.length < 3) throw HttpError.badRequest('phone required');
    const result = await getPool().query(
      `WITH seed AS (
         SELECT id, COALESCE(NULLIF(owner_user_id, ''), id) AS company_id
         FROM users
         WHERE COALESCE(pos_line, '5.0') = $2
           AND COALESCE(phone, '') ILIKE '%' || $1 || '%'
       ),
       companies AS (
         SELECT DISTINCT company_id FROM seed WHERE company_id IS NOT NULL AND company_id <> ''
       )
       SELECT d.id, d.user_id, d.phone, d.device_id, d.machine_no, d.model, d.platform,
              d.app_version, d.device_status, d.is_primary_device, d.last_validated_at,
              d.owner_user_id,
              ${DEVICE_SHOP_SELECT_SQL},
              b.expires_at, b.plan_status,
              ${BILLING_DATE_SQL}
       FROM devices d
       ${deviceShopJoinSql('$2')}
       ${shopBillingLateral({
         userIdSql: 'd.user_id',
         phoneSql: `COALESCE(NULLIF(d.phone, ''), u.phone)`,
         ownerIdSql: `COALESCE(NULLIF(u.owner_user_id, ''), u.id)`,
         ownerPhoneSql: 'o.phone',
       })}
       WHERE COALESCE(d.pos_line, '5.0') = $2
         AND COALESCE(d.device_id, '') <> ''
         AND (
           COALESCE(NULLIF(u.owner_user_id, ''), u.id) IN (SELECT company_id FROM companies)
           OR d.user_id IN (SELECT id FROM seed)
           OR COALESCE(d.owner_user_id, '') IN (SELECT company_id FROM companies)
           OR COALESCE(d.phone, '') ILIKE '%' || $1 || '%'
         )
       ORDER BY u.display_name NULLS LAST, d.phone, d.is_primary_device DESC NULLS LAST, d.machine_no`,
      [phone, config.sheets.writeLine],
    );
    res.json({ ok: true, phone, devices: dedupeDevicesForAdmin(result.rows) });
  } catch (err) {
    next(err);
  }
});

billingRouter.get('/ops/billing/config', requirePermission('billing'), async (req, res, next) => {
  try {
    if (!req.admin) throw HttpError.unauthorized();
    const config = await ensureBillingConfig();
    res.json({ ok: true, config, plans: planPreview(config) });
  } catch (err) {
    next(err);
  }
});

billingRouter.patch('/ops/billing/config', requirePermission('billing'), async (req, res, next) => {
  try {
    if (!req.admin) throw HttpError.unauthorized();
    const parsed = z.record(z.string(), z.union([z.string(), z.number()])).safeParse(req.body?.config ?? req.body);
    if (!parsed.success) throw HttpError.badRequest('config map required');
    const entries: Record<string, string> = {};
    for (const [k, v] of Object.entries(parsed.data)) {
      if (BILLING_CONFIG_KEYS.includes(k)) entries[k] = String(v);
    }
    const config = await writeBillingConfig(entries);
    let sheetSynced = false;
    try {
      await gasLoginAction('setAdminConfig', { entries: config }, req.admin);
      sheetSynced = true;
    } catch {
      // Admin SoT is PG. Sheet sync is best-effort for merchant grace/trial.
    }
    await auditFromRequest(req, 'ops.billingConfig', undefined, { ...entries, sheetSynced });
    res.json({ ok: true, config, plans: planPreview(config), sheetSynced });
  } catch (err) {
    next(err);
  }
});

billingRouter.post('/ops/billing/adjust', requirePermission('billing'), async (req, res, next) => {
  try {
    if (!req.admin) throw HttpError.unauthorized();
    const parsed = z
      .object({
        phone: z.string().min(3),
        deviceId: z.string().optional(),
        days: z.preprocess(
          (v) => (v === '' || v === undefined || v === null ? undefined : v),
          z.coerce.number().optional(),
        ),
        expiresAt: z.string().optional(),
        note: z.string().optional(),
      })
      .safeParse(req.body);
    if (!parsed.success) throw HttpError.badRequest('phone + days or expiresAt required');
    const p = parsed.data;
    const expiresAt = parseExpiresAtForGas(p.expiresAt);
    if (p.days == null && !expiresAt) throw HttpError.badRequest('days or expiresAt required');
    const merchant = await resolveMerchantPhone(p.phone);
    const payload = { ...p, phone: merchant.phone, expiresAt };
    let data: unknown;
    try {
      data = await gasLoginAction('adjustBilling', payload, req.admin);
    } catch (err) {
      if (!isNoBillingSeatError(err) || String(p.deviceId || '').trim()) throw err;
      data = await applyAccountBillingInPg({
        userId: merchant.id,
        phone: merchant.phone,
        displayName: merchant.displayName,
        expiresAt,
        daysAdded: p.days,
        note: p.note || 'admin-adjust',
        opType: 'adjust',
      });
    }
    await auditFromRequest(req, 'ops.adjustBilling', merchant.phone, payload);
    res.json({ ok: true, data });
  } catch (err) {
    next(err);
  }
});
