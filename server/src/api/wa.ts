import express, { Router } from 'express';
import { z } from 'zod';
import { config } from '../core/config';
import { HttpError } from '../core/httpError';
import { requireAnyPermission, requirePermission } from '../middleware/auth';
import { getPool } from '../db/pool';
import { auditFromRequest } from '../audit/audit';
import { getWaHealth, getWaQr, sendWhatsApp } from '../wa/gateway';
import { gasLoginAction } from '../ops/loginFix';
import { getOperatorWaLinked, resolveWaSender, setOperatorWaLinked } from '../wa/sender';
import { enqueueWa } from '../wa/outbox';
import { getWaReminderGate, invalidateWaSendGate, isWaSendEnabled } from '../wa/sendGate';
import { queueShopReports } from '../wa/reportQueue';
import { buildTargetReportText } from '../reports/waReportText';
import { resolveShopWaLang } from '../wa/waCopy';
import {
  lookupShopFlags,
  shopSubscribes,
  WA_CATEGORY_LABELS,
  waKindCategory,
} from '../wa/shopGate';
import { handleWaInbound } from '../wa/inboundDispatch';
import { inboundSecretMatches, isWaInboundConfigured } from '../wa/inboundApprove';

export const waRouter = Router();

/** Bridge-only: QR 批准 或 `开户&店名&电话&类型` 开商户。 */
waRouter.post('/wa/inbound', express.json({ limit: '16mb' }), async (req, res, next) => {
  try {
    if (!isWaInboundConfigured()) throw HttpError.forbidden('WA inbound disabled');
    const secret = String(req.get('X-Wa-Inbound-Secret') || req.get('X-Bridge-Token') || '').trim();
    if (!inboundSecretMatches(secret)) throw HttpError.unauthorized();
    const result = await handleWaInbound({
      from: String(req.body?.from || ''),
      fromPhone: String(req.body?.fromPhone || req.body?.from || ''),
      fromMe: req.body?.fromMe === true,
      caption: String(req.body?.caption || ''),
      text: String(req.body?.text || ''),
      imageBase64: String(req.body?.imageBase64 || req.body?.image || ''),
      mimetype: String(req.body?.mimetype || ''),
    });
    res.json(result);
  } catch (err) {
    next(err);
  }
});

waRouter.get('/wa/status', requirePermission('whatsapp'), async (req, res, next) => {
  try {
    if (!config.wa.gatewayUrl) {
      throw HttpError.upstream('WA_GATEWAY_URL not set');
    }
    const liveBridge = config.wa.usesLive40Bridge || config.wa.shareLiveBridge;
    const canLinkOwnWa =
      !liveBridge &&
      Boolean(req.admin && !req.admin.isSuper && req.admin.permissions.includes('whatsapp'));
    const [health, sender, gate, operatorWaLinked] = await Promise.all([
      getWaHealth(),
      resolveWaSender(req.admin),
      getWaReminderGate(),
      canLinkOwnWa && req.admin ? getOperatorWaLinked(req.admin.userId) : Promise.resolve(false),
    ]);
    res.json({
      ok: true,
      enabled: gate.sendEnabled,
      sendEnabled: gate.sendEnabled,
      gatewayConfigured: Boolean(config.wa.gatewayUrl),
      sender,
      operatorWaLinked,
      canLinkOwnWa,
      waReady: health.waReady,
      hasQr: health.hasQr,
      lastError: health.lastError,
      reportScheduler: health.reportScheduler ?? null,
      reportTimeZone: health.reportTimeZone ?? null,
      bridgeOk: health.ok,
      logoutDisabled: true,
      shareLiveBridge: config.wa.shareLiveBridge,
      usesLive40Bridge: config.wa.usesLive40Bridge,
    });
  } catch (err) {
    next(err);
  }
});

/** 禁止 logout 现网桥，避免掐断 2.0/4.0 日报。 */
waRouter.post('/wa/logout', requirePermission('whatsapp'), (_req, _res, next) => {
  next(HttpError.forbidden('WhatsApp logout is disabled so 2.0/4.0 live bridge stays up'));
});

