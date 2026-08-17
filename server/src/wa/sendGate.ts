import { getPool } from '../db/pool';
import { config } from '../core/config';

/** 仅紧急总闸。日报/月报/报警由各店 wa_targets 订阅决定。 */
export type WaReminderGate = {
  sendEnabled: boolean;
};

let cache: { at: number; gate: WaReminderGate } | null = null;
const TTL_MS = 3_000;

/** 管理端「5.0 发送总闸」。关=不真发（2.0/4.0 不受影响）。 */
export async function getWaReminderGate(): Promise<WaReminderGate> {
  const now = Date.now();
  if (cache && now - cache.at < TTL_MS) return cache.gate;
  const off: WaReminderGate = { sendEnabled: false };
  try {
    const row = await getPool().query<{ send_enabled: boolean | null }>(
      `SELECT send_enabled FROM wa_report_settings WHERE id = 'default' LIMIT 1`,
    );
    const gate: WaReminderGate = { sendEnabled: row.rows[0]?.send_enabled === true };
    cache = { at: now, gate };
    return gate;
  } catch {
    return off;
  }
}

export async function isWaSendEnabled(): Promise<boolean> {
  if (!config.wa.enabled) return false;
  return (await getWaReminderGate()).sendEnabled;
}

export function invalidateWaSendGate(): void {
  cache = null;
}
