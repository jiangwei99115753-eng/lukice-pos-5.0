import { randomUUID } from 'node:crypto';
import { getPool } from '../db/pool';
import { config } from '../core/config';
import { HttpError } from '../core/httpError';
import { logger } from '../core/logger';
import { newMerchantCredentials } from '../auth/merchantPassword';

const PASSWORD_ACTIONS = new Set(['createMerchant', 'addStaff', 'replaceStaff', 'setPassword']);

function asRecord(v: unknown): Record<string, unknown> {
  return v && typeof v === 'object' ? (v as Record<string, unknown>) : {};
}

function text(v: unknown): string {
  return String(v ?? '').trim();
}

/** Server owns salt/hash (+ id on create) so PG and Sheet stay identical. */
export function attachMerchantCredentials(
  action: string,
  payload: Record<string, unknown>,
): Record<string, unknown> {
  const next = { ...payload };
  let password = text(next.password);
  if (action === 'addStaff' && password.length < 6) password = 'Aa123456';
  if (action === 'replaceStaff' && next.resetPassword && password.length < 6) password = 'Aa123456';
  if (!PASSWORD_ACTIONS.has(action) || password.length < 6) return next;
  if (text(next.passwordSalt) && text(next.passwordHash)) return next;
  const creds = newMerchantCredentials(password);
  next.passwordSalt = creds.salt;
  next.passwordHash = creds.hash;
  if ((action === 'createMerchant' || action === 'addStaff') && !text(next.id)) {
    next.id = creds.id;
  }
  return next;
}

export async function upsertUserRowPg(row: {
  id: string;
  phone?: string | null;
  displayName?: string | null;
  role?: string | null;
  userStatus?: string | null;
  allowedMenuPrefixes?: string | null;
  posMode?: string | null;
  maxExtraDevices?: number | null;
  maxExtraStaff?: number | null;
  ownerUserId?: string | null;
  jobTitle?: string | null;
  passwordSalt?: string | null;
  passwordHash?: string | null;
  uiLocale?: string | null;
}): Promise<void> {
  const id = text(row.id);
  if (!id) return;
  const salt = text(row.passwordSalt) || null;
  const hash = text(row.passwordHash) || null;
  await getPool().query(
    `INSERT INTO users (
       id, phone, display_name, role, user_status, allowed_menu_prefixes, pos_mode,
       max_extra_devices, max_extra_staff, owner_user_id, job_title,
       password_salt, password_hash, password_updated_at, created_at, updated_at, synced_at, pos_line, ui_locale
     ) VALUES (
       $1::text,$2::text,$3::text,$4::text,COALESCE($5::text,'active'),$6::text,$7::text,
       COALESCE($8::int,0),COALESCE($9::int,0),$10::text,$11::text,
       $12::text,$13::text, CASE WHEN $12::text IS NOT NULL THEN now() ELSE NULL END,
       now(), now(), now(), $14::text, COALESCE($15::text,'')
     )
     ON CONFLICT (id) DO UPDATE SET
       phone = COALESCE($2::text, users.phone),
       display_name = COALESCE($3::text, users.display_name),
       role = COALESCE($4::text, users.role),
       user_status = COALESCE($5::text, users.user_status),
       allowed_menu_prefixes = COALESCE($6::text, users.allowed_menu_prefixes),
       pos_mode = COALESCE($7::text, users.pos_mode),
       max_extra_devices = COALESCE($8::int, users.max_extra_devices),
       max_extra_staff = COALESCE($9::int, users.max_extra_staff),
       owner_user_id = COALESCE($10::text, users.owner_user_id),
       job_title = COALESCE($11::text, users.job_title),
       password_salt = COALESCE($12::text, users.password_salt),
       password_hash = COALESCE($13::text, users.password_hash),
       password_updated_at = CASE WHEN $12::text IS NOT NULL THEN now() ELSE users.password_updated_at END,
       updated_at = now(),
       synced_at = now(),
       pos_line = COALESCE(users.pos_line, $14::text),
       ui_locale = COALESCE(NULLIF($15::text, ''), users.ui_locale)`,
    [
      id,
      text(row.phone) || null,
      text(row.displayName) || null,
      text(row.role) || null,
      text(row.userStatus) || null,
      row.allowedMenuPrefixes == null ? null : String(row.allowedMenuPrefixes),
      text(row.posMode) || null,
      row.maxExtraDevices == null ? null : Number(row.maxExtraDevices),
      row.maxExtraStaff == null ? null : Number(row.maxExtraStaff),
      text(row.ownerUserId) || null,
      text(row.jobTitle) || null,
      salt,
      hash,
      config.sheets.writeLine,
      text(row.uiLocale) || '',
    ],
  );
}