/** 独立桥才允许业务员声明自己的 WA。现网共用桥禁用。 */
waRouter.post('/wa/sender-link', requirePermission('whatsapp'), async (req, res, next) => {
  try {
    if (!req.admin) throw HttpError.unauthorized();
    if (config.wa.usesLive40Bridge || config.wa.shareLiveBridge) {
      throw HttpError.forbidden('现网共用桥只有超管会话，不能改发信身份');
    }
    if (req.admin.isSuper) throw HttpError.badRequest('super always uses super WhatsApp');
    const parsed = z.object({ linked: z.boolean() }).safeParse(req.body);
    if (!parsed.success) throw HttpError.badRequest('linked required');
    const ok = await setOperatorWaLinked(req.admin.userId, parsed.data.linked);
    if (!ok) throw HttpError.notFound('operator not found');
    await auditFromRequest(req, 'wa.senderLink', req.admin.userId, parsed.data);
    const sender = await resolveWaSender(req.admin);
    res.json({ ok: true, linked: parsed.data.linked, sender });
  } catch (err) {
    next(err);
  }
});

waRouter.get('/wa/qr', requirePermission('whatsapp'), async (req, res, next) => {
  try {
    if (!config.wa.gatewayUrl) {
      throw HttpError.upstream('WA_GATEWAY_URL not set');
    }
    const [qr, sender] = await Promise.all([getWaQr(), resolveWaSender(req.admin)]);
    res.json({
      ok: true,
      alreadyLinked: qr.alreadyLinked,
      mime: qr.mime ?? null,
      dataUrl: qr.dataUrl ?? null,
      sender,
    });
  } catch (err) {
    next(err);
  }
});

waRouter.get('/wa/outbox', requirePermission('whatsapp'), async (req, res, next) => {
  try {
    const limit = Math.min(200, Math.max(1, Number(req.query.limit) || 80));
    const result = await getPool().query(
      `SELECT id, created_at, to_phone, body, kind, status, attempts, last_error, sent_at, is_test
       FROM wa_outbox
       ORDER BY id DESC
       LIMIT $1`,
      [limit],
    );
    res.json({ ok: true, rows: result.rows });
  } catch (err) {
    next(err);
  }
});

waRouter.post('/wa/outbox/:id/retry', requirePermission('whatsapp'), async (req, res, next) => {
  try {
    const id = Number(req.params.id);
    if (!Number.isFinite(id) || id <= 0) throw HttpError.badRequest('invalid id');
    const updated = await getPool().query(
      `UPDATE wa_outbox
       SET status = 'pending', attempts = 0, last_error = NULL
       WHERE id = $1 AND status = 'failed'
       RETURNING id, status, attempts`,
      [id],
    );
    if (!updated.rows[0]) throw HttpError.notFound('outbox row not found or not failed');
    await auditFromRequest(req, 'wa.outbox.retry', String(id), updated.rows[0]);
    res.json({ ok: true, row: updated.rows[0] });
  } catch (err) {
    next(err);
  }
});

waRouter.get('/wa/templates', requirePermission('whatsapp'), async (_req, res, next) => {
  try {
    const result = await getPool().query(
      `SELECT kind, title, body, updated_at FROM wa_templates ORDER BY kind`,
    );
    res.json({ ok: true, templates: result.rows });
  } catch (err) {
    next(err);
  }
});

waRouter.patch('/wa/templates/:kind', requirePermission('whatsapp'), async (req, res, next) => {
  try {
    const parsed = z.object({ title: z.string().optional(), body: z.string().min(1) }).safeParse(req.body);
    if (!parsed.success) throw HttpError.badRequest('body required');
    const kind = String(req.params.kind || '').trim();
    const updated = await getPool().query(
      `UPDATE wa_templates
       SET title = COALESCE($2, title), body = $3, updated_at = now()
       WHERE kind = $1
       RETURNING kind, title, body, updated_at`,
      [kind, parsed.data.title ?? null, parsed.data.body],
    );
    if (!updated.rows[0]) throw HttpError.notFound('template not found');
    await auditFromRequest(req, 'wa.template.update', kind, parsed.data);
    res.json({ ok: true, template: updated.rows[0] });
  } catch (err) {
    next(err);
  }
});

