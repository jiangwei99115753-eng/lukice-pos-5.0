import { config } from '../core/config';
import { getPool } from '../db/pool';
import { writeAudit } from '../audit/audit';
import { gasLoginAction } from '../ops/loginFix';
import { phoneDigitVariants } from '../ops/resolveMerchantPhone';
import { phonesMatchWa, waDigits } from '../ops/approveQr';
import {
  formatCreateFailureReply,
  formatCreateSuccessReply,
  passwordFromPhoneTail,
  scanWaCreateMerchant,
} from './inboundMerchantParse';
import { isWaInboundConfigured } from './inboundApprove';

export type WaInboundMerchantResult = {
  ok: true;
  ignored?: boolean;
  created?: boolean;
  reason?: string;
  reply?: string;
  phone?: string;
};

type MerchantSender = {
  kind: 'super' | 'admin';
  phone: string;
  operatorId: string | null;
  displayName: string;
};

async function findMerchantSender(fromPhone: string, fromMe: boolean): Promise<MerchantSender | null> {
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
    if (!isSuper && !perms.includes('merchants')) {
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

async function phoneAlreadyRegistered(phone: string): Promise<boolean> {
  const variants = phoneDigitVariants(phone);
  if (!variants.length) return false;
  const found = await getPool().query<{ n: string }>(
    `SELECT COUNT(*)::text AS n FROM users
     WHERE COALESCE(pos_line, '5.0') = $1
       AND (
         phone = ANY($2::text[])
         OR regexp_replace(COALESCE(phone, ''), '\\D', '', 'g') = ANY($2::text[])
       )`,
    [config.sheets.writeLine, variants],
  );
  return Number(found.rows[0]?.n || 0) > 0;
}

export async function handleWaInboundCreateMerchant(input: {
  from?: string;
  fromPhone?: string;
  fromMe?: boolean;
  caption?: string;
  text?: string;
}): Promise<WaInboundMerchantResult> {
  if (!isWaInboundConfigured()) {
    return { ok: true, ignored: true, reason: 'inbound_disabled' };
  }

  const parsed = scanWaCreateMerchant(input);
  if (!parsed) {
    return { ok: true, ignored: true, reason: 'not_create_merchant' };
  }

  const fromMe = input.fromMe === true;
  const fromPhone =
    waDigits(input.fromPhone || '') || waDigits(input.from || '') || waDigits(input.from || '');
  const sender = await findMerchantSender(fromPhone, fromMe);
  if (!sender) {
    return { ok: true, ignored: true, reason: 'sender_not_allowed' };
  }

  const password = passwordFromPhoneTail(parsed.phone);
  if (!password) {
    return {
      ok: true,
      ignored: true,
      reason: 'invalid_phone',
      reply: formatCreateFailureReply(parsed.useTraditional, '电话至少 6 位数字'),
    };
  }

  if (await phoneAlreadyRegistered(parsed.phone)) {
    return {
      ok: true,
      ignored: true,
      reason: 'phone_exists',
      phone: parsed.phone,
      reply: formatCreateFailureReply(parsed.useTraditional, '电话已开户'),
    };
  }

  try {
    await gasLoginAction(
      'createMerchant',
      {
        phone: parsed.phone,
        password,
        displayName: parsed.displayName,
        posMode: parsed.profile.posMode,
        prefixes: parsed.profile.prefixes,
        whatsappTo: parsed.phone,
      },
      {
        userId: sender.operatorId || 'super-admin',
        role: sender.kind === 'super' ? 'super' : 'admin',
        isSuper: sender.kind === 'super',
      },
    );

    await writeAudit({
      actorId: sender.operatorId || 'wa-inbound',
      actorRole: sender.kind === 'super' ? 'super' : 'admin',
      action: 'ops.waCreateMerchant',
      target: parsed.phone,
      detail: {
        fromPhone: fromPhone || sender.phone,
        fromMe,
        displayName: parsed.displayName,
        merchantType: parsed.typeLabel,
        posMode: parsed.profile.posMode,
        prefixes: parsed.profile.prefixes,
      },
    });

    return {
      ok: true,
      created: true,
      phone: parsed.phone,
      reply: formatCreateSuccessReply(parsed.useTraditional),
    };
  } catch (err) {
    const message = err instanceof Error ? err.message : String(err);
    await writeAudit({
      actorId: sender.operatorId || 'wa-inbound',
      actorRole: sender.kind === 'super' ? 'super' : 'admin',
      action: 'ops.waCreateMerchant.error',
      target: parsed.phone,
      detail: { error: message, displayName: parsed.displayName },
    });
    return {
      ok: true,
      ignored: true,
      reason: 'create_failed',
      phone: parsed.phone,
      reply: formatCreateFailureReply(parsed.useTraditional, '系统错误'),
    };
  }
}
