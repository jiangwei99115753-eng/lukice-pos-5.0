import { config } from '../core/config';
import { getPool } from '../db/pool';

export interface WaSender {
  source: 'operator' | 'super';
  operatorId: string | null;
  label: string;
  phone: string;
}

export function pickWaSender(input: {
  currentIsSuper: boolean;
  currentUserId?: string;
  currentPhone?: string;
  currentLabel?: string;
  currentHasWaPermission: boolean;
  operatorWaLinked: boolean;
  superPhone: string;
}): WaSender {
  const superSender: WaSender = {
    source: 'super',
    operatorId: null,
    label: '超管',
    phone: input.superPhone || '',
  };
  if (input.currentIsSuper) return superSender;
  if (input.currentHasWaPermission && input.operatorWaLinked && input.currentPhone) {
    return {
      source: 'operator',
      operatorId: input.currentUserId || null,
      label: input.currentLabel?.trim() || '业务员',
      phone: input.currentPhone,
    };
  }
  return superSender;
}

/**
 * 现网共用桥只有一个会话=超管。不按业务员 wa_linked 显示发信号。
 * 独立桥时：业务员未声明自己的 WA 则回落超管。
 */
export async function resolveWaSender(current?: {
  userId: string;
  isSuper: boolean;
  permissions: string[];
  phone?: string;
  displayName?: string;
}): Promise<WaSender> {
  const superPhone = config.wa.superAdminPhone || '';
  if (!current || current.isSuper || config.wa.usesLive40Bridge || config.wa.shareLiveBridge) {
    return pickWaSender({
      currentIsSuper: true,
      currentHasWaPermission: true,
      operatorWaLinked: false,
      superPhone,
    });
  }

  let operatorWaLinked = false;
  if (current.permissions.includes('whatsapp') && current.userId) {
    try {
      const row = await getPool().query<{ wa_linked: boolean }>(
        `SELECT COALESCE(wa_linked, false) AS wa_linked
         FROM admin_operators WHERE id = $1 LIMIT 1`,
        [current.userId],
      );
      operatorWaLinked = row.rows[0]?.wa_linked === true;
    } catch {
      operatorWaLinked = false;
    }
  }

  return pickWaSender({
    currentIsSuper: false,
    currentUserId: current.userId,
    currentPhone: current.phone,
    currentLabel: current.displayName,
    currentHasWaPermission: current.permissions.includes('whatsapp'),
    operatorWaLinked,
    superPhone,
  });
}

export async function getOperatorWaLinked(operatorId: string): Promise<boolean> {
  const id = String(operatorId || '').trim();
  if (!id) return false;
  try {
    const row = await getPool().query<{ wa_linked: boolean }>(
      `SELECT COALESCE(wa_linked, false) AS wa_linked
       FROM admin_operators WHERE id = $1 LIMIT 1`,
      [id],
    );
    return row.rows[0]?.wa_linked === true;
  } catch {
    return false;
  }
}

/** 业务员声明是否提供自己的 WA。不 logout 现网桥。 */
export async function setOperatorWaLinked(operatorId: string, linked: boolean): Promise<boolean> {
  const id = String(operatorId || '').trim();
  if (!id) return false;
  const res = await getPool().query(
    `UPDATE admin_operators
     SET wa_linked = $2, updated_at = now()
     WHERE id = $1 AND role <> 'super'
     RETURNING id`,
    [id, linked],
  );
  return Boolean(res.rows[0]);
}
