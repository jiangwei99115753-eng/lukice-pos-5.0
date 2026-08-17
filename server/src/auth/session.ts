import { createHash, randomBytes } from 'node:crypto';
import { getPool } from '../db/pool';
import { config } from '../core/config';

export interface AdminIdentity {
  userId: string;
  phone: string;
  displayName: string;
  role: string;
  isSuper: boolean;
  permissions: string[];
  testMode: boolean;
}

function hashToken(token: string): string {
  return createHash('sha256').update(`${token}:${config.admin.jwtSecret}`).digest('hex');
}

export async function createSession(identity: AdminIdentity): Promise<string> {
  const token = randomBytes(32).toString('hex');
  const tokenHash = hashToken(token);
  const expires = new Date(Date.now() + config.admin.sessionTtlHours * 3600_000);
  await getPool().query(
    `INSERT INTO admin_sessions (token_hash, user_id, role, is_super, test_mode, expires_at, last_seen_at)
     VALUES ($1,$2,$3,$4,$5,$6, now())`,
    [tokenHash, identity.userId, identity.role, identity.isSuper, identity.testMode, expires.toISOString()],
  );
  return token;
}

export async function verifySession(token: string): Promise<AdminIdentity | null> {
  if (!token) return null;
  const tokenHash = hashToken(token);
  const res = await getPool().query<{
    user_id: string;
  }>(
    `UPDATE admin_sessions SET last_seen_at = now()
     WHERE token_hash = $1 AND expires_at > now()
     RETURNING user_id`,
    [tokenHash],
  );
  const row = res.rows[0];
  if (!row) return null;

  const op = await getPool().query<{
    id: string;
    phone: string;
    display_name: string;
    role: string;
    status: string;
    permissions: unknown;
  }>(
    `SELECT id, phone, display_name, role, status, permissions
     FROM admin_operators WHERE id = $1`,
    [row.user_id],
  );
  const operator = op.rows[0];
  if (!operator || operator.status !== 'active') return null;

  const isSuper = operator.role === 'super';
  const permissions = isSuper
    ? ['whatsapp', 'merchants', 'devices', 'billing', 'menu', 'reports', 'settlement', 'audit', 'system', 'operators']
    : Array.isArray(operator.permissions)
      ? operator.permissions.filter((p): p is string => typeof p === 'string')
      : [];

  return {
    userId: operator.id,
    phone: operator.phone,
    displayName: operator.display_name,
    role: operator.role,
    isSuper,
    permissions,
    testMode: false,
  };
}

export async function revokeSession(token: string): Promise<void> {
  await getPool().query('DELETE FROM admin_sessions WHERE token_hash = $1', [hashToken(token)]);
}

export async function purgeExpiredSessions(): Promise<number> {
  const res = await getPool().query('DELETE FROM admin_sessions WHERE expires_at <= now()');
  return res.rowCount ?? 0;
}