waRouter.post('/wa/test-send', requirePermission('whatsapp'), async (req, res, next) => {
  try {
    if (!(await isWaSendEnabled())) {
      throw HttpError.forbidden('提醒发送已关（管理端总开关）');
    }
    const parsed = z
      .object({
        to: z.string().min(3),
        body: z.string().optional(),
        kind: z.string().optional(),
      })
      .safeParse(req.body);
    if (!parsed.success) throw HttpError.badRequest('to required');
    const kind = (parsed.data.kind || 'test').trim() || 'test';
    const cat = waKindCategory(kind);
    if (cat) {
      const shop = await lookupShopFlags(parsed.data.to);
      if (shop && !shopSubscribes(shop, kind)) {
        throw HttpError.forbidden(`该店未订阅「${WA_CATEGORY_LABELS[cat]}」`);
      }
    }
    let text = parsed.data.body?.trim() || '';
    if (!text && parsed.data.kind) {
      const tpl = await getPool().query<{ body: string }>(
        'SELECT body FROM wa_templates WHERE kind = $1',
        [parsed.data.kind],
      );
      text = tpl.rows[0]?.body || '';
    }
    if (!text) text = `Lukice POS 试发（${new Date().toISOString()}）`;
    const id = await enqueueWa({
      toPhone: parsed.data.to,
      body: text,
      kind,
      isTest: true,
    });
    const sent = await sendWhatsApp(parsed.data.to, text, kind);
    if (sent.ok) {
      await getPool().query(
        `UPDATE wa_outbox SET status='sent', sent_at=now(), attempts=attempts+1 WHERE id=$1`,
        [id],
      );
    } else {
      await getPool().query(
        `UPDATE wa_outbox SET attempts=attempts+1, last_error=$2, status='failed' WHERE id=$1`,
        [id, sent.error || 'send failed'],
      );
    }
    await auditFromRequest(req, 'wa.test_send', parsed.data.to, { ok: sent.ok, id, kind });
    res.json({ ok: sent.ok, outboxId: id, error: sent.error ?? null, waQueued: true, kind });
  } catch (err) {
    next(err);
  }
});

waRouter.get('/wa/targets', requirePermission('whatsapp'), async (_req, res, next) => {
  try {
    const result = await getPool().query(
      `SELECT shop_key, display_name, whatsapp_to, enabled,
              send_expiry, send_recharge, send_security, send_onboard, send_daily, send_monthly,
              COALESCE(report_scope, '') AS report_scope, COALESCE(machine_no, '') AS machine_no, synced_at
       FROM wa_targets
       WHERE COALESCE(pos_line, '5.0') = $1
       ORDER BY display_name, shop_key`,
      [config.sheets.writeLine],
    );
    res.json({ ok: true, targets: result.rows });
  } catch (err) {
    next(err);
  }
});

async function resolveShopForWaTarget(shopKey: string): Promise<{
  shopKey: string;
  displayName: string;
  phone: string;
}> {
  const key = shopKey.trim();
  const found = await getPool().query<{ id: string; display_name: string | null; phone: string | null }>(
    `SELECT id, display_name, phone FROM users
     WHERE COALESCE(pos_line, '5.0') = $2
       AND (id = $1 OR phone = $1)
     ORDER BY CASE WHEN id = $1 THEN 0 ELSE 1 END
     LIMIT 1`,
    [key, config.sheets.writeLine],
  );
  const row = found.rows[0];
  return {
    shopKey: row?.id || key,
    displayName: String(row?.display_name || '').trim(),
    phone: String(row?.phone || '').trim(),
  };
}