export async function deleteMerchantFromPg(phone: string): Promise<void> {
  const p = text(phone);
  if (!p) return;
  const found = await getPool().query<{ id: string }>(
    `SELECT id FROM users WHERE (phone = $1 OR id = $1) AND COALESCE(pos_line, '5.0') = $2 LIMIT 1`,
    [p, config.sheets.writeLine],
  );
  const id = found.rows[0]?.id;
  if (!id) return;
  await getPool().query(`DELETE FROM devices WHERE user_id = $1 OR owner_user_id = $1`, [id]);
  await getPool().query(`DELETE FROM merchant_billing WHERE user_id = $1 OR phone = $2`, [id, p]);
  await getPool().query(
    `DELETE FROM wa_targets WHERE shop_key IN ($1, $2) AND COALESCE(pos_line, '5.0') = $3`,
    [id, p, config.sheets.writeLine],
  );
  await getPool().query(`DELETE FROM users WHERE id = $1 OR owner_user_id = $1`, [id]);
}

export async function upsertWaTargetPg(opts: {
  shopKey: string;
  displayName?: string | null;
  whatsappTo?: string | null;
}): Promise<void> {
  const shopKey = text(opts.shopKey);
  if (!shopKey) return;
  const displayName = text(opts.displayName);
  const whatsappTo = text(opts.whatsappTo);
  await getPool().query(
    `INSERT INTO wa_targets (shop_key, display_name, whatsapp_to, enabled, send_daily, send_monthly, report_scope, machine_no, synced_at, pos_line)
     VALUES ($1, COALESCE(NULLIF($2,''), $1), COALESCE(NULLIF($3,''), $1), false, false, false, '', '', now(), $4)
     ON CONFLICT (shop_key) DO UPDATE SET
       display_name = COALESCE(NULLIF($2,''), wa_targets.display_name),
       whatsapp_to = COALESCE(NULLIF($3,''), wa_targets.whatsapp_to),
       synced_at = now(),
       pos_line = COALESCE(wa_targets.pos_line, $4)`,
    [shopKey, displayName, whatsappTo, config.sheets.writeLine],
  );
}

export function planStatusFromExpiry(iso: string): string {
  const ms = new Date(iso).getTime();
  if (!Number.isFinite(ms)) return '';
  return ms >= Date.now() ? 'active' : 'expired';
}

/** Extend from a still-valid expiry; otherwise from now. */
export function extendExpiryIso(existing: Date | string | null | undefined, daysAdded: number): string {
  const ms =
    existing instanceof Date ? existing.getTime() : existing ? new Date(String(existing)).getTime() : NaN;
  const base = Number.isFinite(ms) && ms > Date.now() ? ms : Date.now();
  return new Date(base + daysAdded * 24 * 60 * 60 * 1000).toISOString();
}

export function isNoBillingSeatError(err: unknown): boolean {
  const msg = err instanceof Error ? err.message : String(err || '');
  return /计费席位不存在/.test(msg);
}

export type BillingSeatSync = {
  deviceId: string;
  expiresAt: string;
  machineNo: string;
  /** Recharge with no Sheet device: extend PG 账号席位 instead of trusting naive now+days. */
  extendAccountFromPg: boolean;
};

