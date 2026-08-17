import { randomUUID } from 'node:crypto';
import { getPool } from '../db/pool';
import { config } from '../core/config';
import { logger } from '../core/logger';
import { HttpError } from '../core/httpError';
import { hashPassword, verifyPassword } from './password';
import type { AdminIdentity } from './session';

export const OPERATOR_PERMISSIONS = [
  'whatsapp',
  'merchants',
  'devices',
  'billing',
  'menu',
  'reports',
  'settlement',
  'cashbook',
  'audit',
  'system',
] as const;

export type OperatorPermission = (typeof OPERATOR_PERMISSIONS)[number];

export const DEFAULT_ADMIN_PERMISSIONS: OperatorPermission[] = ['merchants', 'devices'];

export interface AdminOperatorRow {
  id: string;
  phone: string;
  password_hash: string;
  display_name: string;
  role: string;
  status: string;
  permissions: unknown;
  created_by: string | null;
  created_at: string;
  updated_at: string;
}

export interface PublicOperator {
  id: string;
  phone: string;
  displayName: string;
  role: string;
  isSuper: boolean;
  status: string;
  permissions: string[];
  createdBy: string | null;
  createdAt: string;
  updatedAt: string;
}

function asPermissions(raw: unknown): string[] {
  if (!Array.isArray(raw)) return [];
  const allowed = new Set<string>(OPERATOR_PERMISSIONS);
  return raw.filter((p): p is string => typeof p === 'string' && allowed.has(p));
}

export function toPublic(row: AdminOperatorRow): PublicOperator {
  return {
    id: row.id,
    phone: row.phone,
    displayName: row.display_name,
    role: row.role,
    isSuper: row.role === 'super',
    status: row.status,
    permissions: row.role === 'super' ? [...OPERATOR_PERMISSIONS, 'operators'] : asPermissions(row.permissions),
    createdBy: row.created_by,
    createdAt: row.created_at,
    updatedAt: row.updated_at,
  };
}

export function toIdentity(row: AdminOperatorRow): AdminIdentity {
  const pub = toPublic(row);
  return {
    userId: row.id,
    phone: row.phone,
    displayName: row.display_name,
    role: row.role,
    isSuper: pub.isSuper,
    permissions: pub.permissions,
    testMode: false,
  };
}

export function normalizePhone(phone: string): string {
  return phone.trim().replace(/[\s-]/g, '');
}

export async function findOperatorById(id: string): Promise<AdminOperatorRow | null> {
  const res = await getPool().query<AdminOperatorRow>(
    `SELECT id, phone, password_hash, display_name, role, status, permissions, created_by,
            created_at::text, updated_at::text
     FROM admin_operators WHERE id = $1`,
    [id],
  );
  return res.rows[0] ?? null;
}

export async function findOperatorByPhone(phone: string): Promise<AdminOperatorRow | null> {
  const res = await getPool().query<AdminOperatorRow>(
    `SELECT id, phone, password_hash, display_name, role, status, permissions, created_by,
            created_at::text, updated_at::text
     FROM admin_operators WHERE phone = $1`,
    [normalizePhone(phone)],
  );
  return res.rows[0] ?? null;
}

const loginFails = new Map<string, { n: number; until: number }>();

export async function authenticateOperator(phone: string, password: string): Promise<AdminOperatorRow> {
  const key = normalizePhone(phone);
  const lock = loginFails.get(key);
  if (lock && lock.until > Date.now()) {
    throw HttpError.tooMany('Too many login attempts, try later');
  }
  const row = await findOperatorByPhone(phone);
  if (!row) {
    bumpLoginFail_(key);
    throw HttpError.unauthorized('Invalid credentials');
  }
  if (row.status !== 'active') throw HttpError.forbidden('Account suspended');
  const ok = await verifyPassword(password, row.password_hash);
  if (!ok) {
    bumpLoginFail_(key);
    throw HttpError.unauthorized('Invalid credentials');
  }
  loginFails.delete(key);
  return row;
}

function bumpLoginFail_(key: string): void {
  const prev = loginFails.get(key) || { n: 0, until: 0 };
  const n = prev.n + 1;
  loginFails.set(key, { n, until: n >= 8 ? Date.now() + 15 * 60 * 1000 : 0 });
}

export async function listOperators(): Promise<PublicOperator[]> {
  const res = await getPool().query<AdminOperatorRow>(
    `SELECT id, phone, password_hash, display_name, role, status, permissions, created_by,
            created_at::text, updated_at::text
     FROM admin_operators
     ORDER BY CASE WHEN role = 'super' THEN 0 ELSE 1 END, created_at`,
  );
  return res.rows.map(toPublic);
}

