import { config } from '../core/config';
import { getPool } from '../db/pool';
import { writeAudit } from '../audit/audit';
import { gasLoginAction } from '../ops/loginFix';
import { enqueueLocalizedShopWa } from './shopGate';
import { isWaSendEnabled } from './sendGate';
import {
  formatApproveQrSuccessReply,
  jidToPhone,
  phonesMatchWa,
  scanInboundApproveQr,
  waDigits,
} from '../ops/approveQr';

export type WaInboundApproveInput = {
  from?: string;
  fromPhone?: string;
  fromMe?: boolean;
  caption?: string;
  text?: string;
  imageBase64?: string;
  mimetype?: string;
};

export type WaInboundApproveResult = {
  ok: true;
  ignored?: boolean;
  approved?: boolean;
  alreadyApproved?: boolean;
  reason?: string;
  reply?: string;
  phone?: string;
  deviceId?: string;
};

type ApproveSender = {
  kind: 'super' | 'admin';
  phone: string;
  operatorId: string | null;
  displayName: string;
};

function inboundSecret(): string {
  return String(config.wa.inboundSecret || config.wa.bridgeToken || '').trim();
}

export function isWaInboundConfigured(): boolean {
  return Boolean(inboundSecret());
}

export function inboundSecretMatches(header: string): boolean {
  const expected = inboundSecret();
  if (!expected) return false;
  return String(header || '').trim() === expected;
}

async function findApproveSender(fromPhone: string, fromMe: boolean): Promise<ApproveSender | null> {
  if (fromMe) {
    return {
      kind: 'super',
      phone: config.wa.superAdminPhone || config.admin.bootstrapPhone || '',
      operatorId: null,
      displayName: 'super',
    };
  }
  const incoming = waDigits(fromPhone);
  if (!incoming) return null;

  const superPhones = [config.wa.superAdminPhone, config.admin.bootstrapPhone].filter(Boolean);
  for (const p of superPhones) {
    if (phonesMatchWa(fromPhone, p)) {
      return { kind: 'super', phone: p, operatorId: null, displayName: 'super' };
    }
  }

  const rows = await getPool().query<{
    id: string;
    phone: string;
    display_name: string | null;
    role: string;
    permissions: unknown;
  }>(
    `SELECT id, phone, display_name, role, permissions
     FROM admin_operators
     WHERE status = 'active'`,
  );
  for (const row of rows.rows) {
    if (!phonesMatchWa(fromPhone, row.phone)) continue;
    const isSuper = row.role === 'super';
    const perms = Array.isArray(row.permissions) ? row.permissions.map(String) : [];
    if (!isSuper && !perms.includes('devices')) {
      return null;
    }
    return {
      kind: isSuper ? 'super' : 'admin',
      phone: row.phone,
      operatorId: row.id,
      displayName: row.display_name || row.phone,
    };
  }
  return null;
}

export async function handleWaInboundApprove(input: WaInboundApproveInput): Promise<WaInboundApproveResult> {
  if (!isWaInboundConfigured()) {
    return { ok: true, ignored: true, reason: 'inbound_disabled' };
  }

  const fromMe = input.fromMe === true;
  const fromPhone = jidToPhone(input.fromPhone || '') || jidToPhone(input.from || '') || waDigits(input.from || '');
  const sender = await findApproveSender(fromPhone, fromMe);
  if (!sender) {
    // 非管理员/超管号：静默忽略，不回信。
    return { ok: true, ignored: true, reason: 'sender_not_allowed' };
  }

  const scan = scanInboundApproveQr({
    text: input.text,
    caption: input.caption,
    imageBase64: input.imageBase64,
    mimetype: input.mimetype,
  });
  if (scan.status !== 'ok') {
    return { ok: true, ignored: true, reason: scan.status };
  }
  const qr = scan.payload;

  try {
    const data = (await gasLoginAction(
      'approveDevice',
      { phone: qr.phone, deviceId: qr.deviceId },
      {
        userId: sender.operatorId || 'super-admin',
        role: sender.kind === 'super' ? 'super' : 'admin',
        isSuper: sender.kind === 'super',
      },
    )) as { approvedCount?: number; approved?: string[]; errors?: string[] };

    const approvedCount = Number(data?.approvedCount || 0);
    const errors = Array.isArray(data?.errors) ? data.errors.map(String) : [];
    await writeAudit({
      actorId: sender.operatorId || 'wa-inbound',
      actorRole: sender.kind === 'super' ? 'super' : 'admin',
      action: 'ops.waApproveQr',
      target: qr.phone,
      detail: {
        fromPhone: fromPhone || sender.phone,
        fromMe,
        deviceId: qr.deviceId,
        registrationId: qr.registrationId,
        approvedCount,
        errors,
      },
    });

    if (approvedCount <= 0 && errors.length === 0) {
      return {
        ok: true,
        alreadyApproved: true,
        phone: qr.phone,
        deviceId: qr.deviceId,
        reply: formatApproveQrSuccessReply(qr.phone),
      };
    }
    if (approvedCount <= 0) {
      return {
        ok: true,
        ignored: true,
        reason: 'approve_failed',
        phone: qr.phone,
        deviceId: qr.deviceId,
      };
    }

    try {
      if (await isWaSendEnabled()) {
        await enqueueLocalizedShopWa({
          toPhone: qr.phone,
          kind: 'confirm',
          vars: { phone: qr.phone, detail: 'approve' },
        });
      }
    } catch {
      // non-blocking
    }

    return {
      ok: true,
      approved: true,
      phone: qr.phone,
      deviceId: qr.deviceId,
      reply: formatApproveQrSuccessReply(qr.phone),
    };
  } catch (err) {
    const message = err instanceof Error ? err.message : String(err);
    await writeAudit({
      actorId: sender.operatorId || 'wa-inbound',
      actorRole: sender.kind === 'super' ? 'super' : 'admin',
      action: 'ops.waApproveQr.error',
      target: qr.phone,
      detail: { fromPhone, deviceId: qr.deviceId, error: message },
    });
    return {
      ok: true,
      ignored: true,
      reason: 'approve_error',
      phone: qr.phone,
      deviceId: qr.deviceId,
    };
  }
}
