import { Router } from 'express';
import { z } from 'zod';
import { getPool } from '../db/pool';
import { requirePermission } from '../middleware/auth';
import { HttpError } from '../core/httpError';

export const errorsRouter = Router();

const reportSchema = z.object({
  source: z.enum(['client', 'gas', 'server']).default('client'),
  level: z.enum(['info', 'warn', 'error', 'fatal']).default('error'),
  ownerUserId: z.string().optional(),
  deviceId: z.string().optional(),
  appVersion: z.string().optional(),
  code: z.string().optional(),
  message: z.string().min(1),
  stack: z.string().optional(),
  context: z.record(z.unknown()).optional(),
});

/** Clients (merchant/admin apps) POST error telemetry here. No auth: rate-limited upstream. */
errorsRouter.post('/errors', async (req, res, next) => {
  try {
    const parsed = reportSchema.safeParse(req.body);
    if (!parsed.success) throw HttpError.badRequest('message is required');
    const e = parsed.data;
    await getPool().query(
      `INSERT INTO error_events (source, level, owner_user_id, device_id, app_version, code, message, stack, context)
       VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9)`,
      [
        e.source,
        e.level,
        e.ownerUserId ?? null,
        e.deviceId ?? null,
        e.appVersion ?? null,
        e.code ?? null,
        e.message.slice(0, 2000),
        e.stack?.slice(0, 8000) ?? null,
        JSON.stringify(e.context ?? {}),
      ],
    );
    res.json({ ok: true });
  } catch (err) {
    next(err);
  }
});

/** Management app operation log (PG audit_log). */
errorsRouter.get('/audit', requirePermission('audit'), async (req, res, next) => {
  try {
    const limit = Math.min(Number(req.query.limit ?? 150) || 150, 500);
    const action = typeof req.query.action === 'string' ? req.query.action.trim() : '';
    const q = typeof req.query.q === 'string' ? req.query.q.trim() : '';
    const target = typeof req.query.target === 'string' ? req.query.target.trim() : '';
    const result = await getPool().query(
      `SELECT id, at, actor_id, actor_role, is_test, action, target, ip, detail
       FROM audit_log
       WHERE ($1::text = '' OR action ILIKE '%' || $1 || '%')
         AND ($2::text = '' OR target ILIKE '%' || $2 || '%')
         AND ($3::text = '' OR action ILIKE '%' || $3 || '%' OR COALESCE(target,'') ILIKE '%' || $3 || '%'
              OR COALESCE(actor_id,'') ILIKE '%' || $3 || '%' OR COALESCE(detail::text,'') ILIKE '%' || $3 || '%')
       ORDER BY at DESC
       LIMIT $4`,
      [action, target, q, limit],
    );
    res.json({ ok: true, rows: result.rows });
  } catch (err) {
    next(err);
  }
});

/** Management app lists recent errors. */
errorsRouter.get('/errors', requirePermission('audit'), async (req, res, next) => {
  try {
    const level = typeof req.query.level === 'string' && req.query.level.trim() ? req.query.level.trim() : null;
    const q = typeof req.query.q === 'string' ? req.query.q.trim() : '';
    const code = typeof req.query.code === 'string' ? req.query.code.trim() : '';
    const ownerUserId = typeof req.query.ownerUserId === 'string' ? req.query.ownerUserId.trim() : '';
    const limit = Math.min(Number(req.query.limit ?? 100) || 100, 500);
    const result = await getPool().query(
      `SELECT id, at, source, level, owner_user_id, device_id, app_version, code, message, stack, context
       FROM error_events
       WHERE ($1::text IS NULL OR level = $1)
         AND ($2::text = '' OR COALESCE(code,'') ILIKE '%' || $2 || '%')
         AND ($3::text = '' OR COALESCE(owner_user_id,'') = $3)
         AND ($4::text = '' OR COALESCE(message,'') ILIKE '%' || $4 || '%' OR COALESCE(code,'') ILIKE '%' || $4 || '%'
              OR COALESCE(owner_user_id,'') ILIKE '%' || $4 || '%' OR COALESCE(device_id,'') ILIKE '%' || $4 || '%')
       ORDER BY at DESC LIMIT $5`,
      [level, code, ownerUserId, q, limit],
    );
    res.json({ ok: true, errors: result.rows });
  } catch (err) {
    next(err);
  }
});

const ERROR_CODES: Array<{ code: string; group: string; message: string }> = [
  { code: '00001', group: 'General', message: '未知错误' },
  { code: '00002', group: 'Printer', message: '未找到打印机' },
  { code: '00003', group: 'General', message: '请先登录' },
  { code: '00004', group: 'General', message: '未配置服务器地址' },
  { code: '00005', group: 'General', message: '网络或服务器请求失败' },
  { code: '00101', group: 'Sign-in', message: '电话或密码错误' },
  { code: '00102', group: 'Sign-in', message: '账号不存在或已停用' },
  { code: '00104', group: 'Sign-in', message: '用户已停用' },
  { code: '00105', group: 'Sign-in', message: '会话过期，请重新登录' },
  { code: '00108', group: 'Sign-in', message: '设备授权已撤销' },
  { code: '00109', group: 'Sign-in', message: '密码至少 6 位' },
  { code: '00121', group: 'Sign-in', message: '登录尝试过多，约 15 分钟后再试' },
  { code: '00123', group: 'Sign-in', message: '设备已锁定（常因新机密码错误）。解锁只清锁，不改密码' },
  { code: '00125', group: 'Sign-in', message: '已申请解锁。管理员处理后请点检查解锁状态' },
  { code: '00126', group: 'Sign-in', message: '设备仍锁定' },
  { code: '00127', group: 'Sign-in', message: '非白名单机失败过多已锁定' },
  { code: '00301', group: 'Sales', message: '收款不能小于应付' },
  { code: '00302', group: 'Sales', message: '退款需填写原因' },
  { code: '00305', group: 'Settlement', message: '结算会话与设备不匹配' },
  { code: '00603', group: 'VIP', message: 'VIP 已停用' },
  { code: '00604', group: 'VIP', message: 'VIP 不存在' },
  { code: '00605', group: 'VIP', message: 'VIP 状态无效' },
  { code: '00606', group: 'VIP', message: 'VIP 折扣百分比无效' },
  { code: '01001', group: 'Billing', message: '订阅到期，请联系管理员 WhatsApp' },
  { code: '01003', group: 'Billing', message: '此账号不能管理计费' },
  { code: '01004', group: 'Billing', message: '充值金额无效' },
  { code: '01006', group: 'Billing', message: '请使用管理端操作，商户 App / 表格菜单不可执行此操作' },
  { code: '00201', group: 'Printer', message: '未选择打印机' },
  { code: '00410', group: 'Menu', message: '菜单同步繁忙（其它写入进行中），请稍后重试' },
];

errorsRouter.get('/errors/codes', requirePermission('audit'), (_req, res) => {
  res.json({ ok: true, codes: ERROR_CODES });
});
