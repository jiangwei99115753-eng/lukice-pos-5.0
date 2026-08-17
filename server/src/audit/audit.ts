import type { Request } from 'express';
import { getPool } from '../db/pool';

export async function writeAudit(params: {
  actorId?: string;
  actorRole?: string;
  isTest?: boolean;
  action: string;
  target?: string;
  ip?: string;
  detail?: unknown;
}): Promise<void> {
  await getPool().query(
    `INSERT INTO audit_log (actor_id, actor_role, is_test, action, target, ip, detail)
     VALUES ($1,$2,$3,$4,$5,$6,$7)`,
    [
      params.actorId ?? null,
      params.actorRole ?? null,
      params.isTest ?? false,
      params.action,
      params.target ?? null,
      params.ip ?? null,
      params.detail === undefined ? null : JSON.stringify(params.detail),
    ],
  );
}

export async function auditFromRequest(
  req: Request,
  action: string,
  target?: string,
  detail?: unknown,
): Promise<void> {
  await writeAudit({
    actorId: req.admin?.userId,
    actorRole: req.admin?.role,
    isTest: req.admin?.testMode ?? false,
    action,
    target,
    ip: req.ip,
    detail,
  });
}