/** Which merchant_billing rows to upsert after GAS recharge/adjust. */
export function billingSeatsToSync(opts: {
  action: string;
  payload: Record<string, unknown>;
  gasData: unknown;
}): BillingSeatSync[] {
  if (opts.action !== 'rechargeMerchant' && opts.action !== 'adjustBilling') return [];
  const data = asRecord(opts.gasData);
  const after = text(data.expiresAtAfter) || text(data.expiresAt) || text(opts.payload.expiresAt);
  if (!after) return [];
  const payloadDid = text(opts.payload.deviceId);
  const gasDid = text(data.deviceId);
  const accountOnly = data.accountSeatOnly === true || (!payloadDid && !gasDid);
  const out: BillingSeatSync[] = [];
  const deviceDid = payloadDid || gasDid;
  if (deviceDid) {
    out.push({
      deviceId: deviceDid,
      expiresAt: after,
      machineNo: text(data.machineNo),
      extendAccountFromPg: false,
    });
  }
  // Merchant list / 计费席位 read the shop 账号席位. Always keep it in sync.
  out.push({
    deviceId: '',
    expiresAt: after,
    machineNo: deviceDid ? '' : text(data.machineNo),
    extendAccountFromPg: opts.action === 'rechargeMerchant' && accountOnly,
  });
  const seen = new Set<string>();
  return out.filter((s) => {
    if (seen.has(s.deviceId)) return false;
    seen.add(s.deviceId);
    return true;
  });
}

export async function upsertMerchantBillingPg(row: {
  userId: string;
  phone?: string;
  displayName?: string;
  deviceId?: string;
  expiresAt?: string;
  planStatus?: string;
  lastRechargeAt?: string;
  lastRechargeAmount?: number;
  totalPaid?: number;
  machineNo?: string;
}): Promise<void> {
  const userId = text(row.userId);
  if (!userId) return;
  const expiresAt = text(row.expiresAt);
  const planStatus = text(row.planStatus) || (expiresAt ? planStatusFromExpiry(expiresAt) : '');
  await getPool().query(
    `INSERT INTO merchant_billing (
       user_id, phone, display_name, plan_status, expires_at,
       last_recharge_at, last_recharge_amount, total_paid, device_id, machine_no, synced_at, pos_line)
     VALUES ($1,$2,$3,$4,$5::timestamptz,$6::timestamptz,$7,$8,$9,$10, now(), $11)
     ON CONFLICT (user_id, device_id) DO UPDATE SET
       phone = COALESCE(NULLIF($2,''), merchant_billing.phone),
       display_name = COALESCE(NULLIF($3,''), merchant_billing.display_name),
       plan_status = COALESCE(NULLIF($4,''), merchant_billing.plan_status),
       expires_at = COALESCE($5::timestamptz, merchant_billing.expires_at),
       last_recharge_at = COALESCE($6::timestamptz, merchant_billing.last_recharge_at),
       last_recharge_amount = COALESCE($7, merchant_billing.last_recharge_amount),
       total_paid = COALESCE($8, merchant_billing.total_paid),
       machine_no = COALESCE(NULLIF($10,''), merchant_billing.machine_no),
       synced_at = now(),
       pos_line = COALESCE(merchant_billing.pos_line, $11)`,
    [
      userId,
      text(row.phone),
      text(row.displayName),
      planStatus,
      expiresAt || null,
      text(row.lastRechargeAt) || null,
      Number.isFinite(Number(row.lastRechargeAmount)) ? Number(row.lastRechargeAmount) : null,
      Number.isFinite(Number(row.totalPaid)) ? Number(row.totalPaid) : null,
      text(row.deviceId),
      text(row.machineNo),
      config.sheets.writeLine,
    ],
  );
}

