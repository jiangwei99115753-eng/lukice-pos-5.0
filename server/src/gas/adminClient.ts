import { config } from '../core/config';
import { HttpError } from '../core/httpError';
import { logger } from '../core/logger';
import { assertAllowedGasWebAppUrl } from '../core/legacyIsolation';

/**
 * Server → Apps Script bridge (shared secret).
 * Admin never writes Sheet directly. Login/ops mutations go Admin → Server → GAS.
 */
export interface GasAdminRequest {
  action: string;
  payload?: Record<string, unknown>;
  actorId: string;
  actorRole: string;
  isTest?: boolean;
}

export interface GasAdminResponse<T = unknown> {
  ok: boolean;
  data?: T;
  error?: string;
}

export async function callGasAdmin<T = unknown>(
  req: GasAdminRequest,
  opts?: { timeoutMs?: number },
): Promise<GasAdminResponse<T>> {
  if (!config.gas.webAppUrl) {
    throw new HttpError(500, 'config_error', 'GAS_WEB_APP_URL not set');
  }
  assertAllowedGasWebAppUrl(config.gas.webAppUrl);
  if (!config.gas.sharedSecret) {
    throw new HttpError(500, 'config_error', 'GAS_SERVER_SHARED_SECRET not set');
  }

  const body = {
    action: req.action,
    serverSecret: config.gas.sharedSecret,
    actor: { id: req.actorId, role: req.actorRole },
    isTest: req.isTest ?? false,
    ...(req.payload ?? {}),
  };

  const controller = new AbortController();
  const timeout = setTimeout(() => controller.abort(), opts?.timeoutMs ?? 25_000);
  try {
    const res = await fetch(config.gas.webAppUrl, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(body),
      redirect: 'follow',
      signal: controller.signal,
    });
    const text = await res.text();
    let json: unknown;
    try {
      json = JSON.parse(text);
    } catch {
      throw HttpError.upstream('GAS returned non-JSON', text.slice(0, 500));
    }
    const parsed = json as GasAdminResponse<T>;
    if (!res.ok || parsed.ok === false) {
      logger.warn({ action: req.action, status: res.status, error: parsed.error }, 'gas admin error');
      throw HttpError.upstream(parsed.error || `GAS action ${req.action} failed`, parsed);
    }
    return parsed;
  } catch (err) {
    if (err instanceof HttpError) throw err;
    if (err instanceof Error && err.name === 'AbortError') {
      throw HttpError.upstream(`GAS action ${req.action} timed out`);
    }
    throw HttpError.upstream(`GAS action ${req.action} failed`, String(err));
  } finally {
    clearTimeout(timeout);
  }
}
