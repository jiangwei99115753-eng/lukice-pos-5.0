/** Admin device lists: hide lock-only ghosts and collapse duplicate hardware ids. */

export type AdminDeviceRow = {
  id?: string;
  user_id?: string | null;
  phone?: string | null;
  device_id?: string | null;
  device_status?: string | null;
  lock_status?: string | null;
  last_validated_at?: string | Date | null;
  is_primary_device?: boolean | null;
  model?: string | null;
  machine_no?: string | null;
  app_version?: string | null;
  [key: string]: unknown;
};

const POS_STATUSES = new Set(['pending', 'approved', 'disabled', 'locked']);

export function isPlaceholderDeviceId(deviceId: string | null | undefined): boolean {
  const id = String(deviceId || '')
    .trim()
    .toLowerCase();
  if (!id) return true;
  return /^(diag|test|fake|placeholder)([-_]|$)/.test(id);
}

/** Same rule as GAS countApprovedDevices_: bound + approved + not diag/test. */
export function isQuotaOccupyingDevice(row: AdminDeviceRow): boolean {
  if (String(row.device_status || '').trim().toLowerCase() !== 'approved') return false;
  if (!String(row.user_id || '').trim()) return false;
  if (isPlaceholderDeviceId(row.device_id)) return false;
  return true;
}

export function isLockOnlyDeviceGhost(row: AdminDeviceRow): boolean {
  const did = String(row.device_id || '').trim();
  if (!did) return true;
  const uid = String(row.user_id || '').trim();
  const status = String(row.device_status || '').trim().toLowerCase();
  if (uid) return false;
  if (!status || status === 'revoked' || status === 'rejected') return true;
  return !POS_STATUSES.has(status);
}

function deviceRowRank(row: AdminDeviceRow): number {
  let n = 0;
  if (String(row.user_id || '').trim()) n += 100;
  const status = String(row.device_status || '').trim().toLowerCase();
  if (status === 'approved') n += 50;
  else if (POS_STATUSES.has(status)) n += 20;
  if (row.is_primary_device === true) n += 10;
  if (row.last_validated_at) n += 1;
  return n;
}

/** One row per hardware id. Prefers bound + approved + primary. */
export function dedupeDevicesForAdmin<T extends AdminDeviceRow>(rows: T[]): T[] {
  const byId = new Map<string, T>();
  for (const row of rows) {
    if (isLockOnlyDeviceGhost(row)) continue;
    const did = String(row.device_id || '').trim();
    if (!did) continue;
    const prev = byId.get(did);
    if (!prev || deviceRowRank(row) > deviceRowRank(prev)) {
      byId.set(did, row);
    }
  }
  return [...byId.values()];
}