/** No 5.0 device on Sheet: still update the admin 账号席位 in PG. */
export async function applyAccountBillingInPg(opts: {
  userId: string;
  phone: string;
  displayName?: string;
  expiresAt?: string;
  daysAdded?: number;
  amount?: number;
  note?: string;
  opType: 'adjust' | 'recharge';
}): Promise<{
  ok: true;
  rechargeId: string;
  userId: string;
  phone: string;
  deviceId: '';
  daysAdded: number;
  expiresAtBefore: string;
  expiresAtAfter: string;
  accountSeatOnly: true;
}> {
  const userId = text(opts.userId);
  const phone = text(opts.phone);
  if (!userId || !phone) throw HttpError.badRequest('缺少商户');
  const existing = await getPool().query<{ expires_at: Date | null }>(
    `SELECT expires_at FROM merchant_billing WHERE user_id = $1 AND device_id = '' LIMIT 1`,
    [userId],
  );
  const before = existing.rows[0]?.expires_at ? existing.rows[0].expires_at.toISOString() : '';
  let after = text(opts.expiresAt);
  let daysAdded = Number.isFinite(Number(opts.daysAdded)) ? Number(opts.daysAdded) : 0;
  if (after && opts.opType === 'adjust') {
    if (before) {
      daysAdded = Math.round((new Date(after).getTime() - new Date(before).getTime()) / 86400000);
    }
  } else if (daysAdded) {
    after = extendExpiryIso(existing.rows[0]?.expires_at, daysAdded);
  } else {
    throw HttpError.badRequest('days or expiresAt required');
  }
  const rechargeId = randomUUID();
  await upsertMerchantBillingPg({
    userId,
    phone,
    displayName: opts.displayName,
    deviceId: '',
    expiresAt: after,
    planStatus: planStatusFromExpiry(after),
    lastRechargeAt: opts.opType === 'recharge' ? new Date().toISOString() : undefined,
    lastRechargeAmount: opts.opType === 'recharge' ? opts.amount : undefined,
  });
  await upsertRechargeLogPg({
    id: rechargeId,
    userId,
    phone,
    displayName: opts.displayName,
    amount: opts.amount ?? 0,
    daysAdded,
    expiresAtBefore: before,
    expiresAtAfter: after,
    note: opts.note,
    deviceId: '',
    opType: opts.opType,
  });
  return {
    ok: true,
    rechargeId,
    userId,
    phone,
    deviceId: '',
    daysAdded,
    expiresAtBefore: before,
    expiresAtAfter: after,
    accountSeatOnly: true,
  };
}

export async function upsertRechargeLogPg(row: {
  id?: string;
  userId?: string;
  phone?: string;
  displayName?: string;
  amount?: number;
  daysAdded?: number;
  expiresAtBefore?: string;
  expiresAtAfter?: string;
  operatorPhone?: string;
  note?: string;
  deviceId?: string;
  machineNo?: string;
  opType?: string;
}): Promise<void> {
  const id = text(row.id);
  if (!id) return;
  await getPool().query(
    `INSERT INTO recharge_log (
       id, user_id, phone, display_name, amount, days_added,
       expires_at_before, expires_at_after, operator_phone, note, created_at,
       device_id, machine_no, op_type, synced_at, pos_line)
     VALUES ($1,$2,$3,$4,$5,$6,$7::timestamptz,$8::timestamptz,$9,$10, now(), $11,$12,$13, now(), $14)
     ON CONFLICT (id) DO UPDATE SET
       user_id = COALESCE($2, recharge_log.user_id),
       phone = COALESCE($3, recharge_log.phone),
       display_name = COALESCE($4, recharge_log.display_name),
       amount = COALESCE($5, recharge_log.amount),
       days_added = COALESCE($6, recharge_log.days_added),
       expires_at_before = COALESCE($7::timestamptz, recharge_log.expires_at_before),
       expires_at_after = COALESCE($8::timestamptz, recharge_log.expires_at_after),
       operator_phone = COALESCE($9, recharge_log.operator_phone),
       note = COALESCE($10, recharge_log.note),
       device_id = COALESCE($11, recharge_log.device_id),
       machine_no = COALESCE($12, recharge_log.machine_no),
       op_type = COALESCE($13, recharge_log.op_type),
       synced_at = now(),
       pos_line = COALESCE(recharge_log.pos_line, $14)`,
    [
      id,
      text(row.userId) || null,
      text(row.phone) || null,
      text(row.displayName) || null,
      Number.isFinite(Number(row.amount)) ? Number(row.amount) : 0,
      Number.isFinite(Number(row.daysAdded)) ? Number(row.daysAdded) : 0,
      text(row.expiresAtBefore) || null,
      text(row.expiresAtAfter) || null,
      text(row.operatorPhone) || null,
      text(row.note) || null,
      text(row.deviceId) || null,
      text(row.machineNo) || null,
      text(row.opType) || 'recharge',
      config.sheets.writeLine,
    ],
  );
}

