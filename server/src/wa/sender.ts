import { config } from '../core/config';
import { getPool } from '../db/pool';

export interface WaSender {
  source: 'operator' | 'super';
  operatorId: string | null;
  label: string;
  phone: string;
}

/**
 * Sending identity for admin WhatsApp.
 * If a salesperson (non-super operator with whatsapp permission) exists, use them.
 * If the current admin is that salesperson, prefer them. Otherwise first active one.
 * If none added, fall back to super-admin phone.
 */
export async function resolveWaSender(current?: {
  userId: string;
  isSuper: boolean;
  permissions: string[];
  phone?: string;
  displayName?: string;
}): Promise<WaSender> {
  if (current && !current.isSuper && current.permissions.includes('whatsapp') && current.phone) {
    return {
      source: 'operator',
      operatorId: current.userId,
      label: current.displayName?.trim() || '业务员',
      phone: current.phone,
    };
  }

  const ops = await getPool().query<{ id: string; phone: string; display_name: string }>(
    `SELECT id, phone, display_name
     FROM admin_operators
     WHERE status = 'active'
       AND role <> 'super'
       AND permissions @> '["whatsapp"]'::jsonb
     ORDER BY created_at ASC
     LIMIT 1`,
  );
  const row = ops.rows[0];
  if (row?.phone) {
    return {
      source: 'operator',
      operatorId: row.id,
      label: row.display_name?.trim() || '业务员',
      phone: row.phone,
    };
  }

  return {
    source: 'super',
    operatorId: null,
    label: '超管',
    phone: config.wa.superAdminPhone || '',
  };
}
