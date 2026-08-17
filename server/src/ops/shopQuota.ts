import { dedupeDevicesForAdmin, isQuotaOccupyingDevice, type AdminDeviceRow } from './deviceList';
import { isCountableStaff } from './quotaLookup';

export type ShopQuotaFields = {
  max_devices_allowed: number;
  devices_used: number;
  devices_remaining: number;
  max_staff_allowed: number;
  staff_used: number;
  staff_remaining: number;
};

export function shopOwnerId(row: { id?: string | null; owner_user_id?: string | null }): string {
  return String(row.owner_user_id || '').trim() || String(row.id || '').trim();
}

export function computeShopQuotaMap(opts: {
  owners: Array<{ id: string; max_extra_devices?: number | string | null; max_extra_staff?: number | string | null }>;
  userShopId: Map<string, string>;
  devices: AdminDeviceRow[];
  staff: Array<{ id: string; owner_user_id?: string | null; user_status?: string | null }>;
}): Map<string, ShopQuotaFields> {
  const usedDevices = new Map<string, number>();
  for (const d of dedupeDevicesForAdmin(opts.devices)) {
    if (!isQuotaOccupyingDevice(d)) continue;
    const uid = String(d.user_id || '').trim();
    const shop = (uid && opts.userShopId.get(uid)) || String(d.owner_user_id || '').trim();
    if (!shop) continue;
    usedDevices.set(shop, (usedDevices.get(shop) || 0) + 1);
  }
  const usedStaff = new Map<string, number>();
  for (const s of opts.staff) {
    const ownerId = String(s.owner_user_id || '').trim();
    if (!ownerId || !isCountableStaff({ id: s.id, user_status: s.user_status ?? null }, ownerId)) continue;
    usedStaff.set(ownerId, (usedStaff.get(ownerId) || 0) + 1);
  }
  const out = new Map<string, ShopQuotaFields>();
  for (const o of opts.owners) {
    const extra = Math.max(0, Number(o.max_extra_devices) || 0);
    const staffExtra = Math.max(0, Number(o.max_extra_staff) || 0);
    const allowed = 1 + extra;
    const dUsed = usedDevices.get(o.id) || 0;
    const sUsed = usedStaff.get(o.id) || 0;
    out.set(o.id, {
      max_devices_allowed: allowed,
      devices_used: dUsed,
      devices_remaining: Math.max(0, allowed - dUsed),
      max_staff_allowed: staffExtra,
      staff_used: sUsed,
      staff_remaining: Math.max(0, staffExtra - sUsed),
    });
  }
  return out;
}