waRouter.patch('/wa/targets/:shopKey', requireAnyPermission('whatsapp', 'merchants'), async (req, res, next) => {
  try {
    if (!req.admin) throw HttpError.unauthorized();
    const rawKey = String(req.params.shopKey || '').trim();
    if (!rawKey) throw HttpError.badRequest('shopKey required');
    const parsed = z
      .object({
        sendExpiry: z.boolean().optional(),
        sendRecharge: z.boolean().optional(),
        sendSecurity: z.boolean().optional(),
        sendOnboard: z.boolean().optional(),
        sendDaily: z.boolean().optional(),
        sendMonthly: z.boolean().optional(),
        whatsappTo: z.string().optional(),
        displayName: z.string().optional(),
        reportScope: z.enum(['', 'company', 'self', 'machine']).optional(),
        machineNo: z.union([z.string(), z.number()]).optional(),
      })
      .safeParse(req.body);
    if (!parsed.success) throw HttpError.badRequest('invalid payload');
    const p = parsed.data;
    if ((p.sendDaily !== undefined || p.sendMonthly !== undefined) && !req.admin.isSuper) {
      throw HttpError.forbidden('only super can toggle daily/monthly WhatsApp');
    }
    const resolved = await resolveShopForWaTarget(rawKey);
    const shopKey = resolved.shopKey;
    const machineNo = p.machineNo == null ? undefined : String(p.machineNo).trim();
    const whatsappTo = String(p.whatsappTo ?? '').trim() || resolved.phone;
    const displayName = String(p.displayName ?? '').trim() || resolved.displayName;
    const updated = await getPool().query(
      `INSERT INTO wa_targets (
         shop_key, display_name, whatsapp_to, enabled,
         send_expiry, send_recharge, send_security, send_onboard, send_daily, send_monthly,
         report_scope, machine_no, synced_at, pos_line
       ) VALUES (
         $1, COALESCE(NULLIF($9, ''), $1), COALESCE(NULLIF($8, ''), $1),
         (
           COALESCE($2, false) OR COALESCE($3, false) OR COALESCE($4, false)
           OR COALESCE($5, false) OR COALESCE($6, false) OR COALESCE($7, false)
         ),
         COALESCE($2, false), COALESCE($3, false), COALESCE($4, false),
         COALESCE($5, false), COALESCE($6, false), COALESCE($7, false),
         COALESCE($10, ''), COALESCE($11, ''), now(), $12
       )
       ON CONFLICT (shop_key) DO UPDATE SET
         send_expiry = COALESCE($2, wa_targets.send_expiry),
         send_recharge = COALESCE($3, wa_targets.send_recharge),
         send_security = COALESCE($4, wa_targets.send_security),
         send_onboard = COALESCE($5, wa_targets.send_onboard),
         send_daily = COALESCE($6, wa_targets.send_daily),
         send_monthly = COALESCE($7, wa_targets.send_monthly),
         whatsapp_to = COALESCE(NULLIF($8, ''), wa_targets.whatsapp_to),
         display_name = COALESCE(NULLIF($9, ''), wa_targets.display_name),
         report_scope = COALESCE($10, wa_targets.report_scope),
         machine_no = COALESCE($11, wa_targets.machine_no),
         enabled = (
           COALESCE($2, wa_targets.send_expiry) OR COALESCE($3, wa_targets.send_recharge) OR COALESCE($4, wa_targets.send_security)
           OR COALESCE($5, wa_targets.send_onboard) OR COALESCE($6, wa_targets.send_daily) OR COALESCE($7, wa_targets.send_monthly)
         ),
         synced_at = now(),
         pos_line = COALESCE(wa_targets.pos_line, $12)
       RETURNING shop_key, send_expiry, send_recharge, send_security, send_onboard, send_daily, send_monthly, enabled, whatsapp_to`,
      [
        shopKey,
        p.sendExpiry ?? null,
        p.sendRecharge ?? null,
        p.sendSecurity ?? null,
        p.sendOnboard ?? null,
        p.sendDaily ?? null,
        p.sendMonthly ?? null,
        whatsappTo,
        displayName,
        p.reportScope ?? null,
        machineNo === undefined ? null : machineNo,
        config.sheets.writeLine,
      ],
    );
    await auditFromRequest(req, 'wa.target.update', shopKey, p);
    res.json({ ok: true, target: updated.rows[0] });
  } catch (err) {
    next(err);
  }
});

waRouter.get('/wa/report-settings', requirePermission('whatsapp'), async (_req, res, next) => {
  try {
    const row = await getPool().query(
      `SELECT id, enabled, send_enabled, send_daily, send_monthly, hour, time_zone, updated_at
       FROM wa_report_settings WHERE id = 'default' LIMIT 1`,
    );
    const settings = row.rows[0] || {
      id: 'default',
      enabled: true,
      send_enabled: false,
      send_daily: false,
      send_monthly: false,
      hour: 23,
      time_zone: 'Asia/Vientiane',
    };
    res.json({ ok: true, settings });
  } catch (err) {
    next(err);
  }
});

