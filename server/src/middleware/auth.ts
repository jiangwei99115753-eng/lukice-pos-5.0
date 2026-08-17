import type { NextFunction, Request, Response } from 'express';
import { HttpError } from '../core/httpError';
import { verifySession, type AdminIdentity } from '../auth/session';

declare global {
  // eslint-disable-next-line @typescript-eslint/no-namespace
  namespace Express {
    interface Request {
      admin?: AdminIdentity;
    }
  }
}

function extractToken(req: Request): string {
  const header = req.header('authorization') ?? '';
  if (header.toLowerCase().startsWith('bearer ')) {
    return header.slice(7).trim();
  }
  const alt = req.header('x-admin-token');
  return (alt ?? '').trim();
}

/** Require a valid admin session. Attaches req.admin. */
export function requireAdmin(roles?: string[]) {
  return async (req: Request, _res: Response, next: NextFunction): Promise<void> => {
    try {
      const identity = await verifySession(extractToken(req));
      if (!identity) throw HttpError.unauthorized('Invalid or expired session');
      if (roles && roles.length > 0 && !identity.isSuper && !roles.includes(identity.role)) {
        throw HttpError.forbidden('Insufficient role');
      }
      req.admin = identity;
      next();
    } catch (err) {
      next(err);
    }
  };
}

export function requireSuper() {
  return async (req: Request, _res: Response, next: NextFunction): Promise<void> => {
    try {
      const identity = await verifySession(extractToken(req));
      if (!identity) throw HttpError.unauthorized('Invalid or expired session');
      if (!identity.isSuper) throw HttpError.forbidden('Super admin only');
      req.admin = identity;
      next();
    } catch (err) {
      next(err);
    }
  };
}

/** Super always passes; others need the named module permission. */
export function requirePermission(permission: string) {
  return requireAnyPermission(permission);
}

/** Super always passes; others need at least one of the named permissions. */
export function requireAnyPermission(...permissions: string[]) {
  return async (req: Request, _res: Response, next: NextFunction): Promise<void> => {
    try {
      const identity = await verifySession(extractToken(req));
      if (!identity) throw HttpError.unauthorized('Invalid or expired session');
      if (
        !identity.isSuper &&
        !permissions.some((permission) => identity.permissions.includes(permission))
      ) {
        throw HttpError.forbidden(`Missing permission: ${permissions.join(' or ')}`);
      }
      req.admin = identity;
      next();
    } catch (err) {
      next(err);
    }
  };
}