export async function createOperator(params: {
  phone: string;
  password: string;
  displayName: string;
  permissions?: string[];
  createdBy: string;
}): Promise<PublicOperator> {
  const phone = normalizePhone(params.phone);
  if (!phone) throw HttpError.badRequest('phone is required');
  if (!params.password || params.password.length < 6) {
    throw HttpError.badRequest('password must be at least 6 characters');
  }
  const existing = await findOperatorByPhone(phone);
  if (existing) throw HttpError.conflict('Phone already registered as a POS admin');

  const hash = await hashPassword(params.password);
  const permissions = asPermissions(params.permissions ?? DEFAULT_ADMIN_PERMISSIONS);
  const id = randomUUID();
  const res = await getPool().query<AdminOperatorRow>(
    `INSERT INTO admin_operators (id, phone, password_hash, display_name, role, status, permissions, created_by)
     VALUES ($1,$2,$3,$4,'admin','active',$5::jsonb,$6)
     RETURNING id, phone, password_hash, display_name, role, status, permissions, created_by,
               created_at::text, updated_at::text`,
    [id, phone, hash, params.displayName.trim() || phone, JSON.stringify(permissions), params.createdBy],
  );
  return toPublic(res.rows[0]);
}

export async function updateOperator(
  id: string,
  patch: {
    displayName?: string;
    permissions?: string[];
    password?: string;
    oldPassword?: string;
  },
  actorId: string,
): Promise<PublicOperator> {
  const row = await findOperatorById(id);
  if (!row) throw HttpError.notFound('Operator not found');
  if (row.role === 'super' && actorId !== id) {
    throw HttpError.forbidden('Cannot edit another super admin');
  }

  let displayName = row.display_name;
  let permissions = asPermissions(row.permissions);
  let passwordHash = row.password_hash;

  if (patch.displayName !== undefined) displayName = patch.displayName.trim() || row.phone;
  if (patch.permissions !== undefined) {
    if (row.role === 'super') throw HttpError.badRequest('Super admin permissions are implicit');
    permissions = asPermissions(patch.permissions);
  }
  if (patch.password !== undefined) {
    if (!patch.password || patch.password.length < 6) {
      throw HttpError.badRequest('password must be at least 6 characters');
    }
    if (actorId === id) {
      if (!patch.oldPassword) throw HttpError.badRequest('oldPassword required');
      const ok = await verifyPassword(patch.oldPassword, row.password_hash);
      if (!ok) throw HttpError.unauthorized('old password incorrect');
    }
    passwordHash = await hashPassword(patch.password);
  }

  const res = await getPool().query<AdminOperatorRow>(
    `UPDATE admin_operators
     SET display_name = $2, permissions = $3::jsonb, password_hash = $4, updated_at = now()
     WHERE id = $1
     RETURNING id, phone, password_hash, display_name, role, status, permissions, created_by,
               created_at::text, updated_at::text`,
    [id, displayName, JSON.stringify(permissions), passwordHash],
  );
  return toPublic(res.rows[0]);
}

export async function setOperatorStatus(id: string, status: 'active' | 'suspended', actorId: string): Promise<PublicOperator> {
  if (id === actorId) throw HttpError.badRequest('Cannot change your own status');
  const row = await findOperatorById(id);
  if (!row) throw HttpError.notFound('Operator not found');
  if (row.role === 'super') throw HttpError.forbidden('Cannot suspend super admin');

  const res = await getPool().query<AdminOperatorRow>(
    `UPDATE admin_operators SET status = $2, updated_at = now()
     WHERE id = $1
     RETURNING id, phone, password_hash, display_name, role, status, permissions, created_by,
               created_at::text, updated_at::text`,
    [id, status],
  );
  if (status === 'suspended') {
    await getPool().query('DELETE FROM admin_sessions WHERE user_id = $1', [id]);
  }
  return toPublic(res.rows[0]);
}

export async function deleteOperator(id: string, actorId: string): Promise<void> {
  if (id === actorId) throw HttpError.badRequest('Cannot delete yourself');
  const row = await findOperatorById(id);
  if (!row) throw HttpError.notFound('Operator not found');
  if (row.role === 'super') throw HttpError.forbidden('Cannot delete super admin');
  await getPool().query('DELETE FROM admin_sessions WHERE user_id = $1', [id]);
  await getPool().query('DELETE FROM admin_operators WHERE id = $1', [id]);
}

/** First boot: create the console super admin on the server (not Sheet). */
export async function seedBootstrapSuper(): Promise<void> {
  const phone = normalizePhone(config.admin.bootstrapPhone);
  const password = config.admin.bootstrapPassword;
  if (!phone || !password) return;

  const existingSuper = await getPool().query('SELECT id FROM admin_operators WHERE role = $1 LIMIT 1', ['super']);
  if (existingSuper.rows[0]) return;

  const existingPhone = await findOperatorByPhone(phone);
  if (existingPhone) return;

  const hash = await hashPassword(password);
  await getPool().query(
    `INSERT INTO admin_operators (id, phone, password_hash, display_name, role, status, permissions)
     VALUES ($1,$2,$3,$4,'super','active','[]'::jsonb)`,
    [randomUUID(), phone, hash, 'Super Admin'],
  );
  logger.info({ phone }, 'seeded POS admin super account (server-native, not Sheet)');
}