waRouter.patch('/wa/report-settings', requirePermission('whatsapp'), async (req, res, next) => {
  try {
    if (!req.admin) throw HttpError.unauthorized();
    const parsed = z
      .object({
        enabled: z.boolean().optional(),
        sendEnabled: z.boolean().optional(),
        hour: z.coerce.number().int().min(0).max(23).optional(),
        timeZone: z.string().optional(),
      })
      .safeParse(req.body);
    if (!parsed.success) throw HttpError.badRequest('invalid payload');
    const p = parsed.data;
    if (p.sendEnabled !== undefined && !req.admin.isSuper) {
      throw HttpError.forbidden('Super admin only for sendEnabled');
    }
    const updated = await getPool().query(
      `INSERT INTO wa_report_settings (id, enabled, send_enabled, hour, time_zone, updated_at)
       VALUES ('default', COALESCE($1, true), COALESCE($4, false), COALESCE($2, 23), COALESCE($3, 'Asia/Vientiane'), now())
       ON CONFLICT (id) DO UPDATE SET
         enabled = COALESCE($1, wa_report_settings.enabled),
         send_enabled = COALESCE($4, wa_report_settings.send_enabled),
         hour = COALESCE($2, wa_report_settings.hour),
         time_zone = COALESCE($3, wa_report_settings.time_zone),
         updated_at = now()
       RETURNING id, enabled, send_enabled, send_daily, send_monthly, hour, time_zone, updated_at`,
      [p.enabled ?? null, p.hour ?? null, p.timeZone ?? null, p.sendEnabled ?? null],
    );
    invalidateWaSendGate();
    const settings = updated.rows[0];
    let gas: unknown = null;
    try {
      gas = await gasLoginAction(
        'setWaReportSettings',
        { enabled: settings.enabled, hour: settings.hour, timeZone: settings.time_zone },
        req.admin,
      );
    } catch {
      // Sheet write is best-effort; PG remains SoT for admin UI.
    }
    // 5.0 Server scheduler owns reports. Do not PATCH the live CE 4.0 bridge.
    const bridge = { skipped: true, reason: '5.0 server scheduler; CE left for 4.0' };
    await auditFromRequest(req, 'wa.reportSettings', undefined, { settings, bridge });
    res.json({ ok: true, settings, gas, bridge });
  } catch (err) {
    next(err);
  }
});

waRouter.get('/wa/preview-report', requirePermission('whatsapp'), async (req, res, next) => {
  try {
    const kind = String(req.query.kind || 'daily') === 'monthly' ? 'monthly' : 'daily';
    const shopKey = String(req.query.shopKey || '').trim();
    if (!shopKey) throw HttpError.badRequest('shopKey required');
    const tz = 'Asia/Vientiane';
    const now = new Date().toLocaleString('sv-SE', { timeZone: tz });
    const dateKey =
      kind === 'monthly'
        ? String(req.query.monthKey || req.query.dateKey || now.slice(0, 7))
        : String(req.query.dateKey || now.slice(0, 10));
    const target = await getPool().query<{
      display_name: string | null;
      report_scope: string | null;
      machine_no: string | null;
    }>(
      `SELECT display_name, COALESCE(report_scope, '') AS report_scope, COALESCE(machine_no, '') AS machine_no
       FROM wa_targets WHERE shop_key = $1 LIMIT 1`,
      [shopKey],
    );
    const row = target.rows[0];
    const lang = await resolveShopWaLang(shopKey);
    const text = await buildTargetReportText({
      kind,
      dateKey,
      shopKey,
      displayName: row?.display_name,
      reportScope: row?.report_scope,
      machineNo: row?.machine_no,
      lang,
    });
    res.json({ ok: true, kind, dateKey, shopKey, text });
  } catch (err) {
    next(err);
  }
});

waRouter.post('/wa/send-report', requirePermission('whatsapp'), async (req, res, next) => {
  try {
    if (!req.admin) throw HttpError.unauthorized();
    if (!req.admin.isSuper) throw HttpError.forbidden('only super can send daily/monthly now');
    if (!(await isWaSendEnabled())) {
      throw HttpError.forbidden('提醒发送已关（管理端总开关）');
    }
    const parsed = z
      .object({
        kind: z.enum(['daily', 'monthly']).default('daily'),
        shopKey: z.string().min(1),
        dateKey: z.string().optional(),
        monthKey: z.string().optional(),
      })
      .safeParse(req.body ?? {});
    if (!parsed.success) throw HttpError.badRequest('shopKey required（禁止空=全网）');
    const kind = parsed.data.kind;
    const tz = 'Asia/Vientiane';
    const now = new Date();
    const dateKey =
      kind === 'monthly'
        ? parsed.data.monthKey || now.toLocaleString('sv-SE', { timeZone: tz }).slice(0, 7)
        : parsed.data.dateKey || now.toLocaleString('sv-SE', { timeZone: tz }).slice(0, 10);
    const outcome = await queueShopReports({
      kind,
      dateKey,
      shopKey: parsed.data.shopKey,
    });
    await auditFromRequest(req, 'wa.sendReport', parsed.data.shopKey || parsed.data.kind, {
      kind,
      dateKey,
      results: outcome.results,
    });
    res.json({ ok: true, data: { ok: true, kind, dateKey, results: outcome.results } });
  } catch (err) {
    next(err);
  }
});