/** After GAS writes Sheet, mirror the same row into PG immediately (no ingest wait). */
export async function syncMerchantAfterGas(
  action: string,
  payload: Record<string, unknown>,
  gasData: unknown,
): Promise<void> {
  const data = asRecord(gasData);
  const phone = text(payload.phone) || text(data.phone) || text(payload.newPhone);
  if (action === 'deleteMerchant') {
    await deleteMerchantFromPg(phone || text(payload.phone));
    return;
  }

  const id =
    text(data.userId) ||
    text(data.id) ||
    text(payload.id) ||
    text(payload.userId) ||
    text(payload.targetUserId);
  if (!id && !phone) return;

  let resolvedId = id;
  if (!resolvedId && phone) {
    const found = await getPool().query<{ id: string }>(
      `SELECT id FROM users WHERE phone = $1 AND COALESCE(pos_line, '5.0') = $2 LIMIT 1`,
      [phone, config.sheets.writeLine],
    );
    resolvedId = found.rows[0]?.id || '';
  }
  if (!resolvedId) return;

  if (action === 'rechargeMerchant' || action === 'adjustBilling') {
    const afterGas = text(data.expiresAtAfter) || text(data.expiresAt) || text(payload.expiresAt);
    await upsertRechargeLogPg({
      id: text(data.rechargeId) || text(data.id) || randomUUID(),
      userId: resolvedId,
      phone: phone || text(data.phone),
      displayName: text(data.displayName) || text(payload.displayName),
      amount: Number(data.amount ?? 0),
      daysAdded: Number(data.daysAdded ?? payload.days ?? 0),
      expiresAtBefore: text(data.expiresAtBefore),
      expiresAtAfter: afterGas,
      operatorPhone: text(data.operatorPhone),
      note: text(payload.note) || text(data.note),
      deviceId: text(payload.deviceId) || text(data.deviceId),
      machineNo: text(data.machineNo),
      opType: action === 'adjustBilling' ? 'adjust' : 'recharge',
    });
    const seats = billingSeatsToSync({ action, payload, gasData: data });
    for (const seat of seats) {
      let expiresAt = seat.expiresAt;
      if (seat.extendAccountFromPg) {
        const daysAdded = Number(data.daysAdded ?? payload.days ?? 0);
        if (daysAdded > 0) {
          const acc = await getPool().query<{ expires_at: Date | null }>(
            `SELECT expires_at FROM merchant_billing WHERE user_id = $1 AND device_id = '' LIMIT 1`,
            [resolvedId],
          );
          expiresAt = extendExpiryIso(acc.rows[0]?.expires_at, daysAdded);
        }
      }
      await upsertMerchantBillingPg({
        userId: resolvedId,
        phone: phone || text(data.phone),
        displayName: text(data.displayName) || text(payload.displayName),
        deviceId: seat.deviceId,
        expiresAt,
        planStatus: text(data.planStatus) || planStatusFromExpiry(expiresAt),
        lastRechargeAt: action === 'rechargeMerchant' ? new Date().toISOString() : undefined,
        lastRechargeAmount: action === 'rechargeMerchant' ? Number(data.amount ?? 0) : undefined,
        totalPaid: Number.isFinite(Number(data.totalPaid)) ? Number(data.totalPaid) : undefined,
        machineNo: seat.machineNo,
      });
    }
  }

  try {
    await upsertUserRowPg({
      id: resolvedId,
      phone: phone || undefined,
      displayName: text(payload.displayName) || text(data.displayName) || undefined,
      role: text(data.role) || text(payload.role) || undefined,
      userStatus:
        action === 'setUserStatus'
          ? text(payload.status) || text(payload.userStatus) || undefined
          : undefined,
      allowedMenuPrefixes:
        payload.prefixes != null || payload.allowedMenuPrefixes != null
          ? String(payload.prefixes ?? payload.allowedMenuPrefixes ?? '')
          : undefined,
      posMode: text(payload.posMode) || undefined,
      jobTitle: text(payload.jobTitle) || text(data.jobTitle) || undefined,
      ownerUserId: text(payload.ownerUserId) || undefined,
      passwordSalt: text(payload.passwordSalt) || undefined,
      passwordHash: text(payload.passwordHash) || undefined,
    });
  } catch (err) {
    logger.warn({ err, action, id: resolvedId }, 'upsertUserRowPg failed');
  }

  if (action === 'createMerchant' || action === 'setWhatsappTo' || action === 'updateMerchant') {
    await upsertWaTargetPg({
      shopKey: resolvedId,
      displayName: text(payload.displayName) || text(data.displayName) || text(data.phone) || phone,
      whatsappTo: text(payload.whatsappTo) || text(data.whatsappTo) || (action === 'createMerchant' ? phone : ''),
    });
  }
}
