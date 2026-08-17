import { dedupeDevicesForAdmin, isQuotaOccupyingDevice, type AdminDeviceRow } from './deviceList';

export type QuotaUserRow = {
  id: string;
  phone: string | null;
  display_name: string | null;
  role: string | null;
  user_status: string | null;
  owner_user_id: string | null;
  max_extra_devices: number | string | null;
  max_extra_staff: number | string | null;
};

export type QuotaStaffRow = {
  id: string;
  phone: string | null;
  display_name: string | null;
  role: string | null;
  job_title: string | null;
  user_status: string | null;
};

/** Staff seats exclude deleted rows and the owner themself. */
export function isCountableStaff(row: Pick<QuotaStaffRow, 'id' | 'user_status'>, ownerId?: string) {
  if (ownerId && String(row.id || '').trim() === String(ownerId).trim()) return false;
  const status = String(row.user_status || 'active').trim().toLowerCase();
  return status !== 'deleted';
}

export function summarizeMerchantQuota(
  user: QuotaUserRow,
  devices: AdminDeviceRow[],
  staff: QuotaStaffRow[] = [],
  owner: QuotaUserRow = user,
) {
  const extra = Math.max(0, Number(user.max_extra_devices || 0) || 0);
  const staffExtra = Math.max(0, Number(owner.max_extra_staff || 0) || 0);
  const visible = dedupeDevicesForAdmin(devices);
  const occupying = visible.filter(isQuotaOccupyingDevice);
  const occupyingStaff = staff.filter((s) => isCountableStaff(s, owner.id));
  const allowed = 1 + extra;
  return {
    user: {
      id: user.id,
      phone: user.phone || '',
      displayName: user.display_name || user.phone || user.id,
      role: user.role || '',
      status: user.user_status || '',
      ownerUserId: user.owner_user_id || '',
    },
    owner: {
      id: owner.id,
      phone: owner.phone || '',
      displayName: owner.display_name || owner.phone || owner.id,
    },
    maxExtraDevices: extra,
    maxDevicesAllowed: allowed,
    approvedCount: occupying.length,
    remaining: Math.max(0, allowed - occupying.length),
    devices: occupying.map((d) => ({
      deviceId: d.device_id || '',
      model: d.model || '',
      machineNo: d.machine_no || '',
      status: d.device_status || '',
      primary: d.is_primary_device === true,
      appVersion: d.app_version || '',
    })),
    maxExtraStaff: staffExtra,
    maxStaffAllowed: staffExtra,
    staffCount: occupyingStaff.length,
    staffRemaining: Math.max(0, staffExtra - occupyingStaff.length),
    staff: occupyingStaff.map((s) => ({
      id: s.id,
      phone: s.phone || '',
      displayName: s.display_name || s.phone || s.id,
      role: s.role || '',
      jobTitle: s.job_title || '',
      status: s.user_status || '',
    })),
  };
}
